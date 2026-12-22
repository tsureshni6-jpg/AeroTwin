import bridge.alert_manager as alert_manager_module
from bridge.alert_manager import AlertManager


def _make_manager(monkeypatch):
    monkeypatch.setattr(
        alert_manager_module,
        "load_limits",
        lambda: {"warning": 75.0, "critical": 90.0},
    )
    mgr = AlertManager(["Blade A", "Blade B"])
    raised = []
    mgr.alertRaised.connect(raised.append)
    return mgr, raised


def test_escalation_and_no_repeat_for_check_reading(monkeypatch):
    mgr, raised = _make_manager(monkeypatch)

    # Normal reading -> no alert
    mgr.checkReading(0, 60.0)
    mgr.checkReading(0, 65.0)
    assert len(raised) == 0

    # Normal -> warning -> exactly one alert
    mgr.checkReading(0, 75.0)
    assert len(raised) == 1
    assert raised[0]["level"] == "warning"
    assert raised[0]["blade"] == "Blade A"

    # Repeated warning readings -> no additional alerts
    mgr.checkReading(0, 75.0)
    mgr.checkReading(0, 82.0)
    assert len(raised) == 1

    # Warning -> critical -> exactly one more alert
    mgr.checkReading(0, 90.0)
    assert len(raised) == 2
    assert raised[1]["level"] == "critical"

    # Repeated critical readings -> no additional alerts
    mgr.checkReading(0, 90.0)
    mgr.checkReading(0, 99.0)
    assert len(raised) == 2

    assert len(mgr.history) == 2


def test_raise_from_backend_never_repeats(monkeypatch):
    mgr, raised = _make_manager(monkeypatch)

    mgr.raiseFromBackend(1, 78.0, "warning")
    mgr.raiseFromBackend(1, 80.0, "warning")
    assert len(raised) == 1
    assert raised[0]["level"] == "warning"
    assert raised[0]["blade"] == "Blade B"

    mgr.raiseFromBackend(1, 95.0, "critical")
    mgr.raiseFromBackend(1, 96.0, "critical")
    assert len(raised) == 2
    assert raised[1]["level"] == "critical"

    # Lower level while already critical should not raise again
    mgr.raiseFromBackend(1, 80.0, "warning")
    assert len(raised) == 2
