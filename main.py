
import sys
from PySide6.QtWidgets import (
    QApplication, QMainWindow, QWidget, QLabel,
    QPushButton, QVBoxLayout, QHBoxLayout,
    QFrame, QGridLayout
)
from PySide6.QtCore import Qt


class AeroTwinApp(QMainWindow):

    def __init__(self):
        super().__init__()

        self.setWindowTitle("AeroTwin | Turbine Intelligence System")
        self.resize(1400, 850)

        self.setStyleSheet("""
            QMainWindow, QWidget {
                background-color: #0B1220;
                color: #E2E8F0;
                font-family: Segoe UI;
            }
            QLabel {
                color: #E2E8F0;
            }
            QPushButton {
                background-color: transparent;
                color: #AAB8CC;
                border: none;
                padding: 13px;
                text-align: left;
                font-size: 14px;
                border-radius: 6px;
            }
            QPushButton:hover {
                background-color: #1E293B;
                color: #00D9FF;
            }
        """)

        self.setup_ui()

    def setup_ui(self):

        central = QWidget()
        main_layout = QHBoxLayout(central)
        main_layout.setContentsMargins(0, 0, 0, 0)
        main_layout.setSpacing(0)

        # LEFT SIDEBAR
        sidebar = QFrame()
        sidebar.setFixedWidth(230)
        sidebar.setStyleSheet("background-color: #111C2E;")

        side_layout = QVBoxLayout(sidebar)
        side_layout.setContentsMargins(15, 25, 15, 20)

        logo = QLabel("AEROTWIN")
        logo.setStyleSheet(
            "font-size: 25px; font-weight: bold; color: #00D9FF;"
        )
        side_layout.addWidget(logo)

        tagline = QLabel("TURBINE INTELLIGENCE")
        tagline.setStyleSheet(
            "font-size: 10px; color: #8292A8; letter-spacing: 2px;"
        )
        side_layout.addWidget(tagline)
        side_layout.addSpacing(35)

        nav_items = [
            "◈  Overview",
            "◉  3D Turbine View",
            "▤  Live Monitoring",
            "⌁  Temperature Analysis",
            "◷  Predictions",
            "⚠  Early Warnings",
        ]

        for item in nav_items:
            button = QPushButton(item)
            side_layout.addWidget(button)

        side_layout.addStretch()

        system_label = QLabel("●  SYSTEM ONLINE")
        system_label.setStyleSheet("color: #22C55E; font-weight: bold;")
        side_layout.addWidget(system_label)

        # MAIN CONTENT
        content = QWidget()
        content_layout = QVBoxLayout(content)
        content_layout.setContentsMargins(30, 25, 30, 25)
        content_layout.setSpacing(20)

        # HEADER
        header = QHBoxLayout()

        heading = QLabel("Turbine Overview")
        heading.setStyleSheet("font-size: 27px; font-weight: bold;")

        status = QLabel("●  DEMO MODE")
        status.setStyleSheet(
            "color: #FBBF24; font-weight: bold; font-size: 12px;"
        )

        header.addWidget(heading)
        header.addStretch()
        header.addWidget(status)

        content_layout.addLayout(header)

        subtitle = QLabel(
            "Monitor turbine performance and thermal behaviour"
        )
        subtitle.setStyleSheet("color: #8292A8;")
        content_layout.addWidget(subtitle)

        # MONITORING CARDS
        cards_layout = QGridLayout()
        cards_layout.setSpacing(15)

        card_data = [
            ("AVERAGE TEMPERATURE", "--- °C", "Waiting for data"),
            ("MAXIMUM TEMPERATURE", "--- °C", "Waiting for data"),
            ("BLADE STATUS", "Not connected", "Demo environment"),
            ("SYSTEM HEALTH", "Standby", "Awaiting integration"),
        ]

        for index, (title, value, note) in enumerate(card_data):
            card = QFrame()
            card.setStyleSheet("""
                QFrame {
                    background-color: #162235;
                    border: 1px solid #26364D;
                    border-radius: 10px;
                }
            """)

            card_layout = QVBoxLayout(card)
            card_layout.setContentsMargins(18, 18, 18, 18)

            title_label = QLabel(title)
            title_label.setStyleSheet(
                "color: #8292A8; font-size: 11px; font-weight: bold;"
            )

            value_label = QLabel(value)
            value_label.setStyleSheet(
                "font-size: 23px; font-weight: bold; color: #00D9FF;"
            )

            note_label = QLabel(note)
            note_label.setStyleSheet("color: #8292A8; font-size: 11px;")

            card_layout.addWidget(title_label)
            card_layout.addWidget(value_label)
            card_layout.addWidget(note_label)

            cards_layout.addWidget(card, 0, index)

        content_layout.addLayout(cards_layout)

        # 3D VIEWPORT PLACEHOLDER
        viewport = QFrame()
        viewport.setStyleSheet("""
            QFrame {
                background-color: #101B2B;
                border: 1px solid #26364D;
                border-radius: 12px;
            }
        """)

        viewport_layout = QVBoxLayout(viewport)

        viewport_title = QLabel("3D TURBINE ENVIRONMENT")
        viewport_title.setStyleSheet(
            "font-size: 15px; font-weight: bold; color: #00D9FF;"
        )

        viewport_message = QLabel(
            "3D TURBINE VIEW WILL BE INTEGRATED HERE\n\n"
            "Interactive rotation  |  Blade selection  |  Temperature heatmap"
        )
        viewport_message.setAlignment(Qt.AlignmentFlag.AlignCenter)
        viewport_message.setStyleSheet(
            "color: #8292A8; font-size: 16px; border: none;"
        )

        viewport_layout.addWidget(viewport_title)
        viewport_layout.addStretch()
        viewport_layout.addWidget(viewport_message)
        viewport_layout.addStretch()

        content_layout.addWidget(viewport)

        main_layout.addWidget(sidebar)
        main_layout.addWidget(content)

        self.setCentralWidget(central)


if __name__ == "__main__":
    app = QApplication(sys.argv)
    window = AeroTwinApp()
    window.show()
    sys.exit(app.exec())
