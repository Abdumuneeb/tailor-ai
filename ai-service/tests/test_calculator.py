import pytest
from app.measurements import Point, PoseFrame, estimate_measurements, pose_pair_issue, quality_score


def frame(depth=False, visibility=0.95):
    shoulder_left = Point(0.4, 0.25, visibility)
    shoulder_right = Point(0.58 if depth else 0.62, 0.25, visibility)
    return PoseFrame(shoulder_left, shoulder_right, Point(0.43, 0.55, visibility), Point(0.59, 0.55, visibility), Point(0.34, 0.42, visibility), Point(0.30, 0.62, visibility), Point(0.5, 0.05, visibility), Point(0.48, 0.95, visibility))


def test_measurements_are_plausible_and_typed():
    result = estimate_measurements(frame(), frame(depth=True), 175)
    assert set(result) == {"chest", "waist", "shoulder", "sleeve_length"}
    assert all(value > 0 for value in result.values())
    assert result["chest"] > result["shoulder"]
    assert 38 <= result["shoulder"] <= 55
    assert 50 <= result["sleeve_length"] <= 70
    assert 80 <= result["chest"] <= 121
    assert 68 <= result["waist"] <= 109


def test_height_scales_measurements_linearly():
    short = estimate_measurements(frame(), frame(depth=True), 150)
    tall = estimate_measurements(frame(), frame(depth=True), 180)
    assert tall["shoulder"] == pytest.approx(short["shoulder"] * 1.2, abs=0.2)


def test_quality_is_mean_visibility():
    assert quality_score(frame(visibility=0.9), frame(visibility=0.9)) == pytest.approx(0.9)


def test_same_orientation_requires_retake():
    assert pose_pair_issue(frame(), frame()) is not None


def test_narrow_side_pose_is_accepted():
    assert pose_pair_issue(frame(), frame(depth=True)) is None
