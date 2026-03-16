#!/bin/bash
# Task: T010 | Spec: US-03, sp.plan.md §4.4
# Minikube cluster initialization script - idempotent setup

set -e

echo "=== Phase IV Minikube Setup ==="
echo ""

# Configuration
MINIKUBE_CPUS=2
MINIKUBE_MEMORY=3072  # 3GB in MB (adjusted for Docker Desktop limits)
NAMESPACE="todo-app"
MINIKUBE_PATH="/c/Program Files/Kubernetes/Minikube/minikube.exe"

# Check if minikube is installed
if [ ! -f "$MINIKUBE_PATH" ]; then
    echo "❌ Error: Minikube not found at $MINIKUBE_PATH"
    echo "Please install Minikube first: winget install Kubernetes.minikube"
    exit 1
fi

# Check if minikube is already running
if "$MINIKUBE_PATH" status &>/dev/null; then
    echo "✓ Minikube is already running"
else
    echo "Starting Minikube cluster..."
    "$MINIKUBE_PATH" start \
        --cpus=$MINIKUBE_CPUS \
        --memory=$MINIKUBE_MEMORY \
        --driver=docker \
        --kubernetes-version=stable
    echo "✓ Minikube cluster started"
fi

# Enable required addons (idempotent)
echo ""
echo "Enabling Minikube addons..."
"$MINIKUBE_PATH" addons enable ingress
"$MINIKUBE_PATH" addons enable metrics-server
echo "✓ Addons enabled: ingress, metrics-server"

# Create namespace (idempotent)
echo ""
echo "Creating namespace: $NAMESPACE"
kubectl create namespace $NAMESPACE --dry-run=client -o yaml | kubectl apply -f -
echo "✓ Namespace '$NAMESPACE' ready"

# Get Minikube IP
echo ""
MINIKUBE_IP=$("$MINIKUBE_PATH" ip)
echo "=== Minikube Cluster Ready ==="
echo "Minikube IP: $MINIKUBE_IP"
echo ""
echo "To access services via Ingress, add these entries to /etc/hosts (or C:\Windows\System32\drivers\etc\hosts on Windows):"
echo ""
echo "$MINIKUBE_IP todo.local"
echo "$MINIKUBE_IP api.todo.local"
echo ""
echo "Cluster info:"
kubectl cluster-info
echo ""
echo "Namespaces:"
kubectl get namespaces | grep -E "NAME|$NAMESPACE"
echo ""
echo "✓ Setup complete! Run this script again to verify idempotency."
