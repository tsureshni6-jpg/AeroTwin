
import unittest
import tempfile
from pathlib import Path
from unittest.mock import patch

import numpy as np

import pinn_performance_analysis as performance


class TestPINNPerformance(unittest.TestCase):

    # Test 1: Valid prediction
    @patch(
        "pinn_performance_analysis.predict_temperature_grid"
    )
    def test_valid_prediction(self, mock_prediction):

        mock_prediction.return_value = np.array([
            [10, 20],
            [30, 40]
        ])

        result = performance.analyse_prediction(None, 0)

        self.assertEqual(result["status"], "PASS")
        self.assertEqual(result["minimum_temperature"], 10)
        self.assertEqual(result["maximum_temperature"], 40)
        self.assertEqual(result["average_temperature"], 25)

    # Test 2: Temperature statistics
    def test_temperature_statistics(self):

        grid = np.array([[10, 20], [30, 40]])

        self.assertEqual(float(np.min(grid)), 10)
        self.assertEqual(float(np.max(grid)), 40)
        self.assertEqual(float(np.mean(grid)), 25)

    # Test 3: Execution time measurement
    @patch(
        "pinn_performance_analysis.predict_temperature_grid"
    )
    def test_execution_time(self, mock_prediction):

        mock_prediction.return_value = np.array([
            [15, 20],
            [25, 30]
        ])

        result = performance.analyse_prediction(None, 5)

        self.assertGreaterEqual(
            result["execution_time_ms"], 0
        )

    # Test 4: CSV report generation
    def test_csv_report_generation(self):

        results = [{
            "time_seconds": 0,
            "minimum_temperature": 10,
            "maximum_temperature": 40,
            "average_temperature": 25,
            "standard_deviation": 11.18,
            "temperature_range": 30,
            "execution_time_ms": 2.5,
            "grid_rows": 2,
            "grid_columns": 2,
            "status": "PASS"
        }]

        with tempfile.TemporaryDirectory() as temp_dir:

            with patch.object(
                performance,
                "OUTPUT_DIR",
                Path(temp_dir)
            ):

                report_path = performance.save_performance_report(
                    results
                )

                self.assertTrue(report_path.exists())

    # Test 5: Invalid temperature detection
    @patch(
        "pinn_performance_analysis.predict_temperature_grid"
    )
    def test_invalid_temperature_detection(self, mock_prediction):

        mock_prediction.return_value = np.array([
            [10, np.nan],
            [30, 40]
        ])

        with self.assertRaises(ValueError):

            performance.analyse_prediction(None, 0)


if __name__ == "__main__":
    unittest.main(verbosity=2)
