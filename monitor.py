import csv
import os
import numpy as np

from config_loader import load_config
from mock_predictor import MockPredictor


# 1. Temperature Input Validation
def check_temperatures(temps):

    try:
        temps = np.asarray(temps, dtype=float)
    except (TypeError, ValueError) as error:
        raise ValueError("Temperature values must be numeric.") from error

    if temps.size == 0:
        raise ValueError("Temperature array is empty.")

    if not np.all(np.isfinite(temps)):
        raise ValueError("Temperature contains NaN or infinite values.")

    return temps


# 2. Temperature Trend
def _trend(rate, eps=0.05):

    if rate > eps:
        return "rising"

    if rate < -eps:
        return "falling"

    return "stable"


# 3. Risk Classification
def _risk_level(score):

    if score < 0.30:
        return "LOW"

    if score < 0.60:
        return "MODERATE"

    if score < 0.85:
        return "HIGH"

    return "CRITICAL"


# 4. Save Detailed Alert History
def log_alert(
    cfg,
    t,
    level,
    max_temp,
    mean_temp,
    trend,
    rise_rate,
    risk_score,
    risk_level,
    message
):

    path = cfg["alert_csv_path"]

    directory = os.path.dirname(path)

    if directory:
        os.makedirs(directory, exist_ok=True)

    new_file = not os.path.exists(path)

    with open(path, "a", newline="", encoding="utf-8") as file:

        writer = csv.writer(file)

        if new_file:
            writer.writerow([
                "time",
                "alert_level",
                "max_temp",
                "mean_temp",
                "trend",
                "rise_rate",
                "risk_score",
                "risk_level",
                "message"
            ])

        writer.writerow([
            t,
            level,
            round(max_temp, 2),
            round(mean_temp, 2),
            trend,
            round(rise_rate, 3),
            round(risk_score, 3),
            risk_level,
            message
        ])


# 5. Main Monitoring Function
def evaluate(temps, t, cfg, prev_state=None):

    temps = check_temperatures(temps)

    t = float(t)

    if not np.isfinite(t):
        raise ValueError("Time must be finite.")

    state = prev_state or {
        "history": [],
        "alert": None
    }

    warn = cfg["warning_threshold"]
    crit = cfg["critical_threshold"]

    if warn >= crit:
        raise ValueError("Invalid temperature thresholds.")

    if cfg["max_rise_rate"] <= 0:
        raise ValueError("max_rise_rate must be positive.")

    max_temp = float(temps.max())
    mean_temp = float(temps.mean())

    # Hotspot Detection
    hotspot = [
        int(i) for i in np.unravel_index(
            np.argmax(temps),
            temps.shape
        )
    ]

    # Rise Rate Calculation
    history = (
        state["history"] + [(t, max_temp)]
    )[-10:]

    rise_rate = 0.0

    if len(history) >= 2:

        times = [item[0] for item in history]
        values = [item[1] for item in history]

        if times[-1] != times[0]:

            rise_rate = float(
                np.polyfit(times, values, 1)[0]
            )

    # Time to Critical
    time_to_critical = None

    if max_temp >= crit:

        time_to_critical = 0.0

    elif rise_rate > 1e-9:

        time_to_critical = (
            crit - max_temp
        ) / rise_rate

    # Risk Score
    weights = cfg["risk_weights"]

    s_temp = min(max(max_temp / crit, 0), 1)

    s_rate = min(
        max(rise_rate / cfg["max_rise_rate"], 0),
        1
    )

    s_hot = min(
        max((max_temp - mean_temp) / (0.5 * crit), 0),
        1
    )

    risk = (
        weights["temperature"] * s_temp
        + weights["rise_rate"] * s_rate
        + weights["hotspot"] * s_hot
    )

    # Risk Safety Floor
    if max_temp >= crit:

        risk = max(risk, 0.85)

    elif max_temp >= warn:

        risk = max(risk, 0.60)

    trend = _trend(rise_rate)
    risk_level = _risk_level(risk)

    # Alert Hysteresis
    previous_alert = state["alert"]
    margin = cfg["hysteresis"]

    if max_temp >= crit:

        level = "CRITICAL"

    elif max_temp >= warn:

        level = "WARNING"

    elif previous_alert is not None and max_temp > warn - margin:

        level = previous_alert

    else:

        level = None

    # Prepare alert
    alert = None

    if level:

        message = (
            f"{level}: {max_temp:.1f} "
            f"{cfg['temperature_unit']}"
        )

        alert = {
            "level": level,
            "message": message
        }

    # Save alert only when status changes
    if level is not None and level != previous_alert:

        log_alert(
            cfg,
            t,
            level,
            max_temp,
            mean_temp,
            trend,
            rise_rate,
            round(risk, 3),
            risk_level,
            message
        )

    # Monitoring Result
    result = {

        "time": t,
        "max_temp": max_temp,
        "mean_temp": mean_temp,
        "hotspot": hotspot,
        "trend": trend,
        "rise_rate": rise_rate,
        "time_to_critical": time_to_critical,
        "risk_score": round(risk, 3),
        "risk_level": risk_level,
        "alert": alert

    }

    new_state = {

        "history": history,
        "alert": level

    }

    return result, new_state


# 6. Main Program – Mock Predictor Integration
if __name__ == "__main__":

    cfg = load_config("config.json")

    predictor = MockPredictor()

    state = None

    print("===== AEROTWIN MONITORING SYSTEM =====")

    for t in [0, 50, 100, 200]:

        temperatures = predictor.predict_grid(t)

        result, state = evaluate(
            temperatures,
            t,
            cfg,
            state
        )

        print(f"\nTime: {t}")
        print("Maximum Temperature:", round(result["max_temp"], 2))
        print("Average Temperature:", round(result["mean_temp"], 2))
        print("Hotspot:", result["hotspot"])
        print("Temperature Trend:", result["trend"])
        print("Rise Rate:", round(result["rise_rate"], 3))
        print("Time to Critical:", result["time_to_critical"])
        print("Risk Score:", result["risk_score"])
        print("Risk Level:", result["risk_level"])
        print("Alert:", result["alert"])

    print("\n===== MONITORING COMPLETED =====")