import pandas as pd
from pathlib import Path
from datetime import datetime
import math


ALERT_FILE = Path("data/alert_history_3d.csv")

ALERT_COLUMNS = [
    "recorded_at",
    "simulation_time",
    "temperature",
    "previous_temperature",
    "temperature_rise",
    "rate_of_increase",
    "x",
    "y",
    "z",
    "risk_score",
    "status",
    "risk_level",
    "warning_threshold",
    "critical_threshold",
    "alert_reason"
]


# 1. Validate numeric values
def validate_number(value, field_name):

    try:
        number = float(value)
    except (TypeError, ValueError):
        raise ValueError(f"Invalid {field_name} value.")

    if not math.isfinite(number):
        raise ValueError(f"{field_name} must be finite.")

    return number


# 2. Save alert history
def save_alert(alert):

    if not isinstance(alert, dict):
        raise ValueError("Alert must be a dictionary.")

    status = str(alert.get("status", "")).strip().upper()

    if status not in {"NORMAL", "WARNING", "CRITICAL"}:
        raise ValueError("Invalid alert status.")

    temperature = validate_number(
        alert.get("temperature"),
        "Temperature"
    )

    risk_score = validate_number(
        alert.get("risk_score"),
        "Risk score"
    )

    if not 0 <= risk_score <= 100:
        raise ValueError("Risk score must be between 0 and 100.")

    ALERT_FILE.parent.mkdir(parents=True, exist_ok=True)

    existing_data = None
    previous_status = None

    # Read existing history
    if ALERT_FILE.exists() and ALERT_FILE.stat().st_size > 0:

        existing_data = pd.read_csv(ALERT_FILE)

        if not existing_data.empty and "status" in existing_data.columns:

            previous_status = str(
                existing_data.iloc[-1]["status"]
            ).strip().upper()

    # Prevent duplicate status records
    if previous_status == status:

        print(f"Status unchanged: {status}. No duplicate saved.")
        return False

    # Save NORMAL only when recovering from an alert
    if status == "NORMAL" and previous_status not in {
        "WARNING",
        "CRITICAL"
    }:

        print("Normal reading. No alert history entry required.")
        return False

    alert_record = {
        "recorded_at": datetime.now().strftime("%Y-%m-%d %H:%M:%S"),
        "simulation_time": alert.get("time"),
        "temperature": temperature,
        "previous_temperature": alert.get("previous_temperature"),
        "temperature_rise": alert.get("temperature_rise"),
        "rate_of_increase": alert.get("rate_of_increase"),
        "x": alert.get("x"),
        "y": alert.get("y"),
        "z": alert.get("z"),
        "risk_score": risk_score,
        "status": status,
        "risk_level": alert.get("risk_level"),
        "warning_threshold": alert.get("warning_threshold"),
        "critical_threshold": alert.get("critical_threshold"),
        "alert_reason": alert.get("alert_reason")
    }

    new_data = pd.DataFrame(
        [alert_record],
        columns=ALERT_COLUMNS
    )

    if existing_data is not None and not existing_data.empty:

        # Preserve older records and add missing columns
        for column in ALERT_COLUMNS:

            if column not in existing_data.columns:
                existing_data[column] = None

        existing_data = existing_data[ALERT_COLUMNS]

        updated_data = pd.concat(
            [existing_data, new_data],
            ignore_index=True
        )

    else:

        updated_data = new_data

    updated_data.to_csv(
        ALERT_FILE,
        index=False
    )

    print(f"\n{status} status saved successfully!")
    print("File:", ALERT_FILE)

    return True


