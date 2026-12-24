"""24-blade display geometry and temperature data bridge.

The geometry is a procedural assembly of the existing STL, not validated CAD.
No shared thermal limits or PINN coordinate assumptions are set here.
"""
from dataclasses import dataclass
from pathlib import Path

import numpy as np

from .grid_mapper import grid_to_vertices
from .prediction_adapter import predict_temperature

BLADE_COUNT = 24
BLADE_NAMES = tuple(f"Blade_{i + 1:02d}" for i in range(BLADE_COUNT))
DEFAULT_STL = Path(__file__).parent / "assets" / "turbine_blade.stl"


def _time(value):
    value = float(value)
    if not np.isfinite(value) or value < 0:
        raise ValueError("Time must be finite and nonnegative")
    return value


def _metadata(unit, source):
    if unit not in ("C", "K", "UNCONFIRMED"):
        raise ValueError("Specify temperature unit: C, K or UNCONFIRMED")
    if not isinstance(source, str) or not source.strip():
        raise ValueError("Specify a non-empty prediction source")
    return unit, source


def _values(values, n):
    values = np.asarray(values, dtype=float)
    if values.shape not in ((n,), (n, 1)):
        raise ValueError(f"Expected {n} vertex temperatures")
    if not np.isfinite(values).all():
        raise ValueError("Non-finite vertex temperatures")
    return values.reshape(n)


def _index(index):
    if isinstance(index, (bool, np.bool_)) or not isinstance(index, (int, np.integer)):
        raise ValueError("Blade index must be an integer")
    if not 0 <= index < BLADE_COUNT:
        raise ValueError("Blade index must be between 0 and 23")
    return int(index)


class RotorGeometry:
    """Row i belongs to BLADE_NAMES[i]. Local STL vertex order is preserved."""

    def __init__(self, local_points, triangles):
        points = np.asarray(local_points, dtype=float)
        faces = np.asarray(triangles)
        if points.ndim != 2 or points.shape[1] != 3 or len(points) < 3:
            raise ValueError("Expected local coordinates with shape (N, 3)")
        if not np.isfinite(points).all():
            raise ValueError("Non-finite mesh coordinates")
        if (faces.ndim != 2 or faces.shape[1] != 3 or len(faces) == 0
                or not np.issubdtype(faces.dtype, np.integer)
                or np.any(faces < 0) or np.any(faces >= len(points))):
            raise ValueError("Expected valid triangular face indices")
        chord = float(np.ptp(points[:, 0]))
        span = float(np.ptp(points[:, 2]))
        if chord <= 0 or span <= 0:
            raise ValueError("Blade must have positive chord and span")
        self.local_points = points.copy()
        self.triangles = faces.astype(np.int64, copy=True)
        self.vertex_count = len(points)

        # Illustrative rotor: x = tangential chord, y = axial thickness,
        # z = radial span. World rotation is around the global Z axis.
        self.hub_radius = max(4.5 * chord, 1.25 * span)
        self.span = span
        tangential = points[:, 0] - (points[:, 0].min() + points[:, 0].max()) / 2
        axial = points[:, 1] - (points[:, 1].min() + points[:, 1].max()) / 2
        radial = self.hub_radius + points[:, 2] - points[:, 2].min()
        self.world_points = np.empty((BLADE_COUNT, self.vertex_count, 3))
        for i in range(BLADE_COUNT):
            theta = 2 * np.pi * i / BLADE_COUNT
            self.world_points[i, :, 0] = radial * np.cos(theta) - tangential * np.sin(theta)
            self.world_points[i, :, 1] = radial * np.sin(theta) + tangential * np.cos(theta)
            self.world_points[i, :, 2] = axial
        for array in (self.local_points, self.triangles, self.world_points):
            array.setflags(write=False)

    @classmethod
    def from_stl(cls, path=DEFAULT_STL):
        import pyvista as pv

        mesh = pv.read(Path(path)).triangulate()
        faces = np.asarray(mesh.faces).reshape(-1, 4)
        if not np.all(faces[:, 0] == 3):
            raise ValueError("Expected triangular STL geometry")
        return cls(mesh.points, faces[:, 1:])

    def indices(self, blade_index):
        """Global point IDs in the assembled mesh, in local STL order."""
        i = _index(blade_index)
        start = i * self.vertex_count
        return np.arange(start, start + self.vertex_count)

    def as_mesh(self):
        """Build one PyVista mesh without merging or reordering vertices."""
        import pyvista as pv

        offsets = self.vertex_count * np.arange(BLADE_COUNT)[:, None, None]
        triangles = (self.triangles[None, :, :] + offsets).reshape(-1, 3)
        faces = np.column_stack((np.full(len(triangles), 3), triangles)).ravel()
        mesh = pv.PolyData(self.world_points.reshape(-1, 3).copy(), faces)
        mesh.point_data["BladeIndex"] = np.repeat(np.arange(BLADE_COUNT), self.vertex_count)
        mesh.point_data["LocalVertexId"] = np.tile(np.arange(self.vertex_count), BLADE_COUNT)
        mesh.cell_data["BladeIndex"] = np.repeat(np.arange(BLADE_COUNT), len(self.triangles))
        return mesh


