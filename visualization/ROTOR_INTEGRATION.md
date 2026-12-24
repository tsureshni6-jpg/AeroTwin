# AeroTwin — 24-blade visualization handoff

## Scope and implementation
- The original single-blade STL is unchanged. The new model creates 24 rigidly
  rotated copies, with a decorative hub in the viewer. It is illustrative
  procedural geometry, not measured or validated turbine CAD.
- On the STL at kartik commit 243bf91, each blade has 9,600 vertices and
  19,196 triangles. The assembly has 230,400 vertices and 460,704 triangles
  (hub excluded).
- Names match MonitoringFeed: Blade_01 through Blade_24. BladeIndex is zero-based
  (0–23). LocalVertexId is zero-based (0–9,599). Global vertex ID is
  blade_index * vertices_per_blade + local_vertex_id. The combined mesh contains
  BladeIndex on points and faces and LocalVertexId on points.
- Native blade coordinates are retained. Procedural rotor placement maps local
  x to the tangential chord, y to the axial thickness, and z to radial span,
  with rotation around world Z. Geometry dimensions are illustrative units.
- Mean temperature is an arithmetic mean of mesh vertex temperatures, not an
  area-weighted surface integral. Each frame includes min, mean, max and the
  hottest vertex (world and local coordinates) for every blade.

## Run from the repository root

Use your existing Python environment with numpy, pyvista, pyvistaqt, PySide6 and
VTK installed. No new dependencies beyond those already needed for qt_viewer.py.

```powershell
python -m unittest discover -s tests -v
python -m visualization.rotor_preview --time 60
python -m visualization.rotor_viewer
```

The separate viewer has 24 blades, an interactive heatmap, simulation slider,
per-blade table, a selectable hottest-point marker, Reset Camera and JSON
statistics export. The previous single-blade viewer still works unchanged.

## Data contract for MonitoringFeed

The visualization uses a **24 × N temperature matrix**, where N is the vertex
count of the original STL; every row corresponds to a blade in MonitoringFeed
order, and every column corresponds to a local vertex. Shape and finite values
are validated. Array contents are not scaled, clipped or converted implicitly.

 temperature unit: explicitly "C", "K", or "UNCONFIRMED"
 time: elapsed simulation time, in seconds (nonnegative)
 source: explicit label describing the actual data origin
 blade order: Blade_01 ... Blade_24 (index 0 ... 23)

```python
from visualization.rotor_model import RotorGeometry, frame_from_vertices

geometry = RotorGeometry.from_stl()
# values must be the agreed, actual 24 x N prediction matrix
frame = frame_from_vertices(geometry, values, elapsed_seconds,
                            unit=confirmed_temperature_unit, source="PINN")

# Choose the metric with the team. Max is proposed for the monitoring cards.
readings = frame.feed_readings("max_temp")
average_readings = frame.feed_readings("mean_temp")
for index, value in enumerate(readings):
    # In Rithika/Sureshni's MonitoringFeed, replace the old grid sampling loop
    # with these readings; preserve its history, signal and alert logic.
    monitoring_feed.reading.emit(index, value)

statistics = frame.blade_statistics()
payload = frame.payload()     # JSON-compatible, 24 rows + global hotspot
```

The current MonitoringFeed's signal is reading(int, float). The names and order
match. The controller still needs to update its _temps, _history, and alert
transition state using the same frame; do not just emit signals and leave its
internal arrays stale. The existing mock predictor/feed is NOT modified.

### Existing monitoring backend

The current monitor.evaluate accepts numpy arrays and computes hotspot indices
with np.unravel_index. Pass the 24 x N array. The hotspot is then
[blade_index, local_vertex_id], not a row/column on the old rectangular
temperature grid.

```python
from monitor import evaluate
from visualization.rotor_model import evaluate_monitor

result, state = evaluate_monitor(frame, evaluate, agreed_config, previous_state)
blade_index, vertex_index = result["hotspot"]
hotspot = frame.hotspot()  # includes Blade ID, local/global vertex ID and coordinates
```

