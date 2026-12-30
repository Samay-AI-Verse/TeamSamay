# SamadhanSetu — Master System Guide (Database, Vector RAG, Agents & Extensions)

> **Ek hi file me poora system samajhne ke liye:** Database + `pgvector(768)` Vector Search + 6 Core Agentic Capabilities + LangGraph Flow + All 7 HackFusion Extensions (+ Bonus Ext 08) + Local/Live Start Guide.

---

## 1. Database & Vector (`pgvector`) Architecture

**Engine:** PostgreSQL 16 + `pgvector` extension (runs locally via Docker or in production on Neon Lakebase Postgres).  
**ORM & Migrations:** SQLAlchemy 2.0 + Alembic (`01_Source_Code/Database/database/migrations/versions/`).

### Alembic Migration Timeline (`0001` → `0009`)
| Migration | What It Adds |
| :--- | :--- |
| `0001_initial_schema` | Core tables: `users`, `departments`, `grievance_categories`, `grievance_drafts`, `grievances`, `grievance_embeddings` (`vector(768)` HNSW), `grievance_status_history`, `audit_logs`, `human_approvals`, `work_orders`, `sla_alerts`, `notifications`, `incident_clusters`, `cluster_members` |
| `0002_chat_and_attachments` | Multi-turn intake chat state & citizen photo attachment records |
| `0003_category_embeddings` | Persisted `vector(768)` embeddings for dynamic grievance categories (reused across restarts) |
| `0004_official_access` | Two-level official onboarding (Admin approves Department; Department approves Officer) |
| `0005_google_auth` | Google OAuth 2.0 / OpenID Connect identity linking (web & native mobile) |
| `0006_auth_recovery` | Single-use expiring password reset tokens & session revocation |
| `0007_messaging` | Durable `notification_deliveries` & Meta WhatsApp Cloud API webhook records |
| `0008_verified_whatsapp_link` | Short-lived one-time link codes for verified WhatsApp ↔ citizen accounts |
| `0009_extensions` | All HackFusion 4.0 extension tables: `policy_versions`, `policy_field_defs`, `local_policy_rules`, `policy_change_logs`, `security_events`, `grievance_tasks`, plus new SLA/escalation/reminder columns on `grievances` & `grievance_drafts` |

### How Vector Search (`pgvector` RAG) Works
1. **Embedding Model (100% Local CPU — zero API cost):** `l3cube-pune/indic-sentence-similarity-sbert` (`768-dim`, L2-normalized). Handles **Marathi, Hindi, Hinglish, and English** semantically.
2. **Storage:** Stored inside `grievance_embeddings.embedding` (`vector(768)`) with an **HNSW cosine similarity index** (`pgvector`). Category descriptions also live in `category_embeddings`.
3. **CSV Dataset Join Keys (`04_Test_Cases/Sample_Test_Data/raw_mock_dataset/`):**
   - `grievance_category_master.responsible_department_id` → `department_directory.department_id` (**20 departments**, **30 categories**)
   - `mock_grievance_history.category_id` → `grievance_category_master.category_id` (**800 historical cases**)
4. **Query-Time RAG Retrieval:**
   - Inbound complaint is embedded into a `768-dim` vector.
   - Top-k similar historical cases retrieved using `RAG_MIN_SIMILARITY = 0.75`.
   - Duplicate detection uses `DUPLICATE_SIMILARITY_THRESHOLD = 0.85` + **same `taluka`** + **`14-day` window**.
   - **Important:** Retrieved precedents are supporting evidence only — never the final decision!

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

---

## 2. The 6 Core Agents / Capabilities (LangGraph Pipeline)

`ai-core/` (`samadhan_ai`) has **zero imports from `backend/`** — it connects strictly through protocol ports (`contracts.py`).

| Step | Agent / Node | Model / Engine | What It Does | Safety Rule |
| :---: | :--- | :--- | :--- | :--- |
| **1** | **`IntakeAgent` (Phase A)** | `whisper-large-v3` STT + `openai/gpt-oss-120b` | Understands messy voice/text complaints in **MR / HI / Hinglish / EN**, refuses `OUT_OF_SCOPE` chat, asks clarifying questions until required slots are complete, shows confirmation card | Citizen **must confirm** draft before ticket submission |
| **2** | **`rag_case_memory`** | Indic SBERT (`768-dim`) + `pgvector` HNSW | Retrieves top-k similar past grievances & resolutions as explainable evidence | Gracefully degrades if vector DB is temporarily unavailable |
| **3** | **`duplicate_cluster_check`** | Deterministic cosine math (`>= 0.85`) | Groups related complaints in same taluka within 14 days into `incident_clusters` | **Zero silent drops** — every citizen keeps a unique `GRV-...` tracking code |
| **4** | **`policy_gate_agent`** | **100% Deterministic Python** (0 LLM calls) | Checks Category Master flags: `sensitive`, `identity_hiding`, `auto_resolution_allowed`, `confidence >= 0.80` | **Sensitive / Identity-Hiding cases NEVER auto-close** |
| **5** | **`predictive_sla_agent`** | **100% Deterministic Arithmetic** | Compares configured SLA days vs historical resolution duration & backlog to detect breach risk | Raises pre-emptive `SLA_ALERTS` before deadline hits |
| **6** | **`hitl_gate` / `action_execution`** | LangGraph `interrupt()` + `PostgresSaver` | High-risk / sensitive / duplicate / low-conf cases **pause** for human officer decision (`Command(resume=...)`). Routine safe cases assign dept/officer, create idempotent mock work-order, notify & log `AI_SYSTEM` audit | All external dispatch stays simulated (`ALLOW_REAL_EXTERNAL_DISPATCH=false`) |

