from backend.physics.hotspot_detection import load_temperature_data
from backend.physics.early_warning import EarlyWarningSystem


def run_temperature_monitoring():

    # Load spatial temperature data
    records = load_temperature_data("spatial_temperature_data.csv")

    # Select the simulation time to monitor
    selected_time = 0

    current_records = [
        item for item in records
        if item["time"] == selected_time
    ]

    if not current_records:
        raise ValueError(
            f"No data available at {selected_time} seconds."
        )

    # Detect the hottest location
    hotspot = max(
        current_records,
        key=lambda item: item["temperature"]
    )

    print("\n========== AEROTWIN AUTOMATED MONITORING ==========")

    print(f"Simulation Time : {selected_time} seconds")
    print(f"Maximum Temp    : {hotspot['temperature']:.2f} °C")
    print(f"Hotspot X       : {hotspot['x']:.4f}")
    print(f"Hotspot Y       : {hotspot['y']:.4f}")

    # Initialize the Early Warning System
    warning_system = EarlyWarningSystem(
        warning_threshold=70.0,
        critical_threshold=90.0
    )

    # Automatically generate an alert
    warning_system.check_temperature(
        temperature=hotspot["temperature"],
        x=hotspot["x"],
        y=hotspot["y"]
    )


if __name__ == "__main__":
    run_temperature_monitoring()