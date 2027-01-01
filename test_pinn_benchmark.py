
import unittest
import tempfile
from pathlib import Path
from unittest.mock import patch

import numpy as np

import pinn_benchmark as benchmark


class TestPINNBenchmark(unittest.TestCase):

    # Test 1: Valid benchmark prediction
    @patch("pinn_benchmark.predict_temperature_grid")
    def test_valid_prediction(self, mock_prediction):

        mock_prediction.return_value = np.array([
            [10, 20],
            [30, 40]
        ])

        result = benchmark.benchmark_prediction(None, 0)

        self.assertEqual(result["consistency_status"], "PASS")
        self.assertEqual(result["minimum_temperature"], 10)
        self.assertEqual(result["maximum_temperature"], 40)
        self.assertEqual(result["average_temperature"], 25)

    # Test 2: Repeated prediction consistency
    @patch("pinn_benchmark.predict_temperature_grid")
    def test_prediction_consistency(self, mock_prediction):

        mock_prediction.return_value = np.array([
            [15, 25],
            [35, 45]
        ])

        result = benchmark.benchmark_prediction(None, 5)

        self.assertEqual(result["consistency_status"], "PASS")
        self.assertEqual(
            result["maximum_prediction_difference"],
            0.0
        )

    # Test 3: NaN detection
    @patch("pinn_benchmark.predict_temperature_grid")
    def test_nan_detection(self, mock_prediction):

        mock_prediction.return_value = np.array([
            [10, np.nan],
            [30, 40]
        ])

        with self.assertRaises(ValueError):
            benchmark.benchmark_prediction(None, 0)

    # Test 4: Infinity detection
    @patch("pinn_benchmark.predict_temperature_grid")
    def test_infinity_detection(self, mock_prediction):

        mock_prediction.return_value = np.array([
            [10, np.inf],
            [30, 40]
        ])

        with self.assertRaises(ValueError):
            benchmark.benchmark_prediction(None, 0)

    # Test 5: Execution-time statistics
    @patch("pinn_benchmark.predict_temperature_grid")
    def test_execution_statistics(self, mock_prediction):

        mock_prediction.return_value = np.array([
            [20, 30],
            [40, 50]
        ])

        result = benchmark.benchmark_prediction(None, 2)

        self.assertGreaterEqual(
            result["average_execution_ms"], 0
        )

        self.assertGreaterEqual(
            result["maximum_execution_ms"],
            result["minimum_execution_ms"]
        )

        self.assertGreaterEqual(
            result["execution_std_ms"], 0
        )

    # Test 6: CSV report generation
    def test_csv_report_generation(self):

        results = [{
            "time_seconds": 0,
            "repeat_count": 20,
            "warmup_count": 3,
            "average_execution_ms": 0.9,
            "minimum_execution_ms": 0.6,
            "maximum_execution_ms": 1.3,
            "median_execution_ms": 0.8,
            "execution_std_ms": 0.2,
            "average_temperature": 25,
            "minimum_temperature": 10,
            "maximum_temperature": 40,
            "temperature_range": 30,
            "maximum_prediction_difference": 0.0,
            "grid_rows": 2,
            "grid_columns": 2,
            "consistency_status": "PASS"
        }]

        with tempfile.TemporaryDirectory() as temp_dir:

            with patch.object(
                benchmark,
                "OUTPUT_DIR",
                Path(temp_dir)
            ):

                report_path = benchmark.save_benchmark_report(
                    results
                )

                self.assertTrue(report_path.exists())

    # Test 7: Empty grid detection
    @patch("pinn_benchmark.predict_temperature_grid")
    def test_empty_grid_detection(self, mock_prediction):

        mock_prediction.return_value = np.array([])

        with self.assertRaises(ValueError):
            benchmark.benchmark_prediction(None, 0)

    # Test 8: Grid shape consistency
    @patch("pinn_benchmark.predict_temperature_grid")
    def test_grid_shape_consistency(self, mock_prediction):

        mock_prediction.side_effect = [
            np.ones((2, 2)),  # Warm-up 1
            np.ones((2, 2)),  # Warm-up 2
            np.ones((2, 2)),  # Warm-up 3
            np.ones((2, 2)),  # First measured prediction
            np.ones((3, 3))   # Second measured prediction
        ]

        with self.assertRaises(ValueError):
            benchmark.benchmark_prediction(None, 0)


if __name__ == "__main__":
    unittest.main()