**Observability (`Langfuse Cloud`):** Two-layer PII redaction (`pii_redactor.py` + `mask_otel_spans`) scrubs phone numbers, emails, Gov IDs, and sensitive bodies **before** traces leave the backend.

---

## 3. All 7 HackFusion 4.0 Extensions (+ Bonus Ext 08)

| # | Extension | Problem It Solves | How Our Solution Works (Real Code) | Admin UI Page |
| :---: | :--- | :--- | :--- | :--- |
| **01** | **Live Policy & Schema Changes** | Policies change mid-operation without downtime or corrupting safety rules | `policy_engine_service.py` hot-swaps CSV packs `V1 → V2 → V3 → V4`, previews impact, rejects invalid packs (`duplicate_id`, `unknown_department`, `unknown_field`, `unsafe_closure`), bulk-notifies every affected department, and supports instant rollback | `/admin/policies` |
| **02** | **Adversarial Inputs & Prompt Injection Firewall** | Attackers try to override AI rules or exfiltrate citizen PII | `security_guard_service.py` inspects inputs for injection patterns, masks PII, blocks malicious prompts, and logs `security_events` for review | `/admin/security` |
| **03** | **Department Dependencies & Hand-off Loops** | Multi-dept issues (e.g., burst pipe) bounce back & forth with no closure discipline | `workflow_dag_service.py` models task dependencies in an interactive n8n-style curved SVG DAG, blocks premature closure via close-guard, and alerts senior officers when transfer loops occur | `/admin/graph`, `/admin/workflows` |
| **04** | **Field Verification & Anti-Spoofing** | Officers or submitters upload recycled/fake or missing-metadata photos | `evidence_verify_service.py` + `storage_service.py` validate photo metadata/EXIF & anti-spoofing signals, store/stream real attachments via **Cloudflare R2** (with local fallback), and **never fabricate AI vision facts** | `/admin/evidence` |
| **05** | **Silent Citizens & Idempotent Offline Retry** | Unfinished drafts go cold; flaky rural networks cause duplicate submits | `/silent-citizens/scan` flags stalled drafts for follow-up reminders; `/offline/submit` uses `idempotency_key` so retries never create duplicate tickets | `/admin/extensions` |
| **06** | **Recurring Hotspots (Burst vs Chronic)** | Dashboards only count raw volume, hiding chronic infrastructure failures | `/hotspots/analyze` separates sudden bursts from chronic recurring zones with live scan stats, case citations, and one-click preventive inspection proposals | `/admin/hotspots` |
| **07** | **Simulated Clock, Reopening & Escalations** | Evaluators can't wait days to test SLA breaches or dispute reopening | `escalation_service.py` provides a time-travel SLA clock (`/clock/advance`, `/clock/reset`), citizen dispute auto-reopen (`/dispute`), and multi-tier escalation timelines | `/admin/escalations` |
| **08** | **Multi-Authority Privacy Quorum *(Bonus)*** | Single rogue admin shouldn't unmask whistleblower identity | `/privacy/{id}/request`, `/approve`, `/revoke` enforce **break-glass multi-authority quorum approval** before unmasking `identity_hiding` cases | `/admin/security` |

---

## 4. Kaise Start Karu? (Quick Step-by-Step)

### A. Local Setup (First Time)
1. **Copy env template:**
   ```powershell
   Copy-Item "01_Source_Code\Other_Files\infrastructure\.env.example" "01_Source_Code\Other_Files\infrastructure\.env"
   ```
   Fill in `DATABASE_URL`, `JWT_SECRET_KEY`, and `GROQ_API_KEY` (and optional `LANGFUSE_*`, `R2_*`).
2. **Start PostgreSQL 16 + `pgvector`:**
   ```powershell
   docker compose -f "01_Source_Code\Other_Files\infrastructure\docker-compose.yml" up -d postgres
   ```
3. **Install dependencies:**
   ```powershell
   python -m venv .venv
   .\.venv\Scripts\Activate.ps1
   pip install -e "01_Source_Code\Other_Files\ai-core"
   pip install -r "01_Source_Code\Backend\backend\requirements.txt"
   ```
4. **Run migrations (`0001`–`0009`) & seed data:**
   ```powershell
   Set-Location "01_Source_Code\Database\database"
   alembic upgrade head
   python -m database.seeds.run_seed
   ```
5. **Start Backend (`:8000`) & Web Dashboard (`:3000`):**
   ```powershell
   # Terminal 1 (Backend)
   Set-Location "01_Source_Code\Backend\backend"
   uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload

   # Terminal 2 (Frontend)
   Set-Location "01_Source_Code\Frontend\web-dashboard"
   npm install
   npm run dev
   ```
6. **Verify Tests (74 real tests):**
   ```powershell
   pytest "01_Source_Code\Other_Files\ai-core\tests" "01_Source_Code\Backend\backend\tests" -v
   ```

### B. Submission Check Before Push
1. Save your manual screenshots inside `03_Demo/Screenshots/` (exact list in [README_SCREENSHOTS.md](../03_Demo/Screenshots/README_SCREENSHOTS.md)).
2. Double-check NO `.env` or secret files are staged:
   ```powershell
   git status
   ```
3. Commit and push from `TeamSamay/`:
   ```powershell
   git add .
   git commit -m "chore(submission): organize TeamSamay folder per HackFusion 4.0 guidelines"
   git push origin develop
   ```
   *(Or push to a dedicated submission branch like `submission-teamsamay` or a new GitHub repo so `samadhan-setu`'s deployed Render/Vercel branch stays untouched!)*
