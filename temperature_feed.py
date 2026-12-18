"""temperature_feed.py - fake blade temperatures that change every second (Day 5)."""
import math
import random

from PySide6.QtCore import Property, QObject, QTimer, Signal

BLADES = ["Blade 01", "Blade 02", "Blade 03", "Blade 04"]
WARN_LIMIT = 75.0    # yellow from here   - PLACEHOLDER: get the real values from your team
DANGER_LIMIT = 90.0  # red from here      - PLACEHOLDER: get the real values from your team


class TemperatureFeed(QObject):
    reading = Signal(int, float)  # blade index, temperature in degrees C

    def __init__(self, parent=None):
        super().__init__(parent)
        self._tick = 0
        self._temps = [62.0, 68.0, 72.0, 66.0]
        self._timer = QTimer(self)
        self._timer.timeout.connect(self._step)
        self._timer.start(1000)  # one new value per second

    def _step(self):
        self._tick += 1
        for i in range(len(self._temps)):
            wave = 14 * math.sin(self._tick / 9 + i)          # slow rise and fall
            self._temps[i] = 72 + wave + random.uniform(-1.5, 1.5) + i * 2
            self.reading.emit(i, round(self._temps[i], 1))

    def _names(self):
        return BLADES

    def _warn(self):
        return WARN_LIMIT

    def _danger(self):
        return DANGER_LIMIT

    names = Property(list, _names, constant=True)
    warnLimit = Property(float, _warn, constant=True)
    dangerLimit = Property(float, _danger, constant=True)