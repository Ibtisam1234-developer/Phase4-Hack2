<!--
Sync Impact Report:
- Version change: 1.1.0 → 2.0.0
- Modified principles: N/A (Phases I-III principles preserved intact)
- Added sections:
  - Document Identity: Multi-phase governance structure
  - Phase IV: Kubernetes Deployment Principles (complete section)
  - Phase IV Technology Stack Constraints
  - Phase IV Quality Gates
  - Phase IV Security Principles
  - Phase IV Naming Conventions
  - Phase IV Agent Behaviour Rules
  - Phase IV Definition of Done
- Removed sections: N/A
- Templates requiring updates:
  ✅ spec-template.md - reviewed, compatible with Phase IV deployment requirements
  ✅ plan-template.md - reviewed, constitution check section compatible
  ✅ tasks-template.md - reviewed, task structure supports Phase IV deployment tasks
  ⚠ Need to create: specs/history/phase4/ directory for kubectl-ai prompts
- Follow-up TODOs:
  - Create specs/history/phase4/ directory structure
  - Verify Docker Desktop and Minikube installation
  - Verify kubectl-ai or kagent availability
  - Document Gordon (Docker AI Agent) availability/fallback strategy
-->

# TodoWeb Constitution

## Document Identity

| Field        | Value                                              |
|--------------|----------------------------------------------------|
| Project      | TodoWeb - Hackathon II: Evolution of Todo         |
| Phases       | Phase I-III: Application Development<br>Phase IV: Kubernetes Deployment |
| Authority    | This document governs all agents, plans, and code |
| Hierarchy    | Constitution > Specify > Plan > Tasks > Implement |

**Version**: 2.0.0 | **Ratified**: 2026-01-07 | **Last Amended**: 2026-03-09

---

## Phase I-III: Application Development Principles

These principles govern the development of the TodoWeb application (frontend, backend, database, AI integration). They remain in effect during Phase IV and must not be violated by deployment work.

### I. Multi-Agent Collaboration

All complex tasks MUST leverage specialized sub-agents for focused execution. When a task involves multiple domains (frontend, backend, database, testing), delegate to appropriate sub-agents rather than attempting monolithic implementation. Each sub-agent operates with clear boundaries and well-defined interfaces.

**Rationale**: Specialized agents reduce cognitive load, improve code quality through focused expertise, and enable parallel execution of independent tasks.

### II. Authentication & Authorization

Better Auth in Next.js and FastAPI backend MUST share a single `BETTER_AUTH_SECRET` environment variable for JWT token generation and verification. All API endpoints MUST validate JWT tokens and extract the `sub` claim as the authenticated user identifier.

**Non-negotiable rules**:
- Single source of truth for auth secret (`.env` file, never committed)
- JWT `sub` claim contains the user_id
- All protected routes verify token before processing
- Token verification failures return 401 Unauthorized

**Rationale**: Shared secret ensures cryptographic consistency across frontend and backend. Standardizing on the `sub` claim prevents user identifier confusion and simplifies authorization logic.

### III. Service Layer Transformation

When refactoring existing CLI code into FastAPI services, the original CLI logic MUST be preserved and wrapped, not deleted or rewritten. The service layer acts as an adapter that exposes CLI functionality via HTTP endpoints.

**Non-negotiable rules**:
- Original CLI code remains intact and functional
- Service layer imports and invokes CLI functions
- No business logic duplication between CLI and API
- CLI can still be used independently for testing and automation

**Rationale**: Preserving CLI code maintains existing functionality, enables gradual migration, supports multiple interfaces (CLI + API), and reduces regression risk.

### IV. Security: User Isolation

All database queries MUST enforce user_id isolation using the JWT `sub` claim. Every query that reads or modifies user data MUST include a WHERE clause filtering by user_id. No query may access data belonging to other users.

