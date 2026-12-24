from pathlib import Path
import numpy as np
import pyvista as pv

# Cambered airfoil profile
x = (1 - np.cos(np.linspace(0, np.pi, 81))) / 2

thickness = 0.15
yt = 5 * thickness * (
    0.2969 * np.sqrt(x)
    - 0.1260 * x
    - 0.3516 * x**2
    + 0.2843 * x**3
    - 0.1036 * x**4
)

camber = 0.08 * x * (1 - x)

profile_x = np.concatenate((x, x[-2:0:-1]))
profile_y = np.concatenate((
    camber - yt,
    (camber + yt)[-2:0:-1]
))

points = []
faces = []
levels = 60
n = len(profile_x)

# Blade taper and spanwise twist
for i in range(levels):
    s = i / (levels - 1)
    chord = 1.0 - 0.35 * s
    twist = np.radians(35 * s)

    px = (profile_x - 0.25) * chord
    py = profile_y * chord

    xr = px * np.cos(twist) - py * np.sin(twist)
    yr = px * np.sin(twist) + py * np.cos(twist)

    points.extend(zip(xr, yr, np.full(n, s * 3)))

# Connect adjacent sections
for i in range(levels - 1):
    for j in range(n):
        a = i * n + j
        b = i * n + (j + 1) % n
        faces.extend([4, a, b, b + n, a + n])

# Close blade root and tip
faces.extend([n, *range(n - 1, -1, -1)])
faces.extend([n, *range((levels - 1) * n, levels * n)])

blade = pv.PolyData(
    np.array(points), np.array(faces)
).triangulate().clean()

if blade.n_open_edges != 0:
    raise RuntimeError("Blade mesh contains open edges")

path = Path(__file__).parent / "assets"
path.mkdir(exist_ok=True)
blade.save(path / "turbine_blade.stl")

print("Improved airfoil blade generated successfully")
print("Vertices:", blade.n_points)
print("Triangles:", blade.n_cells)
print("Open edges:", blade.n_open_edges)