@dataclass(frozen=True)
class TemperatureFrame:
    """One synchronized frame; temperatures[blade_index, local_vertex_id]."""

    geometry: RotorGeometry
    temperatures: np.ndarray
    time: float
    unit: str
    source: str

    def __post_init__(self):
        time = _time(self.time)
        unit, source = _metadata(self.unit, self.source)
        values = np.array(self.temperatures, dtype=float, copy=True)
        if values.shape != (BLADE_COUNT, self.geometry.vertex_count):
            raise ValueError("Expected 24 rows and one value per local blade vertex")
        if not np.isfinite(values).all():
            raise ValueError("Non-finite vertex temperatures")
        values.setflags(write=False)
        object.__setattr__(self, "temperatures", values)
        object.__setattr__(self, "time", time)
        object.__setattr__(self, "unit", unit)
        object.__setattr__(self, "source", source)

    def hotspot(self, blade_index=None):
        if blade_index is None:
            i, j = np.unravel_index(np.argmax(self.temperatures), self.temperatures.shape)
        else:
            i = _index(blade_index)
            j = np.argmax(self.temperatures[i])
        i, j = int(i), int(j)
        return {
            "blade_index": i,
            "blade_id": BLADE_NAMES[i],
            "local_vertex_id": j,
            "global_vertex_id": i * self.geometry.vertex_count + j,
            "position": self.geometry.world_points[i, j].tolist(),
            "local_position": self.geometry.local_points[j].tolist(),
            "temperature": float(self.temperatures[i, j]),
        }

    def blade_statistics(self):
        """Average is arithmetic vertex mean, not area-weighted."""
        return [
            {
                "blade_index": i,
                "blade_id": name,
                "min_temp": float(row.min()),
                "mean_temp": float(row.mean()),
                "max_temp": float(row.max()),
                "hotspot": self.hotspot(i),
            }
            for i, (name, row) in enumerate(zip(BLADE_NAMES, self.temperatures))
        ]

    def feed_readings(self, metric="max_temp"):
        """24 values in MonitoringFeed order (Blade_01 through Blade_24)."""
        if metric == "max_temp":
            result = self.temperatures.max(axis=1)
        elif metric == "mean_temp":
            result = self.temperatures.mean(axis=1)
        elif metric == "min_temp":
            result = self.temperatures.min(axis=1)
        else:
            raise ValueError("Metric must be max_temp, mean_temp or min_temp")
        return result.tolist()

    def payload(self):
        return {
            "time": self.time,
            "temperature_unit": self.unit,
            "source": self.source,
            "blade_count": BLADE_COUNT,
            "vertices_per_blade": self.geometry.vertex_count,
            "hotspot": self.hotspot(),
            "blades": self.blade_statistics(),
        }


