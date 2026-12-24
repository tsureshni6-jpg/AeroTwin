import json
import unittest

import numpy as np

from visualization.rotor_model import (
    BLADE_COUNT, BLADE_NAMES, RotorGeometry, TemperatureFrame,
    demo_frame, evaluate_monitor, frame_from_grids, frame_from_pinn_2d,
    frame_from_predictor, frame_from_vertices,
)


class RotorTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.geometry = RotorGeometry.from_stl()
        cls.n = cls.geometry.vertex_count

    def test_actual_stl_counts(self):
        self.assertEqual(self.n, 9600)
        self.assertEqual(len(self.geometry.triangles), 19196)
        self.assertEqual(self.geometry.world_points.shape, (24, 9600, 3))

    def test_mesh_membership_and_order(self):
        mesh = self.geometry.as_mesh()
        self.assertEqual(mesh.n_points, 24 * self.n)
        self.assertEqual(mesh.n_cells, 24 * len(self.geometry.triangles))
        self.assertEqual(mesh.n_open_edges, 0)
        np.testing.assert_array_equal(mesh.point_data["BladeIndex"],
                                      np.repeat(np.arange(24), self.n))
        np.testing.assert_array_equal(mesh.point_data["LocalVertexId"],
                                      np.tile(np.arange(self.n), 24))
        np.testing.assert_allclose(mesh.points, self.geometry.world_points.reshape(-1, 3))
        for i in range(24):
            np.testing.assert_array_equal(mesh.point_data["BladeIndex"][self.geometry.indices(i)], i)

    def test_rigid_shape_preservation(self):
        first = self.geometry.world_points[0]
        for blade in self.geometry.world_points:
            np.testing.assert_allclose(np.linalg.norm(blade - blade[0], axis=1),
                                       np.linalg.norm(first - first[0], axis=1), atol=1e-12)

    def test_geometry_rotation(self):
        centers = self.geometry.world_points.mean(axis=1)
        angles = np.unwrap(np.arctan2(centers[:, 1], centers[:, 0]))
        np.testing.assert_allclose(np.diff(angles), 2 * np.pi / 24)

    def test_ids_and_feed_order(self):
        self.assertEqual(BLADE_COUNT, 24)
        self.assertEqual(BLADE_NAMES[0], "Blade_01")
        self.assertEqual(BLADE_NAMES[-1], "Blade_24")
        matrix = np.broadcast_to(np.arange(24)[:, None], (24, self.n))
        frame = frame_from_vertices(self.geometry, matrix, 1, unit="C", source="TEST")
        self.assertEqual(frame.feed_readings(), list(range(24)))
        self.assertEqual(frame.feed_readings("mean_temp"), list(range(24)))
        self.assertEqual(frame.blade_statistics()[23]["blade_id"], "Blade_24")

    def test_hotspot_mapping(self):
        matrix = np.zeros((24, self.n))
        matrix[7, 14] = 888
        frame = frame_from_vertices(self.geometry, matrix, 2, unit="C", source="TEST")
        hot = frame.hotspot()
        self.assertEqual(hot["blade_id"], "Blade_08")
        self.assertEqual(hot["local_vertex_id"], 14)
        self.assertEqual(hot["global_vertex_id"], 7 * self.n + 14)
        self.assertEqual(hot["temperature"], 888)
        np.testing.assert_allclose(hot["position"], self.geometry.world_points[7, 14])

    def test_statistics_serialization(self):
        frame = demo_frame(self.geometry, 60)
        data = json.loads(json.dumps(frame.payload(), allow_nan=False))
        self.assertEqual(len(data["blades"]), 24)
        self.assertEqual(data["source"], "DEMO")
        self.assertEqual(data["temperature_unit"], "C")
        self.assertAlmostEqual(data["blades"][0]["mean_temp"], frame.temperatures[0].mean())

    def test_demo_temperature_envelope(self):
        for time in (0, 30, 60, 120):
            frame = demo_frame(self.geometry, time)
            self.assertGreaterEqual(frame.temperatures.min(), 300)
            self.assertLessEqual(frame.temperatures.max(), 900)
        np.testing.assert_allclose(demo_frame(self.geometry, 0).temperatures, 300)

    def test_external_predictor(self):
        def fake(i, points, time):
            return np.full((len(points), 1), 280 + i + time)
        frame = frame_from_predictor(self.geometry, fake, 4, unit="K", source="TEST",
                                     coordinate_space="local")
        self.assertEqual(frame.feed_readings(), list(range(284, 308)))

    def test_world_coordinates_are_explicit(self):
        frame = frame_from_predictor(self.geometry, lambda i,p,t:p[:,0], 1,
                                     unit="UNCONFIRMED", source="TEST",
                                     coordinate_space="world")
        np.testing.assert_allclose(frame.temperatures, self.geometry.world_points[:, :, 0])

    def test_grid_mapping(self):
        p = self.geometry.local_points
        rows = np.linspace(p[:, 2].min(), p[:, 2].max(), 2)
        cols = np.linspace(p[:, 0].min(), p[:, 0].max(), 2)
        grid = np.array([[300, 400], [700, 800]])
        values = np.stack([grid + i for i in range(24)])
        frame = frame_from_grids(self.geometry, values, rows, cols, 3, unit="C",
                                 source="TEST", row_axis=2,col_axis=0,coordinate_space="local")
        np.testing.assert_allclose(frame.temperatures[23] - frame.temperatures[0], 23)
        expected = 300 + 400 * (p[:,2] - rows[0]) / np.ptp(rows) + 100 * (p[:,0] - cols[0]) / np.ptp(cols)
        np.testing.assert_allclose(frame.temperatures[0], expected, rtol=1e-10)
        shared = frame_from_grids(self.geometry, grid, rows, cols, 3, unit="C",
                                  source="TEST SHARED", row_axis=2, col_axis=0,
                                  coordinate_space="local", shared=True)
        np.testing.assert_allclose(shared.temperatures[0], shared.temperatures[-1])
        with self.assertRaises(ValueError):
            frame_from_grids(self.geometry, grid, rows, cols, 3, unit="C",
                             source="TEST", row_axis=2, col_axis=0, coordinate_space="local")

    def test_pinn_adapter_fake_predictor(self):
        def mapping(i, points, t):
            x = (points[:,0] - points[:,0].min()) / np.ptp(points[:,0])
            y = (points[:,2] - points[:,2].min()) / np.ptp(points[:,2])
            return np.column_stack((x, y, np.full(len(points), t / 10)))
        frame = frame_from_pinn_2d(self.geometry, lambda a: 300+100*a[:,0]+200*a[:,1],
                                   mapping, 5, unit="UNCONFIRMED", source="FAKE PINN TEST",
                                   coordinate_space="local")
        self.assertTrue(np.all(frame.temperatures >= 300))
        self.assertTrue(np.all(frame.temperatures <= 600))
        np.testing.assert_allclose(frame.temperatures[0], frame.temperatures[23])
        with self.assertRaises(ValueError):
            frame_from_pinn_2d(self.geometry, lambda a:a[:,0], mapping, 11,
                               unit="C", source="TEST", coordinate_space="local")

    def test_invalid_data(self):
        for data in (np.zeros((23, self.n)), np.zeros((24, 2)),
                     np.full((24, self.n), np.nan)):
            with self.assertRaises(ValueError):
                frame_from_vertices(self.geometry, data, 1, unit="C", source="TEST")
        for time in (-1, np.nan, np.inf):
            with self.assertRaises(ValueError):
                demo_frame(self.geometry, time)
        with self.assertRaises(ValueError):
            self.geometry.indices(24)
        with self.assertRaises(ValueError):
            self.geometry.indices(-1)
        with self.assertRaises(ValueError):
            frame_from_vertices(self.geometry, np.zeros((24,self.n)), 0, unit="?", source="TEST")

    def test_monitor_passthrough_no_limit_override(self):
        frame = demo_frame(self.geometry, 60)
        supplied = {"temperature_unit": "C", "warning_threshold": 700, "critical_threshold": 850}
        state = {"previous": True}
        def fake_evaluate(values, time, config, previous):
            self.assertIs(values, frame.temperatures)
            self.assertIs(config, supplied)
            self.assertIs(previous, state)
            self.assertEqual(time, 60)
            return {"hotspot": list(np.unravel_index(np.argmax(values), values.shape))}, state
        result, returned = evaluate_monitor(frame, fake_evaluate, supplied, state)
        self.assertEqual(result["hotspot"], [frame.hotspot()["blade_index"], frame.hotspot()["local_vertex_id"]])
        self.assertIs(returned, state)
        with self.assertRaises(ValueError):
            evaluate_monitor(frame, fake_evaluate, {"temperature_unit": "K"})

    def test_frame_copies_input(self):
        values = np.ones((24, self.n))
        frame = TemperatureFrame(self.geometry, values, 0, "C", "TEST")
        values[:] = 2
        self.assertEqual(frame.temperatures.max(), 1)
        self.assertFalse(frame.temperatures.flags.writeable)


if __name__ == "__main__":
    unittest.main()
