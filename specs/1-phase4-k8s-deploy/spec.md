# Feature Specification: Phase IV - Local Kubernetes Deployment

**Feature Branch**: `1-phase4-k8s-deploy`
**Created**: 2026-03-09
**Status**: Draft
**Input**: User description: "Todo App – Phase IV: Local Kubernetes Deployment"

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Backend Docker Image Build (Priority: P1)

As a developer, I want the FastAPI + MCP backend containerised in a Docker image, so that it can run identically in any environment.

**Why this priority**: Foundation for all deployment work - without containerized backend, no Kubernetes deployment is possible.

**Independent Test**: Can be fully tested by building the image and running it locally with `docker run`, verifying health endpoint returns 200.

**Acceptance Scenarios**:

1. **Given** backend source code exists, **When** I run `docker build -t todo-backend:phase4 ./backend`, **Then** build exits with code 0
2. **Given** backend image is built, **When** I run `docker run --rm -p 8000:8000 todo-backend:phase4`, **Then** FastAPI server starts successfully
3. **Given** backend container is running, **When** I send `GET http://localhost:8000/health`, **Then** response returns HTTP 200
4. **Given** backend image is inspected, **When** I check image layers, **Then** no secrets or credentials are embedded
5. **Given** backend container is running, **When** I check process user, **Then** container runs as non-root user (UID 1000)

---

### User Story 2 - Frontend Docker Image Build (Priority: P1)

As a developer, I want the Next.js frontend containerised in a Docker image, so that it serves the ChatKit UI independently of the developer's machine.

**Why this priority**: Essential counterpart to backend - both services must be containerized before orchestration.

**Independent Test**: Can be fully tested by building the image and accessing the UI at localhost:3000, verifying HTML page loads.

**Acceptance Scenarios**:

1. **Given** frontend source code exists, **When** I run `docker build -t todo-frontend:phase4 ./frontend`, **Then** build exits with code 0
2. **Given** frontend image is built, **When** I run `docker run --rm -p 3000:3000 todo-frontend:phase4`, **Then** Next.js app serves successfully
3. **Given** frontend container is running, **When** I send `GET http://localhost:3000`, **Then** response returns HTTP 200 with valid HTML page
4. **Given** frontend configuration, **When** I check environment variables, **Then** backend API URL is set via `NEXT_PUBLIC_API_URL` (not hardcoded)
5. **Given** frontend container is running, **When** I check process user, **Then** container runs as non-root user (UID 1000)

---

### User Story 3 - Minikube Cluster Initialization (Priority: P2)

As a developer, I want a repeatable Minikube setup, so that any team member can reproduce the cluster state from scratch.

**Why this priority**: Infrastructure foundation - must be in place before deploying services, but can be done after images are built.

**Independent Test**: Can be fully tested by running the setup script and verifying Minikube status, namespace creation, and Docker environment configuration.

**Acceptance Scenarios**:

1. **Given** Minikube is installed, **When** I run `infra/scripts/minikube-setup.sh`, **Then** Minikube starts with NGINX Ingress addon enabled
2. **Given** setup script completes, **When** I check namespaces, **Then** `todo-app` namespace exists
3. **Given** setup script completes, **When** I check Docker environment, **Then** Docker daemon points to Minikube's built-in Docker
4. **Given** setup script has run once, **When** I run it again, **Then** script executes without errors (idempotent)

---

### User Story 4 - Backend Helm Chart (Priority: P2)

As a DevOps engineer, I want a Helm chart for the backend service, so that I can install, upgrade, and configure it via `helm` commands.

**Why this priority**: Deployment automation - enables repeatable backend deployments with configuration management.

**Independent Test**: Can be fully tested by running `helm lint` and `helm install --dry-run`, verifying all templates render correctly.

**Acceptance Scenarios**:

1. **Given** Helm chart structure exists at `infra/helm/todo-backend/`, **When** I run `helm lint infra/helm/todo-backend`, **Then** command passes with zero errors
2. **Given** Helm chart is valid, **When** I run `helm install todo-backend infra/helm/todo-backend --dry-run`, **Then** command succeeds
3. **Given** values.yaml is configured, **When** I check exposed parameters, **Then** it includes: image.tag, replicaCount, resources.requests, resources.limits, env.DATABASE_URL (secretKeyRef), env.OPENAI_API_KEY (secretKeyRef)
4. **Given** deployment template exists, **When** I check liveness probe, **Then** it hits `GET /health` every 30 seconds
5. **Given** deployment template exists, **When** I check readiness probe, **Then** it hits `GET /health` before routing traffic

---

