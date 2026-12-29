import csv
import numpy as np
from pathlib import Path

from pinn_monitor_adapter import (
    load_pinn_model,
    predict_temperature_grid
)


def main():

    print("\nAEROTWIN - PINN VALIDATION REPORT")
    print("=" * 55)

    model = load_pinn_model()

    output_dir = Path("outputs")
    output_dir.mkdir(exist_ok=True)

    report_path = output_dir / "pinn_validation_report.csv"

    results = []

    for time_value in [0, 2, 5, 8, 10]:

        temperature = predict_temperature_grid(
            model,
            time_value
        )

        if not np.all(np.isfinite(temperature)):
            raise ValueError(
                f"Invalid prediction at time {time_value}"
            )

        result = {
            "time_seconds": time_value,
            "minimum_temperature": float(np.min(temperature)),
            "maximum_temperature": float(np.max(temperature)),
            "average_temperature": float(np.mean(temperature)),
            "standard_deviation": float(np.std(temperature)),
            "grid_size": temperature.shape[0],
            "validation_status": "VALID"
        }

        results.append(result)

        print(
            f"Time {time_value}s | "
            f"Min: {result['minimum_temperature']:.4f} | "
            f"Max: {result['maximum_temperature']:.4f} | "
            f"Mean: {result['average_temperature']:.4f}"
        )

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

    print("\nValidation completed successfully.")
    print(f"CSV report saved: {report_path}")
    print("Temperature units: UNCONFIRMED")


if __name__ == "__main__":
    main()