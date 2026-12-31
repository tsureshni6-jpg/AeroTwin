"""main_login.py - login first, then the QML dashboard (smooth hand-over, no white flash)."""
import sys
from pathlib import Path

from PySide6.QtCore import Qt, QTimer, QUrl
from PySide6.QtGui import QGuiApplication
from PySide6.QtQml import QQmlApplicationEngine
from PySide6.QtWidgets import QApplication

from login_window import LoginWindow
from temperature_feed import TemperatureFeed, BLADES
from bridge.prediction_bridge import PredictionBridge   # Task 7: prediction
from bridge.limits import load_limits                   # Task 7: limits
from bridge.model_info import ModelInfo                 # real model metadata
from bridge.alert_manager import AlertManager           # Task 8: alerts
from bridge.user_profile import UserProfile
from bridge.assistant_engine import AssistantEngine
from bridge.voice_bridge import VoiceBridge
from bridge.voice_assistant import VoiceAssistant
from bridge.viewer_launcher import ViewerLauncher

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
        self.model_info = None
        self.alert_manager = None
        self.user_profile = None
        self.assistant_engine = None
        self.voice_bridge = None
        self.voice_assistant = None
        self.dashboard = None
        self._dashboard_shown = False   # guard: create dashboard only once per login
        self._login_closed = False
        self.login = LoginWindow()
        self.login.login_success.connect(self.show_dashboard)
        self.login.showMaximized()

    def _close_login(self):
        if self._login_closed:
            return
        self._login_closed = True
        if self.dashboard is not None:
            try:
                self.dashboard.frameSwapped.disconnect(self._close_login)
            except Exception:
                pass
        self.login.hide()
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
        if self._dashboard_shown:
            return
        self._dashboard_shown = True
        self.feed, using_backend = self._create_feed()
        print("Feed:", "backend (MonitoringFeed)" if using_backend else "demo (TemperatureFeed)")
        self.prediction_bridge = PredictionBridge()
        self.model_info = ModelInfo()
        self.alert_manager = AlertManager(BLADES)
        self.user_profile = UserProfile()
        self.user_profile.load(username)
        self.assistant_engine = AssistantEngine(self.feed, self.alert_manager)
        self.voice_bridge = VoiceBridge()
        self.voice_assistant = VoiceAssistant(self.assistant_engine)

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
        context.setContextProperty("modelInfo", self.model_info)
        context.setContextProperty("userProfile", self.user_profile)
        context.setContextProperty("assistantEngine", self.assistant_engine)
        context.setContextProperty("voiceBridge", self.voice_bridge)
        context.setContextProperty("voiceAssistant", self.voice_assistant)
        self.viewer_launcher = ViewerLauncher()
        context.setContextProperty("viewerLauncher", self.viewer_launcher)
        QApplication.instance().aboutToQuit.connect(self.viewer_launcher.closeViewer)

        self.engine.load(QUrl.fromLocalFile(str(BASE / "qml" / "Main.qml")))
        roots = self.engine.rootObjects()
        if not roots:
            print("Main.qml failed to load")
            return

        # keep the login window until the dashboard has drawn its first frame
        self.dashboard = roots[0]
        self.dashboard.frameSwapped.connect(self._close_login)
        self.dashboard.showMaximized()
        self.dashboard.raise_()
        self.dashboard.requestActivate()
        QTimer.singleShot(2500, self._close_login)   # safety: never keep it forever


if __name__ == "__main__":
    # Exact logical sizing on scaled displays (e.g. 125% Windows scaling) for proper OS snapping
    QGuiApplication.setHighDpiScaleFactorRoundingPolicy(
        Qt.HighDpiScaleFactorRoundingPolicy.PassThrough
    )
    app = QApplication(sys.argv)
    controller = AeroTwinApp()  # keep this variable so Python does not delete it
    app.aboutToQuit.connect(lambda: controller.voice_assistant.shutdown() if controller.voice_assistant else None)
    sys.exit(app.exec())