def frame_from_vertices(geometry, values, time, *, unit, source):
    return TemperatureFrame(geometry, values, time, unit, source)


def frame_from_predictor(geometry, predictor, time, *, unit, source,
                         coordinate_space):
    """predictor(blade_index, points, time) -> N or N x 1 temperatures."""
    time = _time(time)
    _metadata(unit, source)
    if coordinate_space not in ("local", "world"):
        raise ValueError("Specify local or world coordinates explicitly")
    rows = []
    for i in range(BLADE_COUNT):
        points = (geometry.local_points if coordinate_space == "local"
                  else geometry.world_points[i])
        rows.append(_values(predictor(i, points.copy(), time), geometry.vertex_count))
    return TemperatureFrame(geometry, np.stack(rows), time, unit, source)


def frame_from_grids(geometry, grids, row_coords, col_coords, time, *,
                     unit, source, row_axis, col_axis, coordinate_space,
                     shared=False):
    """Accept 24 grids (24,R,C), or one grid with explicit shared=True.

    Grid axes must cover the actual chosen coordinates. No extrapolation.
    """
    grids = np.asarray(grids, dtype=float)
    if shared:
        if grids.ndim != 2:
            raise ValueError("Shared grid must be two-dimensional")
        grids = np.broadcast_to(grids, (BLADE_COUNT, *grids.shape))
    if grids.ndim != 3 or grids.shape[0] != BLADE_COUNT:
        raise ValueError("Provide one grid per blade or explicitly enable shared grid")
    return frame_from_predictor(
        geometry,
        lambda i, p, t: grid_to_vertices(p, grids[i], row_coords, col_coords,
                                         row_axis=row_axis, col_axis=col_axis),
        time, unit=unit, source=source, coordinate_space=coordinate_space,
    )


def frame_from_pinn_2d(geometry, predict_batch, input_mapper, time, *, unit,
                       source, coordinate_space):
    """Bridge Sindhu's 3-input PINN; caller supplies the agreed normalization.

    input_mapper(blade_index, points, time) -> normalized (N,3) [x,y,t].
    predict_batch(inputs) -> actual temperatures, in the declared unit.
    """
    def predict(i, points, t):
        inputs = np.asarray(input_mapper(i, points, t), dtype=float)
        if inputs.shape != (len(points), 3) or not np.isfinite(inputs).all():
            raise ValueError("PINN mapper must return finite N x 3 inputs")
        if np.any(inputs < 0) or np.any(inputs > 1):
            raise ValueError("Normalized 2D PINN inputs must be in [0, 1]")
        return predict_batch(inputs)

    return frame_from_predictor(geometry, predict, time, unit=unit, source=source,
                                coordinate_space=coordinate_space)


def demo_frame(geometry, time):
    """Synthetic display data only; retain the previous 300-900 C envelope."""
    time = _time(time)
    base = predict_temperature(geometry.local_points, time)
    # Deliberately illustrative blade variation, never a trained prediction.
    factors = 0.85 + 0.15 * np.cos(2 * np.pi * (np.arange(BLADE_COUNT) - 5) / BLADE_COUNT)
    values = 300 + factors[:, None] * (base[None, :] - 300)
    return TemperatureFrame(geometry, values, time, "C", "DEMO")


def evaluate_monitor(frame, evaluate, config, previous_state=None):
    """Use the existing monitoring backend without changing its thresholds.

    Matrix row = blade index; column = local vertex ID. Backend hotspot
    indices therefore map directly to frame.hotspot().
    """
    if frame.unit == "UNCONFIRMED" or config.get("temperature_unit") != frame.unit:
        raise ValueError("Agree on a temperature unit before backend evaluation")
    return evaluate(frame.temperatures, frame.time, config, previous_state)
