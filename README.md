<div align="center">

<img src="01_Source_Code/Frontend/web-dashboard/public/brand/jansparsh-logo.jpg" alt="JanSparsh Logo" width="84" />

# JanSparsh

**Multilingual, policy-enforced, observable citizen grievance & governance platform — TeamSamay (HackFusion 4.0).**

[Live App](https://hackfusion-4.vercel.app/) ·
[API Docs](https://hackfusion-4.onrender.com/docs) ·
[Interactive Gallery](03_Demo/gallery/index.html) ·
[Architecture](02_Documentation/Architecture_Diagram.png) ·
[Setup](#quick-start) ·
[Extensions](#extensions-0108)

<br/>

<a href="03_Demo/Screenshots/01_landing_or_login.png">
  <img src="03_Demo/Screenshots/01_landing_or_login.png" alt="JanSparsh" width="92%" />
</a>

</div>

---

Citizens report civic issues by voice or text in **Marathi, Hindi, Hinglish, or English** across Web, Flutter Mobile, and WhatsApp. Built on the **SamadhanSetu** decoupled LangGraph engine (`ai-core/`), JanSparsh retrieves similar past cases via PostgreSQL `pgvector`, clusters duplicates without dropping tickets, enforces Category Master safety rules deterministically in Python, predicts SLA breach risks, and pauses sensitive cases for human review.

- **Stack:** Next.js 15 · FastAPI · LangGraph · Groq (`gpt-oss-120b`, `whisper-large-v3`) · PostgreSQL 16 + `pgvector(768)` · Flutter · Langfuse · Cloudflare R2
- **Proof:** **167 real commits** · **74 pytest tests** · **9 DB migrations** · **19 product screenshots** · **8 extensions (7 required + 1 bonus)**

---

## Architecture

<p align="center">
  <a href="02_Documentation/Architecture_Diagram.png">
    <img src="02_Documentation/Architecture_Diagram.png" alt="JanSparsh Architecture" width="100%" />
  </a>
</p>

```mermaid
flowchart LR
    C["Web · Mobile · WhatsApp"] --> B["FastAPI (:8000)<br/>RBAC + Extensions 01–08"]
    B --> A["LangGraph AI Core (:8001)<br/>Intake → RAG → Dup → PolicyGate → SLA → HITL"]
    A --> P[("PostgreSQL 16 + pgvector<br/>vector(768) HNSW")]
    A --> G["Groq · R2 · Langfuse"]
```

- `ai-core/` has **zero imports** from `backend/` (protocol ports only).
- **Sensitive or identity-hiding cases never auto-close** — LangGraph `interrupt()` pauses them in `Pending Human Review`.
- Two-layer PII redaction (`pii_redactor.py` + `mask_otel_spans`) runs before traces reach Langfuse.

---

## Product Tour

> For a sidebar thumbnail viewer with Previous/Next, keyboard shortcuts, and auto-slide, open **[`03_Demo/gallery/index.html`](03_Demo/gallery/index.html)**.

**Citizen AI Intake** (Marathi / Hindi / Hinglish / English)

<p align="center">
  <a href="03_Demo/Screenshots/02_citizen_ai_chat_intake.png"><img src="03_Demo/Screenshots/02_citizen_ai_chat_intake.png" width="32%" alt="Intake turn 1" /></a>
  <a href="03_Demo/Screenshots/02_citizen_ai_chat_intake_02.png"><img src="03_Demo/Screenshots/02_citizen_ai_chat_intake_02.png" width="32%" alt="Slot clarification" /></a>
  <a href="03_Demo/Screenshots/02_citizen_ai_chat_intake_03.png"><img src="03_Demo/Screenshots/02_citizen_ai_chat_intake_03.png" width="32%" alt="Confirmation gate" /></a>
</p>

**Safety Gate (HITL) & Duplicate Clustering**

<p align="center">
  <a href="03_Demo/Screenshots/04_sensitive_hitl_review.png"><img src="03_Demo/Screenshots/04_sensitive_hitl_review.png" width="49%" alt="Sensitive case paused in HITL" /></a>
  <a href="03_Demo/Screenshots/05_duplicate_cluster.png"><img src="03_Demo/Screenshots/05_duplicate_cluster.png" width="49%" alt="Duplicate cluster keeping unique IDs" /></a>
</p>

**HackFusion Extensions (01–08)**

<p align="center">
  <a href="03_Demo/Screenshots/06_ext01_policy_versions.png"><img src="03_Demo/Screenshots/06_ext01_policy_versions.png" width="32%" alt="Ext 01 Policy V1-V4" /></a>
  <a href="03_Demo/Screenshots/07_ext02_security_firewall.png"><img src="03_Demo/Screenshots/07_ext02_security_firewall.png" width="32%" alt="Ext 02 Firewall & Ext 08 Quorum" /></a>
  <a href="03_Demo/Screenshots/08_ext03_task_dag_graph.png"><img src="03_Demo/Screenshots/08_ext03_task_dag_graph.png" width="32%" alt="Ext 03 Task DAG" /></a>
</p>
<p align="center">
  <a href="03_Demo/Screenshots/09_ext04_evidence_verification.png"><img src="03_Demo/Screenshots/09_ext04_evidence_verification.png" width="32%" alt="Ext 04 Evidence Anti-Spoof" /></a>
  <a href="03_Demo/Screenshots/10_ext06_hotspots_map.png"><img src="03_Demo/Screenshots/10_ext06_hotspots_map.png" width="32%" alt="Ext 06 Hotspots" /></a>
  <a href="03_Demo/Screenshots/11_ext07_clock_escalations.png"><img src="03_Demo/Screenshots/11_ext07_clock_escalations.png" width="32%" alt="Ext 07 Sim Clock" /></a>
</p>

**Admin Dashboard, Langfuse Trace, Mobile & WhatsApp**

<p align="center">
  <a href="03_Demo/Screenshots/13_langfuse_trace.png"><img src="03_Demo/Screenshots/13_langfuse_trace.png" width="49%" alt="Langfuse live trace" /></a>
  <a href="03_Demo/Screenshots/12_admin_dashboard.png"><img src="03_Demo/Screenshots/12_admin_dashboard.png" width="49%" alt="Admin dashboard" /></a>
</p>

<details>
<summary>More captures (Admin operations, Flutter Mobile & WhatsApp Bot)</summary>
<br/>
<p align="center">
  <a href="03_Demo/Screenshots/12_admin_dashboard_02.png"><img src="03_Demo/Screenshots/12_admin_dashboard_02.png" width="48%" alt="Admin operations" /></a>
  <a href="03_Demo/Screenshots/14_mobile_app_home.png.jpeg"><img src="03_Demo/Screenshots/14_mobile_app_home.png.jpeg" width="23%" alt="Mobile home" /></a>
  <a href="03_Demo/Screenshots/14_mobile_app_home.png_02.jpeg"><img src="03_Demo/Screenshots/14_mobile_app_home.png_02.jpeg" width="23%" alt="Mobile assistant" /></a>
</p>
<p align="center">
  <a href="03_Demo/Screenshots/14_WhatsApp_01.png_01.jpeg"><img src="03_Demo/Screenshots/14_WhatsApp_01.png_01.jpeg" width="24%" alt="WhatsApp citizen flow" /></a>
  <a href="03_Demo/Screenshots/14_WhatsApp_01.png_02.jpeg"><img src="03_Demo/Screenshots/14_WhatsApp_01.png_02.jpeg" width="24%" alt="WhatsApp staff alerts" /></a>
</p>
</details>

---

## Core Agentic Flow (6 Capabilities)

1. **Conversational Intake** — `whisper-large-v3` + `gpt-oss-120b`, civic guardrail, confirmation gate.
2. **Policy Gatekeeper** — Pure Python rules on Category Master (`sensitive`, `identity_hiding`, `conf >= 0.80`).
3. **Case Memory (RAG)** — Local `indic-sentence-similarity-sbert` (`768-dim`) + `pgvector` HNSW (`>= 0.75`).
4. **Duplicate Clustering** — Cosine `>= 0.85` + same `taluka` + `14-day` window; keeps every `GRV-...` ID.
5. **Predictive SLA** — Compares historical durations vs SLA days to flag breach risk early.
6. **Actions + HITL** — `interrupt()` pause for risky cases; idempotent assign, mock work order & `AI_SYSTEM` audit for routine ones.

---

## Extensions (01–08)

Implemented in [`extensions.py`](01_Source_Code/Backend/backend/app/api/v1/extensions.py), migration [`0009_extensions.py`](01_Source_Code/Database/database/migrations/versions/20261229_0009_extensions.py), and tested in [`test_extensions.py`](01_Source_Code/Backend/backend/tests/test_extensions.py).

| ID | Extension | What It Does | Route / UI |
| :-: | :--- | :--- | :--- |
| **01** | Live Policy & Schema | Hot-swap `V1–V4`, reject `invalid_V3`, rollback, bulk dept notify | `/admin/policies` |
| **02** | Prompt Firewall | Block prompt injections, mask PII, log `security_events` | `/admin/security` |
| **03** | Task DAG & Loop Breaker | Multi-dept SVG dependencies, close-guard, transfer-loop alerts | `/admin/graph` |
| **04** | Field Evidence & Anti-Spoof | EXIF metadata check + Cloudflare R2 photo storage (no AI vision verdict) | `/admin/evidence` |
| **05** | Silent Citizens & Offline Sync | Stalled draft reminders + `idempotency_key` offline retry | `/admin/extensions` |
| **06** | Recurring Hotspots | Burst vs chronic detection with case citations & inspection proposal | `/admin/hotspots` |
| **07** | Sim Clock & Escalations | Time-travel SLA clock, citizen dispute reopen, escalation timeline | `/admin/escalations` |
| **08** | Privacy Quorum *(Bonus)* | Break-glass multi-authority approval to unmask identity-hiding cases | `/admin/security` |

---

## Database & Vector Store

```mermaid
flowchart LR
    T["Complaint Text"] --> E["Indic SBERT (Local CPU)<br/>768-dim L2-Normalized"]
    E --> H[("pgvector HNSW<br/>Cosine Index")]
    H --> R["RAG Precedents<br/>sim >= 0.75"]
    H --> D["Duplicate Cluster<br/>sim >= 0.85 · 14d · taluka"]
```

- **9 Alembic migrations** (`0001_initial_schema` → `0009_extensions`) powering relational tables, `vector(768)` embeddings, and LangGraph `PostgresSaver` checkpoints.
- Full schema & ER guide: [`02_Documentation/MASTER_SYSTEM_GUIDE.md`](02_Documentation/MASTER_SYSTEM_GUIDE.md).

---

## Quick Start

```powershell
# 1. Configure env (never commit .env)
Copy-Item "01_Source_Code\Other_Files\infrastructure\.env.example" "01_Source_Code\Other_Files\infrastructure\.env"

# 2. Start PostgreSQL 16 + pgvector
docker compose -f "01_Source_Code\Other_Files\infrastructure\docker-compose.yml" up -d postgres

# 3. Install, migrate & seed
pip install -e "01_Source_Code\Other_Files\ai-core" -r "01_Source_Code\Backend\backend\requirements.txt"
alembic -c "01_Source_Code\Database\database\alembic.ini" upgrade head
python -m database.seeds.run_seed

# 4. Run Backend (:8000) & Frontend (:3000)
uvicorn app.main:app --app-dir "01_Source_Code\Backend\backend" --port 8000 --reload
npm --prefix "01_Source_Code\Frontend\web-dashboard" run dev

# 5. Run all 74 real tests
pytest "01_Source_Code\Other_Files\ai-core\tests" "01_Source_Code\Backend\backend\tests" -v
```

Optional: standalone AI Core (`python 01_Source_Code/Other_Files/ai-core/main.py`) and Flutter app (`01_Source_Code/Other_Files/Mobile`).  
Detailed guide & env vars: [`Installation_Guide.md`](06_Setup_Instructions/Installation_Guide.md) · [`Environment_Configuration.md`](06_Setup_Instructions/Environment_Configuration.md) · [`Requirements.txt`](06_Setup_Instructions/Requirements.txt).

---

## Repository Map

```text
01_Source_Code/          Frontend (Next.js 15), Backend (FastAPI), Database (Alembic), AI Core, Mobile (Flutter)
02_Documentation/        MASTER_SYSTEM_GUIDE.md, Project_Overview.pdf, Architecture_Diagram.png
03_Demo/                 19 real screenshots + interactive gallery/index.html
04_Test_Cases/           Test_Cases.pdf (74 pytest tests) + Sample_Test_Data (V2–V4, invalid_V3, eval, mock CSVs)
05_Presentation/         Project_Presentation.pptx (10 slides)
06_Setup_Instructions/   Installation_Guide.md, Requirements.txt, Environment_Configuration.md
```

---

## Credentials & Disclosures

- **Required for live AI:** `GROQ_API_KEY` (tests run offline with deterministic fakes).
- **Optional (graceful fallback):** `LANGFUSE_*` (local `audit_logs` always active), Cloudflare `R2_*` (local `uploads/` fallback), `GOOGLE_CLIENT_ID/SECRET`, `SMTP_*` (returns HTTP `503` when blank), `WHATSAPP_*` (in-app notifications stay active).
- **Simulated by design:** `ALLOW_REAL_EXTERNAL_DISPATCH=false` keeps work orders safely marked `SIMULATED_SENT`. Citizen photos are stored as raw evidence — no AI vision verdict is fabricated.

---

<div align="center">

**TeamSamay** · HackFusion 4.0 · Deadline: **31 December 2026, 10:00 AM IST**  
[GitHub Repo](https://github.com/Samay-AI-Verse/TeamSamay) · [Submission Form](https://forms.gle/a76dW7s59TbABTX4A)

</div>
