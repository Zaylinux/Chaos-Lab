#!/bin/bash
set -e

export CHAOS_MESH_VERSION=v2.8.0
export DOCKER_REGISTRY=localhost:5000

echo "Setting up Chaos Mesh ${CHAOS_MESH_VERSION}..."

# Clean up any existing Chaos Mesh installation
echo "Cleaning up existing Chaos Mesh resources..."
kubectl delete namespace chaos-mesh --ignore-not-found=true
helm uninstall chaos-mesh -n chaos-mesh --ignore-not-found=true

# Wait for namespace deletion
echo "Waiting for namespace cleanup..."
kubectl wait --for=delete namespace/chaos-mesh --timeout=60s || true

# Remove any orphaned cluster-level resources
echo "Cleaning up cluster-level resources..."
kubectl delete clusterrole chaos-mesh-chaos-controller-manager-cluster-level --ignore-not-found=true
kubectl delete clusterrolebinding chaos-mesh-chaos-controller-manager-cluster-level --ignore-not-found=true
kubectl delete crd $(kubectl get crd | grep chaos-mesh | awk '{print $1}') --ignore-not-found=true

# Pull and save images
echo "Pulling Chaos Mesh images..."
docker pull ghcr.io/chaos-mesh/chaos-mesh:${CHAOS_MESH_VERSION}
docker pull ghcr.io/chaos-mesh/chaos-daemon:${CHAOS_MESH_VERSION}
docker pull ghcr.io/chaos-mesh/chaos-dashboard:${CHAOS_MESH_VERSION}

docker save ghcr.io/chaos-mesh/chaos-mesh:${CHAOS_MESH_VERSION} > image-chaos-mesh.tar
docker save ghcr.io/chaos-mesh/chaos-daemon:${CHAOS_MESH_VERSION} > image-chaos-daemon.tar
docker save ghcr.io/chaos-mesh/chaos-dashboard:${CHAOS_MESH_VERSION} > image-chaos-dashboard.tar

# Download source if needed
if [ ! -f chaos-mesh.zip ]; then
    echo "Downloading Chaos Mesh source..."
    curl -fsSL -o chaos-mesh.zip https://github.com/chaos-mesh/chaos-mesh/archive/refs/tags/${CHAOS_MESH_VERSION}.zip
fi

# Load images to kind cluster
echo "Loading images to kind cluster..."
kind load image-archive image-chaos-mesh.tar
kind load image-archive image-chaos-daemon.tar
kind load image-archive image-chaos-dashboard.tar

# Tag images for local registry if needed
export CHAOS_MESH_IMAGE=$DOCKER_REGISTRY/chaos-mesh/chaos-mesh:${CHAOS_MESH_VERSION}
export CHAOS_DAEMON_IMAGE=$DOCKER_REGISTRY/chaos-mesh/chaos-daemon:${CHAOS_MESH_VERSION}
export CHAOS_DASHBOARD_IMAGE=$DOCKER_REGISTRY/chaos-mesh/chaos-dashboard:${CHAOS_MESH_VERSION}

docker image tag ghcr.io/chaos-mesh/chaos-mesh:${CHAOS_MESH_VERSION} $CHAOS_MESH_IMAGE
docker image tag ghcr.io/chaos-mesh/chaos-daemon:${CHAOS_MESH_VERSION} $CHAOS_DAEMON_IMAGE
docker image tag ghcr.io/chaos-mesh/chaos-dashboard:${CHAOS_MESH_VERSION} $CHAOS_DASHBOARD_IMAGE

# Create namespace
echo "Creating chaos-mesh namespace..."
kubectl create namespace chaos-mesh

# Add Helm repo and install
echo "Installing Chaos Mesh via Helm..."
helm repo add chaos-mesh https://charts.chaos-mesh.org
helm repo update

helm install chaos-mesh chaos-mesh/chaos-mesh \
    --namespace chaos-mesh \
    --set chaosDaemon.runtime=containerd \
    --set chaosDaemon.socketPath=/run/containerd/containerd.sock \
    --set dashboard.securityMode=false \
    --version ${CHAOS_MESH_VERSION#v}

echo "Waiting for Chaos Mesh to be ready..."
kubectl wait --for=condition=Ready pods --all -n chaos-mesh --timeout=300s

echo "Chaos Mesh installation completed!"
echo "Dashboard will be available at: http://localhost:2333"
echo "To access dashboard: kubectl port-forward -n chaos-mesh svc/chaos-dashboard 2333:2333"