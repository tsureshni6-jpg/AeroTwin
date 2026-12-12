import pyvista as pv
from pathlib import Path

path = Path(__file__).parent / "assets/turbine_blade.stl"

blade = pv.read(path)

print("Blade loaded successfully")
print("Vertices:", blade.n_points)
print("Cells:", blade.n_cells)

plotter = pv.Plotter()
plotter.set_background("#101827")
plotter.add_mesh(blade, color="silver", smooth_shading=True)
plotter.add_axes()
plotter.add_text("AeroTwin | Turbine Blade", font_size=12)
plotter.show()
