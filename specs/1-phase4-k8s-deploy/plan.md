# Implementation Plan: Phase IV - Local Kubernetes Deployment

**Branch**: `1-phase4-k8s-deploy` | **Date**: 2026-03-09 | **Spec**: [spec.md](./spec.md)
**Input**: Feature specification from `/specs/1-phase4-k8s-deploy/spec.md`

## Summary

Phase IV containerizes the existing Phase III Todo Chatbot (Next.js frontend + FastAPI backend) and deploys it to a local Minikube Kubernetes cluster using Helm charts. The deployment must maintain stateless architecture with external Neon PostgreSQL, enforce security through Kubernetes Secrets, and use AI-assisted tooling (Gordon, kubectl-ai, kagent) for all Docker and Kubernetes operations. All work must follow Phase IV constitutional principles: spec-driven discipline, immutability of Phase I-III application logic, AI-assisted operations mandate, single source of truth (Helm values.yaml), and stateless container contract.

## Technical Context

**Language/Version**: Infrastructure-as-Code (Dockerfiles, Helm charts, Bash scripts)
**Primary Dependencies**:
- Docker Desktop (containerization)
- Minikube (local Kubernetes cluster)
- Helm v3 (package manager)
- kubectl-ai or kagent (AI-assisted K8s operations)
- Gordon (Docker AI Agent) with Claude Code fallback
- NGINX Ingress Controller (Minikube addon)

**Storage**: External Neon Serverless PostgreSQL (no in-cluster database)
**Testing**: Quality Gates QG-1 through QG-10 (docker build, helm lint, pod health, end-to-end chatbot)
**Target Platform**: Local Minikube cluster (Windows/Linux/Mac with Docker driver or VM)
**Project Type**: Infrastructure/Deployment (existing web application: backend/ and frontend/)
**Performance Goals**:
- Pods reach Running state within 3 minutes
- 0 pod restarts after 2 minutes
- Backend /health responds within 30 seconds
- Frontend UI loads within 30 seconds
- Chatbot responds within 5 seconds

**Constraints**:
- Minikube node: ≤ 4 CPU, ≤ 8 GB RAM
- No cloud infrastructure (local only)
- No Phase I-III application code changes
- All secrets via Kubernetes Secrets (never committed)
- Containers run as non-root (UID 1000)

**Scale/Scope**:
- 2 services: todo-frontend, todo-backend
- 2 Docker images tagged phase4
- 2 Helm charts with deployment/service/configmap templates
- 3 automation scripts: minikube-setup.sh, create-secrets.sh, deploy.sh
- Minimum 5 documented AI-assisted operations

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

### Phase IV Principles Compliance

**✅ IX. Spec-Driven Deployment Discipline**
- All generated files will carry task ID headers
- No deployment artifacts created without task reference
- Architecture changes require plan updates first
- Status: COMPLIANT (this plan references spec.md)

**✅ X. Immutability of Application Logic**
- Phase I-III code (backend/src/, frontend/src/) will NOT be modified
- Scope limited to: Dockerfiles, Helm charts, K8s manifests, deployment scripts
- Any discovered bugs logged as separate tasks
- Status: COMPLIANT (deployment-only scope)

**✅ XI. AI-Assisted Operations Mandate**
- Docker operations via Gordon (Docker AI Agent) where available
- Kubernetes operations via kubectl-ai or kagent (no manual YAML)
- All AI prompts saved to specs/history/phase4/ as .prompt.md files
- Status: COMPLIANT (will document all AI operations)

**✅ XII. Single Source of Truth: Helm Values**
- All configuration externalized to values.yaml
- No hardcoded credentials in Dockerfiles/templates
- Kubernetes Secrets referenced via secretKeyRef
- Status: COMPLIANT (values.yaml for all config)

**✅ XIII. Stateless Container Contract**
- Frontend and backend containers remain stateless
- All persistent state in external Neon PostgreSQL
- No emptyDir or hostPath for application data
- Status: COMPLIANT (external database only)

### Phase IV Quality Gates

All tasks must pass applicable gates before completion:

