#!/usr/bin/env bash
set -e

# Check if cloudbuild.yaml already exists
if [ -f cloudbuild.yaml ]; then
    echo "cloudbuild.yaml already exists — skipping creation."
else
    echo "Creating cloudbuild.yaml..."
    cat > cloudbuild.yaml <<'EOF'
steps:
# Build & push api image
- name: 'gcr.io/cloud-builders/docker'
  args: ['build', '-t', 'gcr.io/$PROJECT_ID/fluxforge-api:$SHORT_SHA', './api']
- name: 'gcr.io/cloud-builders/docker'
  args: ['push', 'gcr.io/$PROJECT_ID/fluxforge-api:$SHORT_SHA']

# Build & push web image
- name: 'gcr.io/cloud-builders/docker'
  args: ['build', '-t', 'gcr.io/$PROJECT_ID/fluxforge-web:$SHORT_SHA', './web']
- name: 'gcr.io/cloud-builders/docker'
  args: ['push', 'gcr.io/$PROJECT_ID/fluxforge-web:$SHORT_SHA']

# Deploy to Cloud Run (api)
- name: 'gcr.io/google.com/cloudsdktool/cloud-sdk'
  entrypoint: gcloud
  args:
    - run
    - deploy
    - fluxforge-api
    - --image=gcr.io/$PROJECT_ID/fluxforge-api:$SHORT_SHA
    - --region=$CLOUD_RUN_REGION
    - --platform=managed
    - --allow-unauthenticated

# Deploy web
- name: 'gcr.io/google.com/cloudsdktool/cloud-sdk'
  entrypoint: gcloud
  args:
    - run
    - deploy
    - fluxforge-web
    - --image=gcr.io/$PROJECT_ID/fluxforge-web:$SHORT_SHA
    - --region=$CLOUD_RUN_REGION
    - --platform=managed
    - --allow-unauthenticated

images:
- 'gcr.io/$PROJECT_ID/fluxforge-api:$SHORT_SHA'
- 'gcr.io/$PROJECT_ID/fluxforge-web:$SHORT_SHA'
EOF
fi

# Print next steps
cat <<'STEPS'

✅ NEXT STEPS (local, using docker-compose):
1. Copy .env.example to .env and customize keys:
   cp .env.example .env
   # edit .env: SECRET_KEY, STRIPE keys, etc.

2. Build and start:
   docker-compose up --build -d

3. Run migrations and create superuser:
   docker-compose exec api python manage.py migrate
   docker-compose exec api python manage.py createsuperuser

4. Visit:
   Frontend: http://localhost:3000
   Backend admin: http://localhost:8000/admin

5. To share a diary/public post:
   - In Django admin, create a post and toggle "share_enabled" to true.
     Use the `share_uuid` printed in admin to visit:
     http://localhost:3000/share/<UUID>

6. Stripe checkout placeholder:
   - Add your STRIPE_SECRET_KEY into .env and implement checkout price creation in API (stub included via stripe import).

CLEANUP & PRODUCTION TODOs:
- Lock down CORS and ALLOWED_HOSTS
- Use Cloud SQL (Postgres) in GCP for API
- Use HTTPS and a domain, add cookies security
- Proper user onboarding, email verification
- Rate limiting, caching, CSRF protections for forms
- Implement Stripe webhooks and secure them
- Add CI/CD secrets to Cloud Build or Secret Manager

STEPS
