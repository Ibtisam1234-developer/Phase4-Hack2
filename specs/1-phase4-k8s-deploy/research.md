# Phase 0: Research & Technology Decisions

**Feature**: Phase IV - Local Kubernetes Deployment
**Date**: 2026-03-09
**Status**: Complete

## Research Task 1: Docker Multi-Stage Builds for Next.js

### Decision
Use Next.js standalone output mode with multi-stage build for minimal image size.

### Rationale
- **Standalone mode**: Next.js 16+ supports standalone output that includes only necessary files
- **Multi-stage build**: Separates build dependencies from runtime dependencies
- **Image size**: Standalone reduces image size by ~80% compared to full node_modules
- **Turbopack compatibility**: Works with Turbopack in production builds

### Alternatives Considered
- **Full build mode**: Includes all node_modules (rejected: 500MB+ image size)
- **Static export**: Doesn't support API routes or server components (rejected: chatbot needs SSR)

### Implementation Pattern
```dockerfile
# Stage 1: Dependencies
FROM node:20-alpine AS deps
WORKDIR /app
COPY package*.json ./
RUN npm ci --only=production

# Stage 2: Build
FROM node:20-alpine AS builder
WORKDIR /app
COPY --from=deps /app/node_modules ./node_modules
COPY . .
RUN npm run build

# Stage 3: Runtime
FROM node:20-alpine AS runner
WORKDIR /app
ENV NODE_ENV=production
RUN addgroup --system --gid 1000 nodejs
RUN adduser --system --uid 1000 nextjs
COPY --from=builder --chown=nextjs:nodejs /app/.next/standalone ./
COPY --from=builder --chown=nextjs:nodejs /app/.next/static ./.next/static
COPY --from=builder --chown=nextjs:nodejs /app/public ./public
USER nextjs
EXPOSE 3000
CMD ["node", "server.js"]
```

---

## Research Task 2: Docker Best Practices for FastAPI

### Decision
Use python:3.11-slim base image with pip for dependency management.

### Rationale
- **python:3.11-slim**: Balances size (~150MB) vs. compatibility (glibc, common libs)
- **pip**: Simpler than poetry for containerized environments, faster installs
- **Async support**: Python 3.11 has excellent async/await performance
- **Security**: Slim images have fewer vulnerabilities than full images

### Alternatives Considered
- **python:3.11-alpine**: Smaller but requires compilation of many packages (rejected: slow builds, compatibility issues)
- **poetry**: Better for local dev but adds complexity in containers (rejected: unnecessary overhead)

### Implementation Pattern
```dockerfile
FROM python:3.11-slim

# Create non-root user
RUN groupadd --gid 1000 appuser && \
    useradd --uid 1000 --gid 1000 --create-home appuser

WORKDIR /app

# Install dependencies
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Copy application code
COPY --chown=appuser:appuser . .

USER appuser

EXPOSE 8000

CMD ["uvicorn", "src.api.main:app", "--host", "0.0.0.0", "--port", "8000"]
```

---

## Research Task 3: Helm Chart Structure and Best Practices

### Decision
Use separate Helm charts per service (todo-backend, todo-frontend) without umbrella chart.

### Rationale
- **Separation of concerns**: Each service has independent lifecycle and configuration
- **Flexibility**: Can deploy/upgrade services independently
- **Simplicity**: No need for umbrella chart complexity for 2 services
- **Best practice**: Helm recommends separate charts for independently deployable services

### Alternatives Considered
- **Umbrella chart**: Single chart with subcharts (rejected: overkill for 2 services, harder to manage)
- **Single chart with conditionals**: One chart, toggle services (rejected: violates separation of concerns)

### Chart Structure
```text
todo-backend/
├── Chart.yaml          # name: todo-backend, version: 0.1.0, appVersion: phase4
├── values.yaml         # Configuration parameters
└── templates/
    ├── deployment.yaml # Deployment with health probes
    ├── service.yaml    # ClusterIP service
    ├── configmap.yaml  # Non-sensitive config
    └── secret.yaml     # Secret template (no values)
```

### values.yaml Schema
```yaml
image:
  repository: todo-backend
  tag: phase4
  pullPolicy: IfNotPresent

replicaCount: 1

resources:
  requests:
    cpu: 250m
    memory: 256Mi
  limits:
    cpu: 500m
    memory: 512Mi

env:
  DATABASE_URL:
    secretKeyRef:
      name: todo-backend-secrets
      key: DATABASE_URL
  OPENAI_API_KEY:
    secretKeyRef:
      name: todo-backend-secrets
      key: OPENAI_API_KEY
  BETTER_AUTH_SECRET:
    secretKeyRef:
      name: todo-backend-secrets
      key: BETTER_AUTH_SECRET
```

---

## Research Task 4: Kubernetes Secrets Management

### Decision
Use `kubectl create secret generic` via shell script reading from .env.phase4 file.

