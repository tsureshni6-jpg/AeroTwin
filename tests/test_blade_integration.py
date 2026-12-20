import unittest
from pathlib import Path

import numpy as np
import pyvista as pv

from visualization.prediction_adapter import predict_temperature
from visualization.temperature_mapper import map_temperature


class TestBladeIntegration(unittest.TestCase):

    @classmethod
    def setUpClass(cls):
        path = Path("visualization/assets/turbine_blade.stl")
        cls.blade = pv.read(path)

    def test_mesh_geometry(self):
        self.assertGreater(self.blade.n_points, 0)
        self.assertGreater(self.blade.n_cells, 0)
        self.assertTrue(np.isfinite(self.blade.points).all())

    def test_closed_mesh(self):
        self.assertEqual(self.blade.n_open_edges, 0)

    def test_prediction_mesh_compatibility(self):
        values = predict_temperature(self.blade.points, 60)
        self.assertEqual(len(values), self.blade.n_points)

    def test_temperature_mapping(self):
        blade = self.blade.copy()
        values = predict_temperature(blade.points, 60)
        mapped = map_temperature(blade, values)
        np.testing.assert_allclose(
            mapped.point_data["Temperature"], values
        )

    def test_temperature_progression(self):
        initial = predict_temperature(self.blade.points, 0)
        later = predict_temperature(self.blade.points, 120)
        self.assertTrue(np.all(later >= initial))

    def test_invalid_temperature_count(self):
        with self.assertRaises(ValueError):
            map_temperature(self.blade.copy(), [300])

    def test_external_prediction(self):
        values = predict_temperature(
            self.blade.points,
            60,
            predictor=lambda p, t: np.full(len(p), 500.0)
        )
        np.testing.assert_allclose(values, 500)


if __name__ == "__main__":
    unittest.main()
