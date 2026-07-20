import cv2
import mediapipe as mp
import numpy as np
from threading import Lock
from app.measurements import Point, PoseFrame


class PoseDetector:
    def __init__(self) -> None:
        self._pose = mp.solutions.pose.Pose(static_image_mode=True, model_complexity=1, min_detection_confidence=0.6)
        self._lock = Lock()

    def detect(self, image_bytes: bytes) -> PoseFrame | None:
        image = cv2.imdecode(np.frombuffer(image_bytes, np.uint8), cv2.IMREAD_COLOR)
        if image is None: return None
        # MediaPipe graph instances are stateful and must not process two images concurrently.
        with self._lock:
            result = self._pose.process(cv2.cvtColor(image, cv2.COLOR_BGR2RGB))
        if not result.pose_landmarks: return None
        landmark = result.pose_landmarks.landmark
        pose = mp.solutions.pose.PoseLandmark
        aspect_ratio = image.shape[1] / image.shape[0]
        def point(index):
            item = landmark[index.value]
            # X and Y are normalized against different image dimensions. Scaling X
            # to image-height units keeps Euclidean landmark distances meaningful.
            return Point(item.x * aspect_ratio, item.y, item.visibility)
        return PoseFrame(point(pose.LEFT_SHOULDER), point(pose.RIGHT_SHOULDER), point(pose.LEFT_HIP), point(pose.RIGHT_HIP), point(pose.LEFT_ELBOW), point(pose.LEFT_WRIST), point(pose.NOSE), point(pose.LEFT_ANKLE))
