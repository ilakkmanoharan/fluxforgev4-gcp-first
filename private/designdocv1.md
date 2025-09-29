# FluxForge.ai — Design Document (GCP-first)

**Status:** Draft — actionable, developer-ready.
**Author:** Generated for Ajay Srinivasan.
**Date:** 2025-09-29

---

# 1. Executive summary

FluxForge.ai is a web platform that combines blogging, private diaries (shareable), themed writing templates, lightweight browser games, an AI-assisted planner (calendar + meeting scheduling), e-shops, and bill-pay workflows — all enhanced with multi-AI support (OpenAI + Grok). This design document focuses on a GCP-native architecture using Firestore, Cloud Storage, Cloud Run, BigQuery, Firebase Auth, Secret Manager, and Artifact Registry. It defines functional scope, data models, component interfaces, security, scalability, monitoring, deployment, MVP scope, and an initial roadmap.

---

# 2. Goals, scope & success criteria

**Primary goals**

* Fast MVP delivering public blogs + private diaries (shareable links), themed templates, planner, AI writing/scheduling assistance, and subscription-based premium features.
* Multi-AI support (OpenAI + Grok) with an extensible AI proxy for normalized responses & token accounting.
* Scalable, serverless-first infra on GCP with clear CI/CD for staging/prod.
* Secure handling of secrets, PCI scope minimization (use Stripe), and privacy controls (encrypted diaries).

**MVP scope**

* Public blogs + private diaries with share links
* Themed writing templates (ruled/plain/decorated)
* AI writing assistant (OpenAI + Grok toggle)
* Planner with local events + basic meeting scheduler
* Stripe-based subscriptions (premium features)
* Simple developer dashboard & basic analytics

**Success metrics (first 90 days)**

* DAU ≥ 1,000 (target test cohort)
* 5% premium conversion from early adopters
* Average page load < 1.2s for cached pages
* 99.9% availability for core API endpoints

---

# 3. Constraints & assumptions

* Firestore (native mode) is the primary DB for flexible documents.
* Use Cloud Run managed services for backend (Django) and SSR deployment for Next.js.
* Stripe handles payments — no card data in our servers.
* Users will authenticate with Firebase Auth (email + social).
* Initial rollout primarily US region (us-central1), expand multi-region later using Firestore multi-region settings or replication.
* Grok API contract exists (placeholder endpoints) — adapter layer will abstract differences.

---

# 4. High-level architecture (components)

(Names are GCP services in parentheses)

* Client: Next.js + React + TypeScript (hosted via Cloud Run behind Cloud CDN or Firebase Hosting for static assets).
* Auth: Firebase Auth (JWTs for client).
* Backend API: Django + Django REST Framework running on Cloud Run. Exposes REST endpoints for content CRUD, AI proxy, subscriptions, webhooks, planner sync.
* AI Proxy: Server-side module (Cloud Run) that normalizes calls to OpenAI and Grok, performs rate-limiting, token/accounting, caching for identical prompts, provider-fallback.
* Storage: Cloud Storage (GCS) for media, templates, game assets.
* Database: Firestore (native) for users, blogs, diaries, templates, events, shops, lightweight transaction logs.
* Relational (optional): Cloud SQL (Postgres) for heavy transactional needs (orders, refunds) if required later.
* Analytics: BigQuery — ingestion from Firestore exports or streaming via Cloud Functions; Looker Studio dashboards.
* CI/CD: Cloud Build + Artifact Registry + Cloud Run deploys; infra-as-code via Terraform recommended.
* Secrets: Secret Manager for provider keys (OpenAI, Grok, Stripe).
* Messaging & scheduling: Pub/Sub + Cloud Tasks + Cloud Scheduler for background jobs, reminders, and campaign pushes.
* Notifications: Firebase Cloud Messaging (FCM) + email (SendGrid or similar).
* Monitoring: Cloud Logging & Cloud Monitoring (alerts).
* CDN: Cloud CDN fronting Cloud Run or Firebase Hosting for static assets.

---

# 5. Data model (Firestore collections & sample schema)

