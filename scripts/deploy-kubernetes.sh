#!/bin/bash

# Chaos Engineering Lab - Kubernetes Deployment Script
# Deploys the complete chaos engineering lab infrastructure on KIND

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
CLUSTER_NAME="chaos-lab"
NAMESPACE="chaos-lab"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

# Functions
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

check_prerequisites() {
    log_info "Checking prerequisites..."
    
    # Check if kubectl is installed
    if ! command -v kubectl &> /dev/null; then
        log_error "kubectl is not installed. Please install kubectl first."
        log_info "For Docker Desktop: kubectl is included with Docker Desktop"
        log_info "For manual installation: https://kubernetes.io/docs/tasks/tools/"
        exit 1
    fi
    
    # Check if docker is running
    if ! docker info &> /dev/null; then
        log_error "Docker is not running. Please start Docker first."
        exit 1
    fi
    
    log_success "Prerequisites check passed"
}

check_kubernetes_cluster() {
    log_info "Checking for Kubernetes cluster..."
    
    # Check if any Kubernetes cluster is accessible
    if ! kubectl cluster-info &> /dev/null; then
        log_error "No Kubernetes cluster found or kubectl not configured properly."
        log_info "Please ensure one of the following:"
        log_info "  - Docker Desktop Kubernetes is enabled"
        log_info "  - A KIND cluster is running"
        log_info "  - kubectl is configured for another Kubernetes cluster"
        exit 1
    fi
    
    # Get current context
    CURRENT_CONTEXT=$(kubectl config current-context)
    log_info "Using Kubernetes context: $CURRENT_CONTEXT"
    
    # Set up storage directories if using KIND (and KIND CLI is available)
    if [[ "$CURRENT_CONTEXT" == *"kind"* ]] && command -v kind &> /dev/null; then
        log_info "Detected KIND cluster with CLI available, setting up local storage..."
        CLUSTER_NAME=$(echo "$CURRENT_CONTEXT" | sed 's/kind-//')
        docker exec "${CLUSTER_NAME}-control-plane" mkdir -p /data/{cassandra-0,grafana,prometheus} 2>/dev/null || true
        docker exec "${CLUSTER_NAME}-control-plane" chmod 777 /data/{cassandra-0,grafana,prometheus} 2>/dev/null || true
    elif [[ "$CURRENT_CONTEXT" == *"kind"* ]]; then
        log_info "Detected KIND cluster (Docker Desktop managed) - using default storage"
    else
        log_info "Using Docker Desktop Kubernetes or other cluster type"
    fi
    
    # Wait for cluster to be ready
    kubectl wait --for=condition=Ready nodes --all --timeout=300s
    
    log_success "Kubernetes cluster is ready"
}

deploy_namespace() {
    log_info "Deploying namespace and RBAC..."
    
    kubectl apply -f "$PROJECT_ROOT/infra/kubernetes/namespace.yaml"
    
    # Wait for namespace to be active (namespaces don't have Ready condition)
    kubectl wait --for=jsonpath='{.status.phase}'=Active --timeout=60s namespace/$NAMESPACE
    
    log_success "Namespace deployed successfully"
}

deploy_persistent_volumes() {
    log_info "Configuring persistent storage..."
    
    CURRENT_CONTEXT=$(kubectl config current-context)
    if [[ "$CURRENT_CONTEXT" == *"kind"* ]] && command -v kind &> /dev/null; then
        log_info "Deploying local persistent volumes for KIND cluster..."
        kubectl apply -f "$PROJECT_ROOT/infra/kubernetes/persistent-volumes.yaml"
        
        # Wait for PVs to be available
        kubectl wait --for=jsonpath='{.status.phase}'=Available --timeout=60s pv/cassandra-pv-0 pv/grafana-pv pv/prometheus-pv
    else
        log_info "Using Docker Desktop Kubernetes - skipping manual PV creation (will use dynamic provisioning)"
        # For Docker Desktop, we'll rely on default storage class
    fi
    
    log_success "Persistent storage configured successfully"
}

