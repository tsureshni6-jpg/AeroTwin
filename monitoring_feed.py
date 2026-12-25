import time
from collections import deque

from PySide6.QtCore import (
    QObject, Signal, Property, Slot, QTimer
)

from mock_predictor import MockPredictor
from monitoring_adapter import load_config
from monitor import evaluate
from visualization.rotor_model import evaluate_monitor


BLADE_COUNT = 24
UPDATE_MS = 1000
WARN_LIMIT = 75.0
DANGER_LIMIT = 90.0
HISTORY_SECONDS = 120

BLADES = [f"Blade_{i + 1:02d}" for i in range(BLADE_COUNT)]


class MonitoringFeed(QObject):

    reading = Signal(int, float)
    backendAlert = Signal(int, float, str)
    limitsChanged = Signal()

    # New signal for dashboard metrics
    metricsChanged = Signal()

    def __init__(self, parent=None):
        super().__init__(parent)

        self._start = time.time()

        self.predictor = MockPredictor(
            base=60.0,
            peak=100.0
        )

        self.rotor_config = load_config()

        self.demo_config = load_config()
        self.demo_config["warning_threshold"] = WARN_LIMIT
        self.demo_config["critical_threshold"] = DANGER_LIMIT

        self.config = self.demo_config
        self._external_frame_active = False

        self._temps = [60.0] * BLADE_COUNT

        self._history = [
            deque() for _ in range(BLADE_COUNT)
        ]

        self._prev_state = None

        # Dashboard metric values
        self._risk_level = "LOW"
        self._trend = "stable"
        self._rise_rate = 0.0
        self._time_to_critical = None
        self._mean_temp = 60.0

        self.demo_coordinates = [
            (
                round(2 + row * 16 / 3),
                round(2 + col * 16 / 5)
            )
            for row in range(4)
            for col in range(6)
        ]

        self._step()

        self._timer = QTimer(self)
        self._timer.timeout.connect(self._step)
        self._timer.start(UPDATE_MS)

    # Update dashboard metrics
    def _update_metrics(self, result):

        self._risk_level = result["risk_level"]
        self._trend = result["trend"]
        self._rise_rate = float(result["rise_rate"])

        self._time_to_critical = result["time_to_critical"]

        self._mean_temp = float(result["mean_temp"])

        self.metricsChanged.emit()

    def _step(self):

        if self._external_frame_active:
            return

        elapsed = time.time() - self._start

        grid = self.predictor.predict_grid(elapsed)

        previous_alert = (
            self._prev_state["alert"]
            if self._prev_state else None
        )

        result, self._prev_state = evaluate(
            grid,
            elapsed,
            self.config,
            self._prev_state
        )

        # Update dashboard metrics
        self._update_metrics(result)

        for index, (row, col) in enumerate(self.demo_coordinates):

            value = round(float(grid[row, col]), 2)

            self._temps[index] = value

            history = self._history[index]
            history.append((elapsed, value))

            while history and history[0][0] < elapsed - HISTORY_SECONDS:
                history.popleft()

            self.reading.emit(index, value)

        alert = result["alert"]

        if alert is not None and alert["level"] != previous_alert:

            blade_index = max(
                range(BLADE_COUNT),
                key=lambda i: self._temps[i]
            )

            self.backendAlert.emit(
                blade_index,
                self._temps[blade_index],
                alert["level"].lower()
            )

    def apply_frame(self, frame):
        """
        Receive and process an external temperature frame.
        """

        previous_state = (
            self._prev_state
            if self._external_frame_active
            else None
        )

        previous_alert = (
            previous_state["alert"]
            if previous_state else None
        )

        readings = frame.feed_readings("max_temp")

        if len(readings) != BLADE_COUNT:
            raise ValueError(
                "Rotor frame must contain exactly 24 blade readings."
            )

        readings = [float(value) for value in readings]

        result, new_state = evaluate_monitor(
            frame,
            evaluate,
            self.rotor_config,
            previous_state
        )

        elapsed = float(frame.time)

        if not self._external_frame_active:

            self._timer.stop()

            self._external_frame_active = True

            self.config = self.rotor_config

            self.limitsChanged.emit()

        self._prev_state = new_state

        # Update dashboard metrics for external frames
        self._update_metrics(result)

        for index, temperature in enumerate(readings):

            value = round(temperature, 2)

            self._temps[index] = value

            history = self._history[index]
            history.append((elapsed, value))

            while history and history[0][0] < elapsed - HISTORY_SECONDS:
                history.popleft()

            self.reading.emit(index, value)

        hotspot = result["hotspot"]
        blade_index = int(hotspot[0])

        alert = result["alert"]

        if alert is not None and alert["level"] != previous_alert:

            self.backendAlert.emit(
                blade_index,
                self._temps[blade_index],
                alert["level"].lower()
            )

        return result

    @Slot(result="QVariantList")
    def snapshot(self):
        return list(self._temps)

    @Slot(int, result="QVariantList")
    def history(self, index):

        if not 0 <= index < BLADE_COUNT:
            return []

        return [
            [t, v] for t, v in self._history[index]
        ]

    def _names(self):
        return BLADES

    def _warn(self):
        return self.config["warning_threshold"]

    def _danger(self):
        return self.config["critical_threshold"]

    def _start_epoch(self):
        return self._start

    # Dashboard metric getters
    def _get_risk_level(self):
        return self._risk_level

    def _get_trend(self):
        return self._trend

    def _get_rise_rate(self):
        return self._rise_rate

    def _get_time_to_critical(self):
        return self._time_to_critical

    def _get_mean_temp(self):
        return self._mean_temp

    # Existing QML properties
    names = Property(list, _names, constant=True)

    warnLimit = Property(
        float, _warn, notify=limitsChanged
    )

    dangerLimit = Property(
        float, _danger, notify=limitsChanged
    )

    startEpoch = Property(
        float, _start_epoch, constant=True
    )

    # New QML properties
    riskLevel = Property(
        str, _get_risk_level, notify=metricsChanged
    )

    trend = Property(
        str, _get_trend, notify=metricsChanged
    )

    riseRate = Property(
        float, _get_rise_rate, notify=metricsChanged
    )

    timeToCritical = Property(
        "QVariant", _get_time_to_critical, notify=metricsChanged
    )

    meanTemp = Property(
        float, _get_mean_temp, notify=metricsChanged
    )