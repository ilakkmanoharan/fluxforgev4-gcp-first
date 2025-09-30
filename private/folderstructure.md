fluxforgev4-gcp-first/
├── .env.local                  # Shared environment variables (GCP, OpenAI, etc.)
├── package.json
├── next.config.js
├── pages/                      # Next.js frontend pages
│   ├── index.js
│   └── api/
│       └── test-firestore.js  # Next.js API route
├── public/
├── styles/
├── lib/                        # Shared Node.js helpers
│   └── firestore.js            # Firestore connection for Next.js
├── web/                        # Optional: React components used in Next.js
│   └── components/
├── api/                        # Django API
│   └── fluxforge/
│       ├── __init__.py
│       ├── asgi.py
│       ├── wigs.py
│       ├── posts/
│       │   └── migrations/
│       └── users/
