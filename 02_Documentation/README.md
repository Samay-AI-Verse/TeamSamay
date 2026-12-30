# SamadhanSetu — TeamSamay (HackFusion 4.0)

> **Agentic AI Grievance Redressal Platform** — Transforming traditional submit-and-wait civic portals into an autonomous, multilingual, policy-enforced, and fully observable redressal ecosystem.

**Team:** TeamSamay  
**Repository:** https://github.com/Samay-AI-Verse/hackfusion-4.git  
**Tech Stack:** Next.js 15 · FastAPI · LangGraph · Groq (`openai/gpt-oss-120b` + `whisper-large-v3`) · PostgreSQL 16 + `pgvector` (`768-dim` Indic SBERT) · Flutter/Dart · Langfuse · Cloudflare R2 · Meta WhatsApp Cloud API

![SamadhanSetu Architecture](../02_Documentation/Architecture_Diagram.png)

---

## 1. Problem & Solution Overview

Traditional civic grievance portals suffer from rigid forms, language barriers, siloed departments, silent duplicate drops, and reactive SLA handling. **SamadhanSetu** replaces that with:

1. **Multilingual Voice & Text Intake** — Understands **Marathi, Hindi, Hinglish, and English** via Groq `whisper-large-v3` STT + guardrailed `openai/gpt-oss-120b` multi-turn clarification.
2. **Deterministic Policy Enforcement** — Enforces the **Grievance Category Master** in Python (`sensitive`, `identity_hiding`, `auto_resolution_allowed`, `confidence >= 0.80`). **Sensitive cases are never auto-closed.**
3. **Vector RAG Case Memory** — Local `l3cube-pune/indic-sentence-similarity-sbert` (`768-dim`) + `pgvector` HNSW cosine search over historical resolutions.
4. **Geo-Temporal Duplicate Clustering** — Groups related incidents (cosine `>= 0.85` + same taluka + `14-day` window) while keeping **every citizen's unique `GRV-...` tracking code** (zero silent drops).
5. **Predictive SLA Intelligence** — Computes deadline breach risks from historical durations and backlog, raising pre-emptive escalation alerts.
6. **Autonomous Actions + Human-in-the-Loop (HITL)** — LangGraph `interrupt()` pauses sensitive/uncertain/duplicate cases; approved/safe cases execute idempotent assignments, work orders, notifications, and `AI_SYSTEM` audit logs.
7. **Full Observability** — Two-layer PII redaction (`pii_redactor.py` + `mask_otel_spans`) before traces reach **Langfuse Cloud**.

---

## 2. Submission Folder Structure

```text
TeamSamay/
├── 01_Source_Code/
│   ├── Frontend/web-dashboard/     # Next.js 15 TypeScript web app (Citizen, Officer, Department, Admin)
│   ├── Backend/backend/            # FastAPI REST API, RBAC, APScheduler, Extensions 01–08, tests
│   ├── Database/database/          # SQLAlchemy 2.0 schema, Alembic migrations (0001–0009), seed runner
│   └── Other_Files/
│       ├── ai-core/                # Independent LangGraph + Groq + Indic SBERT + Langfuse engine
│       ├── Mobile/                 # Flutter/Dart citizen & officer mobile app (samadhan-mobile)
│       ├── infrastructure/         # Docker Compose, init-pgvector.sql, .env.example
│       ├── scripts/                # PowerShell automation & evaluation scripts
│       ├── docs_source/            # Original architecture, ER diagram & API contract markdown docs
│       └── render.yaml             # Render production deployment blueprint
├── 02_Documentation/
│   ├── README.md                   # This complete project guide
│   ├── Project_Overview.pdf        # Illustrated overview, architecture, extensions & metrics
│   └── Architecture_Diagram.png    # High-resolution system & LangGraph pipeline diagram
├── 03_Demo/
│   └── Screenshots/                # Manual UI & observability screenshots (see README_SCREENSHOTS.md)
├── 04_Test_Cases/
│   ├── Test_Cases.pdf              # Real unit, integration, security & extension test cases
│   └── Sample_Test_Data/           # Policy V2/V3/V4/invalid_V3 CSVs, unseen eval JSON, mock dataset
├── 05_Presentation/
│   └── Project_Presentation.pptx   # HackFusion 4.0 slide deck with architecture & extension visuals
└── 06_Setup_Instructions/
    ├── Installation_Guide.md       # Step-by-step local & Docker setup
    ├── Requirements.txt            # Combined Python backend + AI core dependencies
    └── Environment_Configuration.md# Complete env var reference (no secrets committed)
```

