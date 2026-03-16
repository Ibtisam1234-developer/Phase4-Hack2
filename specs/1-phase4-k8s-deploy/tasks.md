# Tasks: Phase IV - Local Kubernetes Deployment

**Feature**: Phase IV - Local Kubernetes Deployment
**Branch**: `1-phase4-k8s-deploy`
**Spec**: [spec.md](./spec.md)
**Plan**: [plan.md](./plan.md)

## Task Summary

- **Total Tasks**: 18
- **Parallelizable Tasks**: 7
- **User Stories Covered**: US-01, US-02, US-03, US-04, US-05, US-06, US-07, US-08
- **Estimated Completion**: 2-3 days (with AI-assisted tooling)

## Implementation Strategy

**MVP Scope**: US-01 + US-02 + US-03 (Docker images + Minikube setup)
- Delivers: Containerized application running locally in Minikube
- Validates: Docker builds, container startup, basic cluster setup

**Full Deployment**: Add US-04 + US-05 + US-06 + US-07
- Delivers: Complete Helm-based deployment with secrets management
- Validates: All quality gates (QG-1 through QG-9)

**Documentation**: US-08
- Delivers: Complete deployment documentation for team

## Dependency Graph

```
Setup (T001-T002)
    ↓
US-01 Backend Docker (T003-T005) ──┐
US-02 Frontend Docker (T006-T009) ─┤
US-03 Minikube Setup (T010) ───────┤
US-06 Secrets (T011-T012) ─────────┤
                                   ↓
US-04 Backend Helm (T013) ─────────┤
US-05 Frontend Helm (T014) ────────┤
                                   ↓
US-07 Deployment (T015-T018) ──────┤
                                   ↓
US-08 Documentation (T019)
```

## Phase 1: Setup & Infrastructure

**Goal**: Initialize infrastructure directories and security configuration

**Independent Test**: Verify directory structure exists and .gitignore excludes secrets

### Tasks