Only use agreed_config with the matching confirmed unit. All backend thresholds,
risk scores, CSV logging, hysteresis and trend calculations remain owned by
the backend. The viewer's instantaneous per-blade status is not a replacement
for the backend's hysteresis alerts.

## Grid and PINN input options

### Individual 2D grids

```python
from visualization.rotor_model import frame_from_grids

frame = frame_from_grids(
    geometry, grids, row_coordinates, column_coordinates, elapsed_seconds,
    unit=confirmed_temperature_unit, source="PINN GRID",
    row_axis=agreed_row_axis, col_axis=agreed_column_axis,
    coordinate_space="local",
)
```

grids must have shape (24, R, C). The row/column coordinates must be increasing
and cover the specified mesh coordinate axes. In local space, all copies use
the original STL coordinates. In world space, they use the rotated rotor
coordinates. No extrapolation. A single 2D grid is accepted only with
shared=True, an explicit acknowledgment that all copies use the same grid;
a shared field alone is not 24 independent blade predictions.

### Sindhu's 2D PINN

The current sindhu branch supplies prediction.predict_temperatures(model,
coordinates), with normalized [x, y, time] inputs, NOT a model with blade
identity or full x,y,z,t input. The current backend PINN adapter normalizes a
0–0.5 x/y domain and 0–10 second time domain to [0,1].

Use frame_from_pinn_2d to call the existing model after agreeing on how local
or world mesh coordinates and time correspond to the training domain:

```python
from prediction import predict_temperatures
from visualization.rotor_model import frame_from_pinn_2d

# agreed_input_mapper(index, points, seconds) returns N x 3 normalized
# x, y, time inputs. The adapter rejects inputs outside [0, 1].
frame = frame_from_pinn_2d(
    geometry,
    lambda inputs: predict_temperatures(trained_model, inputs),
    agreed_input_mapper, elapsed_seconds,
    unit=confirmed_temperature_unit, source="PINN 2D",
    coordinate_space="local",
)
```

A 3D predictor can instead use frame_from_predictor with a callable accepting
(blade_index, points, time), returning N or N×1 actual temperatures.

No real material, coordinate mapping, time extrapolation, or distinct
temperature per blade is claimed. The sindhu metrics file currently says its
dataset temperature unit is unconfirmed. Team agreement and model validation
are necessary before using physical units or live warning limits.

## Viewer integration

```python
from visualization.rotor_viewer import RotorViewer

# QWidget dashboard, run on GUI thread with QApplication:
viewer = RotorViewer(geometry)
viewer.show_frame(frame, display_range=agreed_color_limits, config=agreed_config)
```

The existing QML frontend uses QGuiApplication. A QWidget cannot simply be
inserted into a QML item. For the first handoff use the standalone Qt viewer
(`python -m visualization.rotor_viewer`) and the data contract above.
A separate window launched by the dashboard or a Qt Quick/VTK rendering
integration is a subsequent team decision.

## Demo configuration and final integration gates

The standalone demo retains the existing single-blade viewer's °C display
limits (300–900), warning limit (750), and time slider (0–120 seconds).
Blade-to-blade demo variation is intentionally synthetic. No real monitoring
configuration is overwritten. The decorative rotor is a software demonstration.

External frames require an explicit display range. With no supplied config
their status is "Not configured"; UNCONFIRMED units cannot be evaluated by
the monitoring backend. Values outside a display range retain their actual
numeric values and use endpoint colors.

The existing feed demo 75/90 limits, shared config 700/850 limits, viewer
750 limit and PINN unit must be reconciled together. Do not interpret any
of them as certified physical turbine limits.

Remaining cross-team decisions:
1. Confirm temperature unit and range, warning and critical limits.
2. Confirm PINN coordinate space, normalization and valid time domain.
3. Choose independent per-blade predictions versus shared field.
4. Choose the feed metric; use one synchronized frame for the feed and renderer.
5. Wire the QML frontend and verify end-to-end with trained model outputs.

All new code stays inside visualization/ and tests/. No teammate branch,
original STL or existing shared config file is modified.
