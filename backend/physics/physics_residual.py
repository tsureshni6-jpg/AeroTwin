import numpy as np
import pandas as pd
from pathlib import Path

DATA_PATH = Path("spatial_temperature_data.csv")

# Thermal diffusivity used in our current simulation.
ALPHA = 1.0e-4


def calculate_physics_residual(data_path=DATA_PATH):

    df = pd.read_csv(data_path)

    required_columns = [
        "time_seconds",
        "x_position",
        "y_position",
        "temperature"
    ]

    # Validate required columns.
    if not all(col in df.columns for col in required_columns):
        raise ValueError("Dataset is missing required columns.")

    # Validate missing values.
    if df[required_columns].isnull().any().any():
        raise ValueError("Dataset contains missing values.")

    # Extract unique coordinates and time steps.
    times = np.sort(df["time_seconds"].unique())
    x_values = np.sort(df["x_position"].unique())
    y_values = np.sort(df["y_position"].unique())

    nt = len(times)
    nx = len(x_values)
    ny = len(y_values)

    if nt < 2 or nx < 3 or ny < 3:
        raise ValueError("Insufficient data points for derivative calculation.")

    # Create temperature grid.
    temperature = np.empty((nt, ny, nx))

    for i, time in enumerate(times):

        frame = df[df["time_seconds"] == time]

        grid = frame.pivot(
            index="y_position",
            columns="x_position",
            values="temperature"
        )

        grid = grid.reindex(
            index=y_values,
            columns=x_values
        )

        if grid.isnull().any().any():
            raise ValueError("Temperature grid is incomplete.")

        temperature[i] = grid.to_numpy()

    # Calculate first derivative with respect to time.
    dT_dt = np.gradient(
        temperature,
        times,
        axis=0
    )

    # Calculate second derivative with respect to X.
    dT_dx = np.gradient(
        temperature,
        x_values,
        axis=2
    )

    d2T_dx2 = np.gradient(
        dT_dx,
        x_values,
        axis=2
    )

    # Calculate second derivative with respect to Y.
    dT_dy = np.gradient(
        temperature,
        y_values,
        axis=1
    )

    d2T_dy2 = np.gradient(
        dT_dy,
        y_values,
        axis=1
    )

    # Calculate 2D heat equation residual.
    residual = dT_dt - ALPHA * (
        d2T_dx2 + d2T_dy2
    )

    return residual


if __name__ == "__main__":

    # Calculate physics residual.
    residual = calculate_physics_residual()

    absolute_residual = np.abs(residual)

    # Find maximum residual location.
    max_index = np.unravel_index(
        np.argmax(absolute_residual),
        absolute_residual.shape
    )

    time_index, y_index, x_index = max_index

    # Load coordinate information.
    df = pd.read_csv(DATA_PATH)

    times = np.sort(df["time_seconds"].unique())
    x_values = np.sort(df["x_position"].unique())
    y_values = np.sort(df["y_position"].unique())

    # Display residual analysis.
    print("\nPhysics Residual Analysis")
    print("-------------------------")

    print(
        f"Mean Absolute Residual: "
        f"{np.mean(absolute_residual):.8f}"
    )

    print(
        f"RMSE: "
        f"{np.sqrt(np.mean(residual ** 2)):.8f}"
    )

    print(
        f"Maximum Absolute Residual: "
        f"{np.max(absolute_residual):.8f}"
    )

    # Display maximum residual location.
    print("\nMaximum Residual Location")
    print("-------------------------")

    print(f"Time: {times[time_index]} seconds")
    print(f"X Coordinate: {x_values[x_index]}")
    print(f"Y Coordinate: {y_values[y_index]}")
    print(f"Residual: {residual[max_index]:.8f}")

    print(f"\nResidual Array Shape: {residual.shape}")