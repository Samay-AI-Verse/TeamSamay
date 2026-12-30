<div align="center">

<img src="../01_Source_Code/Frontend/web-dashboard/public/brand/jansparsh-logo.jpg" alt="JanSparsh Logo" width="64" />

# JanSparsh — Live API Testing & Download Guide

**Test the live deployed backend, inspect Swagger `/docs`, verify Extensions `01–08`, or run everything locally.**

[![OPEN LIVE SWAGGER DOCS](https://img.shields.io/badge/OPEN%20SWAGGER%20DOCS-hackfusion--4.onrender.com-0D9488?style=for-the-badge)](https://hackfusion-4.onrender.com/docs)
[![OPEN LIVE WEB APP](https://img.shields.io/badge/OPEN%20LIVE%20WEB%20APP-hackfusion--4.vercel.app-2563EB?style=for-the-badge)](https://hackfusion-4.vercel.app/)

</div>

---

## 1. Live Endpoints Overview

| Service | Live URL | Purpose |
| :--- | :--- | :--- |
| **Web App (Vercel)** | https://hackfusion-4.vercel.app/ | Citizen, Officer, Department & Admin portals |
| **Backend API (Render)** | https://hackfusion-4.onrender.com/ | Base API server (`APP_ENV=production`) |
| **Interactive Swagger UI** | https://hackfusion-4.onrender.com/docs | Click-and-test every endpoint in the browser |
| **OpenAPI JSON** | https://hackfusion-4.onrender.com/openapi.json | Machine-readable schema |
| **API Prefix** | `https://hackfusion-4.onrender.com/api/v1` | All REST endpoints |

> **Render cold start note:** Free/standard instances may take 15–40 seconds to wake on the very first request. Hit `/api/v1/health` first.

---

## 2. Quick Smoke Test (No Login Required)

### PowerShell (Windows)
```powershell
# 1. Liveness check
Invoke-RestMethod "https://hackfusion-4.onrender.com/api/v1/health"

# 2. Database + pgvector readiness check
Invoke-RestMethod "https://hackfusion-4.onrender.com/api/v1/health/ready"

# 3. Public category catalog (Source of Truth)
Invoke-RestMethod "https://hackfusion-4.onrender.com/api/v1/categories" | Select-Object -First 5

# 4. Track a grievance by tracking code (replace with any GRV-... code)
Invoke-RestMethod "https://hackfusion-4.onrender.com/api/v1/grievances/track/GRV-2026-0001"
```

### curl (macOS / Linux / Git Bash)
```bash
curl https://hackfusion-4.onrender.com/api/v1/health
curl https://hackfusion-4.onrender.com/api/v1/health/ready
curl https://hackfusion-4.onrender.com/api/v1/categories
```

---

## 3. Authenticated Testing via Swagger UI (`/docs`)

1. Open **https://hackfusion-4.onrender.com/docs**.
2. Call **`POST /api/v1/auth/register`** (or **`POST /api/v1/auth/login`**) with a citizen email/password.
3. Copy the returned `access_token`.
4. Click **Authorize** (top-right lock button in Swagger UI), paste the token, and click **Authorize**.
5. Test protected workflows right from Swagger:
   - **Intake:** `POST /api/v1/grievances/intake-draft` (Marathi/Hindi/Hinglish/English)
   - **Submit:** `POST /api/v1/grievances`
   - **My Tickets:** `GET /api/v1/grievances/my`
   - **Dispute / Feedback:** `POST /api/v1/grievances/{id}/feedback`

### Role-Based Testing (Officer / Admin Endpoints)
- **Extensions `01–08`:** Under the **`HackFusion 4.0 Extensions`** tag in `/docs`:
  - `GET /api/v1/extensions/policy/status` *(Ext 01 — Live Policy V1–V4)*
  - `POST /api/v1/extensions/security/inspect` *(Ext 02 — Prompt Injection Firewall)*
  - `GET /api/v1/extensions/tasks/{grievance_id}` *(Ext 03 — Task DAG)*
  - `GET /api/v1/extensions/evidence/{grievance_id}` *(Ext 04 — Evidence Anti-Spoof)*
  - `POST /api/v1/extensions/silent-citizens/scan` & `POST /api/v1/extensions/offline/submit` *(Ext 05)*
  - `GET /api/v1/extensions/hotspots/analyze` *(Ext 06 — Burst vs Chronic Hotspots)*
  - `GET /api/v1/extensions/clock` & `POST /api/v1/extensions/clock/advance` *(Ext 07 — Sim Clock)*
  - `GET /api/v1/extensions/privacy/requests` *(Ext 08 — Multi-Authority Quorum)*

---

## 4. Test the 3 Mandatory Demo Scenarios

1. **Routine Auto-Routed Case:** Submit a clear street-light / water-leak complaint with taluka & locality via the web app (`/citizen/submit`) or `POST /api/v1/grievances`. Verify unique `GRV-...` ID, department assignment, mock work order (`SIMULATED_SENT`), and `AI_SYSTEM` audit entry.
2. **Sensitive Case (HITL Pause):** Submit a sensitive/identity-hiding complaint (e.g., harassment or corruption). Verify **zero auto-closure** — status pauses at `Pending Human Review`.
3. **Duplicate Clustering / Escalation:** Submit two similar complaints in the same `taluka` within 14 days. Verify both keep unique `GRV-...` IDs while linking under one incident cluster.

---

## 5. How to Download & Run Locally (Complete Setup)

```powershell
# 1. Clone the repository
git clone https://github.com/Samay-AI-Verse/TeamSamay.git
cd TeamSamay

# 2. Copy safe env template (fill DATABASE_URL, JWT_SECRET_KEY, GROQ_API_KEY)
Copy-Item "01_Source_Code\Other_Files\infrastructure\.env.example" "01_Source_Code\Other_Files\infrastructure\.env"

# 3. Start PostgreSQL 16 + pgvector
docker compose -f "01_Source_Code\Other_Files\infrastructure\docker-compose.yml" up -d postgres

# 4. Install Python dependencies (avoid broken relative `-e ../ai-core`)
python -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r "06_Setup_Instructions\Requirements.txt"
pip install --no-deps -e "01_Source_Code\Other_Files\ai-core"

# 5. Apply migrations (0001–0009) & seed mock dataset
alembic -c "01_Source_Code\Database\database\alembic.ini" upgrade head
python -m database.seeds.run_seed

# 6. Start Backend (:8000) & Frontend (:3000)
uvicorn app.main:app --app-dir "01_Source_Code\Backend\backend" --host 0.0.0.0 --port 8000 --reload
npm --prefix "01_Source_Code\Frontend\web-dashboard" install
npm --prefix "01_Source_Code\Frontend\web-dashboard" run dev

# 7. Run all 74 automated pytest tests
pytest "01_Source_Code\Other_Files\ai-core\tests" "01_Source_Code\Backend\backend\tests" -v
```

### Download Submission ZIP (Without Git)
1. Open **https://github.com/Samay-AI-Verse/TeamSamay**.
2. Click **`<> Code`** → **`Download ZIP`**.
3. Extract locally and open **`03_Demo/gallery/index.html`** for the interactive screenshot viewer, **`02_Documentation/Project_Overview.pdf`** for the formatted overview PDF, or **`05_Presentation/hackfusionpptfinal.pdf`** for the final presentation.