- **QG-1**: `docker build` succeeds for both images
- **QG-2**: Images run correctly with `docker run` locally
- **QG-3**: `helm lint` passes with zero errors
- **QG-4**: `helm install --dry-run` succeeds
- **QG-5**: All Pods reach Running state within 3 minutes
- **QG-6**: `kubectl get pods` shows 0 restarts after 2 minutes
- **QG-7**: Frontend accessible via minikube service or Ingress
- **QG-8**: Backend /health returns 200 through cluster
- **QG-9**: Chatbot end-to-end test passes
- **QG-10**: No secrets in committed files

### Phase IV Security Principles

- ✅ Kubernetes Secrets created via kubectl (never committed)
- ✅ .gitignore excludes: *.env, .env*, secrets.yaml, *-secret.yaml
- ✅ Containers run as non-root (UID 1000)
- ✅ Resource requests and limits defined for all containers
- ⚠️ readOnlyRootFilesystem: true (evaluate per service - may need writable /tmp)

### Phase IV Naming Conventions

- Docker images: `todo-<service>:phase4` (e.g., todo-backend:phase4)
- Helm charts: `todo-<service>` (e.g., todo-backend)
- K8s namespace: `todo-app`
- K8s Secrets: `todo-<service>-secrets` (e.g., todo-backend-secrets)
- ConfigMaps: `todo-<service>-config` (e.g., todo-frontend-config)
- Helm release: `todo-phase4`
- AI prompts: `specs/history/phase4/P4-<N>.prompt.md`

## Project Structure

### Documentation (this feature)

```text
specs/1-phase4-k8s-deploy/
├── spec.md              # Feature specification (COMPLETE)
├── plan.md              # This file (IN PROGRESS)
├── research.md          # Phase 0 output (PENDING)
├── data-model.md        # N/A (deployment infrastructure, no data models)
├── quickstart.md        # Phase 1 output (PENDING)
├── contracts/           # Phase 1 output: Helm values schemas (PENDING)
│   ├── backend-values-schema.yaml
│   └── frontend-values-schema.yaml
├── checklists/
│   └── requirements.md  # Specification quality checklist (COMPLETE)
└── tasks.md             # Phase 2 output (/sp.tasks command - NOT created by /sp.plan)
```

### Infrastructure Code (repository root)

```text
infra/
├── docker/
│   ├── backend/
│   │   └── Dockerfile           # Backend container definition
│   └── frontend/
│       └── Dockerfile           # Frontend container definition
├── helm/
│   ├── todo-backend/
│   │   ├── Chart.yaml           # Helm chart metadata
│   │   ├── values.yaml          # Configuration parameters
│   │   └── templates/
│   │       ├── deployment.yaml  # Backend deployment
│   │       ├── service.yaml     # Backend service
│   │       ├── configmap.yaml   # Backend config
│   │       └── secret.yaml      # Backend secret template (no values)
│   └── todo-frontend/
│       ├── Chart.yaml           # Helm chart metadata
│       ├── values.yaml          # Configuration parameters
│       └── templates/
│           ├── deployment.yaml  # Frontend deployment
│           ├── service.yaml     # Frontend service (NodePort)
│           └── configmap.yaml   # Frontend config
└── scripts/
    ├── minikube-setup.sh        # Minikube initialization (idempotent)
    ├── create-secrets.sh        # K8s secrets from .env.phase4
    └── deploy.sh                # Full deployment orchestration

specs/history/phase4/
├── P4-01.prompt.md              # AI operation logs
├── P4-02.prompt.md
├── ...
└── gordon/                      # Docker AI operations
    └── dockerfile-generation.md

.env.phase4                      # Local secrets (GITIGNORED)
.gitignore                       # Updated to exclude Phase IV secrets
```

**Structure Decision**: Infrastructure code organized under `infra/` directory with clear separation between Docker artifacts, Helm charts, and automation scripts. This keeps deployment concerns isolated from application code (backend/, frontend/) per Phase IV Immutability principle. AI operation logs stored in specs/history/phase4/ per constitutional mandate.

## Complexity Tracking

> **Fill ONLY if Constitution Check has violations that must be justified**

No constitutional violations detected. All Phase IV principles are satisfied by the planned approach.

