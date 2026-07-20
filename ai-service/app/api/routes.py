import asyncio
import time
from collections import defaultdict, deque
from fastapi import APIRouter, File, Form, HTTPException, Request, UploadFile
from pydantic import BaseModel
from app.config import get_settings
from app.measurements import estimate_measurements, pose_pair_issue, quality_score
from app.pose import PoseDetector

router = APIRouter(prefix="/v1/measurements")
detector = PoseDetector()
requests_by_ip: dict[str, deque[float]] = defaultdict(deque)


class EstimateResponse(BaseModel):
    chest: float | None = None
    waist: float | None = None
    shoulder: float | None = None
    sleeve_length: float | None = None
    confidence: float
    quality: str
    retake_required: bool
    message: str | None = None


def enforce_rate_limit(request: Request) -> None:
    now, limit = time.monotonic(), get_settings().ai_rate_limit_per_minute
    key = request.client.host if request.client else "unknown"
    bucket = requests_by_ip[key]
    while bucket and bucket[0] < now - 60: bucket.popleft()
    if len(bucket) >= limit: raise HTTPException(429, "Too many measurement requests. Please wait and retry.")
    bucket.append(now)


@router.post("/estimate", response_model=EstimateResponse)
async def estimate(request: Request, front: UploadFile = File(), side: UploadFile = File(), height_cm: float = Form(ge=80, le=250)):
    enforce_rate_limit(request)
    front_bytes, side_bytes = await front.read(), await side.read()
    maximum = get_settings().max_upload_bytes
    if not front_bytes or not side_bytes or len(front_bytes) > maximum or len(side_bytes) > maximum:
        raise HTTPException(413, "Each photo must be non-empty and under 6 MB")
    front_pose, side_pose = await asyncio.gather(asyncio.to_thread(detector.detect, front_bytes), asyncio.to_thread(detector.detect, side_bytes))
    if not front_pose or not side_pose:
        return EstimateResponse(confidence=0, quality="poor", retake_required=True, message="Full body landmarks were not found in both photos.")
    confidence = quality_score(front_pose, side_pose)
    if confidence < 0.65:
        return EstimateResponse(confidence=confidence, quality="poor", retake_required=True, message="Pose visibility is low. Use better light and keep your full body in frame.")
    orientation_issue = pose_pair_issue(front_pose, side_pose)
    if orientation_issue:
        return EstimateResponse(confidence=confidence, quality="poor", retake_required=True, message=orientation_issue)
    values = estimate_measurements(front_pose, side_pose, height_cm)
    return EstimateResponse(**values, confidence=confidence, quality="good" if confidence >= 0.8 else "fair", retake_required=False)