Firestore documents are schemaless but design disciplined shapes for queries and indexes.

1. `users/{uid}`

```json
{
  "displayName": "Ajay",
  "email": "ajay@example.com",
  "createdAt": "2025-09-29Txx:xx:xxZ",
  "subscription": { "tier": "free", "stripeCustomerId": "cus_xxx" },
  "calendarProviders": { "google": { "connected": true, "refreshTokenRef": "secret_ref" } },
  "roles": ["user", "merchant"]
}
```

2. `blogs/{blogId}`

```json
{
  "ownerUid": "uid_123",
  "title": "My Post",
  "slug": "my-post",
  "bodyRef": "gcs://bucket/posts/blogId.md", // or inline
  "visibility": "public", // or private
  "tags": ["ai","journal"],
  "createdAt": "...",
  "updatedAt": "..."
}
```

3. `diaries/{entryId}`

```json
{
  "ownerUid": "uid_123",
  "contentRef": "gcs://bucket/diaries/entryId.md", // or inline
  "private": true,
  "shareLinkId": "s_xxx", // optional short id with expiration metadata
  "createdAt": "...",
  "encrypted": true // boolean marker; actual content encrypted server-side
}
```

4. `templates/{templateId}`

```json
{
  "name": "Ruled-2025",
  "type": "ruled",
  "assets": ["gcs://bucket/templates/ruled.svg"],
  "meta": { "width": 800, "height": 1100 }
}
```

5. `events/{eventId}`

```json
{
  "ownerUid": "uid_123",
  "title": "1:1 Meeting",
  "start": "...",
  "end": "...",
  "attendees": ["uid_123","external@example.com"],
  "calendarSync": { "provider": "google", "providerEventId": "abcd" }
}
```

6. `shops/{shopId}/products/{productId}`

* product document with priceId mapping to Stripe.

7. `orders/{orderId}`

```json
{
  "shopId": "...",
  "productSnapshot": {...},
  "buyerUid": "uid_123",
  "stripePaymentId": "pi_xxx",
  "status": "paid",
  "createdAt": "..."
}
```

8. `ai_usage/{userId}/{month}`

* counters for token use, provider, cost attribution for billing or throttling.

**Indexes**

* blog owner + slug (for fast lookup)
* diary owner + createdAt
* templates by type
* composite indexes for shop queries

---

# 6. Key API surface (REST examples)

All endpoints require JWT (Firebase) unless public.

* `POST /api/auth/session` — exchange Firebase token for session cookie (optional)
* `GET /api/health` — service health
* `GET /api/blogs` — list public blogs
* `GET /api/blogs/{slug}` — read blog
* `POST /api/blogs` — create blog (auth)
* `POST /api/diaries` — create diary entry (auth)
* `POST /api/diaries/{id}/share` — create/expire share link
* `POST /api/ai` — AI proxy: body { provider, model, prompt, options } -> returns normalized { text, usage, provider }
* `POST /api/planner/events` — create planner event (auth)
* `POST /api/calendar/oauth/callback` — calendar OAuth callback
* `POST /api/stripe/webhook` — Stripe webhook handler (verify signature)
* `GET /api/templates` — list templates
* `POST /api/upload` — signed upload URL generation (GCS signed URL)
* `GET /api/shops/{shopId}/products`
* `POST /api/shops/{shopId}/checkout` — create Stripe Checkout Session

---

# 7. Sequence flows (key user journeys)

**A. Publish blog**

1. Author makes `POST /api/blogs` with title, content (or contentRef).
2. Backend stores metadata in Firestore, content in GCS (if large).
3. Backend triggers optional content enrichment (AI summary) via `/api/ai` asynchronously via Cloud Tasks.
4. CDN invalidation or cache warm-up for new slug.

**B. Private diary share link**

1. User `POST /api/diaries` (private true).
2. User requests share: `POST /api/diaries/{id}/share` -> server creates `shareLinkId` with expiry timestamp and ACL in Firestore and optionally a signed short URL.
3. Shared link GET resolves server-side to fetch diary doc if not expired; server enforces read-only.