# 3. Load alert history
def load_alert_history():

    if not ALERT_FILE.exists() or ALERT_FILE.stat().st_size == 0:

        print("No alert history available.")
        return None

    history = pd.read_csv(ALERT_FILE)

    if history.empty:

        print("No alert records available.")
        return None

    # Add missing columns for older records
    for column in ALERT_COLUMNS:

        if column not in history.columns:
            history[column] = None

    history = history[ALERT_COLUMNS]

    # Convert numeric columns safely
    numeric_columns = [
        "simulation_time",
        "temperature",
        "previous_temperature",
        "temperature_rise",
        "rate_of_increase",
        "risk_score"
    ]

    for column in numeric_columns:

        history[column] = pd.to_numeric(
            history[column],
            errors="coerce"
        )

    # Recover risk level from available risk scores
    def classify_risk(score):

        if pd.isna(score):
            return "UNKNOWN"

        if score >= 80:
            return "CRITICAL"

        elif score >= 60:
            return "HIGH"

        elif score >= 30:
            return "MODERATE"

        return "LOW"

    # Preserve existing risk levels
    missing_risk = (
        history["risk_level"].isna()
        | (history["risk_level"].astype(str).str.strip() == "")
    )

    history.loc[missing_risk, "risk_level"] = (
        history.loc[missing_risk, "risk_score"]
        .apply(classify_risk)
    )

    history["risk_level"] = history["risk_level"].fillna("UNKNOWN")

    return history


# 4. Display complete alert history
def view_alert_history():

    history = load_alert_history()

    if history is None:
        return

    print("\n===== AEROTWIN 3D ALERT HISTORY =====")

    print(history.to_string(index=False))

    print("\nTotal Alert Records:", len(history))


# 5. Alert analytics
def display_alert_analytics():

    history = load_alert_history()

    if history is None:
        return

    print("\n===== AEROTWIN ALERT ANALYTICS =====")

    # Total alerts
    print("\n1. TOTAL ALERTS")

    print("Total Records:", len(history))

    # Temperature analysis
    print("\n2. TEMPERATURE ANALYSIS")

    if history["temperature"].notna().any():

        print(
            "Highest Temperature:",
            round(history["temperature"].max(), 2),
            "°C"
        )

        print(
            "Average Temperature:",
            round(history["temperature"].mean(), 2),
            "°C"
        )

        print(
            "Lowest Temperature:",
            round(history["temperature"].min(), 2),
            "°C"
        )

    # Risk analysis
    print("\n3. THERMAL RISK ANALYSIS")

    if history["risk_score"].notna().any():

        print(
            "Highest Risk Score:",
            round(history["risk_score"].max(), 2),
            "/100"
        )

        print(
            "Average Risk Score:",
            round(history["risk_score"].mean(), 2),
            "/100"
        )

    else:

        print("No risk score data available.")

    # Alert status summary
    print("\n4. ALERT STATUS SUMMARY")

    status_counts = (
        history["status"]
        .fillna("UNKNOWN")
        .value_counts()
    )

    print(status_counts.to_string())

    # Risk level summary
    print("\n5. RISK LEVEL SUMMARY")

    risk_counts = (
        history["risk_level"]
        .value_counts()
    )

    print(risk_counts.to_string())

    # Alert frequency
    print("\n6. ALERT FREQUENCY BY SIMULATION TIME")

    if history["simulation_time"].notna().any():

        frequency = (
            history.groupby("simulation_time")
            .size()
            .reset_index(name="alert_count")
            .sort_values("simulation_time")
        )

        print(frequency.to_string(index=False))

    # Temperature trend statistics
    print("\n7. TEMPERATURE RISE ANALYSIS")

    if history["rate_of_increase"].notna().any():

        print(
            "Highest Rise Rate:",
            round(history["rate_of_increase"].max(), 2),
            "°C/sec"
        )

        print(
            "Average Rise Rate:",
            round(history["rate_of_increase"].mean(), 2),
            "°C/sec"
        )

    else:

        print("No temperature rise-rate data available.")

    print("\n===== ANALYTICS COMPLETED =====")


# 6. Main execution
if __name__ == "__main__":

    view_alert_history()

    display_alert_analytics()