## Phase 0: Research & Technology Decisions

### Research Tasks

1. **Docker Multi-Stage Builds for Next.js**
   - Research: Optimal Dockerfile structure for Next.js 16+ with Turbopack
   - Decision needed: Build vs. standalone output mode
   - Output: Dockerfile pattern with minimal image size

2. **Docker Best Practices for FastAPI**
   - Research: Python dependency management in containers (pip vs. poetry)
   - Decision needed: Base image selection (python:3.11-slim vs. alpine)
   - Output: Dockerfile pattern with async/await support

3. **Helm Chart Structure and Best Practices**
   - Research: Template organization, values.yaml schema design
   - Decision needed: Separate charts vs. umbrella chart
   - Output: Chart structure following Helm best practices

4. **Kubernetes Secrets Management**
   - Research: Secret creation patterns, rotation strategies
   - Decision needed: kubectl create secret vs. Helm hooks
   - Output: Secrets provisioning script pattern

5. **Minikube Resource Optimization**
   - Research: Resource requests/limits for 4 CPU, 8 GB RAM constraint
   - Decision needed: CPU/memory allocation per service
   - Output: Resource configuration in values.yaml

6. **AI-Assisted Operations Workflow**
   - Research: kubectl-ai vs. kagent capabilities and syntax
   - Decision needed: Primary tool selection and fallback strategy
   - Output: AI operations documentation template

### Technology Stack Decisions (from Constitution)

| Component | Mandated Technology | Rationale |
|-----------|---------------------|-----------|
| Containerization | Docker Desktop | Industry standard, Windows/Mac/Linux support |
| Docker AI | Gordon (Docker AI Agent) | AI-assisted Dockerfile generation, Claude Code fallback |
| Orchestration | Kubernetes via Minikube | Local K8s environment, production-like |
| Package Manager | Helm v3 | Declarative deployment, configuration management |
| K8s AI Ops | kubectl-ai or kagent | AI-assisted manifest generation, no manual YAML |
| Registry | Minikube built-in Docker | No external registry needed for local dev |
| Ingress | NGINX Ingress Controller | Minikube addon, standard ingress solution |
| Config/Secrets | K8s Secrets + ConfigMaps | Native K8s primitives, secure by default |

## Phase 1: Design Artifacts

### Deployment Architecture

```text
Developer Machine
│
├─ Minikube Cluster (todo-app namespace)
│  │
│  ├─ Frontend Pod (Next.js:3000, UID 1000)
│  │  └─ Frontend Service (NodePort)
│  │
│  ├─ Backend Pod (FastAPI:8000, UID 1000)
│  │  └─ Backend Service (ClusterIP)
│  │
│  └─ NGINX Ingress Controller
│     └─ Routes traffic to services
│
├─ Browser (localhost:3000)
│
└─ External: Neon PostgreSQL (Serverless)
```

### Configuration Flow

```text
.env.phase4 (local, gitignored)
    │
    ├─▶ create-secrets.sh
    │       │
    │       ├─▶ K8s Secret: todo-backend-secrets
    │       │   (DATABASE_URL, OPENAI_API_KEY, BETTER_AUTH_SECRET)
    │       │
    │       └─▶ K8s ConfigMap: todo-frontend-config
    │           (NEXT_PUBLIC_API_URL, NEXT_PUBLIC_OPENAI_DOMAIN_KEY)
    │
    └─▶ Helm values.yaml (per service)
            │
            ├─▶ Backend Deployment
            │   - image.tag: phase4
            │   - replicaCount: 1
            │   - resources.requests/limits
            │   - env from secretKeyRef
            │
            └─▶ Frontend Deployment
                - image.tag: phase4
                - replicaCount: 1
                - resources.requests/limits
                - env from configMapKeyRef
```

### Data Model

**N/A** - Phase IV is deployment infrastructure only. No new data models introduced. Existing Phase III models (User, Task, Conversation, Message) remain unchanged per Immutability principle.

### API Contracts

**N/A** - Phase IV does not modify API contracts. Existing Phase III REST endpoints remain unchanged:
- `POST /api/auth/login`
- `GET /api/todos`
- `POST /api/todos`
- `POST /api/{conversation_id}/chat`

