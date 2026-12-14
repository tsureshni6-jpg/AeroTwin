"""Prepare validated temperature data for PINN development."""

from pathlib import Path

import pandas as pd
from sklearn.model_selection import train_test_split


# Project paths
PROJECT_ROOT = Path(__file__).resolve().parents[2]

INPUT_FILE = PROJECT_ROOT / "spatial_temperature_data.csv"
OUTPUT_DIR = PROJECT_ROOT / "data"

OUTPUT_DIR.mkdir(exist_ok=True)

# Load spatial temperature data
df = pd.read_csv(INPUT_FILE)

# Validate required columns
required_columns = [
    "time_seconds",
    "x_position",
    "y_position",
    "temperature"
]

if not all(column in df.columns for column in required_columns):
    raise ValueError("Required dataset columns are missing.")

if df[required_columns].isnull().any().any():
    raise ValueError("Dataset contains missing values.")

# Prepare PINN input and output columns
pinn_data = df.rename(columns={
    "time_seconds": "t",
    "x_position": "x",
    "y_position": "y"
})

# Normalize coordinates to the range [0, 1]
pinn_data["x_norm"] = pinn_data["x"] / pinn_data["x"].max()
pinn_data["y_norm"] = pinn_data["y"] / pinn_data["y"].max()
pinn_data["t_norm"] = pinn_data["t"] / pinn_data["t"].max()

# Split data: 70% training, 15% validation, 15% testing
train_data, remaining_data = train_test_split(
    pinn_data,
    test_size=0.30,
    random_state=42,
    shuffle=True
)

validation_data, test_data = train_test_split(
    remaining_data,
    test_size=0.50,
    random_state=42,
    shuffle=True
)

# Save datasets
train_data.to_csv(OUTPUT_DIR / "pinn_training_data.csv", index=False)
validation_data.to_csv(OUTPUT_DIR / "pinn_validation_data.csv", index=False)
test_data.to_csv(OUTPUT_DIR / "pinn_test_data.csv", index=False)

# Display results
print("\n===== AEROTWIN PINN DATASET PREPARATION =====")

print(f"Original records  : {len(pinn_data)}")
print(f"Training records  : {len(train_data)}")
print(f"Validation records: {len(validation_data)}")
print(f"Testing records   : {len(test_data)}")

print("\nNormalized coordinate sample:")
print(pinn_data[["x_norm", "y_norm", "t_norm"]].head())

print("\nDataset files saved successfully in:", OUTPUT_DIR)
print("============================================")