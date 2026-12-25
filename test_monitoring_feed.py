import numpy as np
import pytest

from PySide6.QtWidgets import QApplication
from monitoring_feed import MonitoringFeed


@pytest.fixture(scope="session")
def app():
    return QApplication.instance() or QApplication([])


@pytest.fixture
def feed(app):
    monitoring = MonitoringFeed()
    monitoring._timer.stop()

    yield monitoring

    monitoring._timer.stop()


def test_24_blades_supported(feed):
    assert len(feed.names) == 24
    assert feed.names[0] == "Blade_01"
    assert feed.names[-1] == "Blade_24"


def test_temperature_snapshot(feed):
    snapshot = feed.snapshot()

    assert len(snapshot) == 24
    assert all(isinstance(value, float) for value in snapshot)


def test_demo_limits(feed):
    assert feed.warnLimit == 75.0
    assert feed.dangerLimit == 90.0


def test_history_storage(feed):
    history = feed.history(0)

    assert len(history) >= 1
    assert len(history[0]) == 2


def test_invalid_blade_history(feed):
    assert feed.history(-1) == []
    assert feed.history(24) == []


def test_warning_alert(feed):
    alerts = []

    feed.backendAlert.connect(
        lambda index, temperature, level:
        alerts.append((index, temperature, level))
    )

    feed.predictor.predict_grid = (
        lambda t, n=21: np.full((n, n), 80.0)
    )

    feed._step()

    assert len(alerts) == 1
    assert alerts[0][2] == "warning"


def test_critical_alert(feed):
    alerts = []

    feed.backendAlert.connect(
        lambda index, temperature, level:
        alerts.append((index, temperature, level))
    )

    feed.predictor.predict_grid = (
        lambda t, n=21: np.full((n, n), 95.0)
    )

    feed._step()

    assert len(alerts) == 1
    assert alerts[0][2] == "critical"


def test_duplicate_alert_prevention(feed):
    alerts = []

    feed.backendAlert.connect(
        lambda index, temperature, level:
        alerts.append(level)
    )

    feed.predictor.predict_grid = (
        lambda t, n=21: np.full((n, n), 80.0)
    )

    feed._step()
    feed._step()

    assert alerts == ["warning"]


def test_alert_recovery(feed):
    alerts = []

    feed.backendAlert.connect(
        lambda index, temperature, level:
        alerts.append(level)
    )

    feed.predictor.predict_grid = (
        lambda t, n=21: np.full((n, n), 80.0)
    )

    feed._step()

    feed.predictor.predict_grid = (
        lambda t, n=21: np.full((n, n), 60.0)
    )

    feed._step()

    assert alerts == ["warning"]
    assert feed._prev_state["alert"] is None

def test_dashboard_metrics_updated(feed):
    feed.predictor.predict_grid = (
        lambda t, n=21: np.full((n, n), 80.0)
    )

    feed._step()

    assert feed.meanTemp == pytest.approx(80.0)
    assert feed.riskLevel in ("LOW", "MEDIUM", "HIGH", "CRITICAL")
    assert isinstance(feed.trend, str)
    assert isinstance(feed.riseRate, float)
    assert feed.timeToCritical is None or isinstance(
        feed.timeToCritical, (int, float)
    )


def test_metrics_changed_signal(feed):
    updates = []

    feed.metricsChanged.connect(
        lambda: updates.append(True)
    )

    feed.predictor.predict_grid = (
        lambda t, n=21: np.full((n, n), 80.0)
    )

    feed._step()

    assert len(updates) == 1