deploy_cassandra() {
    log_info "Deploying Cassandra..."
    
    kubectl apply -f "$PROJECT_ROOT/infra/kubernetes/cassandra.yaml"
    
    # Wait for Cassandra to be ready
    log_info "Waiting for Cassandra to be ready (this may take a few minutes)..."
    kubectl wait --for=condition=Ready --timeout=600s pod -l app=cassandra -n $NAMESPACE
    
    log_success "Cassandra deployed successfully"
}

deploy_hazelcast() {
    log_info "Deploying Hazelcast..."
    
    # Install ServiceMonitor CRD if not already present
    if ! kubectl get crd servicemonitors.monitoring.coreos.com &> /dev/null; then
        log_info "Installing ServiceMonitor CRD..."
        kubectl apply -f https://raw.githubusercontent.com/prometheus-operator/prometheus-operator/main/example/prometheus-operator-crd/monitoring.coreos.com_servicemonitors.yaml
    fi
    
    kubectl apply -f "$PROJECT_ROOT/infra/kubernetes/hazelcast.yaml"
    
    # Wait for Hazelcast to be ready
    log_info "Waiting for Hazelcast to be ready..."
    kubectl wait --for=condition=Ready --timeout=300s pod -l app=hazelcast -n $NAMESPACE
    
    log_success "Hazelcast deployed successfully"
}

deploy_target_demo() {
    log_info "Deploying target demo application..."
    
    # Check if target-demo image exists locally
    if ! docker images | grep -q "chaos-lab/target-demo"; then
        log_warning "Target demo image not found. Please build it first with: cd apps/target-demo && docker build -t chaos-lab/target-demo:latest ."
        log_info "Continuing without target demo application..."
        return 0
    fi
    
    # Load image into cluster if it's a KIND cluster and KIND command is available
    CURRENT_CONTEXT=$(kubectl config current-context)
    if [[ "$CURRENT_CONTEXT" == *"kind"* ]] && command -v kind &> /dev/null; then
        CLUSTER_NAME=$(echo "$CURRENT_CONTEXT" | sed 's/kind-//')
        log_info "Loading image into KIND cluster: $CLUSTER_NAME"
        kind load docker-image chaos-lab/target-demo:latest --name "$CLUSTER_NAME"
    else
        log_info "Using Docker Desktop Kubernetes or KIND without CLI - image should be available automatically"
    fi
    
    kubectl apply -f "$PROJECT_ROOT/infra/kubernetes/target-demo.yaml"
    
    # Wait for target demo to be ready
    log_info "Waiting for target demo to be ready..."
    kubectl wait --for=condition=Ready --timeout=300s pod -l app=target-demo -n $NAMESPACE
    
    log_success "Target demo application deployed successfully"
}

deploy_observability() {
    log_info "Deploying observability stack..."
    
    # Deploy Prometheus
    kubectl apply -f "$PROJECT_ROOT/infra/kubernetes/prometheus.yaml"
    
    # Deploy Grafana
    kubectl apply -f "$PROJECT_ROOT/infra/kubernetes/grafana.yaml"
    
    # Wait for observability stack to be ready
    log_info "Waiting for Prometheus to be ready..."
    kubectl wait --for=condition=Ready --timeout=300s pod -l app=prometheus -n $NAMESPACE
    
    log_info "Waiting for Grafana to be ready..."
    kubectl wait --for=condition=Ready --timeout=300s pod -l app=grafana -n $NAMESPACE
    
    log_success "Observability stack deployed successfully"
}

deploy_chaos_mesh() {
    log_info "Deploying Chaos Mesh using Helm..."
    
    # Check if helm is installed
    if ! command -v helm &> /dev/null; then
        log_error "Helm is not installed. Please install Helm first."
        log_info "Installation: https://helm.sh/docs/intro/install/"
        exit 1
    fi
    
    # Add Chaos Mesh Helm repository
    log_info "Adding Chaos Mesh Helm repository..."
    helm repo add chaos-mesh https://charts.chaos-mesh.org
    helm repo update
    
    # Create chaos-mesh namespace if it doesn't exist
    kubectl create namespace chaos-mesh --dry-run=client -o yaml | kubectl apply -f -
    
    # Install Chaos Mesh
    log_info "Installing Chaos Mesh v2.8.0..."
    helm upgrade --install chaos-mesh chaos-mesh/chaos-mesh \
        --namespace chaos-mesh \
        --set chaosDaemon.runtime=containerd \
        --set chaosDaemon.socketPath=/run/containerd/containerd.sock \
        --set dashboard.securityMode=false \
        --version 2.8.0 \
        --wait \
        --timeout 10m
    
    log_success "Chaos Mesh deployed successfully"
}

