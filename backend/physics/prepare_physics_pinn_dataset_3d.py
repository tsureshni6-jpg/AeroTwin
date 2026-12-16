
import pandas as pd
from pathlib import Path
from sklearn.model_selection import train_test_split


def prepare_dataset():

    input_path = Path("data/temperature_3d_physics_data.csv")

    if not input_path.exists():
        raise FileNotFoundError("Physics dataset not found.")

    df = pd.read_csv(input_path)

    print("Original dataset:", df.shape)

    # Normalize coordinates and time
    df["x_norm"] = df["x"] / 0.5
    df["y_norm"] = df["y"] / 0.5
    df["z_norm"] = df["z"] / 0.2
    df["time_norm"] = df["time"] / 10.0

    # Split dataset
    train_df, temp_df = train_test_split(
        df,
        test_size=0.30,
        random_state=42,
        shuffle=True
    )

    val_df, test_df = train_test_split(
        temp_df,
        test_size=0.50,
        random_state=42,
        shuffle=True
    )

    output_dir = Path("data")
    output_dir.mkdir(exist_ok=True)

    train_df.to_csv(
        output_dir / "physics_pinn_training_3d.csv",
        index=False
    )

    val_df.to_csv(
        output_dir / "physics_pinn_validation_3d.csv",
        index=False
    )

    test_df.to_csv(
        output_dir / "physics_pinn_test_3d.csv",
        index=False
    )

    print("\n===== DATASET PREPARATION COMPLETE =====")
    print("Training records:", len(train_df))
    print("Validation records:", len(val_df))
    print("Testing records:", len(test_df))


if __name__ == "__main__":
    prepare_dataset()
