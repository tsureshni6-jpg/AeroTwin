import torch
import pandas as pd
from pathlib import Path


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

    target_column = ["temperature"]

    # Convert data into PyTorch tensors
    inputs = torch.tensor(
        df[input_columns].values,
        dtype=torch.float32
    )

    targets = torch.tensor(
        df[target_column].values,
        dtype=torch.float32
    )

    return inputs, targets


def load_all_datasets():

    training_inputs, training_targets = load_dataset(
        "pinn_3d_training.csv"
    )

    validation_inputs, validation_targets = load_dataset(
        "pinn_3d_validation.csv"
    )

    test_inputs, test_targets = load_dataset(
        "pinn_3d_test.csv"
    )

    print("===== 3D PINN DATA LOADER =====")

    print("Training:", training_inputs.shape)
    print("Validation:", validation_inputs.shape)
    print("Testing:", test_inputs.shape)

    print("\nInput features:", training_inputs.shape[1])
    print("Output features:", training_targets.shape[1])

    return (
        training_inputs,
        training_targets,
        validation_inputs,
        validation_targets,
        test_inputs,
        test_targets
    )


if __name__ == "__main__":
    load_all_datasets()