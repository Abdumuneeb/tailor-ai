from dataclasses import dataclass
from math import sqrt


@dataclass(frozen=True)
class Point:
    x: float
    y: float
    visibility: float = 1.0


@dataclass(frozen=True)
class PoseFrame:
    left_shoulder: Point
    right_shoulder: Point
    left_hip: Point
    right_hip: Point
    left_elbow: Point
    left_wrist: Point
    nose: Point
    left_ankle: Point


def distance(a: Point, b: Point) -> float:
    return sqrt((a.x - b.x) ** 2 + (a.y - b.y) ** 2)


def body_scale(frame: PoseFrame, height_cm: float) -> float:
    visible_height = distance(frame.nose, frame.left_ankle)
    if visible_height <= 0.05:
        raise ValueError("Visible body height is too small")
    # Nose-to-ankle is approximately 92% of standing height.
    return height_cm * 0.92 / visible_height


def estimate_measurements(front: PoseFrame, side: PoseFrame, height_cm: float) -> dict[str, float]:
    front_scale, side_scale = body_scale(front, height_cm), body_scale(side, height_cm)
    raw_shoulder = distance(front.left_shoulder, front.right_shoulder) * front_scale
    hip_width = distance(front.left_hip, front.right_hip) * front_scale
    side_hip_width = distance(side.left_hip, side.right_hip) * side_scale
    raw_sleeve = (distance(front.left_shoulder, front.left_elbow) + distance(front.left_elbow, front.left_wrist)) * front_scale
    shoulder = min(max(raw_shoulder, height_cm * 0.22), height_cm * 0.31)
    sleeve = min(max(raw_sleeve, height_cm * 0.29), height_cm * 0.40)
    # The side projection corrects the circumference within a deliberately small
    # band; two RGB photos cannot recover true body depth without calibration.
    side_factor = min(max((side_hip_width / max(hip_width, 1)) / 0.65, 0.88), 1.12)
    chest = min(max(shoulder * 2.15 * side_factor, height_cm * 0.47), height_cm * 0.69)
    waist = min(max(hip_width * 2.55 * side_factor, height_cm * 0.39), height_cm * 0.62)
    return {"chest": round(chest, 1), "waist": round(waist, 1), "shoulder": round(shoulder, 1), "sleeve_length": round(sleeve, 1)}


def quality_score(*frames: PoseFrame) -> float:
    points = [value for frame in frames for value in frame.__dict__.values()]
    return round(sum(point.visibility for point in points) / len(points), 3)


def pose_pair_issue(front: PoseFrame, side: PoseFrame) -> str | None:
    front_width = distance(front.left_shoulder, front.right_shoulder)
    side_width = distance(side.left_shoulder, side.right_shoulder)
    if front_width < 0.06:
        return "Move closer while keeping your full body visible in the front photo."
    if abs(front.left_shoulder.y - front.right_shoulder.y) > 0.10:
        return "Keep both shoulders level in the front photo."
    if side_width >= front_width * 0.90:
        return "The side photo looks front-facing. Turn your body sideways and retake it."
    return None
