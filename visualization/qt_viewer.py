import os
import sys
from pathlib import Path

os.environ["QT_API"] = "pyside6"

import numpy as np
import pyvista as pv
from pyvistaqt import QtInteractor
from PySide6.QtCore import Qt
from PySide6.QtWidgets import (
    QApplication, QWidget, QVBoxLayout,
    QLabel, QSlider, QPushButton
)
from .prediction_adapter import predict_temperature
from .hotspot_detector import find_hotspot


class ThermalBladeWidget(QWidget):

    def __init__(self, parent=None):
        super().__init__(parent)

        self.setWindowTitle("AeroTwin - 3D Thermal Viewer")

        layout = QVBoxLayout(self)

        layout.addWidget(QLabel("AeroTwin | Thermal Monitoring"))

        self.plotter = QtInteractor(self)
        layout.addWidget(self.plotter.interactor)

        path = Path(__file__).parent / "assets/turbine_blade.stl"
        self.blade = pv.read(path)

        self.blade.point_data["Temperature"] = predict_temperature(
            self.blade.points, 30
        )

        self.plotter.set_background("#101827")

        self.plotter.add_mesh(
            self.blade,
            scalars="Temperature",
            cmap="turbo",
            clim=[300, 900],
            smooth_shading=True,
            copy_mesh=False, scalar_bar_args={"title": "Temperature (C)", "color": "white"}
        )

        self.plotter.add_axes()
        self.plotter.view_isometric()

        self.stats = QLabel()
        layout.addWidget(self.stats)

        self.slider = QSlider(Qt.Orientation.Horizontal)
        self.slider.setRange(0, 120)
        self.slider.setValue(30)
        self.slider.valueChanged.connect(self.update_heatmap)
        layout.addWidget(self.slider)

        reset = QPushButton("Reset Camera")
        reset.clicked.connect(lambda checked=False: (self.plotter.view_isometric(), self.plotter.reset_camera(), self.plotter.render()))
        layout.addWidget(reset)

        self.update_heatmap(30)

    def update_heatmap(self, time):
        values = predict_temperature(self.blade.points, time)
        self.update_temperatures(values, time, "DEMO")

    def update_temperatures(self, values, time, source):
        values = np.asarray(values, dtype=float).reshape(-1)

        if len(values) != self.blade.n_points:
            raise ValueError("Temperature count must match vertices")

        if not np.isfinite(values).all():
            raise ValueError("Invalid temperatures")

        self.blade.point_data["Temperature"][:] = values
        self.slider.setEnabled(source == "DEMO")

        hotspot = find_hotspot(values)
        position = self.blade.points[hotspot["index"]]

        marker = pv.Sphere(
            radius=self.blade.length * 0.018,
            center=position
        )

        self.plotter.add_mesh(
            marker,
            color="white",
            name="hotspot_marker",
            reset_camera=False,
            render=False
        )

        self.stats.setText(
            f"Source: {source} | Time: {time}s | "
            f"Min: {values.min():.1f} C | "
            f"Max: {values.max():.1f} C | "
            f"Average: {values.mean():.1f} C | "
            f"Hotspots: {hotspot['count']} | "
            f"Status: {hotspot['status']}"
        )

        self.plotter.render()

    def closeEvent(self, event):
        self.plotter.close()
        super().closeEvent(event)


if __name__ == "__main__":
    app = QApplication(sys.argv)
    window = ThermalBladeWidget()
    window.resize(1200, 800)
    window.show()
    sys.exit(app.exec())