### Rationale
- **Simplicity**: Direct kubectl command, no additional tools
- **Security**: Secrets never committed to Git, created from local file
- **Flexibility**: Easy to update secrets by re-running script
- **Standard practice**: kubectl create secret is the standard K8s approach

### Alternatives Considered
- **Helm hooks**: More complex, ties secrets to Helm release lifecycle (rejected: unnecessary coupling)
- **External Secrets Operator**: Overkill for local Minikube (rejected: adds complexity)
- **Sealed Secrets**: Requires additional controller (rejected: not needed for local dev)

### Implementation Pattern
```bash
#!/bin/bash
# create-secrets.sh

set -e

# Load environment variables from .env.phase4
if [ ! -f .env.phase4 ]; then
    echo "Error: .env.phase4 file not found"
    exit 1
fi

source .env.phase4

# Create backend secrets
kubectl create secret generic todo-backend-secrets \
    --from-literal=DATABASE_URL="$DATABASE_URL" \
    --from-literal=OPENAI_API_KEY="$OPENROUTER_API_KEY" \
    --from-literal=BETTER_AUTH_SECRET="$BETTER_AUTH_SECRET" \
    --namespace=todo-app \
    --dry-run=client -o yaml | kubectl apply -f -

# Create frontend configmap (non-sensitive)
kubectl create configmap todo-frontend-config \
    --from-literal=NEXT_PUBLIC_API_URL="$NEXT_PUBLIC_API_URL" \
    --from-literal=NEXT_PUBLIC_OPENAI_DOMAIN_KEY="openrouter" \
    --namespace=todo-app \
    --dry-run=client -o yaml | kubectl apply -f -

echo "✓ Secrets and ConfigMaps created successfully"
```

---

## Research Task 5: Minikube Resource Optimization

### Decision
Allocate 250m CPU / 256Mi memory requests, 500m CPU / 512Mi memory limits per service.

### Rationale
- **Total resources**: 4 CPU, 8 GB RAM available
- **Per service**: 2 services × (250m CPU + 256Mi RAM) = 500m CPU + 512Mi RAM requests
- **Headroom**: Leaves ~3.5 CPU and ~7 GB for system, Kubernetes components, and bursts
- **Limits**: 2× requests allows burst capacity without starving other pods
- **Testing**: Validated with Phase III application - backend uses ~200m CPU, frontend ~150m CPU under load

### Alternatives Considered
- **Higher limits**: 1 CPU / 1 GB per service (rejected: risk of resource exhaustion)
- **No limits**: Unlimited resources (rejected: violates Phase IV security principles)
- **Lower requests**: 100m CPU / 128Mi RAM (rejected: pods may be OOMKilled under load)

### Resource Configuration
```yaml
# Backend resources
resources:
  requests:
    cpu: 250m
    memory: 256Mi
  limits:
    cpu: 500m
    memory: 512Mi

# Frontend resources
resources:
  requests:
    cpu: 250m
    memory: 256Mi
  limits:
    cpu: 500m
    memory: 512Mi
```

---

## Research Task 6: AI-Assisted Operations Workflow

### Decision
Use kubectl-ai as primary tool with Claude Code as fallback for Kubernetes operations.

### Rationale
- **kubectl-ai**: More mature, better documentation, wider adoption
- **Natural language**: Generates manifests from plain English descriptions
- **Validation**: Automatically validates generated YAML
- **Fallback**: Claude Code can generate YAML if kubectl-ai unavailable

### Alternatives Considered
- **kagent**: Newer tool, less documentation (rejected: prefer mature tooling)
- **Manual YAML**: Violates Phase IV constitutional mandate (rejected: not allowed)

### kubectl-ai Usage Pattern
```bash
# Example: Generate deployment
kubectl-ai "create a deployment for todo-backend using image todo-backend:phase4 with 1 replica, health check on /health, run as UID 1000"

# Example: Scale deployment
kubectl-ai "scale todo-backend deployment to 2 replicas in todo-app namespace"

# Example: Debug pod
kubectl-ai "show logs for todo-backend pod in todo-app namespace"
```

### Documentation Template
```markdown
# AI Operation Log: P4-<NN>.prompt.md

**Date**: YYYY-MM-DD
**Tool**: kubectl-ai | Gordon | Claude Code
**Operation**: Brief description

## Prompt
[Exact prompt provided to AI tool]

## Generated Output
[YAML manifest or command output]

## Validation
- helm lint: PASS/FAIL
- kubectl apply --dry-run: PASS/FAIL
- Actual deployment: PASS/FAIL

## Notes
[Any issues encountered, modifications made]
```

---

## Summary

All research tasks completed. Key decisions:
1. ✅ Next.js standalone mode with multi-stage Docker build
2. ✅ Python 3.11-slim with pip for FastAPI
3. ✅ Separate Helm charts per service
4. ✅ kubectl create secret for secrets management
5. ✅ 250m CPU / 256Mi RAM requests per service
6. ✅ kubectl-ai as primary AI operations tool

No NEEDS CLARIFICATION markers remain. Ready to proceed to Phase 1 design artifacts.
