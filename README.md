# SamadhanSetu

**Multilingual, policy-enforced, observable grievance redressal platform — TeamSamay (HackFusion 4.0).**

SamadhanSetu turns submit-and-wait civic complaint portals into an auditable agentic workflow. Citizens submit text or voice complaints in Marathi, Hindi, Hinglish, or English across Web, Flutter Mobile, and opt-in WhatsApp. A decoupled LangGraph engine retrieves precedents from PostgreSQL `pgvector`, clusters duplicates without dropping tickets, enforces Category Master safety rules deterministically in Python, predicts SLA breach risk, and pauses high-risk cases for human review before any irreversible action occurs.

- **Live Web App:** https://hackfusion-4.vercel.app/
- **Live Backend API:** https://hackfusion-4.onrender.com/ (Swagger: `/docs`)
- **Repository:** https://github.com/Samay-AI-Verse/TeamSamay
- **Interactive Screenshot Viewer:** [`03_Demo/gallery/index.html`](03_Demo/gallery/index.html)

**Navigation:**
[Overview](#overview) ·
[Architecture](#system-architecture) ·
[Database & Vector Store](#database-and-vector-store) ·
[Gallery](#product-screenshots) ·
[Core Capabilities](#six-core-agentic-capabilities) ·
[Extensions 01–08](#hackfusion-extensions-0108) ·
[Setup](#setup-and-installation) ·
[Testing](#testing-and-sample-datasets) ·
[Disclosures](#incomplete-features-and-external-credentials) ·
[Submission](#submission-information)

---

<p align="center">
  <a href="03_Demo/Screenshots/01_landing_or_login.png">
    <img src="03_Demo/Screenshots/01_landing_or_login.png" alt="SamadhanSetu landing and authentication portal" width="96%" />
  </a>
</p>

## Overview

Most civic portals break down at intake and triage: rigid forms exclude regional-language citizens, duplicate complaints are silently merged or lost, and sensitive reports risk premature closure. SamadhanSetu separates conversational understanding from deterministic policy enforcement so LLMs handle language while Python and PostgreSQL enforce safety invariants.

**Key engineering highlights**

- **Decoupled AI core** — `ai-core/` (`samadhan_ai`) has zero imports from `backend/` and communicates strictly through protocol interfaces (`contracts.py`).
- **Deterministic safety boundary** — Sensitive or identity-hiding categories, low confidence (`< 0.80`), missing taluka, or degraded RAG deterministically pause at `Pending Human Review`.
- **Zero silent duplicate drops** — Geo-temporal clustering links related reports while preserving each citizen's unique `GRV-...` tracking reference.
- **Full history preserved** — Reorganized into the required HackFusion 4.0 `TeamSamay/` layout using `git mv`, keeping **165 real commits** intact before this submission update.
- **Verified locally** — **74 executable pytest functions** across 8 test modules, **9 Alembic migrations** (`0001`–`0009`), and **19 real product screenshots**.

---

## System Architecture

```mermaid
flowchart TB
    subgraph Clients["Client Channels"]
        Web["Web Dashboard<br/>Next.js 15"]
        Mob["Mobile App<br/>Flutter / Dart"]
        WA["WhatsApp Cloud API<br/>Opt-in Webhook"]
    end

    subgraph API["FastAPI Backend (:8000)"]
        Core["Auth, RBAC, Grievances,<br/>HITL & SLA Scheduler"]
        Ext["Extensions 01–08<br/>/api/v1/extensions/*"]
    end

    subgraph AI["Independent AI Core — LangGraph (:8001)"]
        Intake["1. IntakeAgent<br/>Whisper V3 + gpt-oss-120b"]
        RAG["2. RAG Case Memory<br/>Indic SBERT (768-dim)"]
        Dup["3. Duplicate Check<br/>Cosine >= 0.85, 14d"]
        Gate["4. PolicyGate<br/>Deterministic Rules"]
        SLA["5. Predictive SLA<br/>Breach Risk Scan"]
        Act["6. HITL / Action<br/>interrupt() or Audit"]
        Intake --> RAG --> Dup --> Gate --> SLA --> Act
    end

    subgraph Infra["Data, Inference, Storage & Observability"]
        PG[("PostgreSQL 16<br/>pgvector HNSW")]
        Groq["Groq API<br/>LLM & STT"]
        R2["Cloudflare R2<br/>Raw Evidence"]
        LF["Langfuse Cloud<br/>PII-Masked Traces"]
    end

    Web -->|"REST / JWT"| Core
    Mob -->|"REST / JWT"| Core
    WA -->|"HMAC Webhook"| Ext
    Core -->|"Protocol Ports"| AI
    RAG --> PG
    Act --> PG
    Intake --> Groq
    Ext --> R2
    AI -->|"mask_otel_spans"| LF
```

- **Clients** (`web-dashboard`, `Mobile`, and opt-in WhatsApp) consume the same `/api/v1/*` REST contract.
- **Backend** handles JWT and Google OAuth, two-level official onboarding (Admin approves Department; Department approves Officer), governance extensions `01–08`, and APScheduler SLA scans.
- **AI Core** runs a two-phase lifecycle: conversational draft extraction (`IntakeAgent`) followed by citizen confirmation and the 6-node LangGraph triage graph backed by `PostgresSaver`.
- **Observability** applies two-layer PII redaction (`pii_redactor.py` and `mask_otel_spans`) before emitting traces to Langfuse Cloud.

Exported high-resolution version: [`02_Documentation/Architecture_Diagram.png`](02_Documentation/Architecture_Diagram.png).

---

## Database and Vector Store

PostgreSQL 16 with `pgvector` serves both relational state and semantic retrieval (Docker locally, Neon Lakebase in deployment). Migrations live in [`01_Source_Code/Database/database/migrations/versions/`](01_Source_Code/Database/database/migrations/versions/).

```mermaid
erDiagram
    USERS ||--o{ GRIEVANCE_DRAFTS : creates
    GRIEVANCE_DRAFTS ||--o| GRIEVANCES : confirmed_into
    DEPARTMENTS ||--o{ GRIEVANCE_CATEGORIES : owns
    DEPARTMENTS ||--o{ GRIEVANCES : handles
    GRIEVANCES ||--|| GRIEVANCE_EMBEDDINGS : vector_768
    GRIEVANCES ||--o{ GRIEVANCE_TASKS : dag_tasks
    GRIEVANCES ||--o{ HUMAN_APPROVALS : hitl_gate
    GRIEVANCES ||--o{ WORK_ORDERS : mock_dispatch
    GRIEVANCES ||--o{ SLA_ALERTS : breach_alerts
    GRIEVANCES ||--o{ AUDIT_LOGS : ai_system_log
    INCIDENT_CLUSTERS ||--o{ CLUSTER_MEMBERS : groups
    GRIEVANCES ||--o{ CLUSTER_MEMBERS : linked_without_drop
```

### Vector retrieval pipeline (`pgvector` HNSW)

```mermaid
flowchart LR
    Text["Complaint Text<br/>(MR / HI / EN)"] --> Model["Indic SBERT (Local CPU)<br/>l3cube-pune/indic-sentence-similarity-sbert"]
    Model --> Vec["L2-Normalized Vector<br/>vector(768)"]
    Vec --> Index[("pgvector HNSW Index<br/>Cosine Similarity")]
    Index --> Precedents["Top-k Precedents<br/>RAG_MIN_SIMILARITY = 0.75"]
    Index --> Cluster["Duplicate Candidates<br/>DUPLICATE_SIMILARITY_THRESHOLD = 0.85<br/>Same Taluka · 14-Day Window"]
```

- Embeddings are computed locally on CPU — no external embedding API key is required.
- Category descriptions also persist embeddings (`0003_category_embeddings`) so dynamic categories are indexed across restarts.
- Retrieved cases act strictly as supporting evidence; the final routing decision comes from `PolicyGate`.

**Migration sequence:** `0001_initial_schema` · `0002_chat_and_attachments` · `0003_category_embeddings` · `0004_official_access` · `0005_google_auth` · `0006_auth_recovery` · `0007_messaging` · `0008_verified_whatsapp_link` · `0009_extensions`.

---

## Product Screenshots

All 19 images below are captures from the actual implementation. GitHub README does not support JavaScript carousels or sticky sidebars, so this README uses native featured-image layouts with collapsible groups.

For a **sidebar thumbnail viewer with previous/next controls, keyboard navigation, and pauseable auto-slide**, open **[`03_Demo/gallery/index.html`](03_Demo/gallery/index.html)** locally in any browser (zero dependencies).

### A. Landing, authentication, and citizen AI intake

<a href="03_Demo/Screenshots/02_citizen_ai_chat_intake.png"><img src="03_Demo/Screenshots/02_citizen_ai_chat_intake.png" alt="Citizen AI chat intake" width="100%" /></a>

<sub>Featured: Multilingual conversational intake turning informal complaints into structured drafts.</sub>

<details>
<summary>Inspect all 4 intake and authentication captures</summary>
<br/>
<p>
  <a href="03_Demo/Screenshots/01_landing_or_login.png"><img src="03_Demo/Screenshots/01_landing_or_login.png" alt="Landing and login" width="49%" /></a>
  <a href="03_Demo/Screenshots/02_citizen_ai_chat_intake.png"><img src="03_Demo/Screenshots/02_citizen_ai_chat_intake.png" alt="AI chat intake turn 1" width="49%" /></a>
</p>
<p>
  <a href="03_Demo/Screenshots/02_citizen_ai_chat_intake_02.png"><img src="03_Demo/Screenshots/02_citizen_ai_chat_intake_02.png" alt="Slot clarification" width="49%" /></a>
  <a href="03_Demo/Screenshots/02_citizen_ai_chat_intake_03.png"><img src="03_Demo/Screenshots/02_citizen_ai_chat_intake_03.png" alt="Confirmation gate" width="49%" /></a>
</p>
<sub>Top: Login portal and initial complaint turn. Bottom: Missing-detail clarification and citizen confirmation gate.</sub>
</details>

### B. Sensitive case review and duplicate clustering

<p>
  <a href="03_Demo/Screenshots/04_sensitive_hitl_review.png"><img src="03_Demo/Screenshots/04_sensitive_hitl_review.png" alt="Sensitive case paused in HITL review" width="49%" /></a>
  <a href="03_Demo/Screenshots/05_duplicate_cluster.png"><img src="03_Demo/Screenshots/05_duplicate_cluster.png" alt="Duplicate cluster view" width="49%" /></a>
</p>
<sub>Left: Sensitive case paused at human review with policy-gate reasoning. Right: Geo-temporal duplicate clustering keeping separate tracking codes.</sub>

### C. HackFusion extensions (01–08)

<a href="03_Demo/Screenshots/08_ext03_task_dag_graph.png"><img src="03_Demo/Screenshots/08_ext03_task_dag_graph.png" alt="Extension 03 Task DAG canvas" width="100%" /></a>

<sub>Featured: Extension 03 multi-department Task DAG showing root complaint context, dependencies, and transfer-loop protection.</sub>

<details>
<summary>Inspect all 6 extension captures</summary>
<br/>
<p>
  <a href="03_Demo/Screenshots/06_ext01_policy_versions.png"><img src="03_Demo/Screenshots/06_ext01_policy_versions.png" alt="Ext 01 Policy versions" width="32%" /></a>
  <a href="03_Demo/Screenshots/07_ext02_security_firewall.png"><img src="03_Demo/Screenshots/07_ext02_security_firewall.png" alt="Ext 02 Security firewall and Ext 08 quorum" width="32%" /></a>
  <a href="03_Demo/Screenshots/08_ext03_task_dag_graph.png"><img src="03_Demo/Screenshots/08_ext03_task_dag_graph.png" alt="Ext 03 Task DAG" width="32%" /></a>
</p>
<p>
  <a href="03_Demo/Screenshots/09_ext04_evidence_verification.png"><img src="03_Demo/Screenshots/09_ext04_evidence_verification.png" alt="Ext 04 Evidence verification" width="32%" /></a>
  <a href="03_Demo/Screenshots/10_ext06_hotspots_map.png"><img src="03_Demo/Screenshots/10_ext06_hotspots_map.png" alt="Ext 06 Hotspots" width="32%" /></a>
  <a href="03_Demo/Screenshots/11_ext07_clock_escalations.png"><img src="03_Demo/Screenshots/11_ext07_clock_escalations.png" alt="Ext 07 Clock and escalations" width="32%" /></a>
</p>
<sub>Top: Ext 01 Live Policy, Ext 02/08 Firewall &amp; Quorum, Ext 03 Task DAG. Bottom: Ext 04 Evidence &amp; R2, Ext 06 Hotspots, Ext 07 Sim Clock &amp; Escalations.</sub>
</details>

### D. Admin command center and Langfuse observability

<a href="03_Demo/Screenshots/13_langfuse_trace.png"><img src="03_Demo/Screenshots/13_langfuse_trace.png" alt="Langfuse Cloud trace with PII masking" width="100%" /></a>

<sub>Featured: Live Langfuse trace across Intake, RAG, PolicyGate, and HITL/Action with PII masking applied.</sub>

<details>
<summary>Inspect admin dashboard captures</summary>
<br/>
<p>
  <a href="03_Demo/Screenshots/12_admin_dashboard.png"><img src="03_Demo/Screenshots/12_admin_dashboard.png" alt="Admin dashboard overview" width="49%" /></a>
  <a href="03_Demo/Screenshots/12_admin_dashboard_02.png"><img src="03_Demo/Screenshots/12_admin_dashboard_02.png" alt="Admin dashboard operations" width="49%" /></a>
</p>
<sub>Clickable District Breakdown, Sensitive filter card, and department workload metrics.</sub>
</details>

### E. Flutter mobile and WhatsApp integration

<p>
  <a href="03_Demo/Screenshots/14_mobile_app_home.png.jpeg"><img src="03_Demo/Screenshots/14_mobile_app_home.png.jpeg" alt="Flutter mobile home" width="24%" /></a>
  <a href="03_Demo/Screenshots/14_mobile_app_home.png_02.jpeg"><img src="03_Demo/Screenshots/14_mobile_app_home.png_02.jpeg" alt="Flutter mobile assistant" width="24%" /></a>
  <a href="03_Demo/Screenshots/14_WhatsApp_01.png_01.jpeg"><img src="03_Demo/Screenshots/14_WhatsApp_01.png_01.jpeg" alt="WhatsApp citizen flow" width="24%" /></a>
  <a href="03_Demo/Screenshots/14_WhatsApp_01.png_02.jpeg"><img src="03_Demo/Screenshots/14_WhatsApp_01.png_02.jpeg" alt="WhatsApp staff notifications" width="24%" /></a>
</p>
<sub>Left pair: Native Flutter client. Right pair: Opt-in WhatsApp Cloud API citizen intake and staff alerts.</sub>

---

## Six Core Agentic Capabilities

**01 — Conversational Intake**
Multilingual voice and text intake (`whisper-large-v3` and `openai/gpt-oss-120b`) handling Marathi, Hindi, Hinglish, and English. Enforces a civic-scope guardrail (`OUT_OF_SCOPE` refusal), runs bounded multi-turn clarification, and requires explicit citizen confirmation before submission.

**02 — Safety and Policy Gatekeeper**
Deterministic `PolicyGate` written in pure Python (0 LLM calls). Evaluates Grievance Category Master flags (`sensitive`, `identity_hiding`, `auto_resolution_allowed`) and `AI_CONFIDENCE_THRESHOLD = 0.80`. Sensitive cases are never auto-closed.

**03 — Case Memory / RAG**
Local `l3cube-pune/indic-sentence-similarity-sbert` (`768-dim`) embeddings queried against PostgreSQL `pgvector` HNSW cosine similarity (`RAG_MIN_SIMILARITY = 0.75`). Retrieved precedents supply explainable context for officers and reviewers.

**04 — Duplicate Clustering**
Combines semantic similarity (`DUPLICATE_SIMILARITY_THRESHOLD = 0.85`), matching `taluka`, and a `14-day` window (`DUPLICATE_TIME_WINDOW_DAYS = 14`). Related complaints link under `incident_clusters` while preserving every citizen's individual `GRV-...` tracking code.

**05 — Predictive SLA Intelligence**
Compares configured department SLA days against historical resolution durations and open backlog to flag breach risk proactively and generate supervisor escalation alerts before deadlines pass.

**06 — Autonomous Actions and Human-in-the-Loop**
LangGraph `interrupt()` checkpoints high-risk cases in `PostgresSaver` until an officer resumes them via `Command(resume=...)`. Routine, high-confidence cases execute idempotent assignment, simulated work orders (`ALLOW_REAL_EXTERNAL_DISPATCH=false`), notifications, and mandatory `AI_SYSTEM` audit logging.

---

## HackFusion Extensions (01–08)

All seven mandatory extensions and one bonus extension are implemented end-to-end across database schema (`0009_extensions`), FastAPI services ([`backend/app/api/v1/extensions.py`](01_Source_Code/Backend/backend/app/api/v1/extensions.py)), admin routes, and pytest tests ([`test_extensions.py`](01_Source_Code/Backend/backend/tests/test_extensions.py)).

| ID | Extension | Implementation & Endpoints | Admin UI | Proof |
| :--- | :--- | :--- | :--- | :--- |
| **01** | **Live Policy and Schema Changes** | `policy_engine_service.py` — hot-swaps `V1`–`V4` packs, validates and rejects `invalid_V3` (`duplicate_id`, `unknown_department`, `unknown_field`, `unsafe_closure`), bulk-notifies affected departments, supports rollback. Routes: `/policy/status`, `/preview/{ver}`, `/activate/{ver}`, `/rollback/{ver}`, `/test-invalid/{file}`, `/batch-eval/{ver}`. | `/admin/policies` | [Screenshot](03_Demo/Screenshots/06_ext01_policy_versions.png) |
| **02** | **Adversarial Inputs and Prompt Injection Firewall** | `security_guard_service.py` — inspects untrusted inputs for instruction overrides and PII leaks, logs `security_events`. Routes: `/security/inspect`, `/security/events`. | `/admin/security` | [Screenshot](03_Demo/Screenshots/07_ext02_security_firewall.png) |
| **03** | **Department Dependencies and Hand-off Loops** | `workflow_dag_service.py` — manages multi-department task dependencies with an interactive SVG DAG, close-guard blocking premature closure with open tasks, and loop breaker alerting senior officers. Routes: `/tasks/{id}/init-burst-pipe`, `/tasks/{id}`, `/item/{task_id}/complete`, `/item/{task_id}/transfer`. | `/admin/graph`, `/admin/workflows` | [Screenshot](03_Demo/Screenshots/08_ext03_task_dag_graph.png) |
| **04** | **Field Verification and Anti-Spoofing** | `evidence_verify_service.py` & `storage_service.py` — checks photo metadata/EXIF and spoofing flags, stores/streams attachments via Cloudflare R2 (`boto3`). Raw evidence only; no AI vision verdicts. Routes: `/evidence/{id}/verify`, `/evidence/{id}`. | `/admin/evidence` | [Screenshot](03_Demo/Screenshots/09_ext04_evidence_verification.png) |
| **05** | **Silent Citizens and Idempotent Offline Retry** | Flags stalled draft citizens for follow-up reminders and accepts offline submissions keyed by `idempotency_key` to prevent duplicate tickets on retry. Routes: `/silent-citizens/scan`, `/offline/submit`. | `/admin/extensions` | Covered in `test_extensions.py` |
| **06** | **Recurring Hotspots** | Distinguishes sudden complaint bursts from chronic recurring zones with live scan statistics, case citations, and preventive inspection proposals. Routes: `/hotspots/analyze`, `/hotspots/propose-inspection`. | `/admin/hotspots` | [Screenshot](03_Demo/Screenshots/10_ext06_hotspots_map.png) |
| **07** | **Simulated Clock, Reopening and Escalations** | `escalation_service.py` — provides a time-travel SLA clock for evaluation, automatic reopening on citizen disputes, and multi-tier escalation timelines. Routes: `/clock`, `/clock/advance`, `/clock/reset`, `/escalations/{id}/dispute`, `/escalations/scan`, `/escalations/{id}/timeline`. | `/admin/escalations` | [Screenshot](03_Demo/Screenshots/11_ext07_clock_escalations.png) |
| **08** | **Multi-Authority Privacy Quorum (Bonus)** | Break-glass unmasking for identity-hiding sensitive cases requiring multi-authority approval with revocation and audit trail. Routes: `/privacy/requests`, `/privacy/{id}/request`, `/privacy/requests/{id}/approve`, `/revoke`. | `/admin/security` | [Screenshot](03_Demo/Screenshots/07_ext02_security_firewall.png) |

---

## End-to-End Workflow

1. **Draft intake** — Citizen submits voice or text (Web, Mobile, or WhatsApp). `IntakeAgent` extracts structured fields and asks for any missing slots.
2. **Citizen confirmation** — Draft is saved to `grievance_drafts` and never submitted until the citizen explicitly confirms.
3. **Semantic triage** — Grievance text is embedded (`768-dim`), matched against historical precedents via `pgvector`, checked for geo-temporal duplicates, evaluated by `PolicyGate`, and scored for SLA breach risk.
4. **Branch** — Sensitive, identity-hiding, low-confidence, missing-taluka, or duplicate cases pause at `hitl_gate` (`interrupt()`). Routine safe cases route to the least-loaded approved officer in the policy-selected department, generate a simulated work order, send notifications, and log an `AI_SYSTEM` audit entry.
5. **Resolution and dispute loop** — Citizen confirms or disputes the resolution; disputing automatically reopens the ticket and updates the escalation timeline.

For full implementation walkthrough, see [`02_Documentation/MASTER_SYSTEM_GUIDE.md`](02_Documentation/MASTER_SYSTEM_GUIDE.md).

---

## Technology Stack

- **Web frontend:** Next.js 15, React, TypeScript, Tailwind CSS
- **Mobile client:** Flutter / Dart (`01_Source_Code/Other_Files/Mobile`)
- **Backend API:** FastAPI, Python 3.12+ (tested on 3.14), SQLAlchemy 2.0, Pydantic v2, APScheduler, SlowAPI, `boto3`
- **AI core:** LangGraph, LangChain Core, Groq (`openai/gpt-oss-120b`, `whisper-large-v3`), `l3cube-pune/indic-sentence-similarity-sbert` (`768-dim`)
- **Database:** PostgreSQL 16 + `pgvector` (HNSW cosine index), Alembic migrations `0001`–`0009`
- **Observability & storage:** Langfuse Cloud (2-layer PII masking), Cloudflare R2
- **Auth & messaging:** JWT, Google OAuth 2.0, Meta WhatsApp Cloud API (opt-in), SMTP password recovery (opt-in)

---

## Repository Structure

```text
TeamSamay/
├── 01_Source_Code/
│   ├── Frontend/web-dashboard/     # Next.js 15 web application
│   ├── Backend/backend/            # FastAPI server, services, Extensions 01–08, tests, bundled CSVs
│   ├── Database/database/          # SQLAlchemy schema, Alembic migrations (0001–0009), seed runner
│   └── Other_Files/
│       ├── ai-core/                # Standalone LangGraph + Groq + Indic SBERT + Langfuse engine
│       ├── Mobile/                 # Flutter mobile app (samadhan-mobile)
│       ├── infrastructure/         # docker-compose.yml, init-pgvector.sql, .env.example
│       ├── scripts/                # PowerShell automation and evaluation scripts
│       ├── docs_source/            # Architecture, ER diagram, and API contract references
│       └── render.yaml             # Render production deployment blueprint
├── 02_Documentation/
│   ├── MASTER_SYSTEM_GUIDE.md      # Deep dive: DB, pgvector, 6 agents, and Extensions 01–08
│   ├── README.md                   # Documentation index
│   ├── Project_Overview.pdf        # Illustrated technical overview
│   └── Architecture_Diagram.png    # Exported architecture diagram
├── 03_Demo/
│   ├── Screenshots/                # 19 real implementation captures + inventory
│   └── gallery/index.html          # Standalone interactive sidebar & auto-slide viewer
├── 04_Test_Cases/
│   ├── Test_Cases.pdf              # Registry of all 74 real pytest tests + chart
│   └── Sample_Test_Data/           # Policy V2–V4, invalid_V3, unseen eval JSON, mock dataset
├── 05_Presentation/
│   └── Project_Presentation.pptx   # 10-slide evaluation deck
└── 06_Setup_Instructions/
    ├── Installation_Guide.md       # Complete local & deployment setup guide
    ├── Requirements.txt            # Combined Python dependencies
    └── Environment_Configuration.md# Environment variable reference (no secrets)
```

---

## Setup and Installation

### Prerequisites

- Docker Desktop (PostgreSQL 16 + `pgvector`), or a Neon Postgres database with `pgvector`
- Python 3.12+ (tested on 3.14)
- Node.js 20+
- Flutter SDK 3.24+ (optional, for the mobile client)

### 1. Clone and configure environment

```powershell
git clone https://github.com/Samay-AI-Verse/TeamSamay.git
cd TeamSamay

Copy-Item "01_Source_Code\Other_Files\infrastructure\.env.example" "01_Source_Code\Other_Files\infrastructure\.env"
```

Fill in `DATABASE_URL`, `SYNC_DATABASE_URL`, `CHECKPOINTER_DATABASE_URL`, `JWT_SECRET_KEY`, and `GROQ_API_KEY`. Never commit `.env` files.

### 2. Start PostgreSQL 16 with `pgvector`

```powershell
docker compose -f "01_Source_Code\Other_Files\infrastructure\docker-compose.yml" up -d postgres
```

If port `5432` is already occupied locally, set `POSTGRES_PORT=5434` and update the port in the database URLs.

### 3. Install dependencies, migrate, and seed

```powershell
python -m venv .venv
.\.venv\Scripts\Activate.ps1

pip install -e "01_Source_Code\Other_Files\ai-core"
pip install -r "01_Source_Code\Backend\backend\requirements.txt"

Set-Location "01_Source_Code\Database\database"
alembic upgrade head
python -m database.seeds.run_seed
```

### 4. Start services

```powershell
# Backend API (:8000, Swagger UI at /docs)
Set-Location "01_Source_Code\Backend\backend"
uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload

# Standalone AI Core (:8001, optional)
Set-Location "01_Source_Code\Other_Files\ai-core"
python main.py

# Web Dashboard (:3000)
Set-Location "01_Source_Code\Frontend\web-dashboard"
npm install
npm run dev

# Flutter Mobile Client (optional)
Set-Location "01_Source_Code\Other_Files\Mobile"
flutter pub get
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1
```

### Environment configuration

All variables are documented with safe placeholders in [`06_Setup_Instructions/Environment_Configuration.md`](06_Setup_Instructions/Environment_Configuration.md).

- **Required (core & live AI):** `APP_ENV`, `ENABLE_DEMO_AUTH`, `ALLOW_REAL_EXTERNAL_DISPATCH=false`, `DATABASE_URL`, `DATABASE_URL_UNPOOLED`, `SYNC_DATABASE_URL`, `CHECKPOINTER_DATABASE_URL`, `JWT_SECRET_KEY`, `JWT_ALGORITHM=HS256`, `ACCESS_TOKEN_EXPIRE_MINUTES=480`, `GROQ_API_KEY`, `GROQ_LLM_MODEL=openai/gpt-oss-120b`, `GROQ_STT_MODEL=whisper-large-v3`, `EMBEDDING_MODEL=l3cube-pune/indic-sentence-similarity-sbert`, `EMBEDDING_DIM=768`, `NEXT_PUBLIC_API_URL`.
- **Policy thresholds (defaults set):** `AI_CONFIDENCE_THRESHOLD=0.80`, `RAG_MIN_SIMILARITY=0.75`, `DUPLICATE_SIMILARITY_THRESHOLD=0.85`, `DUPLICATE_TIME_WINDOW_DAYS=14`.
- **Optional external integrations:** `LANGFUSE_PUBLIC_KEY`, `LANGFUSE_SECRET_KEY`, `LANGFUSE_HOST`, `R2_ACCOUNT_ID`, `R2_ACCESS_KEY_ID`, `R2_SECRET_ACCESS_KEY`, `R2_BUCKET_NAME`, `GOOGLE_CLIENT_ID`, `GOOGLE_CLIENT_SECRET`, `SMTP_*`, `WHATSAPP_*`.

---

## Testing and Sample Datasets

```powershell
# Run all 74 real automated pytest tests
pytest "01_Source_Code\Other_Files\ai-core\tests" "01_Source_Code\Backend\backend\tests" -v

# Web dashboard typecheck and production build
npm --prefix "01_Source_Code\Frontend\web-dashboard" run typecheck
npm --prefix "01_Source_Code\Frontend\web-dashboard" run build
```

- **Test registry:** [`04_Test_Cases/Test_Cases.pdf`](04_Test_Cases/Test_Cases.pdf) lists all 74 executable pytest functions across 8 files (`test_backend_api.py`, `test_communications.py`, `test_extensions.py`, `test_google_auth.py`, `test_password_reset.py`, `test_langgraph_workflow.py`, `test_policy_and_security.py`, `test_semantic_upgrade.py`).
- **Sample datasets (`04_Test_Cases/Sample_Test_Data/`):**
  - `HackFusion_Policy_Updates/V2, V3, V4/` — Valid policy packs and `policy_cases.csv` for Ext 01 batch evaluation.
  - `HackFusion_Policy_Updates/invalid_V3/` — Negative fixtures (`duplicate_id.csv`, `unknown_department.csv`, `unknown_field.csv`, `unsafe_closure.csv`).
  - `eval/unseen_multilingual_eval.json` & `run_eval.py` — Unseen Marathi, Hindi, Hinglish, and English evaluation scenarios.
  - `raw_mock_dataset/` — `grievance_category_master.csv` (30 categories), `department_directory.csv` (20 departments), and `mock_grievance_history.csv` (800 historical records).

---

## Incomplete Features and External Credentials

- **LLM intake & Whisper STT** — Requires `GROQ_API_KEY`. Automated unit tests run against deterministic fakes when offline.
- **Langfuse Cloud traces** — Requires `LANGFUSE_PUBLIC_KEY` and `LANGFUSE_SECRET_KEY`. Local `audit_logs` always record `AI_SYSTEM` actions regardless of Langfuse configuration.
- **Cloudflare R2 storage** — Requires `R2_*` credentials. Falls back to local `uploads/` storage when unconfigured.
- **Meta WhatsApp Cloud API** — Implemented as opt-in. Real delivery requires `WHATSAPP_*` tokens, approved Meta templates, and a public HTTPS webhook; in-app notifications continue without it.
- **SMTP password recovery** — Requires `SMTP_HOST`, `SMTP_USERNAME`, and `SMTP_PASSWORD`. Returns HTTP `503` when SMTP is blank.
- **Google OAuth 2.0** — Optional (`GOOGLE_CLIENT_ID`, `GOOGLE_CLIENT_SECRET`). Standard email/password auth remains available.
- **External department dispatch** — Intentionally simulated (`ALLOW_REAL_EXTERNAL_DISPATCH=false`) so work orders remain safely marked `SIMULATED_SENT` (`is_real_contact=false`).
- **AI image vision verdict** — Intentionally omitted as a responsible-AI choice; citizen photos are stored purely as raw officer evidence.

---

## Submission Information

- **Event:** HackFusion 4.0
- **Team:** TeamSamay
- **Stated submission deadline:** **31 December 2026, 10:00 AM IST** (per prominent deadline heading in the supplied submission instructions)
- **GitHub repository:** https://github.com/Samay-AI-Verse/TeamSamay
- **Live web frontend:** https://hackfusion-4.vercel.app/
- **Live backend API:** https://hackfusion-4.onrender.com/
- **Submission form:** https://forms.gle/a76dW7s59TbABTX4A
- **Required structure:** `01_Source_Code`, `02_Documentation`, `03_Demo`, `04_Test_Cases`, `05_Presentation`, `06_Setup_Instructions` — all present with actual source code, tests, documentation, and real captures.
