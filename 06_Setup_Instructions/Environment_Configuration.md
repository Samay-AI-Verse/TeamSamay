# Environment Configuration Reference — JanSparsh (TeamSamay)

> **Security Rule:** Never commit real `.env`, `.env.local`, `render.env.local`, or API keys to GitHub. All variables below are documented with safe placeholder values only.

---

## 1. Runtime & Safety Controls

| Variable | Example / Default | Required | Purpose |
| :--- | :--- | :---: | :--- |
| `APP_ENV` | `development` / `production` | Yes | Controls demo-auth restrictions and startup auto-migration behavior |
| `ENABLE_DEMO_AUTH` | `false` | Yes | Enables demo quick-login only for local/hackathon testing (blocked in production) |
| `ALLOW_REAL_EXTERNAL_DISPATCH` | `false` | Yes | Keeps work orders & mock department webhooks safely simulated |
| `CORS_ORIGINS` | `http://localhost:3000` | Prod | Comma-separated allowed frontend origins |

## 2. Database (`PostgreSQL 16 + pgvector`)

| Variable | Example / Default | Required | Purpose |
| :--- | :--- | :---: | :--- |
| `POSTGRES_USER` | `samadhan` | Local | Docker Postgres username |
| `POSTGRES_PASSWORD` | `samadhan_dev_password` | Local | Docker Postgres password |
| `POSTGRES_DB` | `samadhan_setu` | Local | Database name |
| `POSTGRES_HOST` | `localhost` | Local | Database host |
| `POSTGRES_PORT` | `5432` | Local | Host port (`5434` if local Postgres occupies `5432`) |
| `DATABASE_URL` | `postgresql+asyncpg://...` | Yes | Async SQLAlchemy connection string (Neon pooled in prod) |
| `DATABASE_URL_UNPOOLED` | `postgresql://...` | Prod | Direct/unpooled URL for Alembic migrations & LangGraph checkpointer |
| `SYNC_DATABASE_URL` | `postgresql+psycopg://...` | Yes | Sync SQLAlchemy URL (auto-derived in prod from `DATABASE_URL`) |
| `CHECKPOINTER_DATABASE_URL` | `postgresql://...` | Yes | LangGraph `PostgresSaver` checkpoint store URL |

## 3. Authentication & Security

| Variable | Example / Default | Required | Purpose |
| :--- | :--- | :---: | :--- |
| `JWT_SECRET_KEY` | `<32+ random chars>` | Yes | Signs JWT access tokens (generated automatically on Render) |
| `JWT_ALGORITHM` | `HS256` | Yes | JWT signing algorithm |
| `ACCESS_TOKEN_EXPIRE_MINUTES` | `480` | Yes | Session lifetime in minutes |
| `PASSWORD_RESET_EXPIRE_MINUTES` | `30` | Optional | Expiry for single-use reset tokens |
| `PASSWORD_RESET_FRONTEND_URL` | `http://localhost:3000/reset-password` | Optional | Reset link target URL |

## 4. AI Core, Embeddings & Policy Thresholds

| Variable | Example / Default | Required | Purpose |
| :--- | :--- | :---: | :--- |
| `GROQ_API_KEY` | `gsk_...` | Yes (live AI) | Groq inference API key for LLM intake & Whisper STT |
| `GROQ_LLM_MODEL` | `openai/gpt-oss-120b` | Yes | Primary reasoning/intake LLM |
| `GROQ_STT_MODEL` | `whisper-large-v3` | Yes | Multilingual voice transcription model |
| `EMBEDDING_MODEL` | `l3cube-pune/indic-sentence-similarity-sbert` | Yes | Local CPU multilingual embedding model |
| `EMBEDDING_DIM` | `768` | Yes | Vector dimension for `pgvector` HNSW index |
| `AI_CONFIDENCE_THRESHOLD` | `0.80` | Yes | Below this value, cases pause for HITL review |
| `RAG_MIN_SIMILARITY` | `0.75` | Yes | Minimum cosine similarity for precedent retrieval |
| `DUPLICATE_SIMILARITY_THRESHOLD` | `0.85` | Yes | Cosine threshold for geo-temporal duplicate clustering |
| `DUPLICATE_TIME_WINDOW_DAYS` | `14` | Yes | Window (days) for duplicate candidate detection |

## 5. Observability (`Langfuse Cloud`)

| Variable | Example / Default | Required | Purpose |
| :--- | :--- | :---: | :--- |
| `LANGFUSE_PUBLIC_KEY` | `pk-lf-...` | Optional | Langfuse project public key |
| `LANGFUSE_SECRET_KEY` | `sk-lf-...` | Optional | Langfuse project secret key (backend-only) |
| `LANGFUSE_HOST` | `https://cloud.langfuse.com` | Optional | Langfuse endpoint |

## 6. Storage (`Cloudflare R2`)

| Variable | Example / Default | Required | Purpose |
| :--- | :--- | :---: | :--- |
| `R2_ACCOUNT_ID` | `<cloudflare-account-id>` | Optional | Cloudflare R2 account ID for photo attachments |
| `R2_ACCESS_KEY_ID` | `<r2-access-key>` | Optional | S3-compatible R2 access key |
| `R2_SECRET_ACCESS_KEY` | `<r2-secret-key>` | Optional | S3-compatible R2 secret key |
| `R2_BUCKET_NAME` | `<bucket-name>` | Optional | Target bucket for raw grievance evidence |

## 7. Optional Integrations (OAuth, SMTP, WhatsApp)

| Group | Variables | Notes |
| :--- | :--- | :--- |
| **Google OAuth 2.0** | `GOOGLE_CLIENT_ID`, `GOOGLE_CLIENT_SECRET`, `GOOGLE_REDIRECT_URI`, `GOOGLE_FRONTEND_REDIRECT_URI` | Backend-only secret; mobile uses same Web Client ID as `GOOGLE_SERVER_CLIENT_ID` |
| **SMTP Email** | `SMTP_HOST`, `SMTP_PORT`, `SMTP_USERNAME`, `SMTP_PASSWORD`, `SMTP_FROM_EMAIL`, `SMTP_STARTTLS`, `SMTP_USE_SSL` | Leave blank to disable password-reset email (API returns HTTP `503`) |
| **Meta WhatsApp Cloud API** | `WHATSAPP_VERIFY_TOKEN`, `WHATSAPP_APP_SECRET`, `WHATSAPP_ACCESS_TOKEN`, `WHATSAPP_PHONE_NUMBER_ID`, `WHATSAPP_GRAPH_API_VERSION`, `WHATSAPP_TEMPLATE_*`, `WHATSAPP_TEMPLATE_LANGUAGE` | Requires approved Meta templates & public HTTPS webhook callback |

## 8. Frontend (`web-dashboard/.env.local`)

| Variable | Example / Default | Required | Purpose |
| :--- | :--- | :---: | :--- |
| `NEXT_PUBLIC_API_URL` | `http://localhost:8000/api/v1` | Yes | Backend API base URL |
| `NEXT_PUBLIC_ENABLE_DEMO_AUTH` | `false` | Optional | Shows demo login buttons locally when `true` |