**C. AI-assisted scheduling**

1. User selects time-window + invitees in UI; requests suggestions.
2. UI calls `POST /api/ai` with prompt context: participant timezones, preferences; provider(s) are called in parallel.
3. AI returns recommended slots; user picks one.
4. Backend creates `event` in Firestore, calls Google Calendar API via stored refresh token to create provider event, stores providerEventId. Cloud Tasks schedule reminders.

**D. Purchase flow (e-shop)**

1. User selects product, hits checkout -> frontend calls `POST /api/shops/{id}/checkout`.
2. Backend creates Stripe Checkout Session (with priceId), returns session URL.
3. Stripe completes payment -> webhook `POST /api/stripe/webhook` handles `checkout.session.completed`, verifies signature, marks order in Firestore, sends fulfillment trigger (email + download link).

---

# 8. AI integration design (proxy & accounting)

* **Adapter layer:** Implement provider adapters (OpenAIAdapter, GrokAdapter). Expose same internal interface: `generate(prompt, model, options) -> { text, tokensUsed, raw }`.
* **Parallel & combined mode:** Option to call multiple providers concurrently and return either single preferred provider or a merge view (both outputs + confidence summary).
* **Rate limiting & quotas:** Per-user usage tracked in `ai_usage` collection. Enforce per-minute and per-month caps. Use token-based costing for billing/top-up.
* **Caching:** For identical prompts, cache responses in Firestore with short TTL to avoid duplicate cost.
* **Safety filter:** Pre/post prompt filtering to remove prohibited content. Use models' moderation endpoints if available.
* **Secrets:** Provider keys stored in Secret Manager; Cloud Run reads them.

---

# 9. Auth, roles & permissions

* **Firebase Auth** issues JWTs. Backend verifies tokens via Firebase Admin SDK.
* Roles: `free`, `premium`, `merchant`, `admin`. Role info stored in `users/{uid}` and enforced in backend checks.
* Sensitive actions (create shop, payouts) require `merchant` role + Stripe account linking (Connect) and additional verifications (KYC).
* Admin console (protected) for manual user support and billing adjustments.

---

# 10. Security & compliance

* **Transport:** HTTPS everywhere. Use managed TLS on Cloud Run / Cloud CDN.
* **Secrets:** Secret Manager + least privilege IAM.
* **PII handling:** Minimize PII in logs; redact PII at ingestion points. Use KMS for optional CMEK.
* **PCI:** Use Stripe Checkout/Elements; do not store card data. Ensure webhook signature verification and TLS enforcement.
* **Encryption:** GCP-managed encryption in transit & at rest. Option: CMEK for sensitive workloads.
* **Data residency & privacy:** Implement data export & deletion endpoints per GDPR/CCPA.
* **Access control:** Use IAM + Firebase Auth for runtime.
* **Rate-limits & abuse prevention:** Implement per-user throttles, CAPTCHA for high-risk endpoints.
* **Audit logging:** Enable Cloud Audit Logs for admin ops.

---

# 11. Observability & alerting

* **Logging:** Cloud Logging for structured logs (request id, user id masked), errors, AI cost logs.
* **Metrics:** Cloud Monitoring custom metrics (requests/sec, avg latency, error rate, token consumption).
* **Dashboards:** Looker Studio dashboards fed by BigQuery for product metrics (DAU, retention, conversion).
* **Alerts:** PagerDuty/Email alerts for high error rates, low disk/DB quotas, webhook failures, and unusual AI spending.
* **Tracing:** Cloud Trace for request latency across Cloud Run services.

---

# 12. Scalability & availability

* **Cloud Run** autoscaling with concurrency tuning to balance cost vs latency. Cold start mitigations (min instances for critical endpoints).
* **Firestore** scales horizontally; use batched writes, avoid hot document patterns (e.g., per-item counters should use distributed counter patterns).
* **GCS** for asset storage with CDN caching (Cloud CDN).
* **BigQuery** for analytics: partitioned tables to control costs.
* **Global rollout:** Use regional Cloud Run + multi-region Firestore or separate regional projects for strict locality.

