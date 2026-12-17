from pathlib import Path
import numpy as np
import pyvista as pv
from temperature_mapper import map_temperature
from prediction_adapter import predict_temperature


def main():
    path = Path(__file__).parent / "assets/turbine_blade.stl"
    blade = pv.read(path)

    z = blade.points[:, 2]
    height = (z - z.min()) / np.ptp(z)

    threshold = 750.0

    def calculate_temperature(time):
        heating = 1 - np.exp(-time / 30)
        return predict_temperature(blade.points, time)

    temperatures = calculate_temperature(30)
    blade = map_temperature(blade, temperatures)

    plotter = pv.Plotter(window_size=(1200, 850))
    plotter.set_background("#101827")

    plotter.add_mesh(
        blade,
        scalars="Temperature",
        cmap="turbo",
        clim=[300, 900],
        scalar_bar_args={
            "title": "Temperature (C)",
            "color": "white",
            "vertical": True
        }
    )

    plotter.add_text(
        "AeroTwin | Thermal Monitoring - DEMO",
        position="upper_left",
        color="white",
        font_size=14
    )

    def update_heatmap(time):
        values = calculate_temperature(time)
        blade.point_data["Temperature"][:] = values

        maximum = values.max()
        hotspots = np.count_nonzero(values >= threshold)

        status = "WARNING" if hotspots else "NORMAL"

        plotter.add_text(
            f"Time: {time:.1f} s\n"
            f"Minimum: {values.min():.1f} C\n"
            f"Maximum: {maximum:.1f} C\n"
            f"Average: {values.mean():.1f} C\n"
            f"Hotspot vertices: {hotspots}\n"
            f"Status: {status}",
            position="upper_right",
            name="thermal_stats",
            color="red" if hotspots else "white",
            font_size=11
        )

        plotter.render()

    plotter.add_slider_widget(
        update_heatmap,
        rng=[0, 120],
        value=30,
        title="Simulation Time (s)",
        color="white",
        pointa=(0.25, 0.1),
        pointb=(0.75, 0.1)
    )

    plotter.add_axes()
    plotter.view_isometric()
    plotter.show()


if __name__ == "__main__":
    main()