verify_deployment() {
    log_info "Verifying deployment..."
    
    # Check all pods are running
    log_info "Checking pod status in $NAMESPACE namespace:"
    kubectl get pods -n $NAMESPACE
    
    log_info "Checking Chaos Mesh pods:"
    kubectl get pods -n chaos-mesh
    
    # Check services
    log_info "Checking services:"
    kubectl get services -n $NAMESPACE
    
    # Check persistent volumes
    log_info "Checking persistent volumes:"
    kubectl get pv
    
    log_success "Deployment verification completed"
}

show_access_info() {
    log_info "Access Information:"
    echo ""
    echo "Grafana Dashboard: http://localhost:3000"
    echo "  Username: admin"
    echo "  Password: chaos-lab-admin"
    echo ""
    echo "Prometheus: http://localhost:9090"
    echo ""
    echo "Chaos Mesh Dashboard: http://localhost:2333"
    echo "  To access: kubectl port-forward -n chaos-mesh svc/chaos-dashboard 2333:2333"
    echo ""
    echo "Target Demo Application: http://localhost:8080"
    echo "  Health Check: http://localhost:8080/actuator/health"
    echo "  Metrics: http://localhost:8080/actuator/prometheus"
    echo ""
    echo "To run chaos experiments:"
    echo "  kubectl apply -f chaos/kubernetes/experiment-templates.yaml"
    echo ""
    echo "To check experiment status:"
    echo "  kubectl get networkchaos,podchaos,stresschaos -n $NAMESPACE"
    echo ""
    echo "To cleanup (preserves cluster):"
    echo "  ./scripts/deploy-kubernetes.sh cleanup"
    echo ""
    echo "Current Kubernetes context: $(kubectl config current-context)"
}

# Main execution
main() {
    log_info "Starting Chaos Engineering Lab deployment on Kubernetes..."
    
    check_prerequisites
    check_kubernetes_cluster
    deploy_namespace
    deploy_persistent_volumes
    deploy_cassandra
    deploy_hazelcast
    deploy_target_demo
    deploy_observability
    deploy_chaos_mesh
    verify_deployment
    show_access_info
    
    log_success "Chaos Engineering Lab deployment completed successfully!"
}

# Handle script arguments
case "${1:-}" in
    "cleanup")
        log_info "Cleaning up Chaos Engineering Lab..."
        kubectl delete namespace $NAMESPACE --ignore-not-found=true
        
        # Uninstall Chaos Mesh using Helm
        if command -v helm &> /dev/null; then
            log_info "Uninstalling Chaos Mesh..."
            helm uninstall chaos-mesh -n chaos-mesh --ignore-not-found 2>/dev/null || true
        fi
        kubectl delete namespace chaos-mesh --ignore-not-found=true
        
        kubectl delete pv cassandra-pv-0 grafana-pv prometheus-pv --ignore-not-found=true
        log_warning "Note: If using Docker Desktop Kubernetes, you may need to restart it to fully clean up resources"
        log_success "Cleanup completed"
        ;;
    "status")
        log_info "Checking Chaos Engineering Lab status..."
        kubectl get pods -n $NAMESPACE
        kubectl get services -n $NAMESPACE
        ;;
    "logs")
        if [ -z "${2:-}" ]; then
            log_error "Please specify a service name (cassandra, hazelcast, target-demo, prometheus, grafana)"
            exit 1
        fi
        kubectl logs -f -l app="$2" -n $NAMESPACE
        ;;
    *)
        main
        ;;
esac