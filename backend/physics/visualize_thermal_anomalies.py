import numpy as np
import pandas as pd
import matplotlib.pyplot as plt

from backend.physics.physics_informed_anomaly import (
    predict_next_temperature,
    load_temperature_grid,
)

# Dataset paths
DATA_FILE = "spatial_temperature_fault_test.csv"
ANOMALY_FILE = "physics_anomalies.csv"

# Visualize the fault at this time
FAULT_TIME = 5


def visualize_anomalies():

    # Load datasets
    data = pd.read_csv(DATA_FILE)
    anomalies = pd.read_csv(ANOMALY_FILE)

    # Get temperature at previous and current time
    previous_grid, y_values, x_values = (
        load_temperature_grid(data, FAULT_TIME - 1)
    )

    actual_grid, _, _ = load_temperature_grid(
        data, FAULT_TIME
    )

    # Predict temperature using physics
    predicted_grid = predict_next_temperature(
        previous_grid
    )

    # Calculate physics deviation
    residual = actual_grid - predicted_grid

    absolute_residual = np.abs(residual)

    # Select anomalies at the fault time
    fault_anomalies = anomalies[
        anomalies["time_seconds"] == FAULT_TIME
    ]

    # Create three visualization panels
    fig, axes = plt.subplots(
        1, 3, figsize=(18, 5)
    )

    # 1. Actual temperature distribution
    image1 = axes[0].imshow(
        actual_grid,
        origin="lower",
        extent=[
            x_values.min(), x_values.max(),
            y_values.min(), y_values.max()
        ],
        cmap="inferno",
        aspect="equal"
    )

    axes[0].set_title("Actual Temperature Distribution")
    axes[0].set_xlabel("X Position")
    axes[0].set_ylabel("Y Position")

    plt.colorbar(
        image1,
        ax=axes[0],
        label="Temperature (°C)"
    )

    # 2. Physics-based predicted temperature
    image2 = axes[1].imshow(
        predicted_grid,
        origin="lower",
        extent=[
            x_values.min(), x_values.max(),
            y_values.min(), y_values.max()
        ],
        cmap="inferno",
        aspect="equal"
    )

    axes[1].set_title("Predicted Temperature Distribution")
    axes[1].set_xlabel("X Position")
    axes[1].set_ylabel("Y Position")

    plt.colorbar(
        image2,
        ax=axes[1],
        label="Temperature (°C)"
    )

    # 3. Physics deviation heatmap
    image3 = axes[2].imshow(
        absolute_residual,
        origin="lower",
        extent=[
            x_values.min(), x_values.max(),
            y_values.min(), y_values.max()
        ],
        cmap="hot",
        aspect="equal"
    )

    axes[2].set_title("Thermal Anomaly Heatmap")
    axes[2].set_xlabel("X Position")
    axes[2].set_ylabel("Y Position")

    plt.colorbar(
        image3,
        ax=axes[2],
        label="Physics Deviation (°C)"
    )

    # Mark detected anomaly locations
    if not fault_anomalies.empty:

        axes[2].scatter(
            fault_anomalies["x_position"],
            fault_anomalies["y_position"],
            marker="x",
            color="cyan",
            s=100,
            label="Detected Anomaly"
        )

        axes[2].legend()

    fig.suptitle(
        f"AeroTwin - Thermal Anomaly Analysis at {FAULT_TIME} Seconds",
        fontsize=15
    )

    plt.tight_layout()

    output_file = "thermal_anomaly_visualization.png"

    plt.savefig(
        output_file,
        dpi=200,
        bbox_inches="tight"
    )

    print("\n===== VISUALIZATION SUMMARY =====")
    print(f"Analysis time: {FAULT_TIME} seconds")
    print(f"Detected anomaly points: {len(fault_anomalies)}")
    print(f"Maximum physics deviation: {absolute_residual.max():.4f} °C")
    print(f"Visualization saved: {output_file}")

    plt.show()


if __name__ == "__main__":
    visualize_anomalies()