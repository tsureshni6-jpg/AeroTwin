"""login_window.py - shows the animated HTML login page inside a Qt window."""

from pathlib import Path
from PySide6.QtCore import QObject, QUrl, Signal, Slot
from PySide6.QtWebChannel import QWebChannel
from PySide6.QtWebEngineWidgets import QWebEngineView
from PySide6.QtWidgets import QMainWindow

import auth

def find_login_page():
    here = Path(__file__).resolve().parent
    for folder in (here, here.parent):  # works from the project root or from ui/
        page = folder / "frontend" / "login" / "index.html"
        if page.exists():
            return page
    raise FileNotFoundError("frontend/login/index.html not found, searched from " + str(here))

LOGIN_PAGE = find_login_page()
print("Login page:", LOGIN_PAGE)

class Bridge(QObject):
    """Python object that the JavaScript in index.html can call."""

    login_ok = Signal(str) # emitted with the username after the turbine animation

    def __init__(self):
        super().__init__()
        self._user = None # set only after a correct password

    @Slot(str, str, result=str)
    def checkLogin(self, username, password):
        result = auth.check_login(username, password)
        self._user = username.strip().lower() if result == "ok" else None
        return result

    @Slot(str, str, result=str)
    def registerUser(self, username, password):
        return auth.register(username, password)

    @Slot()
    def openDashboard(self):
        if self._user: # ignore the call unless a login really succeeded
            self.login_ok.emit(self._user)

class LoginWindow(QMainWindow):
    login_success = Signal(str)
    def __init__(self):
        super().__init__()
        self.setWindowTitle("AeroTwin | Secure Login")
        self.resize(1280, 800)
        self.view = QWebEngineView()
        self.setCentralWidget(self.view)
        self.bridge = Bridge()
        self.bridge.login_ok.connect(self.login_success)
        self.channel = QWebChannel(self.view.page())
        self.channel.registerObject("bridge", self.bridge) # JS name: "bridge"
        self.view.page().setWebChannel(self.channel)
        self.view.load(QUrl.fromLocalFile(str(LOGIN_PAGE)))