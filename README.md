# Trash Collector Microservice

A lightweight, production-ready microservice for "Trash Collection", designed for deployment on Kubernetes. Built with Python FastAPI, containerized with Docker, and configured with best-practice Kubernetes manifests.

## Architectural Overview

- **Application**: Python FastAPI providing a REST API.
  - `/health`: Liveness and readiness probe endpoint.
  - `/collect`: Mock business logic for trash collection.
  - **Security**: Runs as a non-root user inside the container.
- **Containerization**: Multi-stage Docker build to minimize image size and ensure security.
- **Orchestration**: Kubernetes Deployment with 3 replicas, resource limits, and probes.

## Prerequisites

- **Docker**: For building and pushing container images.
- **Kubernetes Cluster**: (e.g., Minikube, Kind, GKE, EKS) for deployment.
- **kubectl**: CLI tool for interacting with the cluster.
- **Git**: For version control.

## Project Structure

```
├── app/
│   ├── main.py          # Application source code
│   └── requirements.txt # Python dependencies
├── k8s/
│   ├── deployment.yaml  # Kubernetes Deployment manifest
│   └── service.yaml     # Kubernetes Service manifest
├── Dockerfile           # Multi-stage Dockerfile
├── .gitignore           # Git ignore file
├── README.md            # Project documentation
└── setup_git.sh         # Script to initialize git repo
```

## Getting Started

### 1. Build the Docker Image

Build the image locally:

```bash
docker build -t trash-collector:latest .
```

*Note: For a real cluster, tag specifically (e.g., `your-registry/trash-collector:v1`) and push to a registry.*

```bash
docker tag trash-collector:latest <your-registry>/trash-collector:v1
docker push <your-registry>/trash-collector:v1
```

### 2. Deploy to Kubernetes

**Important**: Edit `k8s/deployment.yaml` to match your image name if you pushed to a registry.

Apply the manifests:

```bash
kubectl apply -f k8s/deployment.yaml
kubectl apply -f k8s/service.yaml
```

Verify the deployment:

```bash
kubectl get pods
kubectl get svc
```

### 3. Version Control Setup

You can use the provided helper script to initialize the git repository:

```bash
# Make script executable (if needed)
chmod +x setup_git.sh

# Run the setup script
./setup_git.sh
```

Follow the on-screen instructions to push to your remote GitHub repository.

## Design Decisions

### Security
- **Non-root User**: The Dockerfile creates and switches to a user `appuser`. This prevents potential container breakout attacks from gaining root privileges on the host.
- **Capabilities**: The Kubernetes deployment drops all capabilities (`ALL`) to further restrict the container's permissions.
- **Read-Only Filesystem**: (Optional in code) The Deployment spec allows for enabling `readOnlyRootFilesystem` for hardened security, provided the app writes only to mounted volumes (e.g., `/tmp`).

### Reliability
- **Liveness/Readiness Probes**: Configured to check `/health`.
  - *Liveness*: Restarts the pod if the app deadlocks or crashes.
  - *Readiness*: Removes the pod from the service load balancer until it's ready to accept traffic.
- **Resource Limits**:
  - `requests`: Set to ensure the scheduler places pods on nodes with sufficient capacity (`100m` CPU, `128Mi` RAM).
  - `limits`: Set to prevent a memory leak or CPU spike from starving other processes (`500m` CPU, `256Mi` RAM).

### Scalability
- **Replicas**: Set to `3` to ensure high availability and load distribution.
- **Statelessness**: The application is designed to be stateless, allowing easy scaling via the Deployment replica count.
