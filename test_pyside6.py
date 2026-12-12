import sys
from PySide6.QtWidgets import QApplication, QWidget, QLabel

app = QApplication(sys.argv)

window = QWidget()
window.setWindowTitle("AeroTwin")
window.setGeometry(100, 100, 600, 400)

label = QLabel("Welcome to AeroTwin!", window)
label.move(200, 180)

window.show()

sys.exit(app.exec())