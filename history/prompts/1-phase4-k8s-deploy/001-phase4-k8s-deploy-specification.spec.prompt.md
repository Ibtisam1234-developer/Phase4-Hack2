---
id: 001
title: phase4-k8s-deploy-specification
stage: spec
date: 2026-03-09
surface: agent
model: claude-sonnet-4-6
feature: 1-phase4-k8s-deploy
branch: main
user: khirad
command: /sp.specify
labels: ["phase4", "kubernetes", "deployment", "minikube", "helm", "docker"]
links:
  spec: specs/1-phase4-k8s-deploy/spec.md
  ticket: null
  adr: null
  pr: null
files:
 - specs/1-phase4-k8s-deploy/spec.md
 - specs/1-phase4-k8s-deploy/checklists/requirements.md
tests:
 - N/A (specification document)
---

## Prompt

```text
/sp.specify
# Todo App – Phase IV: Local Kubernetes Deployment
# Feature Specification

---

## 1. Document Identity

| Field          | Value                                              |
|----------------|----------------------------------------------------|
| Phase          | Phase IV – Local Kubernetes Deployment             |
| Spec Version   | 1.0                                               |
| Depends On     | Phase III chatbot running and tested               |
| Constitutional Authority | sp.constitution.md                    |

---

## 2. Overview

### 2.1 Problem Statement
The Phase III Todo Chatbot runs only on a developer's local machine via `uvicorn` and `npm run dev`. It cannot scale, it has no fault tolerance, and deployment is entirely manual. Phase IV solves this by containerising both services and orchestrating them on a local Kubernetes cluster using Minikube and Helm.

### 2.2 Goals
1. Package the Phase III frontend (Next.js) and backend (FastAPI + MCP) into Docker images.
2. Deploy both images to Minikube using Helm charts.
3. Verify the complete chatbot workflow (add task, list tasks, complete task) runs end-to-end through the Kubernetes cluster.
4. Use AI-assisted tooling (Gordon, kubectl-ai, kagent) as the primary interface for all Docker and Kubernetes operations.

### 2.3 Non-Goals (Out of Scope for Phase IV)
- Cloud (DigitalOcean / GKE / AKS) deployment — that is Phase V.
- Kafka / Dapr / event-driven architecture — that is Phase V.
- Any new application features — the chatbot feature set is frozen from Phase III.
- CI/CD pipeline — that is Phase V.

---

## 3. User Stories & Acceptance Criteria

### US-01: Docker Image Build — Backend
**As a** developer,
**I want** the FastAPI + MCP backend containerised in a Docker image,
**So that** it can run identically in any environment.

**Acceptance Criteria:**
- AC-01-1: A `Dockerfile` exists at `backend/Dockerfile`.
- AC-01-2: `docker build -t todo-backend:phase4 ./backend` exits with code 0.
- AC-01-3: `docker run --rm -p 8000:8000 todo-backend:phase4` starts the FastAPI server.
- AC-01-4: `GET http://localhost:8000/health` returns HTTP 200.
- AC-01-5: No secrets or credentials are embedded in the image layers.
- AC-01-6: Container runs as non-root user (UID 1000).

### US-02: Docker Image Build — Frontend
**As a** developer,
**I want** the Next.js frontend containerised in a Docker image,
**So that** it serves the ChatKit UI independently of the developer's machine.

**Acceptance Criteria:**
- AC-02-1: A `Dockerfile` exists at `frontend/Dockerfile`.
- AC-02-2: `docker build -t todo-frontend:phase4 ./frontend` exits with code 0.
- AC-02-3: `docker run --rm -p 3000:3000 todo-frontend:phase4` serves the Next.js app.
- AC-02-4: `GET http://localhost:3000` returns HTTP 200 with a valid HTML page.
- AC-02-5: The frontend correctly points to the backend API URL via an environment variable (`NEXT_PUBLIC_API_URL`), not a hardcoded host.
- AC-02-6: Container runs as non-root user (UID 1000).

### US-03: Minikube Cluster Initialisation
**As a** developer,
**I want** a repeatable Minikube setup,
**So that** any team member can reproduce the cluster state from scratch.

**Acceptance Criteria:**
- AC-03-1: A `minikube-setup.sh` script exists at `infra/scripts/minikube-setup.sh`.
- AC-03-2: Running the script starts Minikube with the NGINX Ingress addon enabled.
- AC-03-3: The script creates the `todo-app` namespace.
- AC-03-4: The script sets the Docker environment to Minikube's built-in Docker daemon (`eval $(minikube docker-env)`).
- AC-03-5: Script is idempotent (safe to run multiple times).

### US-04: Helm Chart — Backend
**As a** DevOps engineer,
**I want** a Helm chart for the backend service,
**So that** I can install, upgrade, and configure it via `helm` commands.

