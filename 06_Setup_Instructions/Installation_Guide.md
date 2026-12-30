# Installation & Setup Guide — SamadhanSetu (TeamSamay)

## Prerequisites

| Tool | Recommended Version | Used For |
| :--- | :--- | :--- |
| **Git** | 2.40+ | Cloning the repository |
| **Docker Desktop** | Latest | PostgreSQL 16 + `pgvector` container (or use Neon Postgres) |
| **Python** | 3.12+ (tested on 3.14) | FastAPI backend (`backend/`) & LangGraph AI Core (`ai-core/`) |
| **Node.js & npm** | 20+ | Next.js 15 web dashboard (`web-dashboard/`) |
| **Flutter SDK** *(optional)* | 3.24+ | Mobile client (`01_Source_Code/Other_Files/Mobile/`) |

---

## Step 1: Clone the Repository

```bash
git clone https://github.com/Samay-AI-Verse/hackfusion-4.git
cd hackfusion-4
```

> **Note:** In the `TeamSamay` submission folder layout, backend/frontend/database sit under `01_Source_Code/`. If you run directly from the `TeamSamay` submission layout, use the paths below.

---

## Step 2: Configure Environment Variables

Copy the template `.env.example` (never commit `.env` files containing real secrets):

```powershell
Copy-Item 01_Source_Code\Other_Files\infrastructure\.env.example 01_Source_Code\Other_Files\infrastructure\.env
```

Fill in required values (see [Environment_Configuration.md](Environment_Configuration.md)):
- `DATABASE_URL`, `SYNC_DATABASE_URL`, `CHECKPOINTER_DATABASE_URL`
- `JWT_SECRET_KEY` (32+ random characters)
- `GROQ_API_KEY` (for live LLM intake & Whisper STT)
- `LANGFUSE_PUBLIC_KEY` / `LANGFUSE_SECRET_KEY` (optional; for cloud trace links)

---

## Step 3: Start PostgreSQL 16 + `pgvector`

```powershell
docker compose -f 01_Source_Code\Other_Files\infrastructure\docker-compose.yml up -d postgres
```

> If port `5432` is already used by a local PostgreSQL service, change `POSTGRES_PORT=5434` and update the URLs in `.env`.

---

## Step 4: Set Up Python Environment (Backend + AI Core)

```powershell
python -m venv .venv
.\.venv\Scripts\Activate.ps1

# Install AI Core (editable) and Backend dependencies
pip install -e 01_Source_Code\Other_Files\ai-core
pip install -r 01_Source_Code\Backend\backend\requirements.txt
```

Alternatively, install the combined list:

```powershell
pip install -r 06_Setup_Instructions\Requirements.txt
```

---

## Step 5: Run Migrations & Seed Database

From `01_Source_Code\Database\database`:

```powershell
alembic upgrade head
python -m database.seeds.run_seed
```

This applies migrations `0001_initial_schema` through `0009_extensions` (creating the `vector(768)` HNSW index and all HackFusion 4.0 extension tables).

---

## Step 6: Start the Services

### Backend API (`http://localhost:8000` · Docs: `/docs`)
```powershell
Set-Location 01_Source_Code\Backend\backend
uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload
```

### Standalone AI Core (`http://localhost:8001` · optional)
```powershell
Set-Location 01_Source_Code\Other_Files\ai-core
python main.py
```

### Web Dashboard (`http://localhost:3000`)
```powershell
Set-Location 01_Source_Code\Frontend\web-dashboard
npm install
npm run dev
```

Create `web-dashboard/.env.local` with:
```env
NEXT_PUBLIC_API_URL=http://localhost:8000/api/v1
NEXT_PUBLIC_ENABLE_DEMO_AUTH=false
```

### Flutter Mobile App *(optional)*
```powershell
Set-Location 01_Source_Code\Other_Files\Mobile
flutter pub get
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1
```

---

## Step 7: Verify Installation

```powershell
# Run backend + AI core test suite
pytest 01_Source_Code\Other_Files\ai-core\tests 01_Source_Code\Backend\backend\tests -v

# Check frontend typecheck & production build
npm --prefix 01_Source_Code\Frontend\web-dashboard run typecheck
npm --prefix 01_Source_Code\Frontend\web-dashboard run build

# Verify backend health
curl http://localhost:8000/api/v1/health/ready
```

---

## Production Deployment Notes

- **Backend + AI Core (Render):** Configured via `01_Source_Code/Other_Files/render.yaml` (`runtime: docker`, `plan: standard` recommended for PyTorch + Indic SBERT CPU embeddings, health check `/api/v1/health`).
- **Database:** Neon Lakebase PostgreSQL with `pgvector` extension enabled (`DATABASE_URL` pooled + `DATABASE_URL_UNPOOLED` for migrations/checkpointer).
- **Frontend:** Vercel (`NEXT_PUBLIC_API_URL` pointing to the deployed backend API).
- **Storage:** Cloudflare R2 bucket for grievance photo attachments.
