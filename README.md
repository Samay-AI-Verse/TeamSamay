# SamadhanSetu — TeamSamay (HackFusion 4.0)

> **Agentic AI Grievance Redressal Platform** — Transforming traditional submit-and-wait civic portals into an autonomous, multilingual, policy-enforced, and fully observable redressal ecosystem.

**Team:** TeamSamay  
**Repository:** https://github.com/Samay-AI-Verse/hackfusion-4.git  
**Submission Docs:** [02_Documentation/MASTER_SYSTEM_GUIDE.md](02_Documentation/MASTER_SYSTEM_GUIDE.md) · [02_Documentation/README.md](02_Documentation/README.md) · [Project_Overview.pdf](02_Documentation/Project_Overview.pdf) · [Test_Cases.pdf](04_Test_Cases/Test_Cases.pdf) · [Project_Presentation.pptx](05_Presentation/Project_Presentation.pptx)

![SamadhanSetu Architecture](02_Documentation/Architecture_Diagram.png)

## Quick Navigation

| Folder | Contents |
| :--- | :--- |
| [01_Source_Code/Frontend/web-dashboard](01_Source_Code/Frontend/web-dashboard) | Next.js 15 TypeScript web portals (Citizen, Officer, Department, Admin) |
| [01_Source_Code/Backend/backend](01_Source_Code/Backend/backend) | FastAPI REST API, RBAC, APScheduler, Extensions 01–08, bundled `HackFusion_Policy_Updates` CSVs, pytest suite |
| [01_Source_Code/Database/database](01_Source_Code/Database/database) | SQLAlchemy 2.0 schema, Alembic migrations (`0001`–`0009`), seed runner |
| [01_Source_Code/Other_Files/ai-core](01_Source_Code/Other_Files/ai-core) | Independent LangGraph + Groq + Indic SBERT (`768-dim`) + Langfuse engine |
| [01_Source_Code/Other_Files/Mobile](01_Source_Code/Other_Files/Mobile) | Flutter/Dart mobile app (`samadhan-mobile`) |
| [01_Source_Code/Other_Files/infrastructure](01_Source_Code/Other_Files/infrastructure) | Docker Compose, `init-pgvector.sql`, `.env.example` |
| [02_Documentation](02_Documentation) | Full `README.md`, `Project_Overview.pdf`, `Architecture_Diagram.png` |
| [03_Demo/Screenshots](03_Demo/Screenshots) | Manual screenshots + [README_SCREENSHOTS.md](03_Demo/Screenshots/README_SCREENSHOTS.md) |
| [04_Test_Cases](04_Test_Cases) | `Test_Cases.pdf` & `Sample_Test_Data/` (Policy V2–V4, `invalid_V3`, unseen eval JSON, mock dataset) |
| [05_Presentation](05_Presentation) | `Project_Presentation.pptx` |
| [06_Setup_Instructions](06_Setup_Instructions) | `Installation_Guide.md`, `Requirements.txt`, `Environment_Configuration.md` |

## Highlights

- **6 Core Agentic Capabilities:** Multilingual Voice/Text Intake (Marathi/Hindi/Hinglish/English), Deterministic Policy Gatekeeper (zero auto-closure of sensitive cases), `pgvector` RAG Case Memory, Geo-Temporal Duplicate Clustering (no silent drops), Predictive SLA Breach Alerts, Autonomous Actions + LangGraph `interrupt()` HITL.
- **All 7 HackFusion 4.0 Extensions + Bonus Ext 08:** Live Policy V1–V4 Hot-Swap & Rollback, Prompt Injection Firewall, Department Task DAG & Loop Breaker, Field Evidence Anti-Spoofing (Cloudflare R2), Silent Citizens & Offline Idempotent Sync, Recurring Hotspot Detection (Burst vs Chronic), Simulated SLA Clock & Dispute Reopening, and Multi-Authority Quorum Identity Unmasking (Break-Glass Privacy).
- **Real Git History Preserved:** Reorganized using `git mv` from the active `samadhan-setu` repo (**163 real commits** intact).

For complete setup instructions, environment variables, API reference, and external-credential disclosures, open [02_Documentation/README.md](02_Documentation/README.md) or [06_Setup_Instructions/Installation_Guide.md](06_Setup_Instructions/Installation_Guide.md).