**Non-negotiable rules**:
- Extract user_id from JWT `sub` claim at request entry point
- Pass user_id explicitly to all data access functions
- All SELECT/UPDATE/DELETE queries filter by user_id
- No global queries without explicit admin authorization check
- Audit logs capture user_id for all data modifications

**Rationale**: User isolation prevents unauthorized data access, satisfies privacy requirements, and creates clear security boundaries. Explicit filtering makes security violations immediately visible in code review.

### V. Async Python Development

All database operations, external API calls, and I/O-bound operations MUST use async/await patterns. FastAPI route handlers MUST be async functions. Database clients MUST use async drivers (e.g., asyncpg for PostgreSQL/Neon).

**Non-negotiable rules**:
- All route handlers: `async def endpoint(...)`
- All database queries: `await db.execute(...)`
- All external HTTP calls: `await httpx.get(...)`
- No blocking I/O in async contexts
- Use `asyncio.gather()` for parallel operations

**Rationale**: Async operations maximize throughput under concurrent load, prevent thread blocking, and align with FastAPI's async-first architecture. Neon DB benefits from connection pooling in async contexts.

### VI. Stateless Architecture

The server MUST be horizontally scalable with no local session storage. All state MUST be persisted externally (database, cache) so that any server instance can handle any request. No in-memory session data, no local file caches, no instance-specific state.

**Non-negotiable rules**:
- No in-memory session storage (use database or Redis)
- No local file system for user data or chat history
- All server instances MUST be interchangeable
- Load balancer can route any request to any instance
- Server restarts MUST NOT lose user state

**Rationale**: Horizontal scalability enables elastic scaling under load, zero-downtime deployments, and fault tolerance. Stateless servers simplify infrastructure and eliminate single points of failure.

### VII. Tool-Only AI Access (MCP)

The AI Agent MUST interact with tasks and user data ONLY via Model Context Protocol (MCP) tools. Direct database access from AI logic is FORBIDDEN. All AI capabilities are exposed through well-defined tool interfaces.

**Non-negotiable rules**:
- AI Agent uses MCP tools exclusively for data operations
- No direct SQL queries from AI agent code
- All tool calls are validated and authorized
- Tools enforce user isolation (user_id from JWT)
- Tool responses are structured and predictable

**Rationale**: MCP tools create a security boundary between AI and data. Tools can enforce authorization, validate inputs, and audit actions. This prevents prompt injection from bypassing security controls.

### VIII. AI Audit Trail

Every AI action (tool call) and response MUST be logged in the `Message` table. The audit trail captures the full conversation context, tool invocations, and AI responses for debugging, compliance, and user transparency.

**Non-negotiable rules**:
- All user messages logged with timestamp and user_id
- All AI responses logged with model identifier
- All tool calls logged with parameters and results
- Conversation threads linked via conversation_id
- Logs retained per data retention policy

**Rationale**: Audit trails enable debugging AI behavior, detecting misuse, satisfying compliance requirements, and providing users visibility into AI actions. Complete logging is essential for responsible AI deployment.

---

## Phase IV: Kubernetes Deployment Principles

These principles govern the containerization, orchestration, and local Kubernetes deployment of the TodoWeb application. Phase IV work MUST NOT alter Phases I-III application logic.

### IX. Spec-Driven Deployment Discipline

**No agent may write, generate, or modify deployment artifacts without a referenced Task ID.** No architectural change is permitted without first updating `sp.plan.md`. No new deployment feature may be introduced without a corresponding entry in `sp.specify.md`.

**Non-negotiable rules**:
- Every generated file must carry a header comment: `# Task: <TASK-ID> | Spec: <SECTION>`
- All Dockerfiles, Helm charts, and K8s manifests must reference their originating task
- Deployment architecture changes require plan updates before implementation
- No silent patches or undocumented modifications

**Rationale**: Spec-driven discipline ensures traceability, prevents scope creep, and maintains deployment artifact quality through structured review.

### X. Immutability of Application Logic

