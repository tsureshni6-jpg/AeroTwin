import pandas as pd
from pathlib import Path
from datetime import datetime

ALERT_FILE = Path("data/alert_history_3d.csv")


def save_alert(alert):

    ALERT_FILE.parent.mkdir(parents=True, exist_ok=True)

    alert_record = {
        "recorded_at": datetime.now().strftime("%Y-%m-%d %H:%M:%S"),
        "simulation_time": alert["time"],
        "temperature": alert["temperature"],
        "x": alert["x"],
        "y": alert["y"],
        "z": alert["z"],
        "status": alert["status"]
    }

    new_data = pd.DataFrame([alert_record])

    if ALERT_FILE.exists():
        new_data.to_csv(
            ALERT_FILE,
            mode="a",
            header=False,
            index=False
        )
    else:
        new_data.to_csv(ALERT_FILE, index=False)

    print("\nAlert history saved successfully!")
    print("File:", ALERT_FILE)


def view_alert_history():

    if not ALERT_FILE.exists():
        print("No alert history available.")
        return

    history = pd.read_csv(ALERT_FILE)

    print("\n===== ALERT HISTORY =====")
    print(history.to_string(index=False))


if __name__ == "__main__":

    sample_alert = {
        "time": 0,
        "temperature": 100.0,
        "x": 0.25,
        "y": 0.25,
        "z": 0.10,
        "status": "CRITICAL"
    }

    save_alert(sample_alert)
    view_alert_history()