The "contracts" for Phase IV are Helm chart schemas (values.yaml structure) documented in `contracts/` directory.

## Phase 2: Implementation Roadmap

**Note**: Detailed tasks will be generated by `/sp.tasks` command. This section provides high-level implementation phases.

### Phase 2.1: Docker Images (P1)

1. Generate backend Dockerfile using Gordon (Docker AI Agent)
2. Generate frontend Dockerfile using Gordon (Docker AI Agent)
3. Validate QG-1: docker build succeeds for both images
4. Validate QG-2: docker run works locally for both images
5. Document Gordon operations in specs/history/phase4/gordon/

### Phase 2.2: Minikube Setup (P2)

1. Create minikube-setup.sh script (idempotent)
2. Configure NGINX Ingress addon
3. Create todo-app namespace
4. Set Docker environment to Minikube daemon
5. Validate script runs successfully multiple times

### Phase 2.3: Helm Charts (P2)

1. Generate backend Helm chart using kubectl-ai/kagent
2. Generate frontend Helm chart using kubectl-ai/kagent
3. Validate QG-3: helm lint passes for both charts
4. Validate QG-4: helm install --dry-run succeeds
5. Document kubectl-ai operations in specs/history/phase4/

### Phase 2.4: Secrets & Deployment (P3)

1. Create .env.phase4 template (gitignored)
2. Create create-secrets.sh script
3. Create deploy.sh orchestration script
4. Validate QG-5 through QG-10: full deployment test
5. Document end-to-end deployment in quickstart.md

### Phase 2.5: Stretch Goals (P4)

1. Generate HPA manifest using kubectl-ai
2. Enable Minikube metrics-server addon
3. Validate HPA shows as active
4. Document HPA operations

## Risk Analysis

| Risk | Impact | Mitigation |
|------|--------|------------|
| Minikube resource exhaustion (>4 CPU, >8 GB RAM) | High - pods fail to start | Define strict resource limits in Helm charts, test with constrained Minikube |
| Neon PostgreSQL connection failures from cluster | High - backend pods crash | Implement connection retry logic (already in Phase III), validate external connectivity |
| Docker build failures due to missing dependencies | Medium - blocks deployment | Use multi-stage builds, pin dependency versions, test builds locally first |
| Helm chart template errors | Medium - deployment fails | Use helm lint and --dry-run extensively, validate with kubectl-ai |
| Secrets not created before deployment | Medium - pods fail to start | deploy.sh script enforces secrets creation first, add validation checks |
| AI tools (Gordon, kubectl-ai) unavailable | Low - manual fallback needed | Document Claude Code fallback procedures, maintain manual YAML templates |

## Success Criteria Validation

All 17 success criteria from spec.md will be validated:

- **SC-001 to SC-006**: Docker build and startup times
- **SC-007 to SC-010**: Kubernetes deployment health
- **SC-011**: End-to-end chatbot functionality
- **SC-012**: Security (no committed secrets)
- **SC-013 to SC-015**: Automation script reliability
- **SC-016**: AI operations documentation
- **SC-017**: Resource constraint compliance

## Next Steps

1. **Complete Phase 0**: Generate research.md with Docker/Helm/K8s best practices
2. **Complete Phase 1**: Generate quickstart.md and Helm values schemas in contracts/
3. **Run `/sp.tasks`**: Generate detailed task breakdown with dependencies
4. **Execute tasks**: Follow TDD workflow (red-green-refactor) for each task
5. **Validate gates**: Ensure all QG-1 through QG-10 pass before marking Phase IV complete

## Architectural Decision Records

Significant decisions requiring ADR documentation:

1. **Docker Base Image Selection**: Python slim vs. alpine for backend, Node.js official vs. alpine for frontend
2. **Helm Chart Structure**: Separate charts vs. umbrella chart approach
3. **Resource Allocation Strategy**: CPU/memory distribution across services within 4 CPU, 8 GB RAM constraint
4. **Secrets Management Pattern**: kubectl create secret vs. Helm hooks vs. external secrets operator

Run `/sp.adr <decision-title>` for each significant decision after research phase.
