# Phase IV Kubernetes Deployment Guide

## Deployment Status

✓ Minikube cluster initialized (v1.38.1)
✓ Helm v4.1 installed
✓ Docker images built and loaded into Minikube
✓ Backend and frontend deployed via Helm charts
✓ Kubernetes secrets configured
✓ Ingress controller (NGINX) running

## Cluster Configuration

- **Minikube IP**: 192.168.49.2
- **CPUs**: 2
- **Memory**: 3GB
- **Driver**: Docker
- **Kubernetes**: v1.35.1
- **Namespace**: todo-app

## Deployed Resources

### Backend (FastAPI)
- **Image**: todo-backend:phase4
- **Replicas**: 1
- **Service**: ClusterIP (10.98.127.106:8000)
- **Ingress**: api.todo.local → todo-backend:8000
- **Health**: /health endpoint

### Frontend (Next.js)
- **Image**: todo-frontend:phase4
- **Replicas**: 1
- **Service**: ClusterIP (10.110.175.239:3000)
- **Ingress**: todo.local → todo-frontend:3000

### Secrets
- **Name**: todo-secrets
- **Keys**: BETTER_AUTH_SECRET, DATABASE_URL

## Access Instructions

### Option 1: Port-Forward (Recommended for Development)

Start port-forward to ingress controller:
```bash
kubectl port-forward -n ingress-nginx svc/ingress-nginx-controller 8080:80
```

Access services:
- Frontend: http://localhost:8080 (add `-H "Host: todo.local"` for curl)
- Backend: http://localhost:8080/health (add `-H "Host: api.todo.local"` for curl)

### Option 2: Domain Names (Requires Hosts File)

1. Add to `C:\Windows\System32\drivers\etc\hosts` (requires admin):
```
192.168.49.2 todo.local
192.168.49.2 api.todo.local
```

2. Start minikube tunnel (requires admin):
```bash
minikube tunnel
```

3. Access services:
- Frontend: http://todo.local
- Backend: http://api.todo.local/health

## Verification Commands

Check cluster status:
```bash
minikube status
kubectl cluster-info
```

Check deployments:
```bash
kubectl get all -n todo-app
kubectl get ingress -n todo-app
kubectl get secrets -n todo-app
```

Check pod logs:
```bash
kubectl logs -n todo-app -l app=todo-backend
kubectl logs -n todo-app -l app=todo-frontend
```

Test backend health:
```bash
curl http://localhost:8080/health -H "Host: api.todo.local"
```

Test frontend:
```bash
curl http://localhost:8080 -H "Host: todo.local"
```

## Helm Management

List releases:
```bash
helm list -n todo-app
```

Upgrade backend:
```bash
helm upgrade todo-backend infra/helm/backend --namespace todo-app
```

Upgrade frontend:
```bash
helm upgrade todo-frontend infra/helm/frontend --namespace todo-app
```

Uninstall:
```bash
helm uninstall todo-backend -n todo-app
helm uninstall todo-frontend -n todo-app
```

## Troubleshooting

### Pods not starting
```bash
kubectl describe pod -n todo-app <pod-name>
kubectl logs -n todo-app <pod-name>
```

### Ingress not routing
```bash
kubectl logs -n ingress-nginx -l app.kubernetes.io/name=ingress-nginx
kubectl describe ingress -n todo-app
```

### Database connection issues
```bash
kubectl get secret -n todo-app todo-secrets -o yaml
kubectl exec -n todo-app <backend-pod> -- env | grep DATABASE_URL
```

## Cleanup

Stop minikube:
```bash
minikube stop
```

Delete cluster:
```bash
minikube delete
```

## Next Steps

1. Set up persistent storage for database backups
2. Configure horizontal pod autoscaling
3. Add monitoring with Prometheus/Grafana
4. Set up CI/CD pipeline for automated deployments
5. Configure TLS/SSL certificates for HTTPS
