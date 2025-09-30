Fast MVP delivering public blogs + private diaries (shareable links), themed templates, planner, AI writing/scheduling assistance, and subscription-based premium features.


create a working monorepo called fluxforgev4-gcp-first. It includes:
a Next.js frontend (/web) with public blog pages, shareable link page, simple JWT login flow
a Django + DRF backend (/api) with Posts (public/private/diary), shareable-UUID endpoint, JWT auth, and a placeholder Stripe checkout endpoint
Dockerfiles for both services + docker-compose.yml for local dev
cloudbuild.yaml for deploying to Cloud Run (example; placeholders)
.gitignore, .env.example, README, and a script to create everything
step-by-step commands for Cursor to initialize a git repo and push