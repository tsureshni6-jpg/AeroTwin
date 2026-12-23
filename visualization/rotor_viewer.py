"""Embeddable Qt widget and standalone 24-blade demonstration."""
import os
os.environ.setdefault("QT_API", "pyside6")

import json
import sys
from pathlib import Path

import numpy as np
import pyvista as pv
from PySide6.QtCore import Qt
from PySide6.QtWidgets import (
    QApplication, QComboBox, QFileDialog, QHeaderView, QHBoxLayout, QLabel,
    QMessageBox, QPushButton, QSlider, QTableWidget, QTableWidgetItem,
    QVBoxLayout, QWidget,
)
from pyvistaqt import QtInteractor

from .rotor_model import BLADE_NAMES, RotorGeometry, demo_frame


class RotorViewer(QWidget):
    def __init__(self, geometry=None, parent=None):
        super().__init__(parent)
        self.geometry = geometry if geometry is not None else RotorGeometry.from_stl()
        self.mesh = self.geometry.as_mesh()
        self.frame = demo_frame(self.geometry, 30)
        self.thresholds = (750.0, None)  # previous demo only, no new shared config
        self.mesh.point_data["Temperature"] = self.frame.temperatures.ravel().copy()

        self.setWindowTitle("AeroTwin | 24-Blade Thermal Viewer")
        layout = QVBoxLayout(self)
        self.status = QLabel()
        self.status.setWordWrap(True)
        layout.addWidget(self.status)

        body = QHBoxLayout()
        self.plotter = QtInteractor(self, auto_update=False)
        body.addWidget(self.plotter.interactor, 3)
        self.plotter.set_background("#101827")
        self.actor = self.plotter.add_mesh(
            self.mesh, scalars="Temperature", cmap="turbo", clim=[300, 900],
            copy_mesh=False, smooth_shading=False,
            scalar_bar_args={"title": "Temperature (C)", "color": "white"},
        )
        # Decorative hub, not included in temperature calculations.
        hub = pv.Cylinder(
            center=(0, 0, 0), direction=(0, 0, 1),
            radius=self.geometry.hub_radius * 1.005,
            height=self.geometry.span * 0.20, resolution=100,
        )
        self.plotter.add_mesh(hub, color="#65758b", name="illustrative_hub")
        self.plotter.add_axes()
        self.plotter.view_isometric()

        panel = QVBoxLayout()
        self.selection = QComboBox()
        self.selection.addItems(["Entire rotor", *BLADE_NAMES])
        self.selection.currentIndexChanged.connect(self._update_marker)
        panel.addWidget(self.selection)

        self.table = QTableWidget(len(BLADE_NAMES), 4)
        self.table.setHorizontalHeaderLabels(["Blade", "Average", "Maximum", "Status"])
        self.table.horizontalHeader().setSectionResizeMode(QHeaderView.ResizeMode.Stretch)
        self.table.setEditTriggers(QTableWidget.EditTrigger.NoEditTriggers)
        self.table.setSelectionBehavior(QTableWidget.SelectionBehavior.SelectRows)
        self.table.verticalHeader().hide()
        self.table.cellClicked.connect(lambda row, col: self.selection.setCurrentIndex(row + 1))
        for i, name in enumerate(BLADE_NAMES):
            self.table.setItem(i, 0, QTableWidgetItem(name))
            for col in range(1, 4):
                self.table.setItem(i, col, QTableWidgetItem(""))
        panel.addWidget(self.table)
        self.detail = QLabel()
        self.detail.setWordWrap(True)
        panel.addWidget(self.detail)
        body.addLayout(panel, 2)
        layout.addLayout(body, 1)

        self.slider = QSlider(Qt.Orientation.Horizontal)
        self.slider.setRange(0, 120)
        self.slider.setValue(30)
        self.slider.valueChanged.connect(self.update_demo)
        layout.addWidget(QLabel("Demo simulation time (seconds)"))
        layout.addWidget(self.slider)

        controls = QHBoxLayout()
        reset = QPushButton("Reset Camera")
        reset.clicked.connect(self.reset_camera)
        controls.addWidget(reset)
        export = QPushButton("Export Blade Statistics")
        export.clicked.connect(self.export_statistics)
        controls.addWidget(export)
        layout.addLayout(controls)
        self.update_demo(30)

    def update_demo(self, time):
        self.show_frame(demo_frame(self.geometry, time),
                        display_range=(300, 900), demo=True)

    def show_frame(self, frame, *, display_range, config=None, demo=False):
        """Call from the Qt GUI thread; external limits must come from the team."""
        if frame.geometry is not self.geometry:
            raise ValueError("Frame must use this viewer's geometry and vertex order")
        display = np.asarray(display_range, dtype=float)
        if display.shape != (2,) or not np.isfinite(display).all() or display[0] >= display[1]:
            raise ValueError("Provide a finite increasing display range")
        if demo:
            if frame.source != "DEMO" or frame.unit != "C":
                raise ValueError("Only the existing Celsius demo may use demo limits")
            if tuple(display) != (300, 900) or config is not None:
                raise ValueError("Keep the existing demo range and limits unchanged")
            warning, critical = 750.0, None
        elif config is not None:
            if frame.unit == "UNCONFIRMED" or config.get("temperature_unit") != frame.unit:
                raise ValueError("Config unit must match the confirmed prediction unit")
            warning = float(config["warning_threshold"])
            critical = float(config["critical_threshold"])
            if not np.isfinite([warning, critical]).all() or warning >= critical:
                raise ValueError("Invalid supplied warning/critical thresholds")
        else:
            warning, critical = None, None
        self.thresholds = (warning, critical)
        self.frame = frame
        self.mesh.point_data["Temperature"][:] = frame.temperatures.ravel()
        self.mesh.GetPointData().GetArray("Temperature").Modified()
        self.mesh.Modified()
        self.actor.mapper.scalar_range = tuple(display)
        self.plotter.scalar_bar.SetTitle(f"Temperature ({frame.unit})")
        self.slider.setEnabled(demo)
        statuses = frame.blade_statistics()
        for i, entry in enumerate(statuses):
            self.table.item(i, 1).setText(f"{entry['mean_temp']:.1f}")
            self.table.item(i, 2).setText(f"{entry['max_temp']:.1f}")
            self.table.item(i, 3).setText(self._level(entry["max_temp"]))
        self.status.setText(
            f"Source: {frame.source} | Time: {frame.time:.1f} s | Unit: {frame.unit} | "
            f"Maximum: {frame.temperatures.max():.1f} | "
            f"Average: {frame.temperatures.mean():.1f}"
            + (" | DEMO only — not real turbine readings" if demo else "")
            + (" | Values outside display scale use end colors"
               if frame.temperatures.min() < display[0] or frame.temperatures.max() > display[1]
               else "")
        )
        self._update_marker()

    def _level(self, maximum):
        warning, critical = self.thresholds
        if warning is None:
            return "Not configured"
        if critical is not None and maximum >= critical:
            return "CRITICAL"
        if maximum >= warning:
            return "WARNING"
        return "NORMAL"

    def _update_marker(self, *_):
        selected = self.selection.currentIndex() - 1
        hotspot = self.frame.hotspot(None if selected < 0 else selected)
        marker = pv.Sphere(radius=self.geometry.span * 0.045,
                           center=hotspot["position"], theta_resolution=16,
                           phi_resolution=16)
        self.plotter.add_mesh(marker, color="white", name="hotspot_marker",
                              reset_camera=False, render=False)
        self.detail.setText(
            f"Hottest point: {hotspot['blade_id']} | "
            f"Vertex {hotspot['local_vertex_id']} | "
            f"{hotspot['temperature']:.1f} {self.frame.unit} | "
            f"{self._level(hotspot['temperature'])}"
        )
        self.plotter.render()

    def reset_camera(self):
        self.plotter.view_isometric()
        self.plotter.reset_camera()
        self.plotter.render()

    def export_statistics(self):
        path, _ = QFileDialog.getSaveFileName(
            self, "Export statistics", "aerotwin_blade_statistics.json", "JSON (*.json)"
        )
        if path:
            try:
                Path(path).write_text(json.dumps(self.frame.payload(), indent=2,
                                                 allow_nan=False), encoding="utf-8")
            except OSError as error:
                QMessageBox.critical(self, "Export failed", str(error))

    def closeEvent(self, event):
        self.plotter.close()
        super().closeEvent(event)


def main():
    app = QApplication(sys.argv)
    viewer = RotorViewer()
    viewer.resize(1450, 850)
    viewer.show()
    return app.exec()


if __name__ == "__main__":
    sys.exit(main())
