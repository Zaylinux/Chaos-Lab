# Kubernetes Deployment for Chaos Engineering Lab

This directory contains Kubernetes manifests for deploying the Chaos Engineering Lab on any Kubernetes cluster, including Docker Desktop Kubernetes, KIND, or any other Kubernetes distribution.

## Requirements

- **kubectl**: Kubernetes command-line tool
- **Helm**: Kubernetes package manager (v3+)
- **Docker**: For building and running container images
- **Kubernetes cluster**: Any working Kubernetes cluster (Docker Desktop, KIND, minikube, etc.)

**Note**: KIND CLI is optional - the deployment works with Docker Desktop's built-in Kubernetes or any existing cluster.

## Prerequisites

### Docker Desktop Kubernetes (Recommended)
1. Enable Kubernetes in Docker Desktop settings
2. Ensure kubectl is configured to use the docker-desktop context
3. Verify cluster is running: `kubectl cluster-info`

### KIND Cluster (Optional)
1. Install KIND: https://kind.sigs.k8s.io/docs/user/quick-start/
2. Create cluster: `kind create cluster --name chaos-lab`
3. Verify cluster is running: `kubectl cluster-info`

### Any Other Kubernetes Cluster
1. Ensure kubectl is configured and working
2. Verify cluster access: `kubectl cluster-info`
3. Ensure you have cluster-admin permissions

## Quick Start

1. **Deploy the entire lab:**
   
   **Linux/macOS:**
   ```bash
   ./scripts/deploy-kubernetes.sh
   ```
   
   **Windows (Command Prompt):**
   ```cmd
   scripts\deploy-kubernetes.bat
   ```
   
   **Windows (PowerShell):**
   ```powershell
   & "C:\Program Files\Git\bin\bash.exe" scripts/deploy-kubernetes.sh
   ```

2. **Check deployment status:**
   
   **Linux/macOS:**
   ```bash
   ./scripts/deploy-kubernetes.sh status
   ```
   
   **Windows:**
   ```cmd
   scripts\deploy-kubernetes.bat status
   ```

3. **View logs for a specific service:**
   
   **Linux/macOS:**
   ```bash
   ./scripts/deploy-kubernetes.sh logs cassandra
   ./scripts/deploy-kubernetes.sh logs target-demo
   ```
   
   **Windows:**
   ```cmd
   scripts\deploy-kubernetes.bat logs cassandra
   scripts\deploy-kubernetes.bat logs target-demo
   ```

4. **Clean up (preserves cluster):**
   
   **Linux/macOS:**
   ```bash
   ./scripts/deploy-kubernetes.sh cleanup
   ```
   
   **Windows:**
   ```cmd
   scripts\deploy-kubernetes.bat cleanup
   ```

## Manual Deployment

If you prefer to deploy components individually:

```bash
# 1. Create namespace and RBAC
kubectl apply -f infra/kubernetes/namespace.yaml

# 2. Set up persistent volumes (KIND only)
kubectl apply -f infra/kubernetes/persistent-volumes.yaml

# 3. Deploy Cassandra
kubectl apply -f infra/kubernetes/cassandra.yaml

# 4. Deploy Hazelcast
kubectl apply -f infra/kubernetes/hazelcast.yaml

# 5. Deploy target application (requires building image first)
kubectl apply -f infra/kubernetes/target-demo.yaml

# 6. Deploy observability stack
kubectl apply -f infra/kubernetes/prometheus.yaml
kubectl apply -f infra/kubernetes/grafana.yaml

# 7. Deploy Chaos Mesh using Helm
helm repo add chaos-mesh https://charts.chaos-mesh.org
helm repo update
kubectl create namespace chaos-mesh
helm install chaos-mesh chaos-mesh/chaos-mesh \
  --namespace chaos-mesh \
  --set chaosDaemon.runtime=containerd \
  --set chaosDaemon.socketPath=/run/containerd/containerd.sock \
  --set dashboard.securityMode=false \
  --version 2.8.0
```

## Storage Configuration

### Docker Desktop Kubernetes
- Uses the default storage class for dynamic provisioning
- Persistent volumes are automatically created and managed
- Data persists across pod restarts but not cluster restarts

### KIND Clusters
- Uses local persistent volumes mounted from the host
- Data is stored in `/data/` directory inside KIND nodes
- Requires manual setup of storage directories

## Access Information

Once deployed, services are accessible via:

- **Grafana**: http://localhost:3000 (admin/chaos-lab-admin)
- **Prometheus**: http://localhost:9090
- **Target Demo**: http://localhost:8080
- **Chaos Mesh Dashboard**: http://localhost:2333 (requires port-forward)

## Port Forwarding (Alternative Access)

If NodePort services don't work in your environment:

```bash
# Grafana
kubectl port-forward -n chaos-lab svc/grafana 3000:3000

# Prometheus
kubectl port-forward -n chaos-lab svc/prometheus 9090:9090

# Target Demo
kubectl port-forward -n chaos-lab svc/target-demo 8080:8080

# Chaos Mesh Dashboard
kubectl port-forward -n chaos-mesh svc/chaos-dashboard 2333:2333
```

## Running Chaos Experiments

1. **Apply experiment templates:**
   ```bash
   kubectl apply -f chaos/kubernetes/experiment-templates.yaml
   ```

2. **Check experiment status:**
   ```bash
   kubectl get networkchaos,podchaos,stresschaos -n chaos-lab
   ```

3. **View experiment details:**
   ```bash
   kubectl describe networkchaos cassandra-network-latency -n chaos-lab
   ```

4. **Stop experiments:**
   ```bash
   kubectl delete -f chaos/kubernetes/experiment-templates.yaml
   ```

## Troubleshooting

### Common Issues

1. **Pods stuck in Pending state:**
   - Check if persistent volumes are available: `kubectl get pv`
   - For Docker Desktop: Ensure sufficient resources are allocated

2. **Target demo image not found:**
   - Build the image first: `cd apps/target-demo && docker build -t chaos-lab/target-demo:latest .`
   - For KIND: Load image with `kind load docker-image chaos-lab/target-demo:latest`

3. **Services not accessible:**
   - Check NodePort services: `kubectl get svc -n chaos-lab`
   - Use port-forwarding as alternative access method

4. **Chaos experiments not working:**
   - Verify Chaos Mesh is running: `kubectl get pods -n chaos-mesh`
   - Check target pods have `chaos: "true"` labels

### Useful Commands

```bash
# Check all resources in chaos-lab namespace
kubectl get all -n chaos-lab

# Check persistent volumes and claims
kubectl get pv,pvc -n chaos-lab

# View pod logs
kubectl logs -f deployment/cassandra -n chaos-lab

# Execute commands in pods
kubectl exec -it deployment/target-demo -n chaos-lab -- /bin/bash

# Check Chaos Mesh status
kubectl get pods -n chaos-mesh
```

## Architecture

The deployment creates:

- **chaos-lab namespace**: Isolated environment for all lab resources
- **Cassandra StatefulSet**: Database with persistent storage
- **Hazelcast Deployment**: Distributed cache cluster
- **Target Demo Deployment**: Spring Boot WebFlux application
- **Prometheus**: Metrics collection and monitoring
- **Grafana**: Visualization and dashboards
- **Chaos Mesh**: Chaos engineering platform

All components are configured with:
- Resource limits and requests
- Health checks and readiness probes
- Prometheus metrics scraping
- Chaos engineering labels (`chaos: "true"`)
- Network policies for isolation