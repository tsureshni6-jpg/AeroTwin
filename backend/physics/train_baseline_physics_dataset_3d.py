
import torch
import torch.nn as nn
import torch.optim as optim

from pathlib import Path
import sys

# Import Sindhu's PINN architecture
PINN_PATH = Path("../AeroTwin-sindhu-test").resolve()
sys.path.insert(0, str(PINN_PATH))

from pinn_model import PINN

from backend.physics.physics_pinn_data_loader_3d import (
    load_all_datasets
)


def train_baseline():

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

    criterion = nn.MSELoss()

    optimizer = optim.Adam(
        model.parameters(),
        lr=0.001
    )

    epochs = 200

    print("\n===== DATA-ONLY BASELINE TRAINING =====")

    for epoch in range(epochs):

        model.train()

        optimizer.zero_grad()

        predictions = model(train_inputs)

        loss = criterion(
            predictions,
            train_targets
        )

        loss.backward()
        optimizer.step()

        model.eval()

        with torch.no_grad():
            val_predictions = model(val_inputs)

            val_loss = criterion(
                val_predictions,
                val_targets
            )

        if (epoch + 1) % 20 == 0:

            print(
                f"Epoch [{epoch + 1}/{epochs}] "
                f"Training Loss: {loss.item():.6f} "
                f"Validation Loss: {val_loss.item():.6f}"
            )

    # Final test evaluation
    model.eval()

    with torch.no_grad():

        test_predictions = model(test_inputs)

        test_mse = criterion(
            test_predictions,
            test_targets
        ).item()

        test_mae = torch.mean(
            torch.abs(test_predictions - test_targets)
        ).item()

        test_rmse = test_mse ** 0.5

    print("\n===== BASELINE EVALUATION =====")
    print("Test MSE:", test_mse)
    print("Test MAE:", test_mae)
    print("Test RMSE:", test_rmse)

    # Save separately
    model_dir = Path("models")
    model_dir.mkdir(exist_ok=True)

    model_path = (
        model_dir / "aerotwin_baseline_physics_3d.pth"
    )

    torch.save(model.state_dict(), model_path)

    print("\nBaseline model saved:", model_path)


if __name__ == "__main__":
    train_baseline()
