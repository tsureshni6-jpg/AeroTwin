class EarlyWarningSystem:
    """Monitor temperature and generate warning alerts."""

    def __init__(
        self,
        warning_threshold=70.0,
        critical_threshold=90.0
    ):
        if warning_threshold >= critical_threshold:
            raise ValueError(
                "Critical threshold must be greater than warning threshold."
            )

        self.warning_threshold = warning_threshold
        self.critical_threshold = critical_threshold

    def check_temperature(self, temperature, x=None, y=None):

        if temperature >= self.critical_threshold:
            status = "CRITICAL"
            alert = "Immediate inspection required."
            
        elif temperature >= self.warning_threshold:
            status = "WARNING"
            alert = "Temperature is above the normal operating range."
            
        else:
            status = "NORMAL"
            alert = "Temperature is within the configured range."

        print("\n========== AEROTWIN EARLY WARNING ==========")
        print(f"Temperature : {temperature:.2f} °C")
        
        if x is not None and y is not None:
            print(f"Location X  : {x:.4f}")
            print(f"Location Y  : {y:.4f}")

        print(f"Status      : {status}")
        print(f"Alert       : {alert}")
        print("============================================")

        return status


if __name__ == "__main__":

    # Demo thresholds. Replace with validated turbine limits.
    warning_system = EarlyWarningSystem(
        warning_threshold=70.0,
        critical_threshold=90.0
    )

    # Test different temperature conditions.
    warning_system.check_temperature(45.0, 0.20, 0.20)
    warning_system.check_temperature(75.0, 0.23, 0.23)
    warning_system.check_temperature(100.0, 0.25, 0.25)