import sys
from pathlib import Path

from PySide6.QtGui import QGuiApplication, QIcon
from PySide6.QtQml import QQmlApplicationEngine

from bridge.prediction_bridge import PredictionBridge
from bridge.limits import load_limits
from bridge.model_info import ModelInfo


def main():
    app = QGuiApplication(sys.argv)
    app.setWindowIcon(QIcon(str(Path(__file__).parent / "assets" / "logo" / "aerotwin-mark-256.png")))

    engine = QQmlApplicationEngine()

    prediction_bridge = PredictionBridge()  # keep this variable so Python does not delete it
    model_info = ModelInfo()                # keep reference alive while QML uses it
    engine.rootContext().setContextProperty("predictionBridge", prediction_bridge)
    engine.rootContext().setContextProperty("limits", load_limits())
    engine.rootContext().setContextProperty("modelInfo", model_info)

    qml_file = Path(__file__).parent / "qml" / "Main.qml"

    engine.load(str(qml_file))

    if not engine.rootObjects():
        print("Error: Unable to load Main.qml")
        return 1

    print("AeroTwin QML Application Started!")

    return app.exec()


if __name__ == "__main__":
    sys.exit(main())