import httpx
from fastapi import HTTPException, UploadFile
from app.core.config import Settings
from app.schemas import EstimateRead


class AIService:
    def __init__(self, settings: Settings):
        self.settings = settings

    async def estimate(self, front: UploadFile, side: UploadFile, height_cm: float) -> EstimateRead:
        files = {
            "front": (front.filename or "front.jpg", await front.read(), front.content_type),
            "side": (side.filename or "side.jpg", await side.read(), side.content_type),
        }
        try:
            async with httpx.AsyncClient(timeout=self.settings.ai_service_timeout_seconds) as client:
                response = await client.post(f"{self.settings.ai_service_url}/v1/measurements/estimate", files=files, data={"height_cm": height_cm})
                response.raise_for_status()
                return EstimateRead.model_validate(response.json())
        except httpx.TimeoutException as exc:
            raise HTTPException(504, "Measurement processing timed out. Please try again.") from exc
        except (httpx.HTTPError, ValueError) as exc:
            raise HTTPException(502, "Measurement service is temporarily unavailable.") from exc

