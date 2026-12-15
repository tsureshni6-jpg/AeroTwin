import numpy as np
import pandas as pd
from pathlib import Path


def generate_3d_temperature_data():

    # 3D spatial coordinates
    x_values = np.linspace(0, 0.5, 11)
    y_values = np.linspace(0, 0.5, 11)
    z_values = np.linspace(0, 0.2, 5)

    # Time values
    time_values = np.arange(0, 11, 1)

    records = []

    # Generate temperature data
    for time in time_values:
        for x in x_values:
            for y in y_values:
                for z in z_values:

                    distance = np.sqrt(
                        (x - 0.25) ** 2
                        + (y - 0.25) ** 2
                        + (z - 0.10) ** 2
                    )

                    temperature = (
                        25 + 75 * np.exp(-distance * 15)
                        * np.exp(-time * 0.15)
                    )

                    records.append({
                        "x": x,
                        "y": y,
                        "z": z,
                        "time": time,
                        "temperature": temperature
                    })

    df = pd.DataFrame(records)

    # Save dataset
    output_path = Path("data/temperature_3d_data.csv")
    output_path.parent.mkdir(parents=True, exist_ok=True)

    df.to_csv(output_path, index=False)

    print("3D Temperature Dataset Generated Successfully!")
    print("Total Records:", len(df))
    print("\nFirst 5 Records:")
    print(df.head())

    print("\nTemperature Statistics:")
    print(df["temperature"].describe())


if __name__ == "__main__":
    generate_3d_temperature_data()
    