---

## 3. All 7 HackFusion 4.0 Extensions (+ Bonus Ext 08)

Every extension is implemented end-to-end with **database tables (migration `0009_extensions`)**, **FastAPI endpoints (`/api/v1/extensions/*`)**, **Admin UI pages**, and **automated pytest coverage**:

| Ext | Name | Key Backend Service & Routes | Admin UI Route | What It Demonstrates |
| :---: | :--- | :--- | :--- | :--- |
| **01** | **Live Policy & Schema Changes** | `policy_engine_service.py` · `/policy/status`, `/preview/{ver}`, `/activate/{ver}`, `/rollback/{ver}`, `/test-invalid/{file}`, `/batch-eval/{ver}` | `/admin/policies` | Hot-swaps policy packs `V1 → V2 → V3 → V4`, rejects `invalid_V3` (`duplicate_id`, `unknown_department`, `unknown_field`, `unsafe_closure`), bulk-notifies affected departments, supports rollback |
| **02** | **Adversarial Inputs & Prompt Injection Firewall** | `security_guard_service.py` · `/security/inspect`, `/security/events` | `/admin/security` | Blocks prompt injection, instruction override & sensitive leaks; masks PII; persists auditable `security_events` |
| **03** | **Department Dependencies & Hand-off Loops** | `workflow_dag_service.py` · `/tasks/{id}/init-burst-pipe`, `/tasks/{id}`, `/item/{task_id}/complete`, `/item/{task_id}/transfer` | `/admin/workflows`, `/admin/graph` | Multi-department Task DAG with interactive n8n-style curved SVG canvas, close-guard blocking premature closure, and loop breaker alerting senior officers on repeated transfers |
| **04** | **Field Verification & Anti-Spoofing** | `evidence_verify_service.py`, `storage_service.py` · `/evidence/{id}/verify`, `/evidence/{id}` | `/admin/evidence` | Checks photo evidence metadata/EXIF & spoofing signals, flags missing metadata, stores/streams real photos via Cloudflare R2 |
| **05** | **Silent Citizens & Idempotent Offline Retry** | `/silent-citizens/scan`, `/offline/submit` | `/admin/extensions` | Detects stalled/silent draft citizens for follow-up reminders; supports idempotent offline grievance sync using `idempotency_key` |
| **06** | **Recurring Hotspots (Burst vs Chronic)** | `/hotspots/analyze`, `/hotspots/propose-inspection` | `/admin/hotspots` | Distinguishes sudden bursts from chronic recurring zones with live scan stats, case citations & preventive inspection proposals |
| **07** | **Simulated Clock, Reopening & Escalations** | `escalation_service.py` · `/clock`, `/clock/advance`, `/clock/reset`, `/escalations/{id}/dispute`, `/escalations/scan`, `/escalations/{id}/timeline` | `/admin/escalations` | Time-travel SLA clock for live evaluation, citizen dispute auto-reopening, multi-tier escalation timelines |
| **08** | **Multi-Authority Privacy Quorum *(Bonus)*** | `/privacy/requests`, `/privacy/{id}/request`, `/privacy/requests/{req_id}/approve`, `/revoke` | `/admin/security` | Break-glass unmasking of `identity_hiding` sensitive complaints requires multi-authority quorum approval and supports revocation |

---

## 4. Platform Modules & User Roles

- **Citizen Portal (`/citizen`, `/citizen/submit`, `/track/[code]`):** Conversational AI intake (voice/text), photo evidence upload, complaint tracking, resolution confirmation/dispute.
- **Department Manager (`/department`):** Manages department queue, approves officer accounts, monitors escalations.
- **Officer Workbench (`/officer/queue`, `/officer/grievances/[id]`):** Multi-department assignment, Task DAG progress, RAG precedents, evidence view, WhatsApp action buttons, resolution submission.
- **Admin Command Center (`/admin/*`):** Clickable District Breakdown & Sensitive cards, Policy Manager, Security Firewall, Task DAG & Graph, Hotspots, Evidence, Escalations, Connectivity, Official Access Approvals, Audit Logs.
- **Flutter Mobile App (`01_Source_Code/Other_Files/Mobile/`):** Native citizen & officer app with voice assistant, chat assistant, location picker, photo strip, offline/demo store, multilingual strings (`ui_strings.dart`), and Google Sign-In.

