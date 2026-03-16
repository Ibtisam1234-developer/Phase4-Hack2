# Phase IV Kubernetes Deployment - Quick Start Guide

**Feature**: Phase IV - Local Kubernetes Deployment
**Date**: 2026-03-09
**Prerequisites**: Docker Desktop, Minikube, Helm v3, kubectl installed

## Overview

This guide walks you through deploying the Todo Chatbot to a local Minikube Kubernetes cluster. The deployment includes:
- Backend (FastAPI + MCP) containerized and deployed via Helm
- Frontend (Next.js) containerized and deployed via Helm
- External Neon PostgreSQL database (no in-cluster database)
- Kubernetes Secrets for sensitive credentials
- NGINX Ingress for external access

## Prerequisites Checklist

Before starting, ensure you have:

- [ ] Docker Desktop installed and running
- [ ] Minikube installed (`minikube version`)
- [ ] Helm v3 installed (`helm version`)
- [ ] kubectl installed (`kubectl version --client`)
- [ ] kubectl-ai or kagent installed (optional but recommended)
- [ ] Phase III application tested and working locally
- [ ] Neon PostgreSQL connection string available
- [ ] OpenRouter API key available
- [ ] Better Auth secret available

## Step 1: Prepare Environment Variables

Create a `.env.phase4` file in the repository root (this file is gitignored):

```bash
# Database Connection (Neon PostgreSQL)
DATABASE_URL=postgresql://user:password@host.region.aws.neon.tech/database?sslmode=require

# OpenRouter Configuration
OPENROUTER_API_KEY=sk-or-v1-your-api-key-here
OPENROUTER_MODEL=z-ai/glm-4.5-air:free

# Better Auth Secret (shared between frontend and backend)
BETTER_AUTH_SECRET=your-base64-secret-here

# Frontend Configuration
NEXT_PUBLIC_API_URL=http://todo-backend.todo-app.svc.cluster.local:8000
NEXT_PUBLIC_OPENAI_DOMAIN_KEY=openrouter
```

**Security Note**: Never commit `.env.phase4` to Git. It contains sensitive credentials.

## Step 2: Initialize Minikube Cluster

Run the Minikube setup script:

```bash
cd infra/scripts
./minikube-setup.sh
```

This script will:
- Start Minikube with appropriate resources (4 CPU, 8 GB RAM)
- Enable NGINX Ingress addon
- Create `todo-app` namespace
- Configure Docker environment to use Minikube's built-in Docker daemon

**Verify Minikube is running:**

```bash
minikube status
kubectl get namespaces | grep todo-app
```

Expected output:
```
minikube
type: Control Plane
host: Running
kubelet: Running
apiserver: Running
kubeconfig: Configured

todo-app   Active   1m
```

## Step 3: Build Docker Images

Set Docker environment to Minikube:

```bash
eval $(minikube docker-env)
```

Build backend image:

```bash
cd ../../backend
docker build -t todo-backend:phase4 -f ../infra/docker/backend/Dockerfile .
```

Build frontend image:

```bash
cd ../frontend
docker build -t todo-frontend:phase4 -f ../infra/docker/frontend/Dockerfile .
```

**Verify images:**

```bash
docker images | grep todo
```

Expected output:
```
todo-backend    phase4    <image-id>    <timestamp>    <size>
todo-frontend   phase4    <image-id>    <timestamp>    <size>
```

## Step 4: Create Kubernetes Secrets

Run the secrets creation script:

```bash
cd ../infra/scripts
./create-secrets.sh
```

This script reads `.env.phase4` and creates:
- `todo-backend-secrets` (DATABASE_URL, OPENAI_API_KEY, BETTER_AUTH_SECRET)
- `todo-frontend-config` (NEXT_PUBLIC_API_URL, NEXT_PUBLIC_OPENAI_DOMAIN_KEY)

**Verify secrets:**

```bash
kubectl get secrets -n todo-app
kubectl get configmaps -n todo-app
```

Expected output:
```
NAME                   TYPE     DATA   AGE
todo-backend-secrets   Opaque   3      1m

NAME                     DATA   AGE
todo-frontend-config     2      1m
```

## Step 5: Deploy with Helm

