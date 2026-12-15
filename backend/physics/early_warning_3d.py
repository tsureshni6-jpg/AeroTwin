
import pandas as pd
from pathlib import Path

from backend.physics.alert_history_3d import save_alert


class EarlyWarning3D:

    def __init__(self, warning_threshold=70, critical_threshold=90):

        if warning_threshold >= critical_threshold:
            raise ValueError(
                "Warning threshold must be lower than critical threshold."
            )

        self.warning_threshold = warning_threshold
        self.critical_threshold = critical_threshold

    def evaluate(self, temperature):

        if temperature >= self.critical_threshold:
            return "CRITICAL"

        elif temperature >= self.warning_threshold:
            return "WARNING"

        return "NORMAL"


def monitor_3d_temperature(time_value):

    file_path = Path("data/temperature_3d_data.csv")

    if not file_path.exists():
        raise FileNotFoundError(
            f"Temperature dataset not found: {file_path}"
        )

    df = pd.read_csv(file_path)

    current_data = df[df["time"] == time_value]

    if current_data.empty:
        raise ValueError(
            f"No temperature data available for time {time_value}"
        )

    # Identify the hottest point
    hottest_point = current_data.loc[
        current_data["temperature"].idxmax()
    ]

    # Evaluate temperature
    monitor = EarlyWarning3D()

    temperature = float(hottest_point["temperature"])
    status = monitor.evaluate(temperature)

    # Prepare alert details
    alert = {
        "time": time_value,
        "temperature": temperature,
        "x": float(hottest_point["x"]),
        "y": float(hottest_point["y"]),
        "z": float(hottest_point["z"]),
        "status": status
    }

    # Display monitoring results
    print("\n===== 3D EARLY WARNING SYSTEM =====")

    print("Time:", alert["time"], "seconds")

    print(
        "Maximum Temperature:",
        round(alert["temperature"], 2),
        "°C"
    )

    print("\nHotspot Location:")
    print("X:", alert["x"])
    print("Y:", alert["y"])
    print("Z:", alert["z"])

    print("\nAlert Status:", alert["status"])

    if status == "CRITICAL":

        print("ALERT: Critical temperature detected!")

    elif status == "WARNING":

        print("ALERT: Temperature warning detected!")

    else:

        print("System Status: Temperature within demo limits.")

    # Automatically save alert history
    save_alert(alert)

    return alert


if __name__ == "__main__":

    monitor_3d_temperature(time_value=0)
