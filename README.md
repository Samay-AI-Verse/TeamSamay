<div align="center">

# SamadhanSetu — TeamSamay

### Agentic AI Grievance Redressal Platform • **HackFusion 4.0**

Transforming traditional submit-and-wait civic portals into an **autonomous, multilingual, policy-enforced, and fully observable** redressal ecosystem — across **Web, Flutter Mobile, and WhatsApp**.

<p>
  <img alt="Next.js 15" src="https://img.shields.io/badge/Frontend-Next.js%2015-000000?style=flat-square&logo=next.js" />
  <img alt="FastAPI" src="https://img.shields.io/badge/Backend-FastAPI-009688?style=flat-square&logo=fastapi" />
  <img alt="LangGraph" src="https://img.shields.io/badge/AI%20Core-LangGraph%20%2B%20Groq-2563EB?style=flat-square" />
  <img alt="pgvector" src="https://img.shields.io/badge/Vector%20DB-PostgreSQL%2016%20%2B%20pgvector(768)-336791?style=flat-square&logo=postgresql" />
  <img alt="Flutter" src="https://img.shields.io/badge/Mobile-Flutter%20%2F%20Dart-02569B?style=flat-square&logo=flutter" />
  <img alt="Langfuse" src="https://img.shields.io/badge/Observability-Langfuse%20Cloud-E11D48?style=flat-square" />
  <img alt="Tests" src="https://img.shields.io/badge/Pytest-74%20Real%20Tests-16A34A?style=flat-square" />
</p>