---

## 5. Key API Endpoints

Base URL (local): `http://localhost:8000/api/v1` · Swagger UI: `http://localhost:8000/docs`

- **Auth & Access:** `/auth/register`, `/auth/register-official`, `/auth/login`, `/auth/google/mobile`, `/auth/me`, `/auth/department-requests`, `/auth/officer-requests`
- **Catalog:** `/categories`, `/departments`
- **Grievances:** `/grievances/intake-draft`, `/grievances/attachments`, `/grievances`, `/grievances/my`, `/grievances/track/{code}`, `/grievances/{id}/feedback`, `/grievances/{id}/assign`, `/grievances/{id}/status`, `/grievances/history/search`
- **HITL & SLA:** `/approvals/pending`, `/approvals/{id}/decide`, `/work-orders`, `/sla/alerts`, `/sla/scan`, `/analytics/overview`, `/audit-logs`
- **Extensions 01–08:** `/extensions/*` (see Section 3 above)
- **Standalone AI Core (`:8001`):** `GET /health`, `POST /api/ai/extract-draft`, `POST /api/ai/triage`, `POST /api/ai/resume`

---

## 6. Incomplete Features & External Credentials Required

Per HackFusion 4.0 guidelines, we explicitly disclose features requiring external credentials or optional configuration:

| Feature | Status | Required External Credential / Service | Fallback When Unconfigured |
| :--- | :--- | :--- | :--- |
| **LLM Intake & Whisper STT** | Working with key | `GROQ_API_KEY` | Degrades gracefully; offline/unit tests use deterministic fakes |
| **Trace Observability** | Working with key | `LANGFUSE_PUBLIC_KEY`, `LANGFUSE_SECRET_KEY` | Local audit logs (`audit_logs` table) still record every `AI_SYSTEM` step |
| **PostgreSQL + `pgvector`** | Working | Local Docker Postgres or Neon `DATABASE_URL` | Required to start API |
| **Photo Attachment Storage** | Working with R2 | Cloudflare R2 (`R2_*` env vars) | Falls back to local disk storage (`uploads/`) |
| **WhatsApp Cloud API** | Implemented (opt-in) | Meta `WHATSAPP_*` tokens + approved templates + public HTTPS webhook | Real delivery stays disabled; in-app notifications still fire |
| **Email / Password Reset** | Implemented (opt-in) | `SMTP_HOST`, `SMTP_USERNAME`, `SMTP_PASSWORD` | Password-reset endpoint returns HTTP `503` when SMTP is blank |
| **Google OAuth Sign-In** | Implemented (opt-in) | `GOOGLE_CLIENT_ID`, `GOOGLE_CLIENT_SECRET` | Standard email/password login remains available |
| **External Dept. Dispatch** | Simulated by design | `ALLOW_REAL_EXTERNAL_DISPATCH=false` | Safe `SIMULATED_SENT` work-orders (`is_real_contact=false`) |
| **AI Image Vision Analysis** | Intentionally omitted | N/A | Photos are stored as raw officer evidence (anti-hallucination / responsible AI) |

---

## 7. Quick Start

See [Installation_Guide.md](../06_Setup_Instructions/Installation_Guide.md) and [Environment_Configuration.md](../06_Setup_Instructions/Environment_Configuration.md) for full details.

```powershell
# 1. Configure environment (never commit real secrets)
Copy-Item 01_Source_Code\Other_Files\infrastructure\.env.example 01_Source_Code\Other_Files\infrastructure\.env

# 2. Run pytest suite
.\01_Source_Code\Other_Files\ai-core\.venv\Scripts\pytest.exe `
  01_Source_Code\Other_Files\ai-core\tests `
  01_Source_Code\Backend\backend\tests -v

# 3. Web dashboard build check
npm --prefix 01_Source_Code\Frontend\web-dashboard run typecheck
npm --prefix 01_Source_Code\Frontend\web-dashboard run build
```

---

## 8. Git History Note

This `TeamSamay` repository preserves the **complete real commit history (163 commits)** from `samadhan-setu` (`develop` branch), reorganized using `git mv` into the HackFusion 4.0 required submission structure.
