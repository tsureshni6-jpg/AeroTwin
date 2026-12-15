from pathlib import Path
import numpy as np
import pyvista as pv


def map_temperature(blade, temperatures):
    values = np.asarray(temperatures, dtype=float).reshape(-1)

    if len(values) != blade.n_points:
        raise ValueError("Temperature count must match mesh vertices")

    if not np.isfinite(values).all():
        raise ValueError("Invalid temperature values")

    blade.point_data["Temperature"] = values
    return blade


def main():
    path = Path(__file__).parent / "assets/turbine_blade.stl"
    blade = pv.read(path)

    # Generate demonstration temperatures along blade height
    z = blade.points[:, 2]
    normalized_z = (z - z.min()) / np.ptp(z)

    temperatures = 300 + 500 * normalized_z

    blade = map_temperature(blade, temperatures)

    print("Temperature mapping successful")
    print("Vertices:", blade.n_points)
    print("Minimum:", temperatures.min(), "C")
    print("Maximum:", temperatures.max(), "C")
    print("Average:", round(temperatures.mean(), 2), "C")

    plotter = pv.Plotter()
    plotter.set_background("#101827")

    plotter.add_mesh(
        blade,
        scalars="Temperature",
        cmap="turbo",
        clim=[300, 800],
        smooth_shading=True,
        scalar_bar_args={
            "title": "Temperature (C)",
            "color": "white"
        }
    )

    plotter.add_text(
        "AeroTwin | Simulated Temperature",
        color="white",
        font_size=14
    )

    plotter.add_axes()
    plotter.view_isometric()
    plotter.show()


if __name__ == "__main__":
    main()