Phases I–III application logic (FastAPI, MCP tools, OpenAI Agents SDK, Next.js ChatKit) MUST NOT be altered during Phase IV work. Phase IV scope is exclusively: containerization, orchestration, and local Kubernetes deployment.

**Non-negotiable rules**:
- No changes to application source code (frontend/backend)
- No changes to database schemas or models
- No changes to API contracts or authentication logic
- Bugs discovered in Phases I-III must be logged as separate fix tasks
- Phase IV work is deployment-only: Dockerfiles, Helm charts, K8s manifests

**Rationale**: Separating deployment work from application logic prevents regression risk, maintains clear phase boundaries, and enables independent testing of deployment infrastructure.

### XI. AI-Assisted Operations Mandate

Docker operations MUST be driven via Docker AI Agent (Gordon) where available; Claude Code fallback is permitted with explicit documentation. Kubernetes operations (manifest generation, scaling, debugging) MUST use `kubectl-ai` or `kagent`; raw `kubectl apply` of hand-written YAML is forbidden unless auto-generated by these tools.

**Non-negotiable rules**:
- Docker AI Agent (Gordon) for Dockerfile generation and optimization
- `kubectl-ai` or `kagent` for all Kubernetes manifest operations
- All `kubectl-ai` / `kagent` prompt invocations saved in `specs/history/phase4/` as `.prompt.md` files
- Manual YAML editing only for AI-generated output corrections
- Document fallback strategy when AI tools unavailable

**Rationale**: AI-assisted operations reduce human error, enforce best practices, and create auditable deployment workflows. Prompt history enables reproducibility and learning.

### XII. Single Source of Truth: Helm Values

Helm chart `values.yaml` is the single source for all environment-specific configuration (image tags, replica counts, resource limits, secrets references). No hard-coded credentials, API keys, or connection strings in any Dockerfile, Helm template, or Kubernetes manifest.

**Non-negotiable rules**:
- All configuration externalized to `values.yaml`
- Kubernetes Secrets referenced via `envFrom` or `secretKeyRef`
- No hardcoded values in templates
- Environment-specific overrides via separate values files
- Image tags, resource limits, replica counts all configurable

**Rationale**: Centralized configuration enables environment promotion, simplifies updates, and prevents configuration drift. Secrets management through K8s native mechanisms ensures security.

### XIII. Stateless Container Contract

The frontend (Next.js) and backend (FastAPI + MCP) containers MUST remain stateless. All persistent state lives in Neon Serverless PostgreSQL (external, outside the cluster). No `emptyDir` or `hostPath` volumes for application data.

**Non-negotiable rules**:
- Containers store no persistent application data locally
- All state persisted to external Neon PostgreSQL
- No `emptyDir` volumes except for ephemeral scratch space
- No `hostPath` volumes for application data
- Containers must be killable and replaceable without data loss

**Rationale**: Stateless containers enable horizontal scaling, rolling updates, and fault tolerance. External database ensures data durability independent of container lifecycle.

---

## Phase IV: Technology Stack Constraints

| Layer              | Mandated Technology              | Forbidden Alternatives          |
|--------------------|----------------------------------|---------------------------------|
| Containerization   | Docker (Docker Desktop)          | Podman, Buildah (unless CI)     |
| Docker AI          | Gordon (Docker AI Agent)         | Manual Dockerfile authoring     |
| Orchestration      | Kubernetes via Minikube          | docker-compose, k3s, kind       |
| Package Manager    | Helm v3                          | Raw kubectl manifests (hand-authored) |
| K8s AI Ops         | kubectl-ai, kagent               | Manual YAML editing             |
| Registry           | Minikube's built-in Docker env   | External registry for local dev |
| Ingress            | NGINX Ingress Controller (Minikube addon) | Traefik, Istio |
| Config/Secrets     | Kubernetes Secrets + ConfigMaps  | Hardcoded env vars              |
| Application        | Phase III Todo Chatbot (unchanged) | Any refactored version        |

