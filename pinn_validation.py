import numpy as np

from pinn_monitor_adapter import (
    load_pinn_model,
    predict_temperature_grid
)


def main():

    print("\nAEROTWIN - PINN VALIDATION REPORT")
    print("=" * 50)

    model = load_pinn_model()

    for time_value in [0, 2, 5, 8, 10]:

        temperature = predict_temperature_grid(
            model,
            time_value
        )

        print(f"\nTime: {time_value} seconds")
        print(f"Grid shape: {temperature.shape}")
        print(f"Minimum: {np.min(temperature):.4f}")
        print(f"Maximum: {np.max(temperature):.4f}")
        print(f"Average: {np.mean(temperature):.4f}")
        print(f"Standard deviation: {np.std(temperature):.6f}")

        assert np.all(np.isfinite(temperature))


    print("\nValidation completed.")
    print("Note: Physical temperature units require confirmation.")


if __name__ == "__main__":
    main()