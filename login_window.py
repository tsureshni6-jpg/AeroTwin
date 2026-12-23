"""login_window.py - shows the animated HTML login page inside a Qt window."""
import threading
from pathlib import Path

from PySide6.QtCore import QObject, QUrl, Signal, Slot
from PySide6.QtGui import QColor
from PySide6.QtWebChannel import QWebChannel
from PySide6.QtWebEngineWidgets import QWebEngineView
from PySide6.QtWidgets import QMainWindow

import auth
import hello


def find_login_page():
    here = Path(__file__).resolve().parent
    for folder in (here, here.parent):  # works from the project root or from ui/
        page = folder / "frontend" / "login" / "index.html"
        if page.exists():
            return page
    raise FileNotFoundError("frontend/login/index.html not found, searched from " + str(here))


LOGIN_PAGE = find_login_page()


class Bridge(QObject):
    """Python functions that the JavaScript in index.html is allowed to call."""

    login_ok = Signal(str)     # tells Python the login is complete (username)
    helloResult = Signal(str)  # tells the web page: ok, not_linked, cancelled, failed
    hello_busy = Signal(bool)  # True while the Windows Hello window is open

    def __init__(self):
        super().__init__()
        self._user = None      # set only after a correct password or Windows Hello
        self._dashboard_opened = False  # guard: emit login_ok only once per login

    @Slot(str, str, result=str)
    def checkLogin(self, username, password):
        if self._dashboard_opened:
            return "ok"
        result = auth.check_login(username, password)
        self._user = username.strip().lower() if result == "ok" else None
        return result

    @Slot(str, str, result=str)
    def registerUser(self, username, password):
        return auth.register(username, password)

    @Slot()
    def openDashboard(self):
        if self._dashboard_opened or not self._user:
            return
        self._dashboard_opened = True
        self.login_ok.emit(self._user)

    # ----- Windows Hello -----
    @Slot(result=str)
    def helloAvailable(self):
        return hello.availability()

    @Slot()
    def enableHello(self):
        if self._user:  # only after a correct password login
            auth.link_hello(self._user)

    @Slot()
    def windowsHello(self):
        linked = auth.hello_user()
        if linked is None:
            self.helloResult.emit("not_linked")
            return

        def work():  # runs in a background thread so the window does not freeze
            self.hello_busy.emit(True)   # minimise AeroTwin so the Windows window is visible
            outcome = hello.verify("Sign in to AeroTwin")
            self.hello_busy.emit(False)  # bring AeroTwin back
            if outcome == "verified":
                self._user = linked
                self.helloResult.emit("ok")
            else:
                self.helloResult.emit(outcome)

        threading.Thread(target=work, daemon=True).start()


class LoginWindow(QMainWindow):
    login_success = Signal(str)

    def __init__(self):
        super().__init__()
        self.setWindowTitle("AeroTwin | Secure Login")
        self.setMinimumSize(640, 480)
        self._pre_hello_state = None
        self.setStyleSheet("background-color: #050819;")

        self.view = QWebEngineView()
        self.view.page().setBackgroundColor(QColor("#050819"))
        self.setCentralWidget(self.view)

        self.bridge = Bridge()
        self.bridge.login_ok.connect(self.login_success)
        self.bridge.hello_busy.connect(self.on_hello_busy)
        self.channel = QWebChannel(self.view.page())
        self.channel.registerObject("bridge", self.bridge)  # JS name: "bridge"
        self.view.page().setWebChannel(self.channel)

        self.view.load(QUrl.fromLocalFile(str(LOGIN_PAGE)))

    def on_hello_busy(self, busy):
        # Never re-show the login window once dashboard handover has started
        if self.bridge._dashboard_opened:
            return
        if busy:
            self._pre_hello_state = self.windowState()
            self.showMinimized()   # otherwise the Windows Hello window opens behind this one
        else:
            if self._pre_hello_state is not None:
                self.setWindowState(self._pre_hello_state)
            else:
                self.showNormal()
            self.raise_()
            self.activateWindow()
