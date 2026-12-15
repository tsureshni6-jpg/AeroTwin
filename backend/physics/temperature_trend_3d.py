
import pandas as pd
import matplotlib.pyplot as plt
from pathlib import Path


def analyze_temperature_trend():

    file_path = Path("data/temperature_3d_data.csv")

    if not file_path.exists():
        raise FileNotFoundError("3D temperature dataset not found!")

    df = pd.read_csv(file_path)

    # Calculate temperature statistics for each simulation time
    trend = df.groupby("time")["temperature"].agg(
        maximum_temperature="max",
        minimum_temperature="min",
        average_temperature="mean"
    ).reset_index()

    print("\n===== 3D TEMPERATURE TREND ANALYSIS =====")
    print(trend.round(2).to_string(index=False))

    # Create trend graph
    plt.figure(figsize=(10, 6))

    plt.plot(
        trend["time"],
        trend["maximum_temperature"],
        marker="o",
        label="Maximum Temperature"
    )

    plt.plot(
        trend["time"],
        trend["minimum_temperature"],
        marker="s",
        label="Minimum Temperature"
    )

    plt.plot(
        trend["time"],
        trend["average_temperature"],
        marker="^",
        label="Average Temperature"
    )

    plt.xlabel("Simulation Time (seconds)")
    plt.ylabel("Temperature (°C)")
    plt.title("AeroTwin - 3D Temperature Trend Analysis")

    plt.grid(True)
    plt.legend()
    plt.tight_layout()

    # Save graph
    output_dir = Path("outputs")
    output_dir.mkdir(exist_ok=True)

    output_file = output_dir / "temperature_trend_3d.png"

    plt.savefig(output_file, dpi=300)

    print("\nTemperature trend graph saved:", output_file)

    plt.show()


if __name__ == "__main__":
    analyze_temperature_trend()