### User Story 5 - Frontend Helm Chart (Priority: P2)

As a DevOps engineer, I want a Helm chart for the frontend service, so that I can install, upgrade, and configure it via `helm` commands.

**Why this priority**: Completes deployment automation - enables repeatable frontend deployments alongside backend.

**Independent Test**: Can be fully tested by running `helm lint` and `helm install --dry-run`, verifying all templates render correctly.

**Acceptance Scenarios**:

1. **Given** Helm chart structure exists at `infra/helm/todo-frontend/`, **When** I run `helm lint infra/helm/todo-frontend`, **Then** command passes with zero errors
2. **Given** Helm chart is valid, **When** I run `helm install todo-frontend infra/helm/todo-frontend --dry-run`, **Then** command succeeds
3. **Given** values.yaml is configured, **When** I check exposed parameters, **Then** it includes: image.tag, replicaCount, env.NEXT_PUBLIC_API_URL, env.NEXT_PUBLIC_OPENAI_DOMAIN_KEY
4. **Given** service template exists, **When** I check service type, **Then** it is set to NodePort for Minikube local access

---

### User Story 6 - Kubernetes Secrets Provisioning (Priority: P3)

As a security-conscious developer, I want all sensitive credentials stored as Kubernetes Secrets, so that they are never committed to Git or baked into Docker images.

**Why this priority**: Security requirement - must be in place before deployment, but can be done after charts are created.

**Independent Test**: Can be fully tested by running the secrets creation script and verifying secrets exist in the cluster with correct keys.

**Acceptance Scenarios**:

1. **Given** secrets script exists at `infra/scripts/create-secrets.sh`, **When** I run the script, **Then** it creates K8s Secrets via `kubectl create secret generic`
2. **Given** local `.env.phase4` file exists, **When** script runs, **Then** it reads values from this file
3. **Given** script completes, **When** I check secrets, **Then** `todo-backend-secrets` exists with keys: DATABASE_URL, OPENAI_API_KEY, BETTER_AUTH_SECRET
4. **Given** script completes, **When** I check ConfigMaps, **Then** frontend ConfigMap stores NEXT_PUBLIC_API_URL and NEXT_PUBLIC_OPENAI_DOMAIN_KEY (non-sensitive)
5. **Given** .gitignore is configured, **When** I check excluded files, **Then** `.env.phase4` and `*-secret.yaml` files are excluded

---

### User Story 7 - Full Cluster Deployment (Priority: P1)

As a developer, I want a single command (or short script) to deploy the entire stack to Minikube, so that I can demonstrate the running chatbot without manual steps.

**Why this priority**: End-to-end integration - validates all previous work and delivers the complete Phase IV goal.

**Independent Test**: Can be fully tested by running the deploy script and verifying all pods are running, endpoints are accessible, and chatbot responds correctly.

**Acceptance Scenarios**:

1. **Given** deploy script exists at `infra/scripts/deploy.sh`, **When** I run the script, **Then** it orchestrates: secrets creation, frontend Helm install, backend Helm install
2. **Given** deploy script completes, **When** I run `kubectl get pods -n todo-app`, **Then** all pods show `Running` state
3. **Given** deployment is complete, **When** I access backend health endpoint, **Then** `/health` is reachable from outside the cluster
4. **Given** deployment is complete, **When** I run `minikube service todo-frontend -n todo-app`, **Then** frontend UI is accessible
5. **Given** chatbot is accessible, **When** I send message "Add a task to buy groceries", **Then** AI responds confirming task was created

---

### User Story 8 - AI-Assisted Operations Logging (Priority: P3)

As a hackathon judge, I want to see all AI-assisted Kubernetes and Docker operations documented, so that I can verify spec-driven development was followed.

**Why this priority**: Documentation and compliance - important for governance but not blocking for functionality.

**Independent Test**: Can be fully tested by checking the history directory for documented AI operations with prompts and outputs.

**Acceptance Scenarios**:

1. **Given** history directory exists, **When** I check `specs/history/phase4/`, **Then** directory contains AI operation logs
2. **Given** kubectl-ai operations are performed, **When** I check history files, **Then** each invocation is saved as `P4-<NN>.prompt.md` with: exact prompt, tool invoked, output/action taken
3. **Given** multiple AI operations are performed, **When** I count documented operations, **Then** at minimum 5 operations are documented (deploy frontend, scale backend, debug failing pod, check logs, verify ingress)
4. **Given** Docker AI operations are performed, **When** I check Gordon directory, **Then** operations are documented in `specs/history/phase4/gordon/`

---

