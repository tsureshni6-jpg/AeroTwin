import sys
import numpy as np

from visualization.qt_viewer import ThermalBladeWidget
from visualization.grid_mapper import grid_to_vertices
from PySide6.QtWidgets import QApplication


def main():
    app = QApplication(sys.argv)
    viewer = ThermalBladeWidget()

    points = viewer.blade.points

    # Demonstration coordinate convention:
    # Grid rows = z, grid columns = x
    rows = np.linspace(points[:, 2].min(),
                       points[:, 2].max(), 50)

    cols = np.linspace(points[:, 0].min(),
                       points[:, 0].max(), 50)

    # Synthetic temperature grid for integration testing
    z = np.linspace(0, 1, 50)[:, None]
    x = np.linspace(0, 1, 50)[None, :]

    grid = 300 + 400*z + 100*x

    temperatures = grid_to_vertices(
        points, grid, rows, cols,
        row_axis=2,
        col_axis=0
    )

    assert len(temperatures) == viewer.blade.n_points
    assert np.isfinite(temperatures).all()

    viewer.update_temperatures(
        temperatures,
        time=60,
        source="DEMO 2D GRID"
    )

    print("Grid visualization integration successful")
    print("Grid shape:", grid.shape)
    print("Mapped vertices:", len(temperatures))
    print("Minimum:", temperatures.min())
    print("Maximum:", temperatures.max())

    viewer.resize(1200, 800)
    viewer.show()

    sys.exit(app.exec())


if __name__ == "__main__":
    main()
