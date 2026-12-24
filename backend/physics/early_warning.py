
"""AeroTwin Early Warning System."""

import math
from datetime import datetime


class EarlyWarningSystem:
    """Monitor turbine temperature and generate early warnings."""

    def __init__(
        self,
        warning_threshold=70.0,
        critical_threshold=90.0,
        rise_rate_threshold=5.0
    ):

        self._validate_number(
            warning_threshold, "warning_threshold"
        )
        self._validate_number(
            critical_threshold, "critical_threshold"
        )
        self._validate_number(
            rise_rate_threshold, "rise_rate_threshold"
        )

        if warning_threshold >= critical_threshold:
            raise ValueError(
                "Critical threshold must be greater than warning threshold."
            )

        if rise_rate_threshold <= 0:
            raise ValueError(
                "rise_rate_threshold must be greater than zero."
            )

        self.warning_threshold = float(warning_threshold)
        self.critical_threshold = float(critical_threshold)
        self.rise_rate_threshold = float(rise_rate_threshold)

        self.alert_history = []
        self.previous_temperature = None
        self.previous_time = None
        self.previous_status = "NORMAL"

    @staticmethod
    def _validate_number(value, name):

        if isinstance(value, bool):
            raise ValueError(f"{name} must be a numeric value.")

        try:
            number = float(value)
        except (TypeError, ValueError):
            raise ValueError(f"{name} must be numeric.")

        if not math.isfinite(number):
            raise ValueError(f"{name} must be finite.")

        return number

    def check_temperature(
        self,
        temperature,
        x=None,
        y=None,
        time_value=None
    ):
        """Evaluate temperature and return its monitoring status."""

        temperature = self._validate_number(
            temperature, "temperature"
        )

        if x is not None:
            x = self._validate_number(x, "x")

        if y is not None:
            y = self._validate_number(y, "y")

        if time_value is not None:
            time_value = self._validate_number(
                time_value, "time_value"
            )

        # Calculate temperature rise rate when time is supplied
        rise_rate = 0.0

        if (
            time_value is not None
            and self.previous_time is not None
        ):

            elapsed = time_value - self.previous_time

            if elapsed <= 0:
                raise ValueError(
                    "time_value must increase between readings."
                )

            rise_rate = (
                temperature - self.previous_temperature
            ) / elapsed

        # Classify temperature condition
        if temperature >= self.critical_threshold:

            status = "CRITICAL"
            alert = "Immediate inspection required."

        elif temperature >= self.warning_threshold:

            status = "WARNING"
            alert = "Temperature is above the normal operating range."

        elif rise_rate >= self.rise_rate_threshold:

            status = "WARNING"
            alert = "Rapid temperature increase detected."

        else:

            status = "NORMAL"
            alert = "Temperature is within the configured range."

        # Create alert only when status changes
        if status != self.previous_status:

            record = {
                "timestamp": datetime.now().isoformat(),
                "temperature": temperature,
                "rise_rate": rise_rate,
                "status": status,
                "alert": alert,
                "x": x,
                "y": y,
                "time": time_value
            }

            self.alert_history.append(record)

        self.previous_status = status
        self.previous_temperature = temperature

        if time_value is not None:
            self.previous_time = time_value

        print("\n========== AEROTWIN EARLY WARNING ==========")
        print(f"Temperature : {temperature:.2f} °C")
        print(f"Rise Rate   : {rise_rate:.2f} °C/s")

        if x is not None and y is not None:
            print(f"Location X  : {x:.4f}")
            print(f"Location Y  : {y:.4f}")

        print(f"Status      : {status}")
        print(f"Alert       : {alert}")
        print("============================================")

        return status

    def get_alert_history(self):
        """Return recorded status transitions."""
        return list(self.alert_history)


if __name__ == "__main__":

    warning_system = EarlyWarningSystem(
        warning_threshold=70.0,
        critical_threshold=90.0,
        rise_rate_threshold=5.0
    )

    warning_system.check_temperature(45.0, 0.20, 0.20, 0)
    warning_system.check_temperature(75.0, 0.23, 0.23, 2)
    warning_system.check_temperature(100.0, 0.25, 0.25, 3)

    print("\nAlert History:")
    for item in warning_system.get_alert_history():
        print(item)
