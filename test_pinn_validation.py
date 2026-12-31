
import unittest
import tempfile
import csv
from pathlib import Path

import numpy as np

from pinn_validation import (
    validate_temperature_grid,
    calculate_statistics,
    save_csv_report,
    generate_trend_graph
)


class TestPINNValidation(unittest.TestCase):

    # Test 1: Valid 2D temperature grid
    def test_valid_temperature_grid(self):
        grid = np.array([[25, 30], [35, 40]])

        result = validate_temperature_grid(grid, 0)

        self.assertEqual(result.shape, (2, 2))

    # Test 2: NaN detection
    def test_nan_detection(self):
        grid = np.array([[25, np.nan], [35, 40]])

        with self.assertRaises(ValueError):
            validate_temperature_grid(grid, 0)

    # Test 3: Infinity detection
    def test_infinity_detection(self):
        grid = np.array([[25, np.inf], [35, 40]])

        with self.assertRaises(ValueError):
            validate_temperature_grid(grid, 0)

    # Test 4: Empty grid detection
    def test_empty_grid(self):
        grid = np.array([])

        with self.assertRaises(ValueError):
            validate_temperature_grid(grid, 0)

    # Test 5: Statistical calculation
    def test_statistics(self):
        grid = np.array([[10, 20], [30, 40]])

        result = calculate_statistics(grid)

        self.assertEqual(result["minimum_temperature"], 10)
        self.assertEqual(result["maximum_temperature"], 40)
        self.assertEqual(result["average_temperature"], 25)
        self.assertAlmostEqual(
            result["standard_deviation"],
            np.std(grid)
        )

    # Test 6: CSV report generation
    def test_csv_report_generation(self):

        results = [{
            "time_seconds": 0,
            "minimum_temperature": 10,
            "maximum_temperature": 40,
            "average_temperature": 25,
            "standard_deviation": 11.18,
            "grid_rows": 2,
            "grid_columns": 2,
            "validation_status": "PASS"
        }]

        with tempfile.TemporaryDirectory() as temp_dir:

            report_path = Path(temp_dir) / "test_report.csv"

            save_csv_report(results, report_path)

            self.assertTrue(report_path.exists())

            with report_path.open(
                "r",
                encoding="utf-8"
            ) as file:

                reader = list(csv.DictReader(file))

            self.assertEqual(len(reader), 1)
            self.assertEqual(
                reader[0]["validation_status"],
                "PASS"
            )

    # Test 7: Reject one-dimensional grid
    def test_one_dimensional_grid(self):

        grid = np.array([10, 20, 30])

        with self.assertRaises(ValueError):
            validate_temperature_grid(grid, 0)

    # Test 8: Reject three-dimensional grid
    def test_three_dimensional_grid(self):

        grid = np.ones((2, 2, 2))

        with self.assertRaises(ValueError):
            validate_temperature_grid(grid, 0)

    # Test 9: Prediction graph generation
    def test_graph_generation(self):

        results = [
            {
                "time_seconds": 0,
                "minimum_temperature": 10,
                "maximum_temperature": 40,
                "average_temperature": 25
            },
            {
                "time_seconds": 5,
                "minimum_temperature": 15,
                "maximum_temperature": 45,
                "average_temperature": 30
            }
        ]

        with tempfile.TemporaryDirectory() as temp_dir:

            graph_path = Path(temp_dir) / "test_graph.png"

            generate_trend_graph(results, graph_path)

            self.assertTrue(graph_path.exists())
            self.assertGreater(
                graph_path.stat().st_size,
                0
            )


if __name__ == "__main__":
    unittest.main(verbosity=2)
