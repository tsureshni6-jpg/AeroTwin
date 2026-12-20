
"""temperature_feed.py - fake blade temperatures (all values are PROVISIONAL)."""

import math
import random
import time
from collections import deque

from PySide6.QtCore import Property, QObject, QTimer, Signal, Slot

# ------------- PROVISIONAL SETTINGS -------------
BLADE_COUNT = 24
UPDATE_MS = 1000
WARN_LIMIT = 75.0
DANGER_LIMIT = 90.0
HISTORY_SECONDS = 120
# ------------------------------------------------

BLADES = [f"Blade_{i + 1:02d}" for i in range(BLADE_COUNT)]


class TemperatureFeed(QObject):
    reading = Signal(int, float)

    def __init__(self, parent=None):
        super().__init__(parent)
        self._start = time.time()
        self._tick = 0
        self._temps = [60.0 + (i % 6) * 2 for i in range(BLADE_COUNT)]
        self._history = [deque() for _ in range(BLADE_COUNT)]

        self._step()

        self._timer = QTimer(self)
        self._timer.timeout.connect(self._step)
        self._timer.start(UPDATE_MS)

    def _step(self):
        self._tick += 1
        now = time.time() - self._start

        for i in range(BLADE_COUNT):
            wave = 12 * math.sin(self._tick / 9 + i * 0.5)
            hot = 10 if i % 8 == 3 else 0

            value = round(
                72 + wave + hot + random.uniform(-1.0, 1.0), 1
            )

            self._temps[i] = value

            history = self._history[i]
            history.append((now, value))

            while history and history[0][0] < now - HISTORY_SECONDS:
                history.popleft()

            self.reading.emit(i, value)

    @Slot(result="QVariantList")
    def snapshot(self):
        """Latest temperature of every blade."""
        return list(self._temps)

    @Slot(int, result="QVariantList")
    def history(self, index):
        """List of [seconds since start, temperature]."""
        return [[t, v] for t, v in self._history[index]]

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
