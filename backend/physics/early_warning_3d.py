import pandas as pd
from pathlib import Path

from backend.physics.input_validation import (
    check_temperatures,
    check_positive_rate
)

from backend.physics.alert_history_3d import save_alert


class EarlyWarning3D:

    def __init__(
        self,
        warning_threshold=70,
        critical_threshold=90
    ):

        if warning_threshold >= critical_threshold:
            raise ValueError(
                "Warning threshold must be lower than critical threshold."
            )

        self.warning_threshold = warning_threshold
        self.critical_threshold = critical_threshold

    # 1. Temperature threshold evaluation
    def evaluate(self, temperature):

        if temperature >= self.critical_threshold:
            return "CRITICAL"

        elif temperature >= self.warning_threshold:
            return "WARNING"

        return "NORMAL"

    # 2. Thermal risk calculation
    def calculate_risk(self, temperature, rate_of_increase):

        temperature_risk = min(
            max(
                (temperature / self.critical_threshold) * 100,
                0
            ),
            100
        )

        if pd.isna(rate_of_increase) or rate_of_increase <= 0:
            rise_risk = 0

        else:
            rise_risk = min(
                (rate_of_increase / 10) * 100,
                100
            )

        proximity_risk = min(
            max(
                (
                    (temperature - self.warning_threshold)
                    / (
                        self.critical_threshold
                        - self.warning_threshold
                    )
                ) * 100,
                0
            ),
            100
        )

        risk_score = (
            temperature_risk * 0.60
            + rise_risk * 0.25
            + proximity_risk * 0.15
        )

        if temperature >= self.critical_threshold:

            risk_score = 100.0
            risk_level = "CRITICAL"

        else:

            risk_score = round(risk_score, 2)

            if risk_score >= 80:
                risk_level = "CRITICAL"

            elif risk_score >= 60:
                risk_level = "HIGH"

            elif risk_score >= 30:
                risk_level = "MODERATE"

            else:
                risk_level = "LOW"

        return risk_score, risk_level

    # 3. Generate alert explanation
    def generate_reason(self, temperature, rate, risk_level):

        if temperature >= self.critical_threshold:
            return "Temperature exceeded critical threshold."

        elif temperature >= self.warning_threshold:
            return "Temperature exceeded warning threshold."

        elif risk_level == "CRITICAL":
            return "Thermal risk score reached critical level."

        elif risk_level == "HIGH":
            return "High thermal risk detected."

        elif risk_level == "MODERATE":
            return "Moderate thermal risk. Continue monitoring."

        elif pd.notna(rate) and rate > 0.5:
            return "Temperature is increasing. Monitor closely."

        return "Temperature is within configured demo limits."


# 4. Complete 3D monitoring function
def monitor_3d_temperature(
    time_value,
    warning_threshold=70,
    critical_threshold=90
):

    # Validate simulation time
    try:
        time_value = float(time_value)
    except (TypeError, ValueError) as error:
        raise ValueError("Simulation time must be numeric.") from error

    if not pd.notna(time_value):
        raise ValueError("Simulation time must be finite.")

    # Check dataset
    file_path = Path("data/temperature_3d_data.csv")

    if not file_path.exists():
        raise FileNotFoundError(
            f"Temperature dataset not found: {file_path}"
        )

    df = pd.read_csv(file_path)

    # Validate required columns
    required_columns = {
        "x", "y", "z", "time", "temperature"
    }

    if not required_columns.issubset(df.columns):
        raise ValueError(
            "Dataset must contain x, y, z, time and temperature columns."
        )

    if df.empty:
        raise ValueError("Temperature dataset is empty.")

    # Validate temperature values
    df["temperature"] = check_temperatures(
        df["temperature"].values
    )

    # Validate coordinate and time values
    for column in ["x", "y", "z", "time"]:

        df[column] = pd.to_numeric(
            df[column],
            errors="coerce"
        )

        if not df[column].map(
            lambda value: pd.notna(value) and abs(value) != float("inf")
        ).all():

            raise ValueError(
                f"Invalid or non-finite values found in {column} column."
            )

    # Select current simulation time
    current_data = df[df["time"] == time_value]

    if current_data.empty:
        raise ValueError(
            f"No temperature data available for time {time_value}"
        )

    # Identify hottest point
    hottest_point = current_data.loc[
        current_data["temperature"].idxmax()
    ]

    temperature = float(hottest_point["temperature"])

    # Calculate previous maximum temperature
    previous_data = df[df["time"] < time_value]

    if previous_data.empty:

        previous_temperature = None
        rate = None

    else:

        previous_time = previous_data["time"].max()

        previous_temperature = float(
            previous_data[
                previous_data["time"] == previous_time
            ]["temperature"].max()
        )

        time_difference = time_value - previous_time

        if time_difference <= 0:
            raise ValueError(
                "Time difference must be greater than zero."
            )

        rate = (
            temperature - previous_temperature
        ) / time_difference

        if not pd.notna(rate) or abs(rate) == float("inf"):
            raise ValueError("Invalid temperature rise rate.")

    # Validate positive rise rate for safe calculations
    safe_rate = check_positive_rate(rate) if rate is not None else None

    # Initialize monitoring system
    monitor = EarlyWarning3D(
        warning_threshold=warning_threshold,
        critical_threshold=critical_threshold
    )

    # Evaluate temperature status
    status = monitor.evaluate(temperature)

    # Calculate thermal risk
    risk_score, risk_level = monitor.calculate_risk(
        temperature,
        safe_rate
    )

    # Generate explanation
    reason = monitor.generate_reason(
        temperature,
        safe_rate,
        risk_level
    )

    # Prepare alert details
    alert = {
        "time": time_value,
        "temperature": temperature,
        "previous_temperature": previous_temperature,

        "temperature_rise": (
            temperature - previous_temperature
            if previous_temperature is not None
            else None
        ),

        "rate_of_increase": rate,

        "x": float(hottest_point["x"]),
        "y": float(hottest_point["y"]),
        "z": float(hottest_point["z"]),

        "status": status,
        "risk_score": risk_score,
        "risk_level": risk_level,

        "alert_reason": reason,

        "warning_threshold": warning_threshold,
        "critical_threshold": critical_threshold
    }

    # Display monitoring results
    print("\n===== AEROTWIN SMART 3D EARLY WARNING =====")

    print("\nSimulation Time:", time_value, "seconds")

    print(
        "Maximum Temperature:",
        round(temperature, 2), "°C"
    )

    print("\nHOTSPOT LOCATION")

    print("X:", alert["x"])
    print("Y:", alert["y"])
    print("Z:", alert["z"])

    print("\nTEMPERATURE TREND")

    print("Previous Temperature:", previous_temperature)

    print(
        "Rate of Increase:",
        round(rate, 2) if rate is not None else "Unavailable",
        "°C/sec"
    )

    print("\nTHERMAL RISK ASSESSMENT")

    print("Risk Score:", risk_score, "/100")
    print("Risk Level:", risk_level)

    print("\nTEMPERATURE ALERT")

    print("Threshold Status:", status)
    print("Alert Explanation:", reason)

    print("\nCONFIGURED THRESHOLDS")

    print("Warning:", warning_threshold, "°C")
    print("Critical:", critical_threshold, "°C")

    # Save alert history
    save_alert(alert)

    print("\nAlert history updated successfully.")

    return alert


# 5. Main execution
if __name__ == "__main__":

    monitor_3d_temperature(
        time_value=0,
        warning_threshold=70,
        critical_threshold=90
    )