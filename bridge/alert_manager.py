from datetime import datetime
from PySide6.QtCore import QObject, Signal, Slot, Property

from bridge.limits import load_limits

LEVELS = {"normal": 0, "warning": 1, "critical": 2}


class AlertManager(QObject):
    alertRaised = Signal("QVariantMap")
    historyChanged = Signal()

    def __init__(self, blade_names, parent=None):
        super().__init__(parent)
        self._names = list(blade_names)
        self._limits = load_limits()
        self._state = {}        # blade index -> "normal" / "warning" / "critical"
        self._history = []      # newest first
        self._next_id = 1

    def _level_for(self, value):
        # REPLACE this check with Sureshni's evaluate() once she confirms what it returns
        if value >= self._limits["critical"]:
            return "critical"
        if value >= self._limits["warning"]:
            return "warning"
        return "normal"

    @Slot(int, float)
    def checkReading(self, index, value):
        level = self._level_for(value)
        previous = self._state.get(index, "normal")
        self._state[index] = level
        # raise an alert only when the level gets worse, so the same alert never repeats
        if LEVELS[level] > LEVELS[previous]:
            alert = {
                "id": self._next_id,
                "time": datetime.now().strftime("%H:%M:%S"),
                "blade": self._names[index],
                "value": round(value, 1),
                "level": level,
                "acknowledged": False,
            }
            self._next_id += 1
            self._history.insert(0, alert)
            del self._history[100:]
            self.alertRaised.emit(alert)
            self.historyChanged.emit()

    @Slot(int)
    def acknowledge(self, alert_id):
        for alert in self._history:
            if alert["id"] == alert_id:
                alert["acknowledged"] = True
        self.historyChanged.emit()

    def _get_history(self):
        return list(self._history)

    history = Property("QVariantList", _get_history, notify=historyChanged)
