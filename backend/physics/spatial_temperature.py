import csv
import numpy as np

from backend.physics.heat_equation import (
    create_initial_temperature,
    simulate_heat_diffusion,
)


def generate_spatial_temperature_data():

    # Create initial temperature grid
    initial_temperature = create_initial_temperature(
        rows=51,
        cols=51,
        background_temp=25.0,
        hot_temp=100.0,
    )

    alpha = 1.0e-4
    dx = 0.01
    dy = 0.01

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

        rows, cols = temperature.shape

        for row in range(rows):
            for col in range(cols):

                records.append({
                    "time_seconds": time_value,
                    "x_position": round(col * dx, 4),
                    "y_position": round(row * dy, 4),
                    "temperature": round(
                        float(temperature[row, col]), 4
                    ),
                })

    return records


def save_spatial_data(records):

    filename = "spatial_temperature_data.csv"

    with open(filename, "w", newline="") as file:

        writer = csv.DictWriter(
            file,
            fieldnames=[
                "time_seconds",
                "x_position",
                "y_position",
                "temperature",
            ],
        )

        writer.writeheader()
        writer.writerows(records)

    print(f"\nSpatial temperature data saved: {filename}")


if __name__ == "__main__":

    data = generate_spatial_temperature_data()

    save_spatial_data(data)

    print("\n===== SPATIAL TEMPERATURE SUMMARY =====")
    print(f"Total temperature readings: {len(data)}")
    print(f"Grid size: 51 x 51")
    print(f"Simulation time steps: 11")
    print(
        f"Maximum temperature: "
        f"{max(item['temperature'] for item in data):.2f} °C"
    )
    print(
        f"Minimum temperature: "
        f"{min(item['temperature'] for item in data):.2f} °C"
    )