**Acceptance Criteria:**
- AC-04-1: Chart exists at `infra/helm/todo-backend/`.
- AC-04-2: Chart contains `Chart.yaml`, `values.yaml`, and templates for: `deployment.yaml`, `service.yaml`, `configmap.yaml`, `secret.yaml` (template only — no real values).
- AC-04-3: `helm lint infra/helm/todo-backend` passes with zero errors.
- AC-04-4: `helm install todo-backend infra/helm/todo-backend --dry-run` succeeds.
- AC-04-5: `values.yaml` exposes: `image.tag`, `replicaCount`, `resources.requests`, `resources.limits`, `env.DATABASE_URL` (secretKeyRef), `env.OPENAI_API_KEY` (secretKeyRef).
- AC-04-6: Liveness probe hits `GET /health` every 30 seconds.
- AC-04-7: Readiness probe hits `GET /health` before traffic is routed.

### US-05: Helm Chart — Frontend
**As a** DevOps engineer,
**I want** a Helm chart for the frontend service,
**So that** I can install, upgrade, and configure it via `helm` commands.

**Acceptance Criteria:**
- AC-05-1: Chart exists at `infra/helm/todo-frontend/`.
- AC-05-2: Chart contains `Chart.yaml`, `values.yaml`, and templates for: `deployment.yaml`, `service.yaml`, `configmap.yaml`.
- AC-05-3: `helm lint infra/helm/todo-frontend` passes with zero errors.
- AC-05-4: `helm install todo-frontend infra/helm/todo-frontend --dry-run` succeeds.
- AC-05-5: `values.yaml` exposes: `image.tag`, `replicaCount`, `env.NEXT_PUBLIC_API_URL`, `env.NEXT_PUBLIC_OPENAI_DOMAIN_KEY`.
- AC-05-6: Service type is `NodePort` for Minikube local access.

### US-06: Kubernetes Secrets Provisioning
**As a** security-conscious developer,
**I want** all sensitive credentials stored as Kubernetes Secrets,
**So that** they are never committed to Git or baked into Docker images.

**Acceptance Criteria:**
- AC-06-1: A `infra/scripts/create-secrets.sh` script exists that creates K8s Secrets via `kubectl create secret generic`.
- AC-06-2: The script reads values from a local `.env.phase4` file (gitignored).
- AC-06-3: Secrets created: `todo-backend-secrets` (keys: `DATABASE_URL`, `OPENAI_API_KEY`, `BETTER_AUTH_SECRET`).
- AC-06-4: `frontend` ConfigMap stores `NEXT_PUBLIC_API_URL` and `NEXT_PUBLIC_OPENAI_DOMAIN_KEY` (non-sensitive).
- AC-06-5: `.gitignore` confirms `.env.phase4` and any `*-secret.yaml` files are excluded.

### US-07: Full Cluster Deployment
**As a** developer,
**I want** a single command (or short script) to deploy the entire stack to Minikube,
**So that** I can demonstrate the running chatbot without manual steps.

**Acceptance Criteria:**
- AC-07-1: A `infra/scripts/deploy.sh` script exists that orchestrates: secrets creation, frontend Helm install, backend Helm install.
- AC-07-2: After running the script, `kubectl get pods -n todo-app` shows all pods in `Running` state.
- AC-07-3: The backend `/health` endpoint is reachable from outside the cluster.
- AC-07-4: The frontend UI is accessible via `minikube service todo-frontend -n todo-app` or Ingress.
- AC-07-5: The chatbot can receive a message ("Add a task to buy groceries") and return an AI response confirming the task was created.

### US-08: AI-Assisted Operations Logging
**As a** hackathon judge,
**I want** to see all AI-assisted Kubernetes and Docker operations documented,
**So that** I can verify spec-driven development was followed.

**Acceptance Criteria:**
- AC-08-1: Directory `specs/history/phase4/` exists.
- AC-08-2: Each `kubectl-ai` or `kagent` invocation is saved as `P4-<NN>.prompt.md` with: the exact prompt used, the tool invoked, and the output or action taken.
- AC-08-3: At minimum 5 AI-assisted operations are documented (e.g., deploy frontend, scale backend, debug failing pod, check logs, verify ingress).
- AC-08-4: Gordon (Docker AI) operations are documented in `specs/history/phase4/gordon/`.

### US-09: Horizontal Pod Autoscaler (Stretch)
**As a** developer,
**I want** the backend to auto-scale based on CPU load,
**So that** it can handle sudden spikes in chatbot usage.

> **Note:** This is a stretch goal. Attempt only after US-01 through US-08 pass all acceptance criteria.

