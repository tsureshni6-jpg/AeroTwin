import csv
from pathlib import Path

import numpy as np
import matplotlib.pyplot as plt

from pinn_monitor_adapter import (
    load_pinn_model,
    predict_temperature_grid
)


BASE_DIR = Path(__file__).resolve().parent
OUTPUT_DIR = BASE_DIR / "outputs"

SIMULATION_TIMES = [0, 2, 5, 8, 10]


def validate_temperature_grid(temperature, time_value):

    temperature = np.asarray(temperature, dtype=float)

    if temperature.ndim != 2:
        raise ValueError(
            f"Time {time_value}: Expected a 2D temperature grid."
        )

    if temperature.size == 0:
        raise ValueError(
            f"Time {time_value}: Temperature grid is empty."
        )

    if not np.all(np.isfinite(temperature)):
        raise ValueError(
            f"Time {time_value}: NaN or Infinity detected."
        )

    return temperature


def calculate_statistics(temperature):

    return {
        "minimum_temperature": float(np.min(temperature)),
        "maximum_temperature": float(np.max(temperature)),
        "average_temperature": float(np.mean(temperature)),
        "standard_deviation": float(np.std(temperature))
    }


def save_csv_report(results, report_path):

    fieldnames = [
        "time_seconds",
        "minimum_temperature",
        "maximum_temperature",
        "average_temperature",
        "standard_deviation",
        "grid_rows",
        "grid_columns",
        "validation_status"
    ]

    with report_path.open(
        "w",
        newline="",
        encoding="utf-8"
    ) as file:

        writer = csv.DictWriter(
            file,
            fieldnames=fieldnames
        )

        writer.writeheader()
        writer.writerows(results)


def generate_trend_graph(results, graph_path):

    times = [r["time_seconds"] for r in results]
    minimum = [r["minimum_temperature"] for r in results]
    maximum = [r["maximum_temperature"] for r in results]
    average = [r["average_temperature"] for r in results]

    plt.figure(figsize=(11, 6))

    try:
        plt.plot(
            times, minimum,
            marker="o",
            label="Minimum"
        )

        plt.plot(
            times, maximum,
            marker="s",
            label="Maximum"
        )

        plt.plot(
            times, average,
            marker="^",
            label="Average"
        )

        plt.xlabel("Simulation Time (seconds)")
        plt.ylabel("PINN Model Output")

        plt.title(
            "AeroTwin - PINN Temperature Prediction Analysis"
        )

        plt.xticks(times)
        plt.legend()
        plt.grid(True, linestyle="--", alpha=0.5)
        plt.tight_layout()

        plt.savefig(graph_path, dpi=300)

    finally:
        plt.close()


def main():

    print("\nAEROTWIN - ADVANCED PINN VALIDATION")
    print("=" * 60)

    OUTPUT_DIR.mkdir(parents=True, exist_ok=True)

    report_path = OUTPUT_DIR / "pinn_validation_report.csv"
    graph_path = OUTPUT_DIR / "pinn_prediction_trend.png"

    model = load_pinn_model()

    results = []

    for time_value in SIMULATION_TIMES:

        temperature = predict_temperature_grid(
            model,
            time_value
        )

        temperature = validate_temperature_grid(
            temperature,
            time_value
        )

        statistics = calculate_statistics(temperature)

        result = {
            "time_seconds": time_value,
            **statistics,
            "grid_rows": temperature.shape[0],
            "grid_columns": temperature.shape[1],
            "validation_status": "PASS"
        }

        results.append(result)

        print(
            f"\nTime: {time_value}s"
            f"\nMin: {statistics['minimum_temperature']:.4f}"
            f"\nMax: {statistics['maximum_temperature']:.4f}"
            f"\nMean: {statistics['average_temperature']:.4f}"
            f"\nStandard Deviation: "
            f"{statistics['standard_deviation']:.4f}"
            f"\nStatus: PASS"
        )

    save_csv_report(results, report_path)

    generate_trend_graph(results, graph_path)

    print("\n" + "=" * 60)
    print("PINN VALIDATION SUMMARY")
    print("=" * 60)

    print(f"Simulation points checked: {len(results)}")
    print("Grid validation: PASS")
    print("Numerical validation: PASS")
    print("Statistical analysis: PASS")
    print(f"CSV report: {report_path}")
    print(f"Trend graph: {graph_path}")
    print("Physical temperature units: UNCONFIRMED")

    print("\nOVERALL VALIDATION: PASS")


if __name__ == "__main__":
    main()