---

## Phase IV: Quality Gates

Every Phase IV task output MUST pass all applicable gates before being marked complete:

| Gate ID | Gate Description                                              |
|---------|---------------------------------------------------------------|
| QG-1    | `docker build` succeeds for both frontend and backend images |
| QG-2    | Images run correctly with `docker run` locally before K8s    |
| QG-3    | `helm lint` passes with zero errors on all charts            |
| QG-4    | `helm install --dry-run` succeeds before live install        |
| QG-5    | All Pods reach `Running` state within 3 minutes of deploy    |
| QG-6    | `kubectl get pods` shows 0 restarts after 2 minutes          |
| QG-7    | Frontend accessible via `minikube service` or Ingress URL    |
| QG-8    | Backend `/health` endpoint returns 200 through the cluster   |
| QG-9    | Chatbot end-to-end: send a message, get AI response          |
| QG-10   | No secrets or API keys present in any committed file         |

---

## Phase IV: Security Principles

- All Kubernetes Secrets MUST be created via `kubectl create secret` or a Helm hook — NEVER committed to Git
- `.gitignore` MUST exclude: `*.env`, `.env*`, `secrets.yaml`, `*-secret.yaml`
- Container images MUST run as non-root users (UID 1000)
- `readOnlyRootFilesystem: true` where the application permits
- Resource `requests` and `limits` MUST be defined for every container

---

## Phase IV: Naming Conventions

| Artifact             | Pattern                              | Example                        |
|----------------------|--------------------------------------|--------------------------------|
| Docker image (local) | `todo-<service>:phase4`              | `todo-frontend:phase4`         |
| Helm chart name      | `todo-<service>`                     | `todo-backend`                 |
| K8s namespace        | `todo-app`                           | —                              |
| K8s Secret           | `todo-<service>-secrets`             | `todo-backend-secrets`         |
| ConfigMap            | `todo-<service>-config`              | `todo-frontend-config`         |
| Helm release name    | `todo-phase4`                        | —                              |
| kubectl-ai prompt    | `specs/history/phase4/P4-<N>.prompt.md` | `P4-01.prompt.md`          |

---

## Phase IV: Agent Behaviour Rules

1. Agents MUST read this constitution at the start of every Phase IV session
2. When generating Helm charts, agents MUST validate with `helm lint` before reporting success
3. When generating Dockerfiles, agents MUST verify with `docker build` and `docker run --rm` before reporting success
4. If any Quality Gate fails, the agent MUST stop, report the failure, and request updated task guidance — not self-patch silently
5. All `kubectl-ai` and `kagent` prompts MUST be copy-pasted verbatim into history files

---

## Phase IV: Definition of Done

Phase IV is complete when ALL of the following are true:

- [ ] Both Docker images build successfully and are tagged `phase4`
- [ ] Helm charts exist for frontend and backend with `values.yaml`
- [ ] `helm install todo-phase4` deploys successfully to Minikube
- [ ] All Quality Gates (QG-1 through QG-10) pass
- [ ] Frontend accessible via Ingress at configured hostname
- [ ] Backend `/health` endpoint returns 200 via cluster DNS
- [ ] Chatbot end-to-end test passes (user message → AI response)
- [ ] All kubectl-ai/kagent prompts documented in `specs/history/phase4/`
- [ ] No secrets or credentials committed to Git
- [ ] Deployment documentation complete in `specs/phase4/`

---

## Architecture & Integration

### Phase I-III Technology Stack

- **Frontend**: Next.js 16+ with React 19+, TypeScript
- **Backend**: FastAPI (Python 3.11+), async/await
- **Database**: Neon DB (PostgreSQL-compatible), asyncpg driver
- **Authentication**: Better Auth (shared secret)
- **AI Logic**: OpenAI Agents SDK (Stateless Runner)
- **AI Communication**: Model Context Protocol (MCP) for tool use

### Phase IV Technology Stack

