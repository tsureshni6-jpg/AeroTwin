import unittest
import numpy as np
from visualization.prediction_adapter import predict_temperature


class TestPredictionAdapter(unittest.TestCase):

    def setUp(self):
        self.points = np.array([
            [0, 0, 0],
            [0, 0, 1],
            [0, 0, 3]
        ])

    def test_prediction_count(self):
        values = predict_temperature(self.points, 60)
        self.assertEqual(len(values), len(self.points))

    def test_initial_temperature(self):
        values = predict_temperature(self.points, 0)
        np.testing.assert_allclose(values, 300)

    def test_temperature_range(self):
        values = predict_temperature(self.points, 60)
        self.assertTrue(np.all(values >= 300))
        self.assertTrue(np.all(values <= 900))

    def test_invalid_coordinates(self):
        with self.assertRaises(ValueError):
            predict_temperature([[0, 1]], 60)

    def test_negative_time(self):
        with self.assertRaises(ValueError):
            predict_temperature(self.points, -10)

    def test_invalid_prediction_count(self):
        with self.assertRaises(ValueError):
            predict_temperature(
                self.points, 60,
                predictor=lambda p, t: [300]
            )

    def test_invalid_temperature(self):
        with self.assertRaises(ValueError):
            predict_temperature(
                self.points, 60,
                predictor=lambda p, t: [300, np.nan, 500]
            )

    def test_custom_predictor(self):
        values = predict_temperature(
            self.points, 60,
            predictor=lambda p, t: [400, 500, 600]
        )
        np.testing.assert_allclose(values, [400, 500, 600])

    def test_overheating_detection(self):
        values = predict_temperature(self.points, 120)
        self.assertTrue(np.any(values >= 750))


if __name__ == "__main__":
    unittest.main()
