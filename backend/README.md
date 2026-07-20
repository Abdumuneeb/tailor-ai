# Backend

FastAPI + SQLAlchemy marketplace API.

## Run

Set `DATABASE_URL`, then run `pip install -r requirements.txt`, `python -m app.db.seed`, and `uvicorn app.main:app --reload`. For tests, run `pytest` from this folder. SQLite is supported by tests; production uses PostgreSQL.

Development requests use `Bearer dev:<uuid>`. Set `AUTH_MODE=firebase` and provide Firebase Admin credentials before production use.

For a credential-free local demo on Windows, run `./run_local.ps1`. It uses `backend/fitting.db`, seeds demo records once, stores uploaded order photos under `backend/uploads`, and listens on all interfaces for phone testing.