---

# 13. Cost & budgeting (high-level)

* **Predictable costs:** Cloud Run (compute), Firestore (reads/writes/storage), GCS (storage/egress), BigQuery (storage/query), AI API spend (variable), Stripe fees (per txn).
* **Optimization levers:** Batch writes/reads, aggressive CDN caching, pre-warm instances for predictable traffic, caching AI outputs, token quotas.
* **Estimate:** Build a runbook for AI spend alerts — e.g., daily spend thresholds to disable free model calls if exceeded.

---

# 14. CI/CD & infra-as-code

* **Build:** Cloud Build triggers on commits to main; build images and push to Artifact Registry.
* **Deploy:** Cloud Build deploys to Cloud Run (staging/prod) with separate service accounts.
* **Secrets:** CI uses a service account with minimal permissions to read required secrets for deployment.
* **IaC:** Terraform modules for Artifact Registry, Cloud Run services, Secret Manager, IAM bindings, Pub/Sub topics, Cloud Scheduler entries, and BigQuery datasets.
* **Branch strategy:** `main` = prod, `develop` = staging, feature branches PR -> automated tests, preview environment (temporary Cloud Run service per PR).

---

# 15. MVP timeline & milestones (suggested)

* **Week 0:** Project scaffold, GCP project, enable APIs, basic CI template.
* **Week 1:** Implement auth (Firebase), Firestore models (users/blogs/diaries), Next.js base UI.
* **Week 2:** Blog CRUD, diary creation + share links, template storage (GCS).
* **Week 3:** AI proxy (OpenAI integration), basic AI assistant UI, token accounting.
* **Week 4:** Planner UI (local events), Stripe subscription (premium), billing webhooks.
* **Week 5:** Deploy to staging, run E2E tests, invite beta users.
* **Month 2–3:** Iterate, add shops, export to BigQuery, analytics dashboards, games (lightweight), bill-pay strategy research.

---

# 16. Risks & mitigations

* **AI cost overrun:** implement token quotas, caching, pre-flight cost estimation, and daily spend alerts.
* **Firestore hot-spot writes:** avoid single-document counters; use distributed counters.
* **PCI/regulatory exposure (bill pay):** start with reminders and manual payment links; partner with regulated bill-pay providers for direct integration.
* **Provider lock-in:** abstract provider APIs — allow swapping or adding providers.
* **Privacy breach:** encrypt sensitive fields; strict IAM & logging policies.

---

# 17. Appendices

## A — Shortlist of GCP services and purpose

* Firestore (DB) — flexible documents
* Cloud Storage (GCS) — media/templates/assets
* Cloud Run — backend & SSR
* Firebase Auth — identity
* Artifact Registry — container images
* Cloud Build — CI/CD
* Secret Manager — API keys
* Pub/Sub + Cloud Tasks — background processing
* Cloud Scheduler — cron jobs
* BigQuery + Looker Studio — analytics & dashboards
* Cloud Monitoring & Logging — observability

## B — Security checklist (quick)

* Secret Manager used for all provider keys
* HTTPS + HSTS enabled
* Stripe webhooks signature verification
* Firebase token verification on all backend endpoints
* PII redaction in logs
* Data export & deletion endpoints implemented

## C — Next immediate technical tasks (developer-ready)

1. Implement Firestore document models + minimal index definitions.
2. Build AIAdapter interface + OpenAIAdapter minimal implementation.
3. Implement `POST /api/ai` route with key read from Secret Manager.
4. Create `POST /api/diaries` and `POST /api/diaries/{id}/share`.
5. Add Stripe Checkout basic flow + webhook endpoint.

---

# 18. Closing & how I can help next

I can immediately generate:

* The full design doc as a downloadable markdown file.
* Terraform skeleton for the above GCP resources.
* The Django backend scaffolding for the core endpoints (`/api/ai`, diary share, blog CRUD`) wired to Firestore.
* A small Next.js UI prototype for blog + diary creation and AI assistant integration.

Which of those would you like me to produce next?