### User Story 9 - Horizontal Pod Autoscaler (Priority: P4 - Stretch)

As a developer, I want the backend to auto-scale based on CPU load, so that it can handle sudden spikes in chatbot usage.

**Why this priority**: Stretch goal - nice to have for production readiness but not essential for Phase IV completion.

**Independent Test**: Can be fully tested by enabling metrics-server, creating HPA, and verifying it shows as active in the cluster.

**Acceptance Scenarios**:

1. **Given** kubectl-ai is available, **When** I use it to generate HPA manifest, **Then** manifest targets 60% CPU utilization with min 1, max 3 replicas
2. **Given** Minikube is running, **When** I enable metrics-server addon, **Then** addon is active
3. **Given** HPA is created, **When** I run `kubectl get hpa -n todo-app`, **Then** HPA shows as active

---

### Edge Cases

- What happens when Minikube node runs out of resources (≤ 4 CPU, ≤ 8 GB RAM)?
- How does system handle Neon PostgreSQL connection failures from within the cluster?
- What happens when Docker images fail to build due to missing dependencies?
- How does system handle Helm chart installation failures (e.g., invalid YAML)?
- What happens when secrets are not created before Helm install?
- How does system handle pod crashes or restarts during deployment?
- What happens when NGINX Ingress addon is not enabled in Minikube?
- How does system handle network connectivity issues between frontend and backend pods?

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: System MUST provide a Dockerfile for backend at `backend/Dockerfile` that builds successfully
- **FR-002**: System MUST provide a Dockerfile for frontend at `frontend/Dockerfile` that builds successfully
- **FR-003**: Backend Docker image MUST run as non-root user (UID 1000)
- **FR-004**: Frontend Docker image MUST run as non-root user (UID 1000)
- **FR-005**: Backend Docker image MUST expose health check endpoint at `/health`
- **FR-006**: Frontend Docker image MUST accept backend API URL via environment variable `NEXT_PUBLIC_API_URL`
- **FR-007**: System MUST provide Minikube setup script at `infra/scripts/minikube-setup.sh`
- **FR-008**: Minikube setup script MUST be idempotent (safe to run multiple times)
- **FR-009**: System MUST provide Helm chart for backend at `infra/helm/todo-backend/`
- **FR-010**: System MUST provide Helm chart for frontend at `infra/helm/todo-frontend/`
- **FR-011**: Backend Helm chart MUST include deployment, service, configmap, and secret templates
- **FR-012**: Frontend Helm chart MUST include deployment, service, and configmap templates
- **FR-013**: Backend Helm chart MUST configure liveness probe hitting `/health` every 30 seconds
- **FR-014**: Backend Helm chart MUST configure readiness probe hitting `/health` before routing traffic
- **FR-015**: System MUST provide secrets creation script at `infra/scripts/create-secrets.sh`
- **FR-016**: Secrets script MUST read values from local `.env.phase4` file
- **FR-017**: System MUST provide deployment script at `infra/scripts/deploy.sh`
- **FR-018**: Deployment script MUST orchestrate: secrets creation, frontend Helm install, backend Helm install
- **FR-019**: System MUST create `todo-app` namespace in Kubernetes
- **FR-020**: System MUST store sensitive credentials in Kubernetes Secrets (DATABASE_URL, OPENAI_API_KEY, BETTER_AUTH_SECRET)
- **FR-021**: System MUST store non-sensitive config in ConfigMaps (NEXT_PUBLIC_API_URL, NEXT_PUBLIC_OPENAI_DOMAIN_KEY)
- **FR-022**: System MUST exclude `.env.phase4` and `*-secret.yaml` files from Git via .gitignore
- **FR-023**: System MUST document all kubectl-ai/kagent operations in `specs/history/phase4/` as `.prompt.md` files
- **FR-024**: System MUST document Gordon (Docker AI) operations in `specs/history/phase4/gordon/`
- **FR-025**: Frontend service MUST use NodePort type for Minikube local access
- **FR-026**: Backend Helm chart values.yaml MUST expose: image.tag, replicaCount, resources.requests, resources.limits
- **FR-027**: Frontend Helm chart values.yaml MUST expose: image.tag, replicaCount, environment variables
- **FR-028**: All Docker images MUST be tagged with `phase4` suffix (e.g., `todo-backend:phase4`)
- **FR-029**: Helm release MUST be named `todo-phase4`
- **FR-030**: System MUST NOT embed secrets or credentials in Docker image layers

### Key Entities

