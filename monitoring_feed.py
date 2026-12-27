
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

    def __init__(self, parent=None):
        super().__init__(parent)

        self._start = time.time()

        self.predictor = MockPredictor(
            base=60.0,
            peak=100.0
        )

        # Original configured rotor thresholds
        self.rotor_config = load_config()

        # Separate demo configuration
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
        Safely receive and process a temperature frame
        from the rotor visualization module.
        """

        # Get previous state only for an active external source
        previous_state = (
            self._prev_state
            if self._external_frame_active
            else None
        )

        previous_alert = (
            previous_state["alert"]
            if previous_state else None
        )

        # Extract readings before changing monitoring mode
        readings = frame.feed_readings("max_temp")

        if len(readings) != BLADE_COUNT:
            raise ValueError(
                "Rotor frame must contain exactly 24 blade readings."
            )

        readings = [float(value) for value in readings]

        # Validate and evaluate using rotor configuration
        # Invalid data must not stop the demo timer
        result, new_state = evaluate_monitor(
            frame,
            evaluate,
            self.rotor_config,
            previous_state
        )

        elapsed = float(frame.time)

        # Switch to external mode only after successful evaluation
        if not self._external_frame_active:

            self._timer.stop()

            self._external_frame_active = True

            self.config = self.rotor_config

            self.limitsChanged.emit()

        self._prev_state = new_state

        # Update 24 blade temperatures and histories
        for index, temperature in enumerate(readings):

            value = round(temperature, 2)

            self._temps[index] = value

            history = self._history[index]
            history.append((elapsed, value))

            while history and history[0][0] < elapsed - HISTORY_SECONDS:
                history.popleft()

            self.reading.emit(index, value)

        # Identify actual hotspot blade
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
