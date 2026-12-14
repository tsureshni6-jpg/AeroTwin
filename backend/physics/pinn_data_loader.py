from pathlib import Path
import pandas as pd

DATA_DIR = Path("data")

REQUIRED_COLUMNS = [
    "x_norm",
    "y_norm",
    "t_norm",
    "temperature"
]


def load_pinn_dataset(filename):
    file_path = DATA_DIR / filename

    if not file_path.exists():
        raise FileNotFoundError(f"Dataset not found: {file_path}")

    df = pd.read_csv(file_path)

    missing_columns = [
        column for column in REQUIRED_COLUMNS
        if column not in df.columns
    ]

    if missing_columns:
        raise ValueError(f"Missing columns: {missing_columns}")

    if df[REQUIRED_COLUMNS].isnull().any().any():
        raise ValueError("Dataset contains missing values.")

    inputs = df[["x_norm", "y_norm", "t_norm"]].to_numpy()
    targets = df["temperature"].to_numpy()

    return inputs, targets


if __name__ == "__main__":

    datasets = [
        "temporal_training_data.csv",
        "temporal_validation_data.csv",
        "temporal_test_data.csv"
    ]

    for filename in datasets:
        inputs, targets = load_pinn_dataset(filename)

        print(f"\nDataset: {filename}")
        print("Input shape:", inputs.shape)
        print("Target shape:", targets.shape)
        print("Sample input:", inputs[0])
        print("Sample temperature:", targets[0])