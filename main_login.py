"""main_login.py - login first, then the QML dashboard."""
import sys
from pathlib import Path

from PySide6.QtCore import QUrl
from PySide6.QtQml import QQmlApplicationEngine
from PySide6.QtWidgets import QApplication

from login_window import LoginWindow
from temperature_feed import TemperatureFeed, BLADES
from bridge.prediction_bridge import PredictionBridge   # Task 7: prediction
from bridge.limits import load_limits                   # Task 7: limits
from bridge.alert_manager import AlertManager           # Task 8: alerts

BASE = Path(__file__).parent

class AeroTwinApp:
    def __init__(self):
        self.engine = None
        self.feed = None
        self.prediction_bridge = None
        self.alert_manager = None
        self.login = LoginWindow()
        self.login.login_success.connect(self.show_dashboard)
        self.login.showMaximized()

    def show_dashboard(self, username):
        self.feed = TemperatureFeed() # Day 5: fake temperatures for the cards
        self.prediction_bridge = PredictionBridge()
        self.alert_manager = AlertManager(BLADES)
        self.feed.reading.connect(self.alert_manager.checkReading)
        self.engine = QQmlApplicationEngine()
        context = self.engine.rootContext()
        context.setContextProperty("tempFeed", self.feed)
        context.setContextProperty("currentUser", username)
        context.setContextProperty("predictionBridge", self.prediction_bridge)
        context.setContextProperty("alertManager", self.alert_manager)
        context.setContextProperty("limits", load_limits())
        self.engine.load(QUrl.fromLocalFile(str(BASE / "qml" / "Main.qml")))
        if not self.engine.rootObjects():
            print("Main.qml failed to load")
            return
        self.login.close()

if __name__ == "__main__":
    app = QApplication(sys.argv)
    controller = AeroTwinApp() # keep this variable so Python does not delete it
    sys.exit(app.exec())
