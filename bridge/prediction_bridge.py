from PySide6.QtCore import QObject, Signal, Slot, QRunnable, QThreadPool
from bridge.predictor import predict, predict_curve


class _Worker(QRunnable):
    def __init__(self, bridge, fn, args, signal):
        super().__init__()
        self.bridge = bridge
        self.fn = fn
        self.args = args
        self.signal = signal

    def run(self):
        try:
            result = self.fn(*self.args)
            self.signal.emit(result)
        except Exception as e:
            self.bridge.predictionFailed.emit(f"Prediction failed: {e}")


class PredictionBridge(QObject):
    predictionReady = Signal("QVariantMap")
    curveReady = Signal("QVariantMap")
    predictionFailed = Signal(str)

    @Slot(float, float, float)
    def runPrediction(self, x, y, minutes):
        QThreadPool.globalInstance().start(
            _Worker(self, predict, (x, y, minutes), self.predictionReady)
        )

    @Slot(float, float)
    def runCurve(self, x, y):
        QThreadPool.globalInstance().start(
            _Worker(self, predict_curve, (x, y), self.curveReady)
        )