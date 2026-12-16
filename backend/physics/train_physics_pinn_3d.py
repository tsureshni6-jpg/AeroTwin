import torch
import torch.nn as nn
import torch.optim as optim
import matplotlib.pyplot as plt

from pathlib import Path
import sys

# Import the same PINN architecture
PINN_PATH = Path("../AeroTwin-sindhu-test").resolve()
sys.path.insert(0, str(PINN_PATH))

from pinn_model import PINN

from backend.physics.physics_pinn_data_loader_3d import (
    load_all_datasets
)

# Temperature normalization
TEMP_MIN = 25.0
TEMP_RANGE = 75.0


def train_baseline_pinn():

    torch.manual_seed(42)

    (
        train_inputs,
        train_targets,
        val_inputs,
        val_targets,
        test_inputs,
        test_targets
    ) = load_all_datasets()

    model = PINN()

    optimizer = optim.Adam(
        model.parameters(),
        lr=0.001
    )

    criterion = nn.MSELoss()

    epochs = 200

    training_losses = []
    validation_losses = []

    print("\n===== BASELINE PINN TRAINING =====")

    for epoch in range(epochs):

        model.train()

        optimizer.zero_grad()

        # Data loss only
        predictions = model(train_inputs)

        data_loss = criterion(
            predictions,
            train_targets
        )

        data_loss.backward()

        optimizer.step()

        # Validation
        model.eval()

        with torch.no_grad():

            val_predictions = model(val_inputs)

            val_loss = criterion(
                val_predictions,
                val_targets
            )

        training_losses.append(data_loss.item())
        validation_losses.append(val_loss.item())

        if (epoch + 1) % 20 == 0:

            print(
                f"Epoch [{epoch + 1}/{epochs}] "
                f"Training Loss: {data_loss.item():.6f} "
                f"Validation Loss: {val_loss.item():.6f}"
            )

    # Test evaluation in Celsius
    model.eval()

    with torch.no_grad():

        test_predictions = model(test_inputs)

        predicted_temperature = (
            test_predictions * TEMP_RANGE + TEMP_MIN
        )

        actual_temperature = (
            test_targets * TEMP_RANGE + TEMP_MIN
        )

        test_mse = criterion(
            predicted_temperature,
            actual_temperature
        ).item()

        test_mae = torch.mean(
            torch.abs(
                predicted_temperature - actual_temperature
            )
        ).item()

        test_rmse = test_mse ** 0.5

    print("\n===== BASELINE MODEL EVALUATION =====")

    print(f"Test MSE: {test_mse:.6f} °C²")
    print(f"Test MAE: {test_mae:.6f} °C")
    print(f"Test RMSE: {test_rmse:.6f} °C")

    # Save baseline model separately
    model_dir = Path("models")
    model_dir.mkdir(exist_ok=True)

    model_path = model_dir / "aerotwin_baseline_physics_3d.pth"

    torch.save(
        {
            "model_state_dict": model.state_dict(),
            "temperature_min": TEMP_MIN,
            "temperature_range": TEMP_RANGE
        },
        model_path
    )

    print("\nBaseline model saved:", model_path)

    # Save baseline training graph
    output_dir = Path("outputs")
    output_dir.mkdir(exist_ok=True)

    plt.figure(figsize=(9, 5))

    plt.plot(training_losses, label="Training Loss")
    plt.plot(validation_losses, label="Validation Loss")

    plt.xlabel("Epoch")
    plt.ylabel("Normalized Loss")
    plt.title("AeroTwin Baseline PINN Training")

    plt.legend()
    plt.grid(True)
    plt.tight_layout()

    plt.savefig(
        output_dir / "baseline_pinn_training_loss.png",
        dpi=300
    )

    print("Baseline training graph saved.")

    plt.show()


if __name__ == "__main__":
    train_baseline_pinn()