
import torch
import pandas as pd
from pathlib import Path

TEMP_MIN = 25.0
TEMP_RANGE = 75.0


def load_dataset(file_name):

    file_path = Path("data") / file_name

    if not file_path.exists():
        raise FileNotFoundError(f"Dataset not found: {file_path}")

    df = pd.read_csv(file_path)

    input_columns = [
        "x_norm",
        "y_norm",
        "z_norm",
        "time_norm"
    ]

    inputs = torch.tensor(
        df[input_columns].values,
        dtype=torch.float32
    )

    # Normalize temperature to approximately 0–1
    normalized_temperature = (
        (df["temperature"].values - TEMP_MIN) / TEMP_RANGE
    )

    targets = torch.tensor(
        normalized_temperature.reshape(-1, 1),
        dtype=torch.float32
    )

    return inputs, targets


def load_all_datasets():

    print("\n===== NORMALIZED PHYSICS PINN DATA LOADER =====")

    train_inputs, train_targets = load_dataset(
        "physics_pinn_training_3d.csv"
    )

    val_inputs, val_targets = load_dataset(
        "physics_pinn_validation_3d.csv"
    )

    test_inputs, test_targets = load_dataset(
        "physics_pinn_test_3d.csv"
    )

    print("Training:", train_inputs.shape, train_targets.shape)
    print("Validation:", val_inputs.shape, val_targets.shape)
    print("Testing:", test_inputs.shape, test_targets.shape)

    print(
        "Training target range:",
        train_targets.min().item(),
        "to",
        train_targets.max().item()
    )

    return (
        train_inputs,
        train_targets,
        val_inputs,
        val_targets,
        test_inputs,
        test_targets
    )


if __name__ == "__main__":
    load_all_datasets()
