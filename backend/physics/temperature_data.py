import csv
import numpy as np

from backend.physics.heat_equation import (
    create_initial_temperature,
    simulate_heat_diffusion,
)


def generate_temperature_data():

    # Create initial turbine temperature
    initial_temperature = create_initial_temperature(
        rows=51,
        cols=51,
        background_temp=25.0,
        hot_temp=100.0,
    )

    alpha = 1.0e-4
    dx = 0.01
    dy = 0.01

    # Simulation time in seconds
    time_steps = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10]

    records = []

    for time_value in time_steps:

        temperature = simulate_heat_diffusion(
            initial_temperature=initial_temperature,
            alpha=alpha,
            dx=dx,
            dy=dy,
            total_time=time_value,
        )

        record = {
            "time_seconds": time_value,
            "maximum_temperature": round(
                float(np.max(temperature)), 2
            ),
            "minimum_temperature": round(
                float(np.min(temperature)), 2
            ),
            "average_temperature": round(
                float(np.mean(temperature)), 2
            ),
            "centre_temperature": round(
                float(temperature[25, 25]), 2
            ),
        }

        records.append(record)

    return records


def save_temperature_data(records):

    if not records:
        raise ValueError("No temperature data available.")

    with open("temperature_data.csv", "w", newline="") as file:

        writer = csv.DictWriter(
            file,
            fieldnames=records[0].keys()
        )

        writer.writeheader()
        writer.writerows(records)

    print("\nTemperature data saved successfully!")


if __name__ == "__main__":

    data = generate_temperature_data()

    save_temperature_data(data)

    print("\n===== AEROTWIN TEMPERATURE DATA =====")

    for record in data:
        print(record)