import sys
import numpy as np

from PySide6.QtWidgets import QApplication

from visualization.rotor_model import (
    RotorGeometry,
    frame_from_pinn_2d
)
from visualization.rotor_viewer import RotorViewer

from pinn_monitor_adapter import load_pinn_model
from prediction import predict_temperatures


# Simulation settings
SIMULATION_TIME = 5.0


def main():

    print("AEROTWIN - PINN 3D INTEGRATION")
    print("-" * 50)

    # 1. Load turbine geometry
    print("Loading turbine geometry...")
    geometry = RotorGeometry.from_stl()

    print("Blades:", 24)
    print("Vertices per blade:", geometry.vertex_count)

    # 2. Load trained PINN
    print("\nLoading trained PINN model...")
    model = load_pinn_model()

    print("PINN model loaded successfully.")

    # 3. Predict temperature for blade vertices
    def input_mapper(blade_index, points, time):

        x = (points[:, 0] + 0.25) / 1.0
        y = points[:, 2] / 3.0
        t = np.full(len(points), time / 10.0)

        return np.column_stack((x, y, t))

    def predict_batch(inputs):

        return predict_temperatures(model, inputs)

    print("\nGenerating PINN predictions...")

    # 4. Create temperature frame
    frame = frame_from_pinn_2d(
        geometry,
        predict_batch,
        input_mapper,
        SIMULATION_TIME,
        unit="UNCONFIRMED",
        source="PINN_UNVALIDATED",
        coordinate_space="local"
    )

    temperatures = frame.temperatures

    print("\nPrediction completed.")
    print("Blade count:", temperatures.shape[0])
    print("Total vertex predictions:", temperatures.size)
    print("Minimum:", float(temperatures.min()))
    print("Maximum:", float(temperatures.max()))
    print("Mean:", float(temperatures.mean()))
    print("All finite:", bool(np.isfinite(temperatures).all()))

    # 5. Calculate display range
    minimum = float(temperatures.min())
    maximum = float(temperatures.max())

    padding = max((maximum - minimum) * 0.1, 0.1)

    display_range = (
        minimum - padding,
        maximum + padding
    )

    # 6. Launch 3D viewer
    print("\nOpening PINN 3D viewer...")

    app = QApplication(sys.argv)

    viewer = RotorViewer(geometry)

    viewer.show_frame(
        frame,
        display_range=display_range
    )

    viewer.resize(1450, 850)
    viewer.show()

    print("PINN 3D integration window started.")

    sys.exit(app.exec())


if __name__ == "__main__":
    main()