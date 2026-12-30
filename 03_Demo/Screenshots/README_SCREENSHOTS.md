# Manual Screenshots Guide — Where & What to Capture

Save all your manual screenshots directly in **this folder**:  
`TeamSamay/03_Demo/Screenshots/`

Use the exact filenames below so judges can read them in order effortlessly:

## Core Portal & Demo Scenarios (Mandatory per Problem Statement)
| # | Filename | Page / Route | What to Show Clearly |
| :-: | :--- | :--- | :--- |
| 1 | `01_landing_or_login.png` | `/login` | Clean login screen (Citizen, Official, Google Sign-In) |
| 2 | `02_citizen_ai_chat_intake.png` | `/citizen/submit` | Multilingual voice/text intake (Marathi/Hindi/Hinglish/English) showing draft extraction & confirmation card |
| 3 | `03_routine_auto_resolved.png` | `/citizen/grievances/[id]` or `/track/[code]` | Routine grievance auto-routed/resolved with `GRV-...` tracking code & `AI_SYSTEM` audit log |
| 4 | `04_sensitive_hitl_review.png` | `/officer/grievances/[id]` | Sensitive/identity-hiding case **paused** at `Pending Human Review` (never auto-closed) with policy-gate reason |
| 5 | `05_duplicate_cluster.png` | `/officer/queue` or `/officer/grievances/[id]` | Two similar complaints clustered while keeping **separate tracking IDs** |

## HackFusion 4.0 Extensions (01–08)
| # | Filename | Page / Route | What to Show Clearly |
| :-: | :--- | :--- | :--- |
| 6 | `06_ext01_policy_versions.png` | `/admin/policies` | Policy `V1 → V2 → V3 → V4` flow diagram, preview/activate/rollback, `invalid_V3` rejection |
| 7 | `07_ext02_security_firewall.png` | `/admin/security` | Prompt injection blocked event + PII masking + Ext 08 privacy quorum requests |
| 8 | `08_ext03_task_dag_graph.png` | `/admin/graph` | Interactive n8n-style curved SVG Task DAG with root complaint details (location, dept, priority) & loop breaker |
| 9 | `09_ext04_evidence_verification.png` | `/admin/evidence` | Case selector, upload dropzone, EXIF/anti-spoofing metadata check & R2 photo preview |
| 10 | `10_ext06_hotspots_map.png` | `/admin/hotspots` | Burst vs Chronic hotspots, live scan stats, case citations & preventive inspection button |
| 11 | `11_ext07_clock_escalations.png` | `/admin/escalations` | Simulated clock controls, citizen dispute reopening & escalation timeline |

## Command Center, Observability & Mobile App
| # | Filename | Page / Route | What to Show Clearly |
| :-: | :--- | :--- | :--- |
| 12 | `12_admin_dashboard.png` | `/admin` | Clickable District Breakdown, Sensitive card, department metrics & SLA overview |
| 13 | `13_langfuse_trace.png` | `cloud.langfuse.com` | Live trace showing Intake → RAG → Policy Gate → HITL/Action with PII redacted |
| 14 | `14_mobile_app_home.png` | Flutter app | Home dashboard / voice assistant screen on phone/emulator |
| 15 | `15_mobile_app_chat.png` | Flutter app | Mobile AI chat intake / complaint tracking screen |

> **Tip:** Press `Win + Shift + S` on Windows to capture clean screenshots and save them with the numbered filenames above. Once saved, you can delete or keep this guide file — keeping it is totally fine for evaluators too!
