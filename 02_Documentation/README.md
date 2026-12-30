# SamadhanSetu — TeamSamay (Complete Documentation)

This is the documentation mirror inside `02_Documentation/`. For the visual screenshot gallery with embedded thumbnails and native Mermaid diagrams, view the **[root README.md](../README.md)** on GitHub.

## Key Documents in This Folder
- **[MASTER_SYSTEM_GUIDE.md](MASTER_SYSTEM_GUIDE.md)** — Complete deep-dive covering **PostgreSQL 16 + `pgvector(768)`**, migrations `0001–0009`, all **6 core agentic capabilities**, **all 7 HackFusion 4.0 extensions + Bonus Ext 08**, and step-by-step start instructions.
- **[Project_Overview.pdf](Project_Overview.pdf)** — Illustrated PDF report with architecture diagram, implementation footprint chart, capabilities, extensions, tech stack, and disclosures.
- **[Architecture_Diagram.png](Architecture_Diagram.png)** — High-resolution exported architecture diagram (`2800×1640 px`).

## Quick Links to All Submission Deliverables
- **Source Code:** [01_Source_Code/](../01_Source_Code) (`Frontend/web-dashboard`, `Backend/backend`, `Database/database`, `Other_Files/ai-core`, `Other_Files/Mobile`, `Other_Files/infrastructure`, `Other_Files/scripts`, `Other_Files/render.yaml`)
- **Screenshots (19 real captures):** [03_Demo/Screenshots/](../03_Demo/Screenshots) ([README_SCREENSHOTS.md](../03_Demo/Screenshots/README_SCREENSHOTS.md))
- **Test Cases & Sample Data:** [04_Test_Cases/Test_Cases.pdf](../04_Test_Cases/Test_Cases.pdf) (`74` real pytest tests) & [04_Test_Cases/Sample_Test_Data/](../04_Test_Cases/Sample_Test_Data)
- **Presentation:** [05_Presentation/Project_Presentation.pptx](../05_Presentation/Project_Presentation.pptx)
- **Setup & Env Vars:** [Installation_Guide.md](../06_Setup_Instructions/Installation_Guide.md) · [Requirements.txt](../06_Setup_Instructions/Requirements.txt) · [Environment_Configuration.md](../06_Setup_Instructions/Environment_Configuration.md)

## Quick Start Summary
1. Copy `01_Source_Code/Other_Files/infrastructure/.env.example` → `.env` and fill required credentials (`DATABASE_URL`, `JWT_SECRET_KEY`, `GROQ_API_KEY`).
2. Start PostgreSQL 16 + `pgvector`: `docker compose -f 01_Source_Code/Other_Files/infrastructure/docker-compose.yml up -d postgres`.
3. Install dependencies (`pip install -e 01_Source_Code/Other_Files/ai-core` and `pip install -r 01_Source_Code/Backend/backend/requirements.txt`).
4. Run migrations & seed (`01_Source_Code/Database/database`): `alembic upgrade head` && `python -m database.seeds.run_seed`.
5. Start backend (`uvicorn app.main:app --port 8000`) and frontend (`npm --prefix 01_Source_Code/Frontend/web-dashboard run dev`).
6. Run tests: `pytest 01_Source_Code/Other_Files/ai-core/tests 01_Source_Code/Backend/backend/tests -v`.

## External Credentials & Disclosures
- `GROQ_API_KEY` (required for live LLM intake & Whisper STT)
- `LANGFUSE_PUBLIC_KEY` / `LANGFUSE_SECRET_KEY` (optional; local `audit_logs` always active)
- Cloudflare R2 `R2_*` (optional; falls back to local `uploads/`)
- Meta `WHATSAPP_*`, `SMTP_*`, `GOOGLE_CLIENT_ID/SECRET` (optional opt-in; gracefully disabled if unconfigured)
- `ALLOW_REAL_EXTERNAL_DISPATCH=false` (department dispatches safely simulated)
- AI image vision verdict intentionally omitted (Responsible AI — raw photo evidence only)

## Submission Link
- **GitHub Repository:** https://github.com/Samay-AI-Verse/TeamSamay
- **HackFusion 4.0 Submission Form:** https://forms.gle/a76dW7s59TbABTX4A
