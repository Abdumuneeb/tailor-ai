# Fitting

Two-sided AI-assisted tailoring marketplace for Pakistan. This monorepo contains two Flutter app entry points, a FastAPI marketplace API, and a standalone MediaPipe measurement service.

## Quick start

1. Copy `.env.example` to `.env` and change secrets.
2. Run `docker compose up --build`.
3. Open API docs at `http://localhost:8000/docs`; the AI service is at `http://localhost:8001/docs`.

The backend starts with demo data. Development auth accepts `Authorization: Bearer dev:<actor-id>`; production must use Firebase token verification.

See [docs/architecture.md](docs/architecture.md), [docs/erd.md](docs/erd.md), and each major folder's README.