- **Containerization**: Docker Desktop, Docker AI Agent (Gordon)
- **Orchestration**: Kubernetes via Minikube
- **Package Management**: Helm v3
- **AI Operations**: kubectl-ai or kagent
- **Ingress**: NGINX Ingress Controller
- **Configuration**: Kubernetes Secrets + ConfigMaps

### Integration Points

- **Auth Flow**: Next.js Better Auth → JWT token → FastAPI verification → user_id extraction
- **API Communication**: Next.js frontend → FastAPI backend (REST/JSON)
- **Database Access**: FastAPI → Neon DB (async queries with user_id filtering)
- **AI Integration**: Frontend → FastAPI → OpenAI Agents SDK → MCP Tools → Database
- **Deployment**: Docker images → Helm charts → Kubernetes Pods → Ingress → External access

---

## Development Standards

### Code Quality

- TypeScript strict mode enabled for frontend
- Python type hints required for all function signatures
- Linting: ESLint (frontend), Ruff/Black (backend)
- All async functions must handle exceptions appropriately
- All deployment artifacts must include task ID headers

### Testing Requirements

- **Authentication**: Test JWT generation, verification, and expiration
- **Security**: Test user isolation (attempt cross-user data access)
- **Service Layer**: Test CLI functionality through API endpoints
- **Async Operations**: Test concurrent request handling
- **AI Tools**: Test MCP tool authorization and user isolation
- **Audit Trail**: Test message logging completeness and accuracy
- **Deployment**: Test all Quality Gates (QG-1 through QG-10)
- **Container Security**: Test non-root user execution
- **Scaling**: Test horizontal pod scaling under load

### Security Checklist

**Phase I-III (Application)**:
- [ ] All API routes validate JWT tokens
- [ ] All database queries filter by user_id
- [ ] BETTER_AUTH_SECRET in .env (not committed)
- [ ] No hardcoded credentials or secrets
- [ ] Input validation on all API endpoints
- [ ] SQL injection prevention (parameterized queries)
- [ ] AI tools enforce user_id isolation from JWT
- [ ] All AI tool calls logged to Message table
- [ ] No direct database access from AI agent code
- [ ] Server stores no local session state

**Phase IV (Deployment)**:
- [ ] Container images run as non-root (UID 1000)
- [ ] No secrets committed to Git
- [ ] Kubernetes Secrets used for all credentials
- [ ] Resource limits defined for all containers
- [ ] `readOnlyRootFilesystem` enabled where possible
- [ ] Network policies restrict pod-to-pod communication
- [ ] Ingress TLS configured (if applicable)
- [ ] Health checks defined for all containers
- [ ] No privileged containers
- [ ] Image vulnerability scanning passed

---

## Governance

This constitution supersedes all other development practices and conventions. All code changes, architecture decisions, and feature implementations MUST comply with these principles.

### Amendment Process

1. Propose amendment with rationale and impact analysis
2. Document affected systems and migration requirements
3. Update constitution version (semantic versioning)
4. Propagate changes to dependent templates and documentation
5. Create Architecture Decision Record (ADR) for significant changes

### Compliance Review

- All pull requests MUST verify compliance with constitution principles
- Security principle violations are blocking (cannot merge)
- Architecture violations require explicit justification and approval
- Constitution checks integrated into planning phase (`/sp.plan` command)
- Phase IV work MUST NOT violate Phase I-III principles

### Versioning Policy

- **MAJOR**: Backward-incompatible principle changes, removals, or new governance domains (e.g., adding Phase IV)
- **MINOR**: New principles added or material expansions within existing domains
- **PATCH**: Clarifications, wording improvements, non-semantic fixes

### Multi-Phase Governance

- Phase I-III principles remain in effect during Phase IV work
- Phase IV principles are additive, not replacements
- Conflicts between phases must be escalated for resolution
- Each phase has its own Definition of Done
- Cross-phase dependencies must be explicitly documented
