# Windows Setup Guide for Chaos Engineering Lab

This guide provides Windows-specific instructions for running the Chaos Engineering Lab.

## Prerequisites

### Required Software

1. **Docker Desktop for Windows**
   - Download: https://www.docker.com/products/docker-desktop
   - Enable Kubernetes in Docker Desktop settings
   - Ensure WSL 2 backend is enabled

2. **Git for Windows**
   - Download: https://git-scm.com/download/win
   - Required for running bash scripts
   - Includes Git Bash terminal

3. **Helm**
   - Install via Chocolatey: `choco install kubernetes-helm -y`
   - Or download from: https://helm.sh/docs/intro/install/

4. **kubectl**
   - Included with Docker Desktop
   - Or install via Chocolatey: `choco install kubernetes-cli -y`

### Optional Software

- **Chocolatey** (Package Manager): https://chocolatey.org/install
- **Windows Terminal**: https://aka.ms/terminal (recommended for better terminal experience)

## Quick Start

### 1. Enable Kubernetes in Docker Desktop

1. Open Docker Desktop
2. Go to Settings → Kubernetes
3. Check "Enable Kubernetes"
4. Click "Apply & Restart"
5. Wait for Kubernetes to start (green indicator)

### 2. Verify Installation

Open PowerShell or Command Prompt and run:

```powershell
# Check Docker
docker version

# Check Kubernetes
kubectl cluster-info

# Check Helm
helm version
```

### 3. Deploy the Lab

**Option A: Using Batch File (Recommended)**
```cmd
cd path\to\chaos-engineering-lab
scripts\deploy-kubernetes.bat
```

**Option B: Using Git Bash Directly**
```powershell
& "C:\Program Files\Git\bin\bash.exe" scripts/deploy-kubernetes.sh
```

**Option C: Using Git Bash Terminal**
```bash
./scripts/deploy-kubernetes.sh
```

### 4. Check Status

```cmd
scripts\deploy-kubernetes.bat status
```

### 5. Access Services

Once deployed, services are available at:

- **Grafana**: http://localhost:3000 (admin/chaos-lab-admin)
- **Prometheus**: http://localhost:9090
- **Target Demo**: http://localhost:8080
- **Chaos Mesh Dashboard**: http://localhost:2333

To access Chaos Mesh Dashboard:
```powershell
kubectl port-forward -n chaos-mesh svc/chaos-dashboard 2333:2333
```

Then open http://localhost:2333 in your browser.

## Common Commands

### Deployment Management

```cmd
# Deploy the lab
scripts\deploy-kubernetes.bat

# Check status
scripts\deploy-kubernetes.bat status

# View logs
scripts\deploy-kubernetes.bat logs cassandra
scripts\deploy-kubernetes.bat logs target-demo

# Cleanup (preserves cluster)
scripts\deploy-kubernetes.bat cleanup
```

### Kubernetes Commands

```powershell
# View all pods
kubectl get pods -n chaos-lab
kubectl get pods -n chaos-mesh

# View services
kubectl get services -n chaos-lab

# View logs
kubectl logs -f deployment/target-demo -n chaos-lab

# Port forward to a service
kubectl port-forward -n chaos-lab svc/grafana 3000:3000
```

### Helm Commands

```powershell
# List installed releases
helm list -n chaos-mesh

# Upgrade Chaos Mesh
helm upgrade chaos-mesh chaos-mesh/chaos-mesh -n chaos-mesh

# Uninstall Chaos Mesh
helm uninstall chaos-mesh -n chaos-mesh
```

## Troubleshooting

### Git Bash Not Found

If you get "Git Bash not found" error:

1. Install Git for Windows from https://git-scm.com/download/win
2. Or manually specify the path:
   ```powershell
   & "C:\Program Files\Git\bin\bash.exe" scripts/deploy-kubernetes.sh
   ```

### PowerShell Execution Policy

If you get execution policy errors:

```powershell
# Check current policy
Get-ExecutionPolicy

# Set policy for current user (recommended)
Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser

# Or run scripts with bypass
powershell -ExecutionPolicy Bypass -File scripts\deploy-kubernetes.ps1
```

### Docker Not Running

If you get "Docker is not running" error:

1. Start Docker Desktop
2. Wait for it to fully start (whale icon in system tray)
3. Verify with: `docker info`

### Kubernetes Not Enabled

If kubectl commands fail:

1. Open Docker Desktop
2. Go to Settings → Kubernetes
3. Enable Kubernetes
4. Wait for it to start
5. Verify with: `kubectl cluster-info`

### Port Already in Use

If ports are already in use:

```powershell
# Find process using port 3000 (example)
netstat -ano | findstr :3000

# Kill process by PID
taskkill /PID <PID> /F
```

### Helm Installation Issues

If Helm installation fails with Chocolatey:

1. Run PowerShell as Administrator
2. Try again: `choco install kubernetes-helm -y`
3. Or download manually from: https://github.com/helm/helm/releases

## Windows-Specific Notes

### Line Endings

The bash scripts use Unix line endings (LF). Git for Windows automatically handles this conversion. If you edit scripts on Windows, ensure your editor preserves Unix line endings.

### Path Separators

- Use backslashes (`\`) in Windows commands
- Use forward slashes (`/`) in Git Bash
- The batch wrapper handles path conversion automatically

### WSL vs Git Bash

This lab uses Git Bash (not WSL) because:
- Simpler setup (comes with Git)
- Better Docker Desktop integration
- No additional Linux distribution needed

However, you can use WSL if preferred:
```bash
wsl bash scripts/deploy-kubernetes.sh
```

### Performance

Docker Desktop on Windows uses WSL 2 backend for better performance. Ensure:
- WSL 2 is installed and set as default
- Docker Desktop is configured to use WSL 2 backend
- Sufficient resources allocated in Docker Desktop settings

## Next Steps

After successful deployment:

1. **Explore Grafana Dashboards**: http://localhost:3000
2. **Run Chaos Experiments**: See `chaos/kubernetes/experiment-templates.yaml`
3. **Monitor with Prometheus**: http://localhost:9090
4. **Use Chaos Mesh Dashboard**: http://localhost:2333 (after port-forward)

For more details, see:
- [Kubernetes Deployment Guide](infra/kubernetes/README.md)
- [Chaos Experiments Guide](chaos/kubernetes/README.md)
- [Main README](README.md)
