import pytest
import pandas as pd
from backend.physics import alert_history_3d as ah


@pytest.fixture
def alert_file(tmp_path, monkeypatch):
    path = tmp_path / "alert_history.csv"
    monkeypatch.setattr(ah, "ALERT_FILE", path)
    return path


def create_alert(status="WARNING", temperature=75, risk_score=50):
    return {
        "time": 1,
        "temperature": temperature,
        "previous_temperature": 65,
        "temperature_rise": 10,
        "rate_of_increase": 2.5,
        "x": 1.0,
        "y": 2.0,
        "z": 3.0,
        "status": status,
        "risk_score": risk_score,
        "risk_level": status,
        "warning_threshold": 70,
        "critical_threshold": 90,
        "alert_reason": "Test alert"
    }


def test_warning_alert_saved(alert_file):
    assert ah.save_alert(create_alert()) is True
    history = pd.read_csv(alert_file)
    assert len(history) == 1
    assert history.iloc[0]["status"] == "WARNING"


def test_duplicate_status_prevented(alert_file):
    assert ah.save_alert(create_alert()) is True
    assert ah.save_alert(create_alert(temperature=80)) is False
    assert len(pd.read_csv(alert_file)) == 1


def test_critical_alert_saved(alert_file):
    ah.save_alert(create_alert("WARNING"))
    assert ah.save_alert(
        create_alert("CRITICAL", 95, 100)
    ) is True

    history = pd.read_csv(alert_file)
    assert history["status"].tolist() == ["WARNING", "CRITICAL"]


def test_recovery_recorded(alert_file):
    ah.save_alert(create_alert("WARNING"))
    assert ah.save_alert(create_alert("NORMAL", 60, 10)) is True

    history = pd.read_csv(alert_file)
    assert history["status"].tolist() == ["WARNING", "NORMAL"]


def test_initial_normal_not_saved(alert_file):
    assert ah.save_alert(create_alert("NORMAL", 50, 10)) is False
    assert not alert_file.exists()


def test_invalid_status_rejected(alert_file):
    with pytest.raises(ValueError):
        ah.save_alert(create_alert("INVALID"))


def test_nan_temperature_rejected(alert_file):
    with pytest.raises(ValueError):
        ah.save_alert(create_alert(temperature=float("nan")))


def test_infinite_risk_rejected(alert_file):
    with pytest.raises(ValueError):
        ah.save_alert(create_alert(risk_score=float("inf")))


def test_risk_score_out_of_range_rejected(alert_file):
    with pytest.raises(ValueError):
        ah.save_alert(create_alert(risk_score=150))


def test_alert_history_loading(alert_file):
    ah.save_alert(create_alert("WARNING"))
    history = ah.load_alert_history()

    assert history is not None
    assert len(history) == 1
    assert history.iloc[0]["status"] == "WARNING"
