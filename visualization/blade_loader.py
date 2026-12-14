from pathlib import Path
import pyvista as pv


def load_blade():
    path = Path(__file__).parent / "assets/turbine_blade.stl"
    return pv.read(path)


def display_blade():
    blade = load_blade()

    plotter = pv.Plotter(window_size=(1200, 850))
    plotter.set_background("#101827")

    plotter.add_mesh(
        blade,
        color="silver",
        smooth_shading=True,
        specular=0.5,
        specular_power=30
    )

    plotter.add_text(
        "AeroTwin | Interactive Turbine Blade",
        position="upper_left",
        color="white",
        font_size=14
    )

    plotter.add_text(
        f"Vertices: {blade.n_points}\n"
        f"Triangles: {blade.n_cells}\n"
        f"Open edges: {blade.n_open_edges}",
        position="upper_right",
        color="white",
        font_size=10
    )

    plotter.add_text(
        "1: Isometric | 2: Front | 3: Side | 4: Top | R: Reset",
        position="lower_edge",
        color="white",
        font_size=10
    )

    # Interactive mouse controls
    plotter.enable_trackball_style()
    plotter.add_axes()

    # Keyboard camera controls
    plotter.add_key_event("1", plotter.view_isometric)
    plotter.add_key_event("2", plotter.view_xz)
    plotter.add_key_event("3", plotter.view_yz)
    plotter.add_key_event("4", plotter.view_xy)

    plotter.view_isometric()
    plotter.reset_camera()

    plotter.show()


if __name__ == "__main__":
    display_blade()
