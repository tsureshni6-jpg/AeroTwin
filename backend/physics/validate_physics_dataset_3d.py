
import numpy as np
import pandas as pd
from pathlib import Path

DATA_PATH = Path("data/temperature_3d_physics_data.csv")

# Thermal diffusivity used when generating the dataset
ALPHA = 1e-4


def validate_physics_dataset():

    df = pd.read_csv(DATA_PATH)

    required_columns = [
        "x", "y", "z", "time", "temperature"
    ]

    if not all(col in df.columns for col in required_columns):
        raise ValueError("Missing required columns.")

    if df[required_columns].isnull().any().any():
        raise ValueError("Dataset contains missing values.")

    # Extract coordinates
    times = np.sort(df["time"].unique())
    x_values = np.sort(df["x"].unique())
    y_values = np.sort(df["y"].unique())
    z_values = np.sort(df["z"].unique())

    nt = len(times)
    nx = len(x_values)
    ny = len(y_values)
    nz = len(z_values)

    expected_rows = nt * nx * ny * nz

    if len(df) != expected_rows:
        raise ValueError("Unexpected number of dataset records.")

    # Build temperature grid: time, x, y, z
    temperature = np.empty((nt, nx, ny, nz))

    for i, time in enumerate(times):

        frame = df[df["time"] == time]

        grid = frame.pivot_table(
            index=["x", "y"],
            columns="z",
            values="temperature"
        )

        expected_index = pd.MultiIndex.from_product(
            [x_values, y_values],
            names=["x", "y"]
        )

        grid = grid.reindex(
            index=expected_index,
            columns=z_values
        )

        if grid.isnull().any().any():
            raise ValueError("Incomplete temperature grid.")

        temperature[i] = grid.to_numpy().reshape(
            nx, ny, nz
        )

    # First derivative with respect to time
    dT_dt = np.gradient(
        temperature,
        times,
        axis=0,
        edge_order=2
    )

    # Second spatial derivatives
    d2T_dx2 = np.gradient(
        np.gradient(temperature, x_values, axis=1, edge_order=2),
        x_values,
        axis=1,
        edge_order=2
    )

    d2T_dy2 = np.gradient(
        np.gradient(temperature, y_values, axis=2, edge_order=2),
        y_values,
        axis=2,
        edge_order=2
    )

    d2T_dz2 = np.gradient(
        np.gradient(temperature, z_values, axis=3, edge_order=2),
        z_values,
        axis=3,
        edge_order=2
    )

    # 3D heat equation residual
    residual = dT_dt - ALPHA * (
        d2T_dx2 + d2T_dy2 + d2T_dz2
    )

    absolute_residual = np.abs(residual)

    print("\n===== 3D PHYSICS DATASET VALIDATION =====")

    print("Total records:", len(df))
    print("Grid shape:", temperature.shape)

    print(
        "Mean Absolute Residual:",
        np.mean(absolute_residual)
    )

    print(
        "Residual RMSE:",
        np.sqrt(np.mean(residual ** 2))
    )

    print(
        "Maximum Absolute Residual:",
        np.max(absolute_residual)
    )

    # Save residual values
    results = pd.DataFrame({
        "time": np.repeat(times, nx * ny * nz),
        "x": np.tile(
            np.repeat(x_values, ny * nz), nt
        ),
        "y": np.tile(
            np.repeat(np.repeat(y_values, nz), nx), nt
        ),
        "z": np.tile(z_values, nt * nx * ny),
        "physics_residual": residual.flatten()
    })

    output_path = Path(
        "outputs/physics_dataset_validation_3d.csv"
    )

    output_path.parent.mkdir(
        parents=True,
        exist_ok=True
    )

    results.to_csv(output_path, index=False)

    print("\nResidual results saved:", output_path)


if __name__ == "__main__":
    validate_physics_dataset()