**[Architecture](#-system-architecture)** •
**[Live Screenshots Tour](#-visual-demo-gallery-19-real-screenshots)** •
**[6 Core Agents](#-the-6-core-agentic-capabilities)** •
**[All 7+1 Extensions](#-hackfusion-40-extensions-0108)** •
**[How It Works](#-how-it-works-end-to-end)** •
**[How to Run](#-how-to-run-locally)** •
**[Env Vars](#-environment-variables)** •
**[Disclosures](#-incomplete-features--external-credentials)**

</div>

---

## 📌 Executive Overview

Traditional civic grievance portals fail citizens because of rigid text-only forms, language barriers, siloed departments, silent duplicate drops, and reactive SLA handling. **SamadhanSetu** solves this end-to-end:

- **Multilingual Voice & Text Intake:** Citizens complain naturally in **Marathi, Hindi, Hinglish, or English** via Web, Flutter Mobile, or opt-in WhatsApp.
- **Deterministic Safety & Policy Gate:** Enforces the **Grievance Category Master** in pure Python — **sensitive and identity-hiding cases are NEVER auto-closed**.
- **Local Vector RAG Case Memory:** `l3cube-pune/indic-sentence-similarity-sbert` (`768-dim`) + **PostgreSQL `pgvector` HNSW** index retrieves historical precedents at zero API cost.
- **No Silent Duplicate Drops:** Clusters related complaints (cosine `>= 0.85` + same `taluka` + `14-day` window) while keeping **every citizen's unique `GRV-...` tracking code**.
- **Predictive SLA Escalation:** Spots delay risks before deadlines breach and escalates proactively.
- **Full Observability:** Two-layer PII redaction (`pii_redactor.py` + `mask_otel_spans`) before traces reach **Langfuse Cloud**, plus mandatory `AI_SYSTEM` audit logging on every action.

> **Real Engineering History:** This repository preserves the **complete git commit history (`164` real commits)** from `samadhan-setu` (`develop` branch), reorganized using `git mv` (`100%` rename tracking intact) into the required HackFusion 4.0 `TeamSamay/` submission structure.

---

## 🗂 Submission Folder Structure

```text
TeamSamay/
├── 01_Source_Code/
│   ├── Frontend/web-dashboard/     # Next.js 15 TypeScript web app (Citizen, Officer, Dept, Admin)
│   ├── Backend/backend/            # FastAPI REST API, RBAC, APScheduler, Extensions 01–08, tests
│   ├── Database/database/          # SQLAlchemy 2.0 schema, Alembic migrations (0001–0009), seed
│   └── Other_Files/
│       ├── ai-core/                # Independent LangGraph + Groq + Indic SBERT + Langfuse engine
│       ├── Mobile/                 # Flutter / Dart mobile app (samadhan-mobile)
│       ├── infrastructure/         # Docker Compose, init-pgvector.sql, .env.example
│       ├── scripts/                # PowerShell automation & evaluation scripts
│       ├── docs_source/            # Architecture, ER diagram & API contract markdown docs
│       └── render.yaml             # Production Render Blueprint
├── 02_Documentation/
│   ├── MASTER_SYSTEM_GUIDE.md      # All-in-one DB + pgvector + Agents + Extensions deep guide
│   ├── README.md                   # Complete documentation mirror
│   ├── Project_Overview.pdf        # Illustrated PDF with architecture & footprint charts
│   └── Architecture_Diagram.png    # High-resolution exported architecture diagram
├── 03_Demo/
│   └── Screenshots/                # 19 real screenshots (Web, Admin, Ext 01–08, Langfuse, Mobile, WhatsApp)
├── 04_Test_Cases/
│   ├── Test_Cases.pdf              # Registry of all 74 real pytest cases + distribution chart
│   └── Sample_Test_Data/           # Policy V2/V3/V4/invalid_V3 CSVs, unseen eval JSON, mock dataset
├── 05_Presentation/
│   └── Project_Presentation.pptx   # 10-slide HackFusion 4.0 presentation deck
└── 06_Setup_Instructions/
    ├── Installation_Guide.md       # Step-by-step setup guide
    ├── Requirements.txt            # Combined Python dependencies (Backend + AI Core)
    └── Environment_Configuration.md# Complete environment variable reference (no secrets)
```

---

## 🏗 System Architecture

GitHub renders the diagram below natively in both light and dark themes.

```mermaid
flowchart TB
    subgraph Clients["1. Client & Channel Layer"]
        Web["🌐 Web Dashboard\n(Next.js 15 • Citizen / Officer / Admin)"]
        Mob["📱 Flutter Mobile App\n(Voice • Chat • Offline • Google Auth)"]
        WA["💬 Meta WhatsApp Cloud API\n(Opt-in • Templates • ACCEPT/ACK)"]
    end

    subgraph Backend["2. FastAPI Backend & Governance Layer (:8000)"]
        Auth["Auth & 2-Level Official RBAC\n(JWT + Google OAuth)"]
        CoreAPI["Grievances, HITL, SLA & Audits\n(/api/v1/*)"]
        ExtAPI["HackFusion Extensions 01–08\n(Policy • Firewall • DAG • Evidence\nOffline • Hotspots • Clock • Quorum)"]
    end

    subgraph AICore["3. Independent AI Core — LangGraph (:8001, zero backend imports)"]
        N1["1. IntakeAgent\nWhisper V3 + gpt-oss-120b\n(MR / HI / Hinglish / EN)"]
        N2["2. RAG Case Memory\nIndic SBERT 768-dim\npgvector HNSW Top-k"]
        N3["3. Duplicate Cluster\nCosine ≥ 0.85\nSame Taluka • 14 Days"]
        N4["4. PolicyGate\nCategory Master\nSensitive Check • Conf ≥ 0.80"]
        N5["5. Predictive SLA\nHist. Duration vs SLA\nPre-emptive Alerts"]
        N6["6. HITL / Action\ninterrupt() Pause OR\nIdempotent Assign & Audit"]
        N1 --> N2 --> N3 --> N4 --> N5 --> N6
    end

    subgraph Data["4. Data, Inference, Storage & Observability"]
        PG[("PostgreSQL 16 + pgvector\nMigrations 0001–0009\nHNSW + PostgresSaver")]
        Groq["Groq Inference API\ngpt-oss-120b + whisper-large-v3"]
        R2["Cloudflare R2 Storage\nRaw Photo Evidence + EXIF"]
        LF["Langfuse Cloud\n2-Layer PII Redaction\nLive CoT Traces"]
    end

    Web -->|"REST / JWT"| Backend
    Mob -->|"REST / JWT"| Backend
    WA -->|"Signed HMAC Webhook"| ExtAPI
    Backend -->|"Protocol Ports (contracts.py)"| AICore
    N2 --> PG
    N6 --> PG
    N1 --> Groq
    ExtAPI --> R2
    AICore -->|"mask_otel_spans"| LF
```

<details>
<summary><b>🖼 View High-Resolution Exported Diagram (<code>Architecture_Diagram.png</code>)</b></summary>
<br/>
<p align="center">
  <img src="02_Documentation/Architecture_Diagram.png" alt="SamadhanSetu Architecture Diagram" width="100%" />
</p>
</details>

---

## 📸 Visual Demo Gallery (19 Real Screenshots)

> Click any thumbnail to inspect the full-resolution screenshot. Organized cleanly by workflow so evaluators can scan everything in seconds.

### 1. Landing, Auth & Multilingual Citizen AI Chat Intake
<table>
  <tr>
    <td width="50%" align="center">
      <a href="03_Demo/Screenshots/01_landing_or_login.png"><img src="03_Demo/Screenshots/01_landing_or_login.png" alt="Landing and Login" width="100%" /></a><br/>
      <sub><b>01. Landing / Login Portal</b> — Citizen, Official & Google Sign-In</sub>
    </td>
    <td width="50%" align="center">
      <a href="03_Demo/Screenshots/02_citizen_ai_chat_intake.png"><img src="03_Demo/Screenshots/02_citizen_ai_chat_intake.png" alt="Citizen AI Chat Intake 1" width="100%" /></a><br/>
      <sub><b>02a. Citizen AI Chat Intake</b> — Multilingual conversational intake</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <a href="03_Demo/Screenshots/02_citizen_ai_chat_intake_02.png"><img src="03_Demo/Screenshots/02_citizen_ai_chat_intake_02.png" alt="Citizen AI Chat Intake 2" width="100%" /></a><br/>
      <sub><b>02b. Multi-Turn Slot Clarification</b> — Missing details & location capture</sub>
    </td>
    <td width="50%" align="center">
      <a href="03_Demo/Screenshots/02_citizen_ai_chat_intake_03.png"><img src="03_Demo/Screenshots/02_citizen_ai_chat_intake_03.png" alt="Citizen AI Chat Intake 3" width="100%" /></a><br/>
      <sub><b>02c. Confirmation Gate & Tracking</b> — Draft review before submission</sub>
    </td>
  </tr>
</table>

### 2. Sensitive Case HITL Pause & Duplicate Clustering (Zero Silent Drops)
<table>
  <tr>
    <td width="50%" align="center">
      <a href="03_Demo/Screenshots/04_sensitive_hitl_review.png"><img src="03_Demo/Screenshots/04_sensitive_hitl_review.png" alt="Sensitive Case HITL Review" width="100%" /></a><br/>
      <sub><b>04. Sensitive Case — HITL Review</b> — Paused for human review (never auto-closed)</sub>
    </td>
    <td width="50%" align="center">
      <a href="03_Demo/Screenshots/05_duplicate_cluster.png"><img src="03_Demo/Screenshots/05_duplicate_cluster.png" alt="Duplicate Clustering" width="100%" /></a><br/>
      <sub><b>05. Geo-Temporal Duplicate Clustering</b> — Grouped incident, unique GRV IDs preserved</sub>
    </td>
  </tr>
</table>

### 3. HackFusion 4.0 Extensions (Ext 01 – Ext 08)
<table>
  <tr>
    <td width="33.3%" align="center">
      <a href="03_Demo/Screenshots/06_ext01_policy_versions.png"><img src="03_Demo/Screenshots/06_ext01_policy_versions.png" alt="Ext 01 Policy Versions" width="100%" /></a><br/>
      <sub><b>Ext 01:</b> Live Policy V1–V4 &amp; Rollback</sub>
    </td>
    <td width="33.3%" align="center">
      <a href="03_Demo/Screenshots/07_ext02_security_firewall.png"><img src="03_Demo/Screenshots/07_ext02_security_firewall.png" alt="Ext 02 Security Firewall" width="100%" /></a><br/>
      <sub><b>Ext 02 &amp; 08:</b> Prompt Firewall &amp; Privacy Quorum</sub>
    </td>
    <td width="33.3%" align="center">
      <a href="03_Demo/Screenshots/08_ext03_task_dag_graph.png"><img src="03_Demo/Screenshots/08_ext03_task_dag_graph.png" alt="Ext 03 Task DAG Graph" width="100%" /></a><br/>
      <sub><b>Ext 03:</b> Multi-Dept SVG Task DAG</sub>
    </td>
  </tr>
  <tr>
    <td width="33.3%" align="center">
      <a href="03_Demo/Screenshots/09_ext04_evidence_verification.png"><img src="03_Demo/Screenshots/09_ext04_evidence_verification.png" alt="Ext 04 Evidence Verification" width="100%" /></a><br/>
      <sub><b>Ext 04:</b> Evidence Anti-Spoof &amp; R2</sub>
    </td>
    <td width="33.3%" align="center">
      <a href="03_Demo/Screenshots/10_ext06_hotspots_map.png"><img src="03_Demo/Screenshots/10_ext06_hotspots_map.png" alt="Ext 06 Hotspots Map" width="100%" /></a><br/>
      <sub><b>Ext 06:</b> Burst vs Chronic Hotspots</sub>
    </td>
    <td width="33.3%" align="center">
      <a href="03_Demo/Screenshots/11_ext07_clock_escalations.png"><img src="03_Demo/Screenshots/11_ext07_clock_escalations.png" alt="Ext 07 Clock Escalations" width="100%" /></a><br/>
      <sub><b>Ext 07:</b> Sim Clock &amp; Escalations</sub>
    </td>
  </tr>
</table>

### 4. Admin Command Center & Live Langfuse Observability
<table>
  <tr>
    <td width="33.3%" align="center">
      <a href="03_Demo/Screenshots/12_admin_dashboard.png"><img src="03_Demo/Screenshots/12_admin_dashboard.png" alt="Admin Dashboard 1" width="100%" /></a><br/>
      <sub><b>Admin Dashboard (Overview)</b> — Clickable District Breakdown &amp; Sensitive card</sub>
    </td>
    <td width="33.3%" align="center">
      <a href="03_Demo/Screenshots/12_admin_dashboard_02.png"><img src="03_Demo/Screenshots/12_admin_dashboard_02.png" alt="Admin Dashboard 2" width="100%" /></a><br/>
      <sub><b>Admin Dashboard (Operations)</b> — Dept analytics &amp; queue controls</sub>
    </td>
    <td width="33.3%" align="center">
      <a href="03_Demo/Screenshots/13_langfuse_trace.png"><img src="03_Demo/Screenshots/13_langfuse_trace.png" alt="Langfuse Live Trace" width="100%" /></a><br/>
      <sub><b>Langfuse Cloud Trace</b> — Live CoT trace with 2-layer PII redaction</sub>
    </td>
  </tr>
</table>

### 5. Flutter Mobile App & WhatsApp Bot Integration
<table>
  <tr>
    <td width="25%" align="center">
      <a href="03_Demo/Screenshots/14_mobile_app_home.png.jpeg"><img src="03_Demo/Screenshots/14_mobile_app_home.png.jpeg" alt="Mobile App Home" width="100%" /></a><br/>
      <sub><b>Mobile Home</b> — Flutter citizen portal</sub>
    </td>
    <td width="25%" align="center">
      <a href="03_Demo/Screenshots/14_mobile_app_home.png_02.jpeg"><img src="03_Demo/Screenshots/14_mobile_app_home.png_02.jpeg" alt="Mobile App View 2" width="100%" /></a><br/>
      <sub><b>Mobile Intake</b> — Voice / chat assistant</sub>
    </td>
    <td width="25%" align="center">
      <a href="03_Demo/Screenshots/14_WhatsApp_01.png_01.jpeg"><img src="03_Demo/Screenshots/14_WhatsApp_01.png_01.jpeg" alt="WhatsApp Bot 1" width="100%" /></a><br/>
      <sub><b>WhatsApp Bot (1)</b> — Citizen complaint flow</sub>
    </td>
    <td width="25%" align="center">
      <a href="03_Demo/Screenshots/14_WhatsApp_01.png_02.jpeg"><img src="03_Demo/Screenshots/14_WhatsApp_01.png_02.jpeg" alt="WhatsApp Bot 2" width="100%" /></a><br/>
      <sub><b>WhatsApp Bot (2)</b> — Officer alerts &amp; updates</sub>
    </td>
  </tr>
</table>

---

## ⚡ The 6 Core Agentic Capabilities

| # | Capability | Implementation | Execution Model |
| :---: | :--- | :--- | :--- |
| **01** | **Conversational Intake** | `whisper-large-v3` STT + `openai/gpt-oss-120b`; Marathi/Hindi/Hinglish/English; civic-scope guardrail (`OUT_OF_SCOPE` refusal); confirmation gate | 1 Groq LLM call/turn + optional STT |
| **02** | **Safety & Policy Gatekeeper** | Deterministic `PolicyGate` enforcing Category Master flags (`sensitive`, `identity_hiding`, `auto_resolution_allowed`, `confidence >= 0.80`) | **100% deterministic Python** (sensitive **never** auto-closes) |
| **03** | **Case Memory (RAG)** | Local `l3cube-pune/indic-sentence-similarity-sbert` (`768-dim`) + `pgvector` HNSW cosine similarity search | Local CPU embedding + SQL |
| **04** | **Duplicate Clustering** | Cosine `>= 0.85` + same `taluka` + `14-day` window; groups into `incident_clusters` while preserving unique `GRV-...` IDs | **Zero silent drops** |
| **05** | **Predictive SLA Intelligence** | Historical resolution durations vs configured SLA days + backlog scan for pre-emptive breach alerts | Deterministic arithmetic |
| **06** | **Autonomous Actions + HITL** | LangGraph `interrupt()` pauses high-risk cases; safe cases execute idempotent assign, mock work-order, notifications & `AI_SYSTEM` audit log | `PostgresSaver` checkpoints |

---

## 🧩 HackFusion 4.0 Extensions (01–08)

All **7 required extensions** plus **Bonus Extension 08** are implemented end-to-end with **Alembic migration `0009_extensions`**, **FastAPI routes (`/api/v1/extensions/*`)**, **Admin UI pages**, and **automated pytest tests**:

| Ext | Extension Name | Backend Service & Endpoints | Admin UI | Real Screenshot |
| :---: | :--- | :--- | :--- | :--- |
| **01** | **Live Policy & Schema Changes** | `policy_engine_service.py` · `/policy/status`, `/preview/{ver}`, `/activate/{ver}`, `/rollback/{ver}`, `/test-invalid/{file}`, `/batch-eval/{ver}` (hot-swaps `V1→V4`, rejects `invalid_V3`, bulk-notifies affected depts) | `/admin/policies` | [View](03_Demo/Screenshots/06_ext01_policy_versions.png) |
| **02** | **Adversarial Inputs & Prompt Injection Firewall** | `security_guard_service.py` · `/security/inspect`, `/security/events` (blocks injections, masks PII, persists audit events) | `/admin/security` | [View](03_Demo/Screenshots/07_ext02_security_firewall.png) |
| **03** | **Department Dependencies & Hand-off Loops** | `workflow_dag_service.py` · `/tasks/{id}/init-burst-pipe`, `/tasks/{id}`, `/item/{task_id}/complete`, `/item/{task_id}/transfer` (curved SVG DAG, close-guard, loop breaker) | `/admin/graph`, `/admin/workflows` | [View](03_Demo/Screenshots/08_ext03_task_dag_graph.png) |
| **04** | **Field Verification & Anti-Spoofing** | `evidence_verify_service.py`, `storage_service.py` · `/evidence/{id}/verify`, `/evidence/{id}` (EXIF/metadata verification + Cloudflare R2 streaming) | `/admin/evidence` | [View](03_Demo/Screenshots/09_ext04_evidence_verification.png) |
| **05** | **Silent Citizens & Idempotent Offline Retry** | `/silent-citizens/scan`, `/offline/submit` (detects stalled drafts; `idempotency_key` prevents duplicate retries) | `/admin/extensions` | Tested in `test_extensions.py` |
| **06** | **Recurring Hotspots (Burst vs Chronic)** | `/hotspots/analyze`, `/hotspots/propose-inspection` (separates bursts vs chronic zones with case citations & inspection proposal) | `/admin/hotspots` | [View](03_Demo/Screenshots/10_ext06_hotspots_map.png) |
| **07** | **Simulated Clock, Reopening & Escalations** | `escalation_service.py` · `/clock`, `/clock/advance`, `/clock/reset`, `/escalations/{id}/dispute`, `/escalations/scan`, `/timeline` | `/admin/escalations` | [View](03_Demo/Screenshots/11_ext07_clock_escalations.png) |
| **08** | **Multi-Authority Privacy Quorum *(Bonus)*** | `/privacy/requests`, `/privacy/{id}/request`, `/approve`, `/revoke` (break-glass unmasking requires multi-authority approval) | `/admin/security` | [View](03_Demo/Screenshots/07_ext02_security_firewall.png) |

---

## 🔄 How It Works (End-to-End)

1. **Phase A — Conversational Intake:** Citizen sends text/voice (Web, Flutter Mobile, or WhatsApp) → `IntakeAgent` extracts structured fields (category, description, taluka/locality, urgency, missing details) → displays confirmation card.
2. **Phase B — 6-Node LangGraph Triage:** On citizen confirmation, grievance is embedded (`768-dim` Indic SBERT) → `pgvector` HNSW retrieves top-k precedents → duplicate check (`>= 0.85`, same taluka, 14 days) → deterministic `PolicyGate` checks flags & confidence → `Predictive SLA` computes breach risk.
3. **Human-in-the-Loop vs Auto-Action:**
   - **Sensitive / Identity-Hiding / Low Confidence (`< 0.80`) / Duplicate / Degraded RAG** → LangGraph `interrupt()` pauses case at `Pending Human Review`.
   - **Routine & High-Confidence** → assigns dept & least-loaded officer, generates idempotent mock work-order (`SIMULATED_SENT`), dispatches notifications, logs `AI_SYSTEM` audit entry.
4. **Citizen Dispute Loop:** Citizen can confirm or dispute any resolution; a dispute automatically reopens the ticket and records escalation history.

Deep dive into DB schema, `pgvector` setup, migrations `0001–0009`, and every extension: **[02_Documentation/MASTER_SYSTEM_GUIDE.md](02_Documentation/MASTER_SYSTEM_GUIDE.md)**.

---

## 🛠 Technology Stack

| Layer | Technologies |
| :--- | :--- |
| **Frontend Web** | Next.js 15, React, TypeScript, Tailwind CSS |
| **Mobile App** | Flutter / Dart (`01_Source_Code/Other_Files/Mobile`) |
| **Backend API** | FastAPI, Python 3.12+, SQLAlchemy 2.0, Pydantic v2, APScheduler, SlowAPI, `boto3` |
| **AI Core** | LangGraph, LangChain Core, Groq (`openai/gpt-oss-120b`, `whisper-large-v3`), `l3cube-pune/indic-sentence-similarity-sbert` (`768-dim`) |
| **Database** | PostgreSQL 16 + `pgvector` (HNSW cosine index), Alembic migrations `0001–0009`, Neon Lakebase ready |
| **Observability & Storage** | Langfuse Cloud (2-layer PII redaction), Cloudflare R2 (S3-compatible evidence store) |
| **Messaging & Auth** | JWT, Google OAuth 2.0, Meta WhatsApp Cloud API (opt-in), SMTP password recovery (opt-in) |

---

## 🚀 How to Run Locally

### Prerequisites
- **Docker Desktop** (PostgreSQL 16 + `pgvector`, or use Neon Postgres)
- **Python 3.12+** (tested on 3.14)
- **Node.js 20+**
- **Flutter SDK 3.24+** *(optional, for Mobile App)*

### 1. Clone & Configure Environment
```powershell
git clone https://github.com/Samay-AI-Verse/TeamSamay.git
cd TeamSamay

# Copy safe template (NEVER commit real secrets)
Copy-Item "01_Source_Code\Other_Files\infrastructure\.env.example" "01_Source_Code\Other_Files\infrastructure\.env"
```
Fill `DATABASE_URL`, `SYNC_DATABASE_URL`, `CHECKPOINTER_DATABASE_URL`, `JWT_SECRET_KEY`, and `GROQ_API_KEY` inside `.env`.

### 2. Start PostgreSQL 16 + `pgvector`
```powershell
docker compose -f "01_Source_Code\Other_Files\infrastructure\docker-compose.yml" up -d postgres
```
*(If port `5432` is already used locally, set `POSTGRES_PORT=5434` and update the DB URLs.)*

### 3. Install Python Dependencies & Migrate DB
```powershell
python -m venv .venv
.\.venv\Scripts\Activate.ps1

pip install -e "01_Source_Code\Other_Files\ai-core"
pip install -r "01_Source_Code\Backend\backend\requirements.txt"

Set-Location "01_Source_Code\Database\database"
alembic upgrade head
python -m database.seeds.run_seed
```

### 4. Start Services
```powershell
# Terminal 1 — FastAPI Backend (:8000 · Swagger: /docs)
Set-Location "01_Source_Code\Backend\backend"
uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload

# Terminal 2 — Standalone AI Core (:8001, optional)
Set-Location "01_Source_Code\Other_Files\ai-core"
python main.py

# Terminal 3 — Next.js 15 Web Dashboard (:3000)
Set-Location "01_Source_Code\Frontend\web-dashboard"
npm install
npm run dev

# Terminal 4 — Flutter Mobile App (optional)
Set-Location "01_Source_Code\Other_Files\Mobile"
flutter pub get
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1
```

### 5. Run Tests & Build Checks
```powershell
# Run all 74 real automated pytest tests
pytest "01_Source_Code\Other_Files\ai-core\tests" "01_Source_Code\Backend\backend\tests" -v

# Web Dashboard typecheck & build
npm --prefix "01_Source_Code\Frontend\web-dashboard" run typecheck
npm --prefix "01_Source_Code\Frontend\web-dashboard" run build
```

Full setup reference: **[06_Setup_Instructions/Installation_Guide.md](06_Setup_Instructions/Installation_Guide.md)** · **[Requirements.txt](06_Setup_Instructions/Requirements.txt)**.

---

## 🔐 Environment Variables

No `.env` or secret files are committed anywhere in this repository. Complete reference: **[06_Setup_Instructions/Environment_Configuration.md](06_Setup_Instructions/Environment_Configuration.md)**.

| Group | Key Variables | Required? |
| :--- | :--- | :---: |
| **Runtime & Safety** | `APP_ENV`, `ENABLE_DEMO_AUTH`, `ALLOW_REAL_EXTERNAL_DISPATCH=false`, `CORS_ORIGINS` | Yes |
| **PostgreSQL + `pgvector`** | `DATABASE_URL`, `DATABASE_URL_UNPOOLED`, `SYNC_DATABASE_URL`, `CHECKPOINTER_DATABASE_URL` | Yes |
| **Auth** | `JWT_SECRET_KEY`, `JWT_ALGORITHM=HS256`, `ACCESS_TOKEN_EXPIRE_MINUTES=480` | Yes |
| **Groq AI & Embeddings** | `GROQ_API_KEY`, `GROQ_LLM_MODEL=openai/gpt-oss-120b`, `GROQ_STT_MODEL=whisper-large-v3`, `EMBEDDING_MODEL=l3cube-pune/indic-sentence-similarity-sbert`, `EMBEDDING_DIM=768` | Yes (live AI) |
| **Thresholds** | `AI_CONFIDENCE_THRESHOLD=0.80`, `RAG_MIN_SIMILARITY=0.75`, `DUPLICATE_SIMILARITY_THRESHOLD=0.85`, `DUPLICATE_TIME_WINDOW_DAYS=14` | Default set |
| **Observability** | `LANGFUSE_PUBLIC_KEY`, `LANGFUSE_SECRET_KEY`, `LANGFUSE_HOST` | Optional |
| **Cloudflare R2** | `R2_ACCOUNT_ID`, `R2_ACCESS_KEY_ID`, `R2_SECRET_ACCESS_KEY`, `R2_BUCKET_NAME` | Optional |
| **Integrations** | `GOOGLE_CLIENT_ID/SECRET`, `SMTP_*`, `WHATSAPP_*` | Optional |
| **Frontend** | `NEXT_PUBLIC_API_URL`, `NEXT_PUBLIC_ENABLE_DEMO_AUTH` | Yes |

---

## 🧪 Test Cases & Sample Data

- **74 real executable `pytest` tests** across 8 test modules — full registry & chart in **[04_Test_Cases/Test_Cases.pdf](04_Test_Cases/Test_Cases.pdf)**.
- **Sample Test Data** in **`04_Test_Cases/Sample_Test_Data/`**:
  - `HackFusion_Policy_Updates/V2, V3, V4/` — Valid policy packs + `policy_cases.csv` for Ext 01 batch evaluation
  - `HackFusion_Policy_Updates/invalid_V3/` — `duplicate_id.csv`, `unknown_department.csv`, `unknown_field.csv`, `unsafe_closure.csv`
  - `eval/unseen_multilingual_eval.json` + `run_eval.py` — Unseen Marathi/Hindi/Hinglish/English eval scenarios
  - `raw_mock_dataset/` — `grievance_category_master.csv`, `department_directory.csv`, `mock_grievance_history.csv` (`800` cases)

---

## ⚠️ Incomplete Features & External Credentials

Per HackFusion 4.0 evaluation requirements, we transparently list every feature that is simulated by design or requires external credentials:

| Feature | Status | Required External Credential | Fallback When Unconfigured |
| :--- | :--- | :--- | :--- |
| **LLM Intake & Whisper STT** | Working with key | `GROQ_API_KEY` | Unit tests use deterministic fakes |
| **Langfuse Cloud Traces** | Working with key | `LANGFUSE_PUBLIC_KEY`, `LANGFUSE_SECRET_KEY` | Local `audit_logs` table still logs every `AI_SYSTEM` action |
| **Cloudflare R2 Photos** | Working with key | `R2_*` env vars | Falls back to local `uploads/` folder |
| **WhatsApp Cloud API** | Implemented (opt-in) | Meta `WHATSAPP_*` + approved templates + HTTPS webhook | Real delivery disabled; in-app notifications continue |
| **Email / Password Reset** | Implemented (opt-in) | `SMTP_HOST`, `SMTP_USERNAME`, `SMTP_PASSWORD` | Endpoint returns HTTP `503` when SMTP is blank |
| **Google OAuth 2.0** | Implemented (opt-in) | `GOOGLE_CLIENT_ID`, `GOOGLE_CLIENT_SECRET` | Email/password login stays available |
| **External Dept. Dispatch** | Simulated by design | `ALLOW_REAL_EXTERNAL_DISPATCH=false` | Safe `SIMULATED_SENT` work-orders (`is_real_contact=false`) |
| **AI Image Vision Verdict** | Intentionally omitted | N/A | Photos kept as raw officer evidence (Responsible AI — no hallucinated claims) |

---

## ✅ HackFusion 4.0 Submission Checklist

- [x] Required `TeamSamay/` folder structure (`01_Source_Code` → `06_Setup_Instructions`)
- [x] Actual working source code pushed (Web + Backend + Database + AI Core + Flutter Mobile)
- [x] All **7 Extensions** implemented & demonstrated (+ Bonus **Ext 08**)
- [x] Clear `README.md`, `MASTER_SYSTEM_GUIDE.md`, `Project_Overview.pdf`, `Architecture_Diagram.png`
- [x] `Test_Cases.pdf` (`74` real pytest tests) + `Sample_Test_Data/`
- [x] `Project_Presentation.pptx` (10-slide deck)
- [x] `19` real screenshots in `03_Demo/Screenshots/` (including Langfuse trace, Mobile App & WhatsApp)
- [x] `Installation_Guide.md`, `Requirements.txt`, `Environment_Configuration.md` (zero secrets committed)
- [x] Honest disclosure of external credentials & simulated actions
- [x] **164 real git commits** preserved from `samadhan-setu`
- [ ] Submit repo URL (`https://github.com/Samay-AI-Verse/TeamSamay`) on the [HackFusion 4.0 Form](https://forms.gle/a76dW7s59TbABTX4A) before deadline (**31 Dec 2026, 10:00 AM IST**)
