import pandas as pd
from pathlib import Path


class TemperatureTrendMonitor3D:

    def __init__(
        self,
        dataset_path="data/temperature_3d_data.csv",
        warning_threshold=70,
        critical_threshold=90
    ):

        self.dataset_path = Path(dataset_path)
        self.warning_threshold = warning_threshold
        self.critical_threshold = critical_threshold

        if not self.dataset_path.exists():
            raise FileNotFoundError(
                f"Dataset not found: {self.dataset_path}"
            )

        if warning_threshold >= critical_threshold:
            raise ValueError(
                "Warning threshold must be lower than critical threshold."
            )

    # 1. Analyze temperature trends
    def analyze(self):

        df = pd.read_csv(self.dataset_path)

        required_columns = {"time", "temperature"}

        if not required_columns.issubset(df.columns):
            raise ValueError(
                "Dataset must contain time and temperature columns."
            )

        trend = (
            df.groupby("time")["temperature"]
            .max()
            .reset_index(name="maximum_temperature")
            .sort_values("time")
        )

        trend["temperature_change"] = (
            trend["maximum_temperature"].diff()
        )

        time_difference = trend["time"].diff()

        trend["rate_of_change"] = (
            trend["temperature_change"] / time_difference
        )

        def classify_trend(rate):

            if pd.isna(rate):
                return "INITIAL"

            if rate > 0.5:
                return "RISING"

            elif rate < -0.5:
                return "FALLING"

            return "STABLE"

        trend["trend_status"] = (
            trend["rate_of_change"].apply(classify_trend)
        )

        return trend

    # 2. Display temperature report
    def display_report(self):

        results = self.analyze()

        print("\n===== AEROTWIN 3D TEMPERATURE TREND REPORT =====")

        print(results.round(3).to_string(index=False))

        print("\n===== TREND SUMMARY =====")

        print(
            results["trend_status"].value_counts().to_string()
        )

        return results

    # 3. Predictive early warning
    def estimate_time_to_critical(self):

        results = self.analyze()

        latest = results.iloc[-1]

        current_temperature = latest["maximum_temperature"]
        rate = latest["rate_of_change"]

        print("\n===== PREDICTIVE EARLY WARNING =====")

        print(f"Current Temperature: {current_temperature:.2f} °C")
        print(f"Critical Threshold: {self.critical_threshold} °C")

        if current_temperature >= self.critical_threshold:

            print("ALERT: Critical temperature threshold reached!")

        elif pd.isna(rate) or rate <= 0:

            print("No rising temperature trend detected.")

        else:

            time_remaining = (
                self.critical_threshold - current_temperature
            ) / rate

            print(f"Temperature Rise Rate: {rate:.2f} °C/sec")

            print(
                f"Estimated Time to Critical: "
                f"{time_remaining:.2f} seconds"
            )

    # 4. Calculate thermal risk score
    def calculate_thermal_risk(self):

        results = self.analyze()

        latest = results.iloc[-1]

        temperature = latest["maximum_temperature"]
        rate = latest["rate_of_change"]

        # Temperature risk (0-100)
        temperature_risk = min(
            max(
                (temperature / self.critical_threshold) * 100,
                0
            ),
            100
        )

        # Temperature rise risk (0-100)
        if pd.isna(rate) or rate <= 0:
            rise_risk = 0
        else:
            rise_risk = min((rate / 10) * 100, 100)

        # Threshold proximity risk (0-100)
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

        # Weighted risk score
        risk_score = (
            temperature_risk * 0.60
            + rise_risk * 0.25
            + proximity_risk * 0.15
        )

        risk_score = round(risk_score, 2)

        # Risk classification
        if risk_score >= 80:
            risk_level = "CRITICAL"

        elif risk_score >= 60:
            risk_level = "HIGH"

        elif risk_score >= 30:
            risk_level = "MODERATE"

        else:
            risk_level = "LOW"

        print("\n===== AEROTWIN THERMAL RISK ASSESSMENT =====")

        print(f"Maximum Temperature: {temperature:.2f} °C")
        print(f"Temperature Rise Rate: {rate:.2f} °C/sec"
              if pd.notna(rate)
              else "Temperature Rise Rate: Not available")

        print(f"Temperature Risk: {temperature_risk:.2f}")
        print(f"Rise Rate Risk: {rise_risk:.2f}")
        print(f"Threshold Proximity Risk: {proximity_risk:.2f}")

        print(f"\nFINAL RISK SCORE: {risk_score}/100")
        print(f"RISK LEVEL: {risk_level}")

        return {
            "risk_score": risk_score,
            "risk_level": risk_level,
            "temperature": temperature,
            "rate_of_change": rate
        }


# 5. Main execution
if __name__ == "__main__":

    monitor = TemperatureTrendMonitor3D(
        warning_threshold=70,
        critical_threshold=90
    )

    monitor.display_report()

    monitor.estimate_time_to_critical()

    monitor.calculate_thermal_risk()