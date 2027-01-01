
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
REPEAT_COUNT = 20
WARMUP_COUNT = 3

RELATIVE_TOLERANCE = 1e-5
ABSOLUTE_TOLERANCE = 1e-6


def validate_prediction(temperature, time_value):

    temperature = np.asarray(temperature, dtype=float)

    if temperature.ndim != 2:
        raise ValueError(
            f"Time {time_value}: Expected a 2D temperature grid."
        )

    if temperature.size == 0:
        raise ValueError(
            f"Time {time_value}: Empty temperature grid."
        )

    if not np.all(np.isfinite(temperature)):
        raise ValueError(
            f"Time {time_value}: NaN or Infinity detected."
        )

    return temperature


def benchmark_prediction(model, time_value):

    # Warm-up predictions are excluded from measurements.
    for _ in range(WARMUP_COUNT):

        warmup_temperature = predict_temperature_grid(
            model,
            time_value
        )

        validate_prediction(
            warmup_temperature,
            time_value
        )

    execution_times = []
    predictions = []

    # Repeated prediction measurement.
    for _ in range(REPEAT_COUNT):

        start_time = time.perf_counter()

        temperature = predict_temperature_grid(
            model,
            time_value
        )

        elapsed_time = time.perf_counter() - start_time

        temperature = validate_prediction(
            temperature,
            time_value
        )

        if predictions and temperature.shape != predictions[0].shape:
            raise ValueError(
                f"Time {time_value}: Prediction grid shape changed."
            )

        execution_times.append(elapsed_time * 1000)
        predictions.append(temperature.copy())

    reference = predictions[0]

    consistency_errors = [
        float(np.max(np.abs(prediction - reference)))
        for prediction in predictions[1:]
    ]

    consistency_status = all(
        np.allclose(
            reference,
            prediction,
            rtol=RELATIVE_TOLERANCE,
            atol=ABSOLUTE_TOLERANCE
        )
        for prediction in predictions[1:]
    )

    execution_times = np.asarray(
        execution_times,
        dtype=float
    )

    result = {
        "time_seconds": time_value,
        "repeat_count": REPEAT_COUNT,
        "warmup_count": WARMUP_COUNT,

        "average_execution_ms": float(
            np.mean(execution_times)
        ),

        "minimum_execution_ms": float(
            np.min(execution_times)
        ),

        "maximum_execution_ms": float(
            np.max(execution_times)
        ),

        "median_execution_ms": float(
            np.median(execution_times)
        ),

        "execution_std_ms": float(
            np.std(execution_times)
        ),

        "average_temperature": float(
            np.mean(reference)
        ),

        "minimum_temperature": float(
            np.min(reference)
        ),

        "maximum_temperature": float(
            np.max(reference)
        ),

        "temperature_range": float(
            np.ptp(reference)
        ),

        "maximum_prediction_difference": (
            max(consistency_errors)
            if consistency_errors else 0.0
        ),

        "grid_rows": int(reference.shape[0]),
        "grid_columns": int(reference.shape[1]),

        "consistency_status": (
            "PASS" if consistency_status else "FAIL"
        )
    }

    return result


def save_benchmark_report(results):

    if not results:
        raise ValueError("No benchmark results available.")

    OUTPUT_DIR.mkdir(
        parents=True,
        exist_ok=True
    )

    report_path = OUTPUT_DIR / "pinn_benchmark_report.csv"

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

    print("\nAEROTWIN - ADVANCED PINN BENCHMARK")
    print("=" * 70)

    print(f"Simulation points: {len(SIMULATION_TIMES)}")
    print(f"Warm-up runs per point: {WARMUP_COUNT}")
    print(f"Measured runs per point: {REPEAT_COUNT}")

    model = load_pinn_model()

    results = []

    for time_value in SIMULATION_TIMES:

        print(f"\nTesting simulation time: {time_value}s")

        result = benchmark_prediction(
            model,
            time_value
        )

        results.append(result)

        print(
            f"Average execution: "
            f"{result['average_execution_ms']:.3f} ms"
        )

        print(
            f"Median execution: "
            f"{result['median_execution_ms']:.3f} ms"
        )

        print(
            f"Minimum execution: "
            f"{result['minimum_execution_ms']:.3f} ms"
        )

        print(
            f"Maximum execution: "
            f"{result['maximum_execution_ms']:.3f} ms"
        )

        print(
            f"Execution variation: "
            f"{result['execution_std_ms']:.3f} ms"
        )

        print(
            f"Maximum prediction difference: "
            f"{result['maximum_prediction_difference']:.8f}"
        )

        print(
            f"Consistency: "
            f"{result['consistency_status']}"
        )

    report_path = save_benchmark_report(results)

    overall_status = all(
        result["consistency_status"] == "PASS"
        for result in results
    )

    all_times = [
        result["average_execution_ms"]
        for result in results
    ]

    print("\n" + "=" * 70)
    print("PINN BENCHMARK SUMMARY")
    print("=" * 70)

    print(f"Total simulation points: {len(results)}")
    print(f"Total measured predictions: {len(results) * REPEAT_COUNT}")

    print(
        f"Overall average execution time: "
        f"{np.mean(all_times):.3f} ms"
    )

    print(
        f"Overall consistency: "
        f"{'PASS' if overall_status else 'FAIL'}"
    )

    print(f"Benchmark CSV report: {report_path}")
    print("Physical temperature units: UNCONFIRMED")

    if not overall_status:
        raise RuntimeError(
            "PINN prediction consistency validation failed."
        )

    print("\nBENCHMARK COMPLETED SUCCESSFULLY")


if __name__ == "__main__":
    main()
