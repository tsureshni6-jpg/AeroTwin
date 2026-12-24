import pytest

from backend.physics.early_warning_3d import EarlyWarning3D


def test_normal_temperature():
    monitor = EarlyWarning3D(70, 90)
    assert monitor.evaluate(50) == "NORMAL"


def test_warning_temperature():
    monitor = EarlyWarning3D(70, 90)
    assert monitor.evaluate(75) == "WARNING"


def test_critical_temperature():
    monitor = EarlyWarning3D(70, 90)
    assert monitor.evaluate(95) == "CRITICAL"


def test_critical_risk_score():
    monitor = EarlyWarning3D(70, 90)

    score, level = monitor.calculate_risk(95, 2)

    assert score == 100.0
    assert level == "CRITICAL"


def test_risk_score_range():
    monitor = EarlyWarning3D(70, 90)

    score, level = monitor.calculate_risk(50, 2)

    assert 0 <= score <= 100
    assert level in ["LOW", "MODERATE", "HIGH", "CRITICAL"]


def test_warning_reason():
    monitor = EarlyWarning3D(70, 90)

    reason = monitor.generate_reason(75, 2, "HIGH")

    assert "warning threshold" in reason.lower()


def test_invalid_thresholds():
    with pytest.raises(ValueError):
        EarlyWarning3D(90, 70)


def test_equal_thresholds():
    with pytest.raises(ValueError):
        EarlyWarning3D(70, 70)