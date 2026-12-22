"""main_login.py - login first, then the QML dashboard (smooth hand-over, no white flash)."""
import sys
from pathlib import Path

from PySide6.QtCore import QTimer, QUrl
from PySide6.QtQml import QQmlApplicationEngine
from PySide6.QtWidgets import QApplication

from login_window import LoginWindow
from temperature_feed import TemperatureFeed, BLADES
from bridge.prediction_bridge import PredictionBridge   # Task 7: prediction
from bridge.limits import load_limits                   # Task 7: limits
from bridge.alert_manager import AlertManager           # Task 8: alerts

# Task 9: Sureshni's monitoring backend. Set USE_BACKEND = False to use the demo feed.
USE_BACKEND = True
try:
    from monitoring_feed import MonitoringFeed
except Exception as error:
    MonitoringFeed = None
    print("MonitoringFeed not available, using the demo feed:", error)

BASE = Path(__file__).parent


class AeroTwinApp:
    def __init__(self):
        # Everything is stored on self so Python never deletes it while QML uses it.
        self.engine = None
        self.feed = None
        self.prediction_bridge = None
        self.alert_manager = None
        self.dashboard = None
        self._login_closed = False
        self.login = LoginWindow()
        self.login.login_success.connect(self.show_dashboard)
        self.login.showMaximized()

    def _close_login(self):
        if self._login_closed:
            return
        self._login_closed = True
        self.login.close()

    def _create_feed(self):
        """Backend feed if it works, otherwise the demo feed. Returns (feed, is_backend)."""
        if USE_BACKEND and MonitoringFeed is not None:
            try:
                return MonitoringFeed(), True
            except Exception as error:
                print("MonitoringFeed failed to start, using the demo feed:", error)
        return TemperatureFeed(), False

    def show_dashboard(self, username):
        self.feed, using_backend = self._create_feed()
        print("Feed:", "backend (MonitoringFeed)" if using_backend else "demo (TemperatureFeed)")
        self.prediction_bridge = PredictionBridge()
        self.alert_manager = AlertManager(BLADES)

        if using_backend and hasattr(self.feed, "backendAlert"):
            self.feed.backendAlert.connect(self.alert_manager.raiseFromBackend)
            self.feed.reading.connect(self.alert_manager.trackReading)
        else:
            self.feed.reading.connect(self.alert_manager.checkReading)

        self.engine = QQmlApplicationEngine()
        context = self.engine.rootContext()
        context.setContextProperty("tempFeed", self.feed)
        context.setContextProperty("currentUser", username)
        context.setContextProperty("predictionBridge", self.prediction_bridge)
        context.setContextProperty("alertManager", self.alert_manager)
        context.setContextProperty("limits", load_limits())

        self.engine.load(QUrl.fromLocalFile(str(BASE / "qml" / "Main.qml")))
        roots = self.engine.rootObjects()
        if not roots:
            print("Main.qml failed to load")
            return

        # keep the login window until the dashboard has drawn its first frame
        self.dashboard = roots[0]
        self.dashboard.frameSwapped.connect(self._close_login)
        QTimer.singleShot(2500, self._close_login)   # safety: never keep it forever


if __name__ == "__main__":
    app = QApplication(sys.argv)
    controller = AeroTwinApp()  # keep this variable so Python does not delete it
    sys.exit(app.exec())