- **Backend Docker Image**: Containerized FastAPI + MCP application, tagged `todo-backend:phase4`, runs on port 8000, includes health endpoint
- **Frontend Docker Image**: Containerized Next.js ChatKit UI, tagged `todo-frontend:phase4`, runs on port 3000, configurable backend URL
- **Backend Helm Chart**: Package manager artifact at `infra/helm/todo-backend/`, includes deployment, service, configmap, secret templates
- **Frontend Helm Chart**: Package manager artifact at `infra/helm/todo-frontend/`, includes deployment, service, configmap templates
- **Kubernetes Namespace**: Logical cluster partition named `todo-app`, contains all Phase IV resources
- **Kubernetes Secrets**: Secure storage for DATABASE_URL, OPENAI_API_KEY, BETTER_AUTH_SECRET, referenced by backend pods
- **Kubernetes ConfigMaps**: Non-sensitive configuration for NEXT_PUBLIC_API_URL and NEXT_PUBLIC_OPENAI_DOMAIN_KEY, referenced by frontend pods
- **Minikube Cluster**: Local Kubernetes environment with NGINX Ingress addon, built-in Docker daemon, resource limits (≤ 4 CPU, ≤ 8 GB RAM)
- **Deployment Scripts**: Automation artifacts at `infra/scripts/` for Minikube setup, secrets creation, and full deployment orchestration

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Backend Docker image builds successfully in under 5 minutes
- **SC-002**: Frontend Docker image builds successfully in under 5 minutes
- **SC-003**: Backend container starts and responds to health check within 30 seconds
- **SC-004**: Frontend container starts and serves UI within 30 seconds
- **SC-005**: All Helm charts pass `helm lint` with zero errors
- **SC-006**: All Helm charts pass `helm install --dry-run` without failures
- **SC-007**: All pods reach `Running` state within 3 minutes of deployment
- **SC-008**: Pods show 0 restarts after 2 minutes of running
- **SC-009**: Backend `/health` endpoint returns HTTP 200 through cluster networking
- **SC-010**: Frontend UI is accessible via `minikube service` or Ingress URL
- **SC-011**: Chatbot responds to user message within 5 seconds with AI-generated response
- **SC-012**: No secrets or API keys are present in any committed files (verified by Git inspection)
- **SC-013**: Minikube setup script completes successfully on first run
- **SC-014**: Minikube setup script completes successfully on subsequent runs (idempotency verified)
- **SC-015**: Full deployment script completes end-to-end without manual intervention
- **SC-016**: At least 5 AI-assisted operations are documented in `specs/history/phase4/`
- **SC-017**: System operates within Minikube resource limits (≤ 4 CPU, ≤ 8 GB RAM)

## Constraints & Assumptions

### Constraints

- **No cloud spend**: All infrastructure runs on local Minikube
- **External DB**: Neon PostgreSQL is external; no in-cluster database
- **Phase III unchanged**: Application code must not be modified
- **Resource limits**: Minikube node has ≤ 4 CPU, ≤ 8 GB RAM; charts must stay within this
- **Network**: Minikube runs in a local VM or Docker driver; NodePort or Ingress required for browser access
- **Technology stack**: Must use Docker Desktop, Minikube, Helm v3, kubectl-ai/kagent, Gordon (Docker AI Agent)
- **Security**: No hardcoded credentials in Dockerfiles, Helm templates, or K8s manifests
- **Governance**: All work must follow Phase IV constitution principles (spec-driven, immutability, AI-assisted operations)

### Assumptions

- Docker Desktop is installed and running
- Minikube is installed and available
- Helm v3 is installed
- kubectl-ai or kagent is available for AI-assisted operations
- Gordon (Docker AI Agent) is available or Claude Code fallback is acceptable
- Neon PostgreSQL connection string is available in `.env.phase4`
- OpenRouter API key is available in `.env.phase4`
- Better Auth secret is available in `.env.phase4`
- Phase III application (frontend and backend) is functional and tested
- User has sufficient local machine resources (≥ 4 CPU, ≥ 8 GB RAM for Minikube)

## Clarifications Log

| ID    | Question                                              | Answer                                                    |
|-------|-------------------------------------------------------|-----------------------------------------------------------|
| CL-01 | Do we need HTTPS/TLS for Minikube?                   | No — HTTP is acceptable for local Minikube deployment     |
| CL-02 | Should we use a single Helm umbrella chart?          | Separate charts per service, plus an optional parent chart |
| CL-03 | Which Docker registry for Minikube?                  | Minikube's built-in Docker daemon (eval docker-env)       |
| CL-04 | Do we need Ingress or is NodePort enough?            | NodePort is minimum; Ingress is recommended for clean URLs |
