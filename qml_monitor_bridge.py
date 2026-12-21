from PySide6.QtCore import QObject, Property, Signal


class QMLMonitorBridge(QObject):

    maxTemperatureChanged = Signal()
    meanTemperatureChanged = Signal()
    riskLevelChanged = Signal()
    alertMessageChanged = Signal()
    trendChanged = Signal()

    def __init__(self, parent=None):
        super().__init__(parent)

        self._max_temperature = 0.0
        self._mean_temperature = 0.0
        self._risk_level = "LOW"
        self._alert_message = "System monitoring started"
        self._trend = "stable"

    @Property(float, notify=maxTemperatureChanged)
    def maxTemperature(self):
        return self._max_temperature

    @Property(float, notify=meanTemperatureChanged)
    def meanTemperature(self):
        return self._mean_temperature

    @Property(str, notify=riskLevelChanged)
    def riskLevel(self):
        return self._risk_level

    @Property(str, notify=alertMessageChanged)
    def alertMessage(self):
        return self._alert_message

    @Property(str, notify=trendChanged)
    def trend(self):
        return self._trend

    def update_monitoring_data(self, result):

        self._max_temperature = float(result["max_temp"])
        self._mean_temperature = float(result["mean_temp"])
        self._risk_level = result["risk_level"]
        self._trend = result["trend"]

        alert = result.get("alert")

        if alert:
            self._alert_message = alert["message"]
        else:
            self._alert_message = "No active alerts"

        self.maxTemperatureChanged.emit()
        self.meanTemperatureChanged.emit()
        self.riskLevelChanged.emit()
        self.alertMessageChanged.emit()
        self.trendChanged.emit()