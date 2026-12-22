import time
from collections import deque

from PySide6.QtCore import QObject, Signal, Property, Slot, QTimer

from mock_predictor import MockPredictor
from monitoring_adapter import load_config
from monitor import evaluate


# DEMO SETTINGS – provisional, not real turbine safety limits
BLADE_COUNT = 24
UPDATE_MS = 1000
WARN_LIMIT = 75.0
DANGER_LIMIT = 90.0
HISTORY_SECONDS = 120


BLADES = [f"Blade_{i + 1:02d}" for i in range(BLADE_COUNT)]


class MonitoringFeed(QObject):

    reading = Signal(int, float)

    # Rithika can connect this signal to raiseFromBackend()
    backendAlert = Signal(int, float, str)

    def __init__(self, parent=None):
        super().__init__(parent)

        self._start = time.time()

        # Demo temperature predictor
        self.predictor = MockPredictor(
            base=60.0,
            peak=100.0
        )

        # Load existing configuration
        self.config = load_config()

        # DEMO thresholds – override provisional config thresholds
        self.config["warning_threshold"] = WARN_LIMIT
        self.config["critical_threshold"] = DANGER_LIMIT

        self._temps = [60.0] * BLADE_COUNT

        self._history = [
            deque() for _ in range(BLADE_COUNT)
        ]

        # Preserve monitoring state between updates
        self._prev_state = None

        # DEMO COORDINATES:
        # Temporary 4-row x 6-column layout.
        # Replace after Karthik provides the actual 3D mesh mapping.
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

        elapsed = time.time() - self._start

        # Generate the 2D temperature grid
        grid = self.predictor.predict_grid(elapsed)

        # Evaluate complete grid using existing monitoring system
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

        # Extract temperature for each blade using DEMO coordinates
        for index, (row, col) in enumerate(self.demo_coordinates):

            value = round(float(grid[row, col]), 2)

            self._temps[index] = value

            history = self._history[index]

            history.append((elapsed, value))

            while history and history[0][0] < elapsed - HISTORY_SECONDS:
                history.popleft()

            self.reading.emit(index, value)

        # Convert backend alert to Rithika's requested format
        alert = result["alert"]

        if alert is not None and alert["level"] != previous_alert:

            # Select hottest sampled blade for demo alert mapping
            blade_index = max(
                range(BLADE_COUNT),
                key=lambda i: self._temps[i]
            )

            blade_temperature = self._temps[blade_index]

            level = alert["level"].lower()

            self.backendAlert.emit(
                blade_index,
                blade_temperature,
                level
            )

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
        return WARN_LIMIT

    def _danger(self):
        return DANGER_LIMIT

    def _start_epoch(self):
        return self._start

    names = Property(list, _names, constant=True)
    warnLimit = Property(float, _warn, constant=True)
    dangerLimit = Property(float, _danger, constant=True)
    startEpoch = Property(float, _start_epoch, constant=True)