- [X] T001 [P] Create infra directory structure at infra/docker/, infra/helm/, infra/scripts/, specs/history/phase4/gordon/
- [X] T002 [P] Create .env.phase4.example template and update .gitignore to exclude .env.phase4, *-secret.yaml, infra/scripts/*.env

**Parallel Execution**: Both tasks can run simultaneously (different files)

---

## Phase 2: US-01 - Backend Docker Image Build (Priority: P1)

**Story Goal**: Containerize FastAPI + MCP backend so it runs identically in any environment

**Independent Test**:
- Build backend image successfully
- Run container locally and verify /health endpoint returns 200
- Confirm container runs as non-root (UID 1000)

### Tasks

- [ ] T003 [US1] Create backend/.dockerignore excluding .venv/, __pycache__/, .env*, *.pyc, .pytest_cache/, specs/, *.md (use Gordon, save prompt to specs/history/phase4/gordon/G4-00.prompt.md)
- [ ] T004 [US1] Create backend/Dockerfile with multi-stage build using python:3.13-slim, uv for dependencies, non-root UID 1000, HEALTHCHECK on /health (use Gordon, save prompt to specs/history/phase4/gordon/G4-01.prompt.md)
- [ ] T005 [US1] Build and smoke-test backend image: docker build -t todo-backend:phase4 ./backend, docker run test, curl /health, verify QG-1 and QG-2

**Quality Gates**: QG-1 (docker build succeeds), QG-2 (docker run works), QG-10 (no secrets in image)

---

## Phase 3: US-02 - Frontend Docker Image Build (Priority: P1)

**Story Goal**: Containerize Next.js frontend so it serves ChatKit UI independently

**Independent Test**:
- Build frontend image successfully
- Run container locally and verify port 3000 returns HTTP 200
- Confirm NEXT_PUBLIC_API_URL is runtime-configurable (not baked in)

### Tasks

- [ ] T006 [US2] Create frontend/.dockerignore excluding node_modules/, .next/, .env*, *.md (use Gordon, save prompt to specs/history/phase4/gordon/G4-02.prompt.md)
- [ ] T007 [US2] Configure Next.js standalone output in frontend/next.config.js by adding output: 'standalone', verify .next/standalone/server.js exists after npm run build
- [ ] T008 [US2] Create frontend/Dockerfile with 3-stage build (deps, builder, runner), node:20-alpine, non-root UID 1001, runtime env injection for NEXT_PUBLIC_API_URL (use Gordon, save prompt to specs/history/phase4/gordon/G4-03.prompt.md)
- [ ] T009 [US2] Build and smoke-test frontend image: docker build -t todo-frontend:phase4 ./frontend, docker run test with env var, curl port 3000, verify QG-1 and QG-2

**Quality Gates**: QG-1 (docker build succeeds), QG-2 (docker run works), QG-10 (no secrets in image)

---

## Phase 4: US-03 - Minikube Cluster Initialization (Priority: P2)

**Story Goal**: Create repeatable Minikube setup so any team member can reproduce cluster state

**Independent Test**:
- Run setup script successfully
- Verify Minikube is running with NGINX Ingress enabled
- Confirm todo-app namespace exists
- Run script twice to verify idempotency

### Tasks

- [ ] T010 [US3] Create infra/scripts/minikube-setup.sh that starts Minikube (4 CPU, 6GB RAM), enables ingress and metrics-server addons, creates todo-app namespace (idempotent), prints Minikube IP and /etc/hosts instructions, verify QG-5

**Quality Gates**: QG-5 (namespace exists after script)

**Parallel Execution**: Can run in parallel with US-06 (Secrets) tasks

---

## Phase 5: US-06 - Kubernetes Secrets Provisioning (Priority: P3)

**Story Goal**: Store all sensitive credentials as Kubernetes Secrets (never committed to Git)

**Independent Test**:
- Verify .env.phase4 is in .gitignore
- Run secrets script successfully
- Confirm todo-backend-secrets exists in Kubernetes with correct keys (values hidden)

### Tasks

- [ ] T011 [P] [US6] Verify .env.phase4.example exists (from T002) and create real .env.phase4 with DATABASE_URL, OPENAI_API_KEY, BETTER_AUTH_SECRET, NEXT_PUBLIC_OPENAI_DOMAIN_KEY
- [ ] T012 [US6] Create infra/scripts/create-secrets.sh that reads .env.phase4 and creates todo-backend-secrets via kubectl create secret generic --from-env-file, verify secret exists with kubectl get secret, verify QG-10 and QG-6

**Quality Gates**: QG-6 (0 restarts after 2 minutes), QG-10 (no secrets in committed files)

**Parallel Execution**: T011 can run in parallel with US-03, US-04, US-05 tasks

---

## Phase 6: US-04 - Backend Helm Chart (Priority: P2)

**Story Goal**: Create Helm chart for backend service to enable install/upgrade via helm commands

**Independent Test**:
- Run helm lint with zero errors
- Run helm install --dry-run successfully
- Verify secretRef points to todo-backend-secrets in deployment template

### Tasks

- [ ] T013 [US4] Create infra/helm/todo-backend/ Helm chart using kubectl-ai with image todo-backend:phase4, ClusterIP service port 8000, 1 replica, resources (250m CPU, 256Mi requests; 500m CPU, 512Mi limits), secretRef todo-backend-secrets, liveness/readiness probes on /health, non-root UID 1000, save prompt to specs/history/phase4/P4-01.prompt.md, verify QG-3 and QG-4

**Quality Gates**: QG-3 (helm lint passes), QG-4 (helm install --dry-run succeeds)

**Parallel Execution**: Can run in parallel with US-05 (Frontend Helm) task

---

## Phase 7: US-05 - Frontend Helm Chart (Priority: P2)

**Story Goal**: Create Helm chart for frontend service to enable install/upgrade via helm commands

**Independent Test**:
- Run helm lint with zero errors
- Run helm install --dry-run successfully
- Verify NEXT_PUBLIC_API_URL is injected from ConfigMap

### Tasks

- [ ] T014 [P] [US5] Create infra/helm/todo-frontend/ Helm chart using kubectl-ai with image todo-frontend:phase4, NodePort service port 3000 (nodePort 30300), 1 replica, resources (200m CPU, 256Mi requests; 400m CPU, 512Mi limits), ConfigMap todo-frontend-config for env vars, Ingress with host todo.local, non-root UID 1001, save prompt to specs/history/phase4/P4-02.prompt.md, verify QG-3 and QG-4

**Quality Gates**: QG-3 (helm lint passes), QG-4 (helm install --dry-run succeeds)

**Parallel Execution**: Can run in parallel with US-04 (Backend Helm) task

---

## Phase 8: US-07 - Full Cluster Deployment (Priority: P1)

**Story Goal**: Deploy entire stack to Minikube with single command and verify end-to-end chatbot workflow

**Independent Test**:
- All pods reach Running state within 3 minutes
- 0 pod restarts after 2 minutes
- Backend /health returns 200 through cluster
- Frontend UI accessible via Ingress
- Chatbot responds to "Add a task to buy groceries" with AI confirmation

### Tasks

- [ ] T015 [US7] Create infra/scripts/build-images.sh that sets Minikube docker-env and builds both images (todo-backend:phase4, todo-frontend:phase4) in Minikube daemon, verify images visible with docker images, verify QG-1
- [ ] T016 [US7] Deploy backend to Minikube using kubectl-ai to install todo-backend Helm chart, monitor rollout status, verify pod Running, check logs, port-forward to test /health, save prompt to specs/history/phase4/P4-03.prompt.md, verify QG-5, QG-6, QG-8
- [ ] T017 [US7] Deploy frontend to Minikube using kubectl-ai to install todo-frontend Helm chart with NEXT_PUBLIC_API_URL=http://todo-backend.todo-app.svc.cluster.local:8000, monitor rollout, get service URL, verify HTTP 200, save prompt to specs/history/phase4/P4-04.prompt.md, verify QG-5, QG-6, QG-7
- [ ] T018 [US7] Configure Ingress and local DNS using kubectl-ai to create ingress routing todo.local to frontend and api.todo.local to backend, update /etc/hosts with Minikube IP, verify both URLs accessible, test end-to-end chatbot workflow (add task, list tasks, complete task), use kagent to analyze cluster health, save prompts to specs/history/phase4/P4-05.prompt.md and KA-01.prompt.md, verify QG-7, QG-8, QG-9

**Quality Gates**: QG-1 through QG-9 (all gates must pass)

**Dependencies**: Requires T003-T014 complete (all Docker images, Minikube setup, secrets, and Helm charts ready)

---

## Phase 9: US-08 - AI-Assisted Operations Logging & Documentation (Priority: P3)

**Story Goal**: Document all AI-assisted operations and create deployment guide for team

**Independent Test**:
- Verify specs/history/phase4/ contains at least 5 AI operation logs
- Confirm README has Phase IV section with complete deployment instructions
- Validate any developer can follow README to deploy from scratch

### Tasks

- [ ] T019 [US8] Create infra/scripts/deploy.sh master orchestration script that runs minikube-setup.sh, build-images.sh, create-secrets.sh, helm install for both services, monitors rollout status, prints completion message with frontend URL, verify all QG-1 through QG-9, then update README.md with Phase IV section including prerequisites, setup steps, .env.phase4 guide, /etc/hosts instructions, deployment command, verification steps, and link to specs/history/phase4/

**Quality Gates**: All QG-1 through QG-10 (complete deployment validation)

**Dependencies**: Requires T015-T018 complete (full deployment tested)

---

## Parallel Execution Opportunities

### Parallel Group 1 (Setup Phase)
- T001 (infra directories)
- T002 (.env template and .gitignore)

### Parallel Group 2 (After Setup)
- T003-T005 (Backend Docker - US-01)
- T006-T009 (Frontend Docker - US-02)
- T010 (Minikube setup - US-03)
- T011 (Secrets template - US-06)

### Parallel Group 3 (After Docker Images + Minikube)
- T013 (Backend Helm - US-04)
- T014 (Frontend Helm - US-05)

### Sequential Group (Deployment)
- T012 (Create secrets - must run after T010)
- T015 (Build images in Minikube - must run after T005, T009, T010)
- T016 (Deploy backend - must run after T012, T013, T015)
- T017 (Deploy frontend - must run after T014, T015, T016)
- T018 (Ingress and E2E test - must run after T016, T017)
- T019 (Documentation - must run after T018)

## Quality Gate Validation Checklist

After completing all tasks, verify:

- [ ] **QG-1**: `docker build` succeeds for both images (T005, T009, T015)
- [ ] **QG-2**: Images run correctly with `docker run` locally (T005, T009)
- [ ] **QG-3**: `helm lint` passes with zero errors (T013, T014)
- [ ] **QG-4**: `helm install --dry-run` succeeds (T013, T014)
- [ ] **QG-5**: All Pods reach Running state within 3 minutes (T010, T016, T017)
- [ ] **QG-6**: `kubectl get pods` shows 0 restarts after 2 minutes (T012, T016, T017)
- [ ] **QG-7**: Frontend accessible via minikube service or Ingress (T017, T018)
- [ ] **QG-8**: Backend /health returns 200 through cluster (T016, T018)
- [ ] **QG-9**: Chatbot end-to-end test passes (T018)
- [ ] **QG-10**: No secrets in committed files (T002, T003, T006, T012)

## AI-Assisted Operations Log

All AI tool invocations must be documented in `specs/history/phase4/`:

**Gordon (Docker AI)**:
- G4-00.prompt.md: Backend .dockerignore generation (T003)
- G4-01.prompt.md: Backend Dockerfile generation (T004)
- G4-02.prompt.md: Frontend .dockerignore generation (T006)
- G4-03.prompt.md: Frontend Dockerfile generation (T008)

**kubectl-ai**:
- P4-01.prompt.md: Backend Helm chart generation (T013)
- P4-02.prompt.md: Frontend Helm chart generation (T014)
- P4-03.prompt.md: Backend deployment (T016)
- P4-04.prompt.md: Frontend deployment (T017)
- P4-05.prompt.md: Ingress configuration (T018)

**kagent**:
- KA-01.prompt.md: Cluster health analysis (T018)

## Definition of Done

Phase IV is complete when:

- [ ] All 19 tasks completed (T001-T019)
- [ ] All 10 quality gates pass (QG-1 through QG-10)
- [ ] Minimum 5 AI operations documented in specs/history/phase4/
- [ ] Both Docker images tagged phase4 and running in Minikube
- [ ] Both Helm charts deployed successfully to todo-app namespace
- [ ] Frontend accessible at http://todo.local
- [ ] Backend /health accessible at http://api.todo.local/health
- [ ] Chatbot end-to-end workflow verified (add task, list tasks, complete task)
- [ ] No secrets or credentials committed to Git
- [ ] README.md updated with Phase IV deployment instructions
- [ ] Master deploy.sh script runs successfully from clean state

## Next Steps After Completion

1. **Phase V Planning**: Cloud deployment (DigitalOcean/GKE/AKS)
2. **CI/CD Pipeline**: Automate build and deployment
3. **Monitoring**: Add Prometheus/Grafana for observability
4. **Scaling**: Implement HPA (Horizontal Pod Autoscaler) - US-09 stretch goal
5. **Security Hardening**: Network policies, pod security policies, image scanning
