
import csv
import time
from pathlib import Path

import numpy as np

from pinn_monitor_adapter import (
    load_pinn_model,
    predict_temperature_grid
)


BASE_DIR = Path(__file__).resolve().parent
OUTPUT_DIR = BASE_DIR / "outputs"

SIMULATION_TIMES = [0, 2, 5, 8, 10]


def analyse_prediction(model, time_value):

    start_time = time.perf_counter()

    temperature = predict_temperature_grid(
        model,
        time_value
    )

    execution_time = time.perf_counter() - start_time

    temperature = np.asarray(temperature, dtype=float)

    if temperature.ndim != 2:
        raise ValueError("Expected a 2D temperature grid.")

    if temperature.size == 0:
        raise ValueError("Temperature grid is empty.")

    if not np.all(np.isfinite(temperature)):
        raise ValueError("Invalid temperature values detected.")

    metrics = {
        "time_seconds": time_value,
        "minimum_temperature": float(np.min(temperature)),
        "maximum_temperature": float(np.max(temperature)),
        "average_temperature": float(np.mean(temperature)),
        "standard_deviation": float(np.std(temperature)),
        "temperature_range": float(np.ptp(temperature)),
        "execution_time_ms": execution_time * 1000,
        "grid_rows": temperature.shape[0],
        "grid_columns": temperature.shape[1],
        "status": "PASS"
    }

    return metrics


def save_performance_report(results):

    OUTPUT_DIR.mkdir(parents=True, exist_ok=True)

    report_path = OUTPUT_DIR / "pinn_performance_report.csv"

    with report_path.open(
        "w",
        newline="",
        encoding="utf-8"
    ) as file:

        writer = csv.DictWriter(
            file,
            fieldnames=results[0].keys()
        )

        writer.writeheader()
        writer.writerows(results)

    return report_path


def main():

    print("\nAEROTWIN - PINN PERFORMANCE ANALYSIS")
    print("=" * 65)

    model = load_pinn_model()

    results = []

    for time_value in SIMULATION_TIMES:

        metrics = analyse_prediction(
            model,
            time_value
        )

        results.append(metrics)

        print(
            f"\nSimulation Time: {time_value}s"
            f"\nAverage Temperature: "
            f"{metrics['average_temperature']:.4f}"
            f"\nTemperature Range: "
            f"{metrics['temperature_range']:.4f}"
            f"\nExecution Time: "
            f"{metrics['execution_time_ms']:.3f} ms"
            f"\nStatus: {metrics['status']}"
        )

    report_path = save_performance_report(results)

    average_execution = np.mean([
        item["execution_time_ms"]
        for item in results
    ])

    print("\n" + "=" * 65)
    print("PERFORMANCE SUMMARY")
    print("=" * 65)

    print(f"Simulation points: {len(results)}")
    print(f"Average execution time: {average_execution:.3f} ms")
    print(f"CSV report: {report_path}")
    print("Numerical validation: PASS")
    print("Physical temperature units: UNCONFIRMED")


if __name__ == "__main__":
    main()
