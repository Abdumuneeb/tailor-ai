import json
import logging
from fastapi import FastAPI
from app.api.routes import router


class JsonFormatter(logging.Formatter):
    def format(self, record): return json.dumps({"level": record.levelname, "message": record.getMessage()})


handler = logging.StreamHandler(); handler.setFormatter(JsonFormatter())
logging.basicConfig(level=logging.INFO, handlers=[handler], force=True)
app = FastAPI(title="Fitting AI Measurement Service", version="0.1.0")
app.include_router(router)


@app.get("/health")
def health() -> dict[str, str]: return {"status": "ok"}

