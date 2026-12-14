import pandas as pd
from pathlib import Path

DATA_PATH = Path("spatial_temperature_data.csv")

# Configurable sudden temperature increase threshold.
ANOMALY_THRESHOLD = 5.0


def detect_temperature_anomalies(
    data_path=DATA_PATH,
    threshold=ANOMALY_THRESHOLD
):

    df = pd.read_csv(data_path)

    required_columns = [
        "time_seconds",
        "x_position",
        "y_position",
        "temperature"
    ]

    # Validate dataset.
    if not all(col in df.columns for col in required_columns):
        raise ValueError("Dataset is missing required columns.")

    if df[required_columns].isnull().any().any():
        raise ValueError("Dataset contains missing values.")

    if threshold <= 0:
        raise ValueError("Threshold must be greater than zero.")

    if df.duplicated(
        subset=["time_seconds", "x_position", "y_position"]
    ).any():
        raise ValueError("Duplicate spatial temperature records found.")

    times = sorted(df["time_seconds"].unique())

    if len(times) < 2:
        raise ValueError("At least two time steps are required.")

    anomalies = []

    previous_grid = None

    for time in times:

        frame = df[df["time_seconds"] == time]

        current_grid = frame.pivot(
            index="y_position",
            columns="x_position",
            values="temperature"
        ).sort_index().sort_index(axis=1)

        if current_grid.isnull().any().any():
            raise ValueError("Incomplete temperature grid found.")

        if previous_grid is not None:

            if not current_grid.index.equals(previous_grid.index):
                raise ValueError("Y coordinates changed between time steps.")

            if not current_grid.columns.equals(previous_grid.columns):
                raise ValueError("X coordinates changed between time steps.")

            # Calculate temperature increase at each location.
            temperature_change = current_grid - previous_grid

            # Identify sudden temperature increases.
            anomaly_locations = temperature_change.stack()
            anomaly_locations = anomaly_locations[
                anomaly_locations >= threshold
            ]

            for (y, x), increase in anomaly_locations.items():

                anomalies.append({
                    "time_seconds": time,
                    "x_position": x,
                    "y_position": y,
                    "previous_temperature": previous_grid.loc[y, x],
                    "current_temperature": current_grid.loc[y, x],
                    "temperature_increase": increase
                })

        previous_grid = current_grid

    return pd.DataFrame(
        anomalies,
        columns=[
            "time_seconds",
            "x_position",
            "y_position",
            "previous_temperature",
            "current_temperature",
            "temperature_increase"
        ]
    )


if __name__ == "__main__":

    results = detect_temperature_anomalies()

    print("\nTemperature Anomaly Detection")
    print("-----------------------------")

    print(f"Detection Threshold: {ANOMALY_THRESHOLD} °C")

    print(f"Total Anomalies Detected: {len(results)}")

    if not results.empty:

        print("\nDetected Anomalies:")
        print(results.to_string(index=False))

        output_path = Path("temperature_anomalies.csv")
        results.to_csv(output_path, index=False)

        print(f"\nAnomaly Report Saved: {output_path}")

    else:

        print("\nNo sudden temperature increases detected.")