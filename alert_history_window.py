import sys

from PySide6.QtWidgets import (
    QApplication,
    QWidget,
    QVBoxLayout,
    QHBoxLayout,
    QLabel,
    QPushButton,
    QTableWidget,
    QTableWidgetItem,
    QComboBox,
    QMessageBox,
)
from PySide6.QtCore import Qt

from alert_history_reader import load_alert_history


class AlertHistoryWindow(QWidget):

    def __init__(self):
        super().__init__()

        self.setWindowTitle("AeroTwin - Alert History")
        self.resize(1100, 600)

        layout = QVBoxLayout(self)

        title = QLabel("AEROTWIN - ALERT HISTORY")
        title.setStyleSheet(
            "font-size: 22px; font-weight: bold; padding: 10px;"
        )
        layout.addWidget(title)

        controls = QHBoxLayout()

        self.filter_box = QComboBox()
        self.filter_box.addItems([
            "ALL",
            "WARNING",
            "CRITICAL",
            "NORMAL"
        ])
        self.filter_box.currentTextChanged.connect(
            self.display_alerts
        )

        refresh_button = QPushButton("Refresh")
        refresh_button.clicked.connect(self.load_data)

        controls.addWidget(QLabel("Filter:"))
        controls.addWidget(self.filter_box)
        controls.addWidget(refresh_button)

        layout.addLayout(controls)

        self.table = QTableWidget()
        self.table.setColumnCount(9)

        self.table.setHorizontalHeaderLabels([
            "Time",
            "Alert Level",
            "Max Temp",
            "Mean Temp",
            "Trend",
            "Rise Rate",
            "Risk Score",
            "Risk Level",
            "Message"
        ])

        self.table.setEditTriggers(
            QTableWidget.EditTrigger.NoEditTriggers
        )

        self.table.setAlternatingRowColors(True)
        self.table.horizontalHeader().setStretchLastSection(True)

        layout.addWidget(self.table)

        self.status_label = QLabel("Loading alert history...")
        layout.addWidget(self.status_label)

        self.alerts = []
        self.load_data()

    def load_data(self):

        try:
            self.alerts = load_alert_history()
            self.display_alerts()

        except Exception as error:
            QMessageBox.critical(
                self,
                "Alert History Error",
                str(error)
            )

    def display_alerts(self):

        selected = self.filter_box.currentText()

        if selected == "ALL":
            filtered = self.alerts
        else:
            filtered = [
                alert for alert in self.alerts
                if alert["alert_level"].upper() == selected
            ]

        self.table.setRowCount(len(filtered))

        columns = [
            "time",
            "alert_level",
            "max_temp",
            "mean_temp",
            "trend",
            "rise_rate",
            "risk_score",
            "risk_level",
            "message"
        ]

        for row_index, alert in enumerate(filtered):

            for col_index, key in enumerate(columns):

                item = QTableWidgetItem(
                    str(alert.get(key, ""))
                )

                item.setTextAlignment(
                    Qt.AlignmentFlag.AlignCenter
                )

                self.table.setItem(
                    row_index,
                    col_index,
                    item
                )

        self.status_label.setText(
            f"Total records: {len(filtered)}"
        )


def main():

    app = QApplication(sys.argv)

    window = AlertHistoryWindow()
    window.show()

    sys.exit(app.exec())


if __name__ == "__main__":
    main()