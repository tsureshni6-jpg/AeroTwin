
import numpy as np
import pytest

from config_loader import load_config
from monitor import evaluate, check_temperatures
from mock_predictor import MockPredictor


@pytest.fixture
def cfg(tmp_path):

    config = load_config("config.json")
    config["alert_csv_path"] = str(tmp_path / "alerts.csv")

    return config


# Test 1: Empty temperature rejected
def test_empty_array_rejected():

    with pytest.raises(ValueError):
        check_temperatures([])


# Test 2: NaN rejected
def test_nan_rejected():

    with pytest.raises(ValueError):
        check_temperatures([100, float("nan")])


# Test 3: Flat temperature
def test_flat_temperature_no_division_error(cfg):

    result, _ = evaluate(
        np.full((5, 5), 300.0),
        0,
        cfg
    )

    assert result["time_to_critical"] is None
    assert result["trend"] == "stable"
    assert result["alert"] is None


# Test 4: Critical alert
def test_critical_alert(cfg):

    result, _ = evaluate(
        np.full((5, 5), 900.0),
        0,
        cfg
    )

    assert result["alert"]["level"] == "CRITICAL"
    assert result["risk_level"] in ("HIGH", "CRITICAL")


# Test 5: Rising temperature
def test_rising_trend_and_time_to_critical(cfg):

    state = None

    for t in range(6):

        result, state = evaluate(
            np.full((5, 5), 300.0 + 20 * t),
            t,
            cfg,
            state
        )

    assert result["trend"] == "rising"
    assert result["time_to_critical"] > 0


# Test 6: Hysteresis
def test_hysteresis_no_flicker(cfg):

    _, state = evaluate(
        np.full((3, 3), 710.0),
        0,
        cfg
    )

    result, state = evaluate(
        np.full((3, 3), 695.0),
        1,
        cfg,
        state
    )

    assert result["alert"]["level"] == "WARNING"

    result, state = evaluate(
        np.full((3, 3), 650.0),
        2,
        cfg,
        state
    )

    assert result["alert"] is None


# Test 7: Alert logged only once
def test_alert_logged_once(cfg):

    state = None

    for t in range(5):

        _, state = evaluate(
            np.full((3, 3), 720.0),
            t,
            cfg,
            state
        )

    with open(cfg["alert_csv_path"]) as file:
        assert len(file.readlines()) == 2


# Test 8: Mock Predictor integration
def test_mock_predictor_flows_into_monitor(cfg):

    predictor = MockPredictor()
    state = None

    for t in [0, 50, 100, 200]:

        result, state = evaluate(
            predictor.predict_grid(t),
            t,
            cfg,
            state
        )

    assert result["max_temp"] > 700
