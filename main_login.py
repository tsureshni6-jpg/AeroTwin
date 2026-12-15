import sys
from pathlib import Path
from PySide6.QtCore import QUrl
from PySide6.QtQml import QQmlApplicationEngine
from PySide6.QtWidgets import QApplication
from login_window import LoginWindow

BASE = Path(__file__).parent

class AeroTwinApp:
    def __init__(self):
        self.engine = None
        self.login = LoginWindow()
        self.login.login_success.connect(self.show_dashboard)
        self.login.showMaximized()

    def show_dashboard(self, username):
        self.engine = QQmlApplicationEngine()
        # paste here any setContextProperty lines from main_qml.py
        self.engine.load(QUrl.fromLocalFile(str(BASE / "qml" / "Main.qml")))
        if not self.engine.rootObjects():
            print("Main.qml failed to load")
            return
        self.login.close()

if __name__ == "__main__":
    app = QApplication(sys.argv)
    controller = AeroTwinApp()
    sys.exit(app.exec())