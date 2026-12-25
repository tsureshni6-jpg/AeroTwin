import csv
from pathlib import Path

from config_loader import load_config


def load_alert_history():

    config = load_config()

    csv_path = Path(config["alert_csv_path"])

    if not csv_path.exists():
        return []

    alerts = []

    with csv_path.open(
        "r",
        newline="",
        encoding="utf-8"
    ) as file:

        reader = csv.DictReader(file)

        required_columns = {
            "time",
            "alert_level",
            "max_temp",
            "mean_temp",
            "trend",
            "rise_rate",
            "risk_score",
            "risk_level",
            "message"
        }

        if not required_columns.issubset(reader.fieldnames or []):
            raise ValueError("Invalid alert history CSV format.")

        for row in reader:
            alerts.append(row)

    return alerts


if __name__ == "__main__":

    history = load_alert_history()

    print(f"Total alerts: {len(history)}")

    for alert in history:
        print(
            f"{alert['time']} | "
            f"{alert['alert_level']} | "
            f"{alert['max_temp']}° | "
            f"{alert['message']}"
        )