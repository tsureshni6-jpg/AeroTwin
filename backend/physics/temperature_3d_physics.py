
import numpy as np
import pandas as pd
from pathlib import Path


def generate_physics_temperature_data():

    # Spatial coordinates (metres)
    x_values = np.linspace(0, 0.5, 11)
    y_values = np.linspace(0, 0.5, 11)
    z_values = np.linspace(0, 0.2, 5)

    # Time (seconds)
    time_values = np.arange(0, 11, 1)

    # Illustrative thermal diffusivity (m²/s)
    alpha = 1e-4

    # Initial temperature field
    X, Y, Z = np.meshgrid(
        x_values, y_values, z_values,
        indexing="ij"
    )

    distance_squared = (
        (X - 0.25) ** 2
        + (Y - 0.25) ** 2
        + (Z - 0.10) ** 2
    )

    initial_temperature = (
        25 + 75 * np.exp(-distance_squared / 0.01)
    )

    records = []

    # Analytical free-space heat-kernel evolution
    sigma_squared = 0.01

    for time in time_values:

        spread = sigma_squared + 2 * alpha * time

        temperature = (
            25
            + 75
            * (sigma_squared / spread) ** 1.5
            * np.exp(-distance_squared / (2 * spread))
        )

        for i, x in enumerate(x_values):
            for j, y in enumerate(y_values):
                for k, z in enumerate(z_values):

                    records.append({
                        "x": x,
                        "y": y,
                        "z": z,
                        "time": time,
                        "temperature": temperature[i, j, k]
                    })

    df = pd.DataFrame(records)

    output_path = Path(
        "data/temperature_3d_physics_data.csv"
    )

    output_path.parent.mkdir(
        parents=True,
        exist_ok=True
    )

    df.to_csv(output_path, index=False)

    print("\n3D Physics Temperature Dataset Generated!")
    print("Total records:", len(df))
    print("\nTemperature Statistics:")
    print(df["temperature"].describe())

    print("\nSaved:", output_path)


if __name__ == "__main__":
    generate_physics_temperature_data()
