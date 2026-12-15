import pandas as pd
from pathlib import Path


def detect_3d_hotspots(time_value, warning_threshold=70, critical_threshold=90):

    file_path = Path("data/temperature_3d_data.csv")

    df = pd.read_csv(file_path)

    # Select temperature data for the requested time
    current_data = df[df["time"] == time_value].copy()

    if current_data.empty:
        print("No data available for this time.")
        return

    # Identify warning and critical temperature points
    warning_points = current_data[
        (current_data["temperature"] >= warning_threshold) &
        (current_data["temperature"] < critical_threshold)
    ]

    critical_points = current_data[
        current_data["temperature"] >= critical_threshold
    ]

    hottest_point = current_data.loc[
        current_data["temperature"].idxmax()
    ]

    print("\n===== 3D HOTSPOT DETECTION =====")
    print("Time:", time_value, "seconds")

    print("\nHottest Location:")
    print("X:", hottest_point["x"])
    print("Y:", hottest_point["y"])
    print("Z:", hottest_point["z"])
    print("Temperature:", round(hottest_point["temperature"], 2), "°C")

    print("\nWarning Points:", len(warning_points))
    print("Critical Points:", len(critical_points))

    if len(critical_points) > 0:
        print("\nStatus: CRITICAL")
    elif len(warning_points) > 0:
        print("\nStatus: WARNING")
    else:
        print("\nStatus: NORMAL")


if __name__ == "__main__":
    detect_3d_hotspots(time_value=0)