"""Create time-based datasets for future temperature prediction."""

from pathlib import Path

import pandas as pd


# Project paths
PROJECT_ROOT = Path(__file__).resolve().parents[2]

INPUT_FILE = PROJECT_ROOT / "spatial_temperature_data.csv"
OUTPUT_DIR = PROJECT_ROOT / "data"

OUTPUT_DIR.mkdir(exist_ok=True)

# Load spatial temperature data
df = pd.read_csv(INPUT_FILE)

# Validate columns
required_columns = [
    "time_seconds",
    "x_position",
    "y_position",
    "temperature"
]

if not all(column in df.columns for column in required_columns):
    raise ValueError("Required columns are missing.")

if df[required_columns].isnull().any().any():
    raise ValueError("Dataset contains missing values.")

# Split data based on time
train_data = df[df["time_seconds"] <= 7].copy()

validation_data = df[df["time_seconds"] == 8].copy()

test_data = df[df["time_seconds"].isin([9, 10])].copy()

# Normalize coordinates using fixed physical ranges
for dataset in [train_data, validation_data, test_data]:
    dataset["x_norm"] = dataset["x_position"] / 0.5
    dataset["y_norm"] = dataset["y_position"] / 0.5
    dataset["t_norm"] = dataset["time_seconds"] / 10.0

# Save datasets
train_data.to_csv(
    OUTPUT_DIR / "temporal_training_data.csv",
    index=False
)

validation_data.to_csv(
    OUTPUT_DIR / "temporal_validation_data.csv",
    index=False
)

test_data.to_csv(
    OUTPUT_DIR / "temporal_test_data.csv",
    index=False
)

# Display results
print("\n===== AEROTWIN TEMPORAL DATASET =====")

print("Training time range: 0–7 seconds")
print("Validation time: 8 seconds")
print("Testing time range: 9–10 seconds")

print("\nTraining records:", len(train_data))
print("Validation records:", len(validation_data))
print("Testing records:", len(test_data))

print("\nFiles saved successfully in:", OUTPUT_DIR)

print("====================================")