"""viewer_launcher.py - opens Karthik's 3D thermal viewer as a separate window.

The viewer (visualization/rotor_viewer.py, from the 'kartik' branch) is a QWidget with its own
VTK window, so it is started as a separate process. This keeps the dashboard fast and safe:
if the viewer crashes, the dashboard keeps running.
"""
import subprocess
import sys
from pathlib import Path

from PySide6.QtCore import QObject, Signal, Slot

BASE = Path(__file__).resolve().parent.parent


class ViewerLauncher(QObject):
    statusChanged = Signal(str)   # short friendly message for the UI

    def __init__(self, parent=None):
        super().__init__(parent)
        self._process = None

    def _available(self):
        return (BASE / "visualization" / "rotor_viewer.py").exists()

    @Slot(result=bool)
    def isAvailable(self):
        return self._available()

    @Slot()
    def openViewer(self):
        if not self._available():
            self.statusChanged.emit(
                "3D viewer files not found. Copy the visualization folder from Karthik's branch.")
            return
        if self._process is not None and self._process.poll() is None:
            self.statusChanged.emit("The 3D viewer is already open.")
            return
        try:
            self._process = subprocess.Popen(
                [sys.executable, "-m", "visualization.rotor_viewer"], cwd=str(BASE))
            self.statusChanged.emit("3D thermal viewer opened (DEMO data).")
        except Exception as error:
            self.statusChanged.emit(f"Could not open the 3D viewer: {error}")

    @Slot()
    def closeViewer(self):
        if self._process is not None and self._process.poll() is None:
            self._process.terminate()
        self._process = None