**Acceptance Criteria:**
- AC-09-1: `kubectl-ai` is used to generate an HPA manifest for the backend.
- AC-09-2: HPA targets 60% CPU utilisation, min 1, max 3 replicas.
- AC-09-3: Minikube `metrics-server` addon is enabled.
- AC-09-4: `kubectl get hpa -n todo-app` shows the HPA as active.

---

## 4. Constraints & Assumptions

| Constraint | Detail |
|---|---|
| No cloud spend | All infrastructure runs on local Minikube |
| External DB | Neon PostgreSQL is external; no in-cluster database |
| Phase III unchanged | Application code must not be modified |
| Resource limits | Minikube node has ≤ 4 CPU, ≤ 8 GB RAM; charts must stay within this |
| Network | Minikube runs in a local VM or Docker driver; NodePort or Ingress required for browser access |

---

## 5. Clarifications Log

| ID    | Question                                              | Answer                                                    |
|-------|-------------------------------------------------------|-----------------------------------------------------------|
| CL-01 | Do we need HTTPS/TLS for Minikube?                   | No — HTTP is acceptable for local Minikube deployment     |
| CL-02 | Should we use a single Helm umbrella chart?          | Separate charts per service, plus an optional parent chart |
| CL-03 | Which Docker registry for Minikube?                  | Minikube's internal Docker daemon (eval docker-env)       |
| CL-04 | Do we need Ingress or is NodePort enough?            | NodePort is minimum; Ingress is recommended for clean URLs |
```

## Response snapshot

Created Phase IV Kubernetes Deployment specification with 9 prioritized user stories covering:

**Core Deliverables (P1)**:
- Backend Docker image build with health checks and non-root user (US-01)
- Frontend Docker image build with configurable backend URL (US-02)
- Full cluster deployment script for end-to-end validation (US-07)

**Infrastructure Setup (P2)**:
- Minikube cluster initialization with NGINX Ingress (US-03)
- Backend Helm chart with deployment, service, configmap, secret templates (US-04)
- Frontend Helm chart with deployment, service, configmap templates (US-05)

**Security & Compliance (P3)**:
- Kubernetes Secrets provisioning from .env.phase4 file (US-06)
- AI-assisted operations logging for governance (US-08)

**Stretch Goal (P4)**:
- Horizontal Pod Autoscaler for backend scaling (US-09)

**Specification Quality**:
- 30 functional requirements (FR-001 through FR-030)
- 17 measurable success criteria with specific thresholds
- 8 edge cases covering failures and resource limits
- All requirements testable and unambiguous
- No [NEEDS CLARIFICATION] markers
- Constraints and assumptions explicitly documented

**Validation Results**:
- ✅ All checklist items pass
- ✅ Requirements are testable and technology-agnostic
- ✅ Success criteria include specific metrics (time, error counts, resource limits)
- ✅ Scope clearly bounded (Phase IV deployment only, no Phase I-III changes)
- ✅ Ready for `/sp.plan` or `/sp.clarify`

## Outcome

- ✅ Impact: Complete Phase IV specification created with 9 user stories, 30 functional requirements, and 17 success criteria. Specification validated against quality checklist - all items pass.
- 🧪 Tests: N/A (specification document - no executable tests)
- 📁 Files: 2 created (specs/1-phase4-k8s-deploy/spec.md, specs/1-phase4-k8s-deploy/checklists/requirements.md)
- 🔁 Next prompts:
  - `/sp.plan` to create Phase IV implementation plan
  - `/sp.clarify` if any requirements need further refinement
  - Verify Docker Desktop, Minikube, Helm v3, kubectl-ai/kagent availability
- 🧠 Reflection: Successfully translated comprehensive Phase IV specification into structured SDD format with prioritized user stories. All acceptance criteria are testable and aligned with Phase IV constitution principles (spec-driven discipline, immutability of application logic, AI-assisted operations mandate). Specification maintains clear separation between deployment concerns (Phase IV) and application logic (Phase I-III).

## Evaluation notes (flywheel)

- Failure modes observed: None - specification creation completed successfully
- Graders run and results (PASS/FAIL):
  - PASS: All mandatory sections completed (User Scenarios, Requirements, Success Criteria)
  - PASS: No [NEEDS CLARIFICATION] markers remain
  - PASS: Requirements are testable and unambiguous
  - PASS: Success criteria are measurable and technology-agnostic
  - PASS: Edge cases identified and documented
  - PASS: Scope clearly bounded with constraints and assumptions
- Prompt variant (if applicable): N/A (standard specification workflow)
- Next experiment (smallest change to try): Validate specification compliance during planning phase - ensure plan references all 9 user stories and addresses Phase IV constitution quality gates (QG-1 through QG-10)
