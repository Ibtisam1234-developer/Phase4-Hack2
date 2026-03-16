# Todo Web Application - Quick Start Guide

## Prerequisites
- Minikube installed
- kubectl installed
- Docker Desktop running

## Start the Application

### 1. Check Minikube Status
```bash
"/c/Program Files/Kubernetes/Minikube/minikube.exe" status
```

If not running, start it:
```bash
"/c/Program Files/Kubernetes/Minikube/minikube.exe" start
```

### 2. Verify Pods are Running
```bash
kubectl get pods -n todo-app
```

You should see:
- `todo-backend-xxxxx` - STATUS: Running
- `todo-frontend-xxxxx` - STATUS: Running

### 3. Start Port-Forwards (Required for Access)

**Backend (Terminal 1):**
```bash
kubectl port-forward svc/todo-backend 8000:8000 -n todo-app
```

**Frontend (Terminal 2):**
```bash
kubectl port-forward svc/todo-frontend 3000:3000 -n todo-app
```

**Note:** Keep both terminals open. The port-forwards must stay running.

### 4. Access the Application

Open your browser:
- **Frontend:** http://localhost:3000
- **Backend API:** http://localhost:8000/health
- **API Docs:** http://localhost:8000/docs

## Verify Everything is Working

### Check Backend Health
```bash
curl http://localhost:8000/health
```

Expected response:
```json
{"status":"healthy","database":"connected","message":"Todo API is running"}
```

### Check Frontend
```bash
curl -I http://localhost:3000
```

Expected: `HTTP/1.1 200 OK`

## Stop the Application

### Stop Port-Forwards
Press `Ctrl+C` in both terminal windows running port-forwards.

### Stop Minikube (Optional)
```bash
"/c/Program Files/Kubernetes/Minikube/minikube.exe" stop
```

## Troubleshooting

### Pods Not Running
```bash
# Check pod status
kubectl get pods -n todo-app

# View pod logs
kubectl logs -n todo-app -l app=todo-backend
kubectl logs -n todo-app -l app=todo-frontend

# Restart deployment
kubectl rollout restart deployment/todo-backend -n todo-app
kubectl rollout restart deployment/todo-frontend -n todo-app
```

### Port Already in Use
```bash
# Windows: Kill process on port 8000
netstat -ano | findstr :8000
taskkill /F /PID <PID>

# Windows: Kill process on port 3000
netstat -ano | findstr :3000
taskkill /F /PID <PID>
```

### Check Minikube IP
```bash
"/c/Program Files/Kubernetes/Minikube/minikube.exe" ip
```

## Configuration

### Current Settings
- **Database:** Neon PostgreSQL (cloud-hosted)
- **Authentication:** Better Auth with JWT
- **AI Model:** z-ai/glm-4.5-air:free (OpenRouter)
- **CORS:** All origins allowed

### Environment Variables (in Kubernetes)
```bash
# View backend environment
kubectl exec -n todo-app deploy/todo-backend -- env | grep -E "OPENROUTER|DATABASE|CORS"
```

## Quick Reference

### View All Resources
```bash
kubectl get all -n todo-app
```

### View Secrets
```bash
kubectl get secrets -n todo-app
```

### View Ingress
```bash
kubectl get ingress -n todo-app
```

### View Logs (Live)
```bash
# Backend logs
kubectl logs -n todo-app -l app=todo-backend -f

# Frontend logs
kubectl logs -n todo-app -l app=todo-frontend -f
```

## One-Line Startup (PowerShell)

```powershell
# Start both port-forwards in background
Start-Process powershell -ArgumentList "-NoExit", "-Command", "kubectl port-forward svc/todo-backend 8000:8000 -n todo-app"
Start-Process powershell -ArgumentList "-NoExit", "-Command", "kubectl port-forward svc/todo-frontend 3000:3000 -n todo-app"
```

Then open: http://localhost:3000