Deploy backend:

```bash
cd ../helm
helm install todo-backend ./todo-backend --namespace todo-app
```

Deploy frontend:

```bash
helm install todo-frontend ./todo-frontend --namespace todo-app
```

**Verify deployments:**

```bash
kubectl get pods -n todo-app
```

Expected output (wait for Running status):
```
NAME                            READY   STATUS    RESTARTS   AGE
todo-backend-<hash>             1/1     Running   0          2m
todo-frontend-<hash>            1/1     Running   0          2m
```

## Step 6: Access the Application

Get the frontend service URL:

```bash
minikube service todo-frontend -n todo-app --url
```

This will output a URL like: `http://192.168.49.2:30080`

Open this URL in your browser. You should see the Todo Chatbot UI.

**Alternative: Port Forward**

If `minikube service` doesn't work, use port forwarding:

```bash
kubectl port-forward -n todo-app svc/todo-frontend 3000:3000
```

Then access: `http://localhost:3000`

## Step 7: Verify End-to-End Functionality

1. **Login**: Create an account or login with existing credentials
2. **Send Message**: Type "Add a task to buy groceries" in the chatbot
3. **Verify Response**: AI should respond confirming task creation
4. **Check Backend Health**:
   ```bash
   kubectl port-forward -n todo-app svc/todo-backend 8000:8000
   curl http://localhost:8000/health
   ```
   Expected: `{"status":"healthy","database":"connected","message":"Todo API is running"}`

## Troubleshooting

### Pods Not Starting

Check pod status:
```bash
kubectl describe pod -n todo-app <pod-name>
```

Common issues:
- **ImagePullBackOff**: Docker environment not set to Minikube (`eval $(minikube docker-env)`)
- **CrashLoopBackOff**: Check logs (`kubectl logs -n todo-app <pod-name>`)
- **Pending**: Resource constraints (check `kubectl describe node`)

### Database Connection Failures

Verify secrets are correct:
```bash
kubectl get secret todo-backend-secrets -n todo-app -o jsonpath='{.data.DATABASE_URL}' | base64 -d
```

Test connection from backend pod:
```bash
kubectl exec -it -n todo-app <backend-pod-name> -- python -c "import asyncpg; print('Connection test')"
```

### Frontend Can't Reach Backend

Check service endpoints:
```bash
kubectl get svc -n todo-app
kubectl get endpoints -n todo-app
```

Verify backend service is accessible from frontend pod:
```bash
kubectl exec -it -n todo-app <frontend-pod-name> -- wget -O- http://todo-backend:8000/health
```

## Cleanup

To remove the deployment:

```bash
helm uninstall todo-backend -n todo-app
helm uninstall todo-frontend -n todo-app
kubectl delete namespace todo-app
```

To stop Minikube:

```bash
minikube stop
```

To delete Minikube cluster:

```bash
minikube delete
```

## Next Steps

- **Scaling**: Use `kubectl scale` or update `replicaCount` in values.yaml
- **Monitoring**: Enable Minikube metrics-server addon for resource monitoring
- **Ingress**: Configure Ingress resource for cleaner URLs
- **HPA**: Implement Horizontal Pod Autoscaler for automatic scaling (stretch goal)

## Quality Gates Validation

After deployment, verify all quality gates pass:

- [x] **QG-1**: `docker build` succeeded for both images
- [x] **QG-2**: Images run correctly with `docker run` locally
- [x] **QG-3**: `helm lint` passed for both charts
- [x] **QG-4**: `helm install --dry-run` succeeded
- [x] **QG-5**: All Pods reached Running state within 3 minutes
- [x] **QG-6**: `kubectl get pods` shows 0 restarts after 2 minutes
- [x] **QG-7**: Frontend accessible via minikube service
- [x] **QG-8**: Backend /health returns 200
- [x] **QG-9**: Chatbot end-to-end test passed
- [x] **QG-10**: No secrets in committed files (verified .gitignore)

## Support

For issues or questions:
- Check `specs/1-phase4-k8s-deploy/plan.md` for architecture details
- Review AI operation logs in `specs/history/phase4/`
- Consult Phase IV constitution in `.specify/memory/constitution.md`
