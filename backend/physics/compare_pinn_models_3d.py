
import torch
import torch.nn as nn

from pathlib import Path
import sys

# Import PINN architecture
PINN_PATH = Path("../AeroTwin-sindhu-test").resolve()
sys.path.insert(0, str(PINN_PATH))

from pinn_model import PINN

from backend.physics.physics_pinn_data_loader_3d import (
    load_all_datasets
)

# Temperature normalization
TEMP_MIN = 25.0
TEMP_RANGE = 75.0


def evaluate_model(model_path, test_inputs, test_targets):

    model = PINN()

    checkpoint = torch.load(
        model_path,
        map_location="cpu"
    )

    # Support both checkpoint formats
    if "model_state_dict" in checkpoint:
        state_dict = checkpoint["model_state_dict"]
    else:
        state_dict = checkpoint

    model.load_state_dict(state_dict)

    model.eval()

    with torch.no_grad():

        predictions = model(test_inputs)

        # Convert normalized temperatures to Celsius
        predicted_temperature = (
            predictions * TEMP_RANGE + TEMP_MIN
        )

        actual_temperature = (
            test_targets * TEMP_RANGE + TEMP_MIN
        )

        mse = nn.functional.mse_loss(
            predicted_temperature,
            actual_temperature
        ).item()

        mae = torch.mean(
            torch.abs(
                predicted_temperature - actual_temperature
            )
        ).item()

        rmse = mse ** 0.5

    return predicted_temperature, mse, mae, rmse


def compare_models():

    (
        _,
        _,
        _,
        _,
        test_inputs,
        test_targets
    ) = load_all_datasets()

    # Evaluate baseline model
    baseline = evaluate_model(
        "models/aerotwin_baseline_physics_3d.pth",
        test_inputs,
        test_targets
    )

    # Evaluate physics-informed model
    physics = evaluate_model(
        "models/aerotwin_physics_pinn_3d.pth",
        test_inputs,
        test_targets
    )

    print("\n========== MODEL COMPARISON ==========")

    print("\nDATA-ONLY BASELINE MODEL")

    print(f"MSE:  {baseline[1]:.6f} °C²")
    print(f"MAE:  {baseline[2]:.6f} °C")
    print(f"RMSE: {baseline[3]:.6f} °C")

    print("\nPHYSICS-INFORMED PINN MODEL")

    print(f"MSE:  {physics[1]:.6f} °C²")
    print(f"MAE:  {physics[2]:.6f} °C")
    print(f"RMSE: {physics[3]:.6f} °C")

    # Compare predictions
    difference = torch.mean(
        torch.abs(
            baseline[0] - physics[0]
        )
    ).item()

    print("\n========== PREDICTION COMPARISON ==========")

    print(
        f"Mean prediction difference: {difference:.8f} °C"
    )

    # Determine better model based on test MSE
    print("\n========== RESULT ==========")

    if physics[1] < baseline[1]:
        print("Physics-informed model has lower test MSE.")

    elif physics[1] > baseline[1]:
        print("Baseline model has lower test MSE.")

    else:
        print("Both models have identical test MSE.")


if __name__ == "__main__":
    compare_models()
