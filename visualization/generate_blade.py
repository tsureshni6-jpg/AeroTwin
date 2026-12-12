import numpy as np
import pyvista as pv
from pathlib import Path

points = []
faces = []

n = 100
levels = 40

theta = np.linspace(0, 2*np.pi, n, endpoint=False)

for i in range(levels):
    z = i / (levels - 1)
    twist = np.radians(25 * z)
    scale = 1 - 0.35 * z

    x = 0.5 * np.cos(theta) * scale
    y = 0.12 * np.sin(theta) * scale

    xr = x*np.cos(twist) - y*np.sin(twist)
    yr = x*np.sin(twist) + y*np.cos(twist)

    points.extend(zip(xr, yr, np.full(n, z*3)))

for i in range(levels - 1):
    for j in range(n):
        a = i*n + j
        b = i*n + (j+1)%n
        faces.extend([4, a, b, b+n, a+n])

faces.extend([n, *range(n-1, -1, -1)])
faces.extend([n, *range((levels-1)*n, levels*n)])

blade = pv.PolyData(
    np.array(points), np.array(faces)
).triangulate()

path = Path(__file__).parent / "assets"
path.mkdir(exist_ok=True)

blade.save(path / "turbine_blade.stl")

print("Turbine blade generated successfully!")
