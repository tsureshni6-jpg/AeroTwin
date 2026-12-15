import pandas as pd
from pathlib import Path


def validate_3d_dataset():

    file_path = Path("data/temperature_3d_data.csv")

    if not file_path.exists():
        print("Error: Dataset file not found!")
        return

    df = pd.read_csv(file_path)

    required_columns = [
        "x", "y", "z", "time", "temperature"
    ]

    print("\n===== 3D DATASET VALIDATION =====")

    # Check required columns
    missing_columns = [
        col for col in required_columns
        if col not in df.columns
    ]

    if missing_columns:
        print("Missing columns:", missing_columns)
        return

    print("Required columns: PASS")

    # Check missing values
    missing_values = df[required_columns].isnull().sum().sum()
    print("Missing values:", missing_values)

    # Check duplicate coordinates and time
    duplicates = df.duplicated(
        subset=["x", "y", "z", "time"]
    ).sum()

    print("Duplicate records:", duplicates)

    # Check invalid temperature values
    invalid_temperature = (
        (df["temperature"] < 0) |
        (~df["temperature"].between(0, 1000))
    ).sum()

    print("Invalid temperature values:", invalid_temperature)

    # Check record count
    expected_records = 11 * 11 * 5 * 11

    print("Total records:", len(df))
    print("Expected records:", expected_records)

    # Final result
    if (
        missing_values == 0
        and duplicates == 0
        and invalid_temperature == 0
        and len(df) == expected_records
    ):
        print("\nDataset Validation: PASSED")
    else:
        print("\nDataset Validation: FAILED")


if __name__ == "__main__":
    validate_3d_dataset()