
import pandas as pd
import matplotlib.pyplot as plt
from pathlib import Path


def visualize_temperature_3d(time_value=0):

    # Load 3D temperature dataset
    file_path = Path("data/temperature_3d_data.csv")

    if not file_path.exists():
        raise FileNotFoundError("3D temperature dataset not found!")

    df = pd.read_csv(file_path)

    # Select temperature data for the requested time
    current_data = df[df["time"] == time_value].copy()

    if current_data.empty:
        raise ValueError(f"No data available for time {time_value}")

    # Extract coordinates and temperature
    x = current_data["x"]
    y = current_data["y"]
    z = current_data["z"]
    temperature = current_data["temperature"]

    # Find hottest point
    hottest_point = current_data.loc[
        current_data["temperature"].idxmax()
    ]

    # Create 3D visualization
    fig = plt.figure(figsize=(11, 8))
    ax = fig.add_subplot(111, projection="3d")

    scatter = ax.scatter(
        x,
        y,
        z,
        c=temperature,
        cmap="hot",
        s=35,
        alpha=0.85
    )

    # Highlight hotspot
    ax.scatter(
        hottest_point["x"],
        hottest_point["y"],
        hottest_point["z"],
        color="blue",
        s=150,
        marker="*",
        label="Hottest Point"
    )

    # Labels
    ax.set_xlabel("X Position")
    ax.set_ylabel("Y Position")
    ax.set_zlabel("Z Position")

    ax.set_title(
        f"AeroTwin - 3D Temperature Distribution\nTime: {time_value} seconds"
    )

    # Temperature colorbar
    colorbar = fig.colorbar(scatter, ax=ax, shrink=0.6)
    colorbar.set_label("Temperature (°C)")

    ax.legend()

    plt.tight_layout()

    # Save visualization
    output_dir = Path("outputs")
    output_dir.mkdir(exist_ok=True)

    output_file = output_dir / f"temperature_3d_t{time_value}.png"

    plt.savefig(output_file, dpi=300)

    print("\n===== 3D TEMPERATURE VISUALIZATION =====")
    print("Time:", time_value, "seconds")
    print("Hottest Temperature:", round(hottest_point["temperature"], 2), "°C")
    print("Hotspot Coordinates:")
    print("X:", hottest_point["x"])
    print("Y:", hottest_point["y"])
    print("Z:", hottest_point["z"])
    print("Visualization saved:", output_file)

    plt.show()


if __name__ == "__main__":
    visualize_temperature_3d(time_value=0)
