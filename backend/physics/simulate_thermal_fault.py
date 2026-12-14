import pandas as pd


def create_thermal_fault_dataset():

    # Load the original temperature dataset
    data = pd.read_csv("spatial_temperature_data.csv")

    # Introduce an artificial thermal fault
    fault_time = 5
    fault_x = 0.25
    fault_y = 0.25
    temperature_increase = 20.0

    condition = (
        (data["time_seconds"] == fault_time)
        & (data["x_position"] == fault_x)
        & (data["y_position"] == fault_y)
    )

    if not condition.any():
        raise ValueError("Fault location not found in the dataset.")

    # Increase temperature at the selected location
    data.loc[condition, "temperature"] += temperature_increase

    # Save as a separate test dataset
    output_file = "spatial_temperature_fault_test.csv"

    data.to_csv(output_file, index=False)

    print("\n===== THERMAL FAULT SIMULATION =====")
    print(f"Fault time: {fault_time} seconds")
    print(f"Fault location: X={fault_x}, Y={fault_y}")
    print(f"Temperature increase: {temperature_increase} °C")
    print("Fault dataset created successfully!")
    print(f"Saved as: {output_file}")


if __name__ == "__main__":
    create_thermal_fault_dataset()