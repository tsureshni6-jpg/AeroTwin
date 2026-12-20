from PySide6.QtCore import QObject, Signal, Slot, QRunnable, QThreadPool
from bridge.predictor import predict


class _Worker(QRunnable):
    def __init__(self, bridge, x, y, minutes):
        super().__init__()
        self.bridge = bridge
        self.args = (x, y, minutes)

    def run(self):
        try:
            result = predict(*self.args)
            self.bridge.predictionReady.emit(result)
        except Exception as e:
            self.bridge.predictionFailed.emit(f"Prediction failed: {e}")


class PredictionBridge(QObject):
    predictionReady = Signal("QVariantMap")
    predictionFailed = Signal(str)

    @Slot(float, float, float)
    def runPrediction(self, x, y, minutes):
        QThreadPool.globalInstance().start(_Worker(self, x, y, minutes))