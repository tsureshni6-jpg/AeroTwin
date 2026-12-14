import numpy as np
import pandas as pd
import matplotlib.pyplot as plt

from pathlib import Path
from backend.physics.physics_residual import calculate_physics_residual


DATA_PATH = Path("spatial_temperature_data.csv")
OUTPUT_PATH = Path("residual_heatmap.png")


def visualize_residual(time_seconds=1):

    # Calculate physics residual.
    residual = calculate_physics_residual()

    # Load coordinates and time steps.
    df = pd.read_csv(DATA_PATH)

    times = np.sort(df["time_seconds"].unique())
    x_values = np.sort(df["x_position"].unique())
    y_values = np.sort(df["y_position"].unique())

    # Find the requested time index.
    matching_indices = np.where(times == time_seconds)[0]

    if len(matching_indices) == 0:
        raise ValueError(f"Time {time_seconds} is not available.")

    time_index = matching_indices[0]

    # Extract absolute residual for the selected time.
    residual_grid = np.abs(residual[time_index])

    # Create heatmap.
    plt.figure(figsize=(9, 7))

    image = plt.imshow(
        residual_grid,
        extent=[
            x_values.min(),
            x_values.max(),
            y_values.min(),
            y_values.max()
        ],
        origin="lower",
        aspect="auto",
        cmap="hot"
    )

    plt.colorbar(
        image,
        label="Absolute Physics Residual"
    )

    plt.title(
        f"Physics Residual Heatmap at {time_seconds} Second"
    )

    plt.xlabel("X Coordinate")
    plt.ylabel("Y Coordinate")

    plt.tight_layout()

    plt.savefig(OUTPUT_PATH, dpi=300)

    print("Residual Heatmap Generated Successfully")
    print("----------------------------------------")
    print(f"Time: {time_seconds} seconds")
    print(f"Maximum Residual: {np.max(residual_grid):.8f}")
    print(f"Mean Residual: {np.mean(residual_grid):.8f}")
    print(f"Saved Image: {OUTPUT_PATH}")

    plt.show()


if __name__ == "__main__":
    visualize_residual(time_seconds=1)