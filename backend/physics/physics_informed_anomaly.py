import numpy as np
import pandas as pd


# ==========================================
# 1. SIMULATION PARAMETERS
# ==========================================

ALPHA = 1.0e-4
DX = 0.01
DY = 0.01

TIME_STEP = 0.1
PREDICTION_INTERVAL = 1.0

# Demonstration thresholds (not turbine safety limits)
ANOMALY_THRESHOLD = 0.5
CRITICAL_THRESHOLD = 5.0

# Fault-test dataset
INPUT_FILE = "spatial_temperature_fault_test.csv"

# Output report
OUTPUT_FILE = "physics_anomalies.csv"


# ==========================================
# 2. PREDICT NEXT TEMPERATURE DISTRIBUTION
# ==========================================

def predict_next_temperature(current_temperature):
    """
    Predict the next temperature distribution
    using the 2D heat diffusion equation.
    """

    temperature = current_temperature.copy()

    steps = int(round(PREDICTION_INTERVAL / TIME_STEP))

    for _ in range(steps):

        old = temperature.copy()

        d2T_dx2 = (
            old[1:-1, 2:]
            - 2 * old[1:-1, 1:-1]
            + old[1:-1, :-2]
        ) / DX**2

        d2T_dy2 = (
            old[2:, 1:-1]
            - 2 * old[1:-1, 1:-1]
            + old[:-2, 1:-1]
        ) / DY**2

        temperature[1:-1, 1:-1] = (
            old[1:-1, 1:-1]
            + ALPHA * TIME_STEP
            * (d2T_dx2 + d2T_dy2)
        )

    return temperature


# ==========================================
# 3. LOAD TEMPERATURE GRID
# ==========================================

def load_temperature_grid(data, time_value):

    frame = data[
        data["time_seconds"] == time_value
    ]

    if frame.empty:
        raise ValueError(
            f"No temperature data found at {time_value} seconds."
        )

    grid = (
        frame.pivot(
            index="y_position",
            columns="x_position",
            values="temperature",
        )
        .sort_index()
        .sort_index(axis=1)
    )

    if grid.isnull().values.any():
        raise ValueError(
            f"Incomplete temperature grid at {time_value} seconds."
        )

    return (
        grid.to_numpy(dtype=float),
        grid.index.to_numpy(dtype=float),
        grid.columns.to_numpy(dtype=float),
    )


# ==========================================
# 4. PHYSICS-INFORMED ANOMALY DETECTION
# ==========================================

def detect_physics_anomalies():

    print("\n===== PHYSICS-INFORMED ANOMALY DETECTION =====")

    # Load artificial fault dataset
    data = pd.read_csv(INPUT_FILE)

    required_columns = {
        "time_seconds",
        "x_position",
        "y_position",
        "temperature",
    }

    if not required_columns.issubset(data.columns):
        raise ValueError(
            "The input CSV is missing required columns."
        )

    if data[list(required_columns)].isnull().values.any():
        raise ValueError("The dataset contains missing values.")

    time_steps = sorted(
        data["time_seconds"].unique()
    )

    anomaly_records = []

    total_detected = 0

    # Compare consecutive temperature distributions
    for index in range(len(time_steps) - 1):

        current_time = time_steps[index]
        next_time = time_steps[index + 1]

        if not np.isclose(
            next_time - current_time,
            PREDICTION_INTERVAL,
        ):
            print(
                f"\nSkipping irregular interval: "
                f"{current_time} -> {next_time}"
            )
            continue

        # Load current and actual next temperature grids
        current_grid, y_values, x_values = (
            load_temperature_grid(data, current_time)
        )

        actual_next_grid, next_y, next_x = (
            load_temperature_grid(data, next_time)
        )

        if not (
            np.array_equal(x_values, next_x)
            and np.array_equal(y_values, next_y)
        ):
            raise ValueError(
                "Grid coordinates do not match between time steps."
            )

        # Predict next temperature using physics
        predicted_grid = predict_next_temperature(
            current_grid
        )

        if predicted_grid.shape != actual_next_grid.shape:
            raise ValueError(
                "Predicted and actual grid dimensions do not match."
            )

        # Calculate physics residual
        residual = actual_next_grid - predicted_grid

        absolute_residual = np.abs(residual)

        # Identify unusual temperature points
        anomaly_locations = np.argwhere(
            absolute_residual >= ANOMALY_THRESHOLD
        )

        print(
            f"\nTime: {current_time} -> {next_time} seconds"
        )

        print(
            f"Maximum physics deviation: "
            f"{absolute_residual.max():.6f} °C"
        )

        print(
            f"Detected anomaly points: "
            f"{len(anomaly_locations)}"
        )

        total_detected += len(anomaly_locations)

        # Store anomaly details
        for row, col in anomaly_locations:

            deviation = absolute_residual[row, col]

            if deviation >= CRITICAL_THRESHOLD:
                severity = "CRITICAL"
            else:
                severity = "WARNING"

            anomaly_records.append({

                "time_seconds": next_time,

                "x_position": round(
                    float(x_values[col]), 4
                ),

                "y_position": round(
                    float(y_values[row]), 4
                ),

                "actual_temperature": round(
                    float(actual_next_grid[row, col]), 4
                ),

                "predicted_temperature": round(
                    float(predicted_grid[row, col]), 4
                ),

                "physics_deviation": round(
                    float(residual[row, col]), 6
                ),

                "severity": severity,
            })

            if deviation >= CRITICAL_THRESHOLD:
                print(
                    f"  CRITICAL: X={x_values[col]:.2f}, "
                    f"Y={y_values[row]:.2f}, "
                    f"Deviation={deviation:.4f} °C"
                )

    # ======================================
    # 5. SAVE ANOMALY REPORT
    # ======================================

    columns = [
        "time_seconds",
        "x_position",
        "y_position",
        "actual_temperature",
        "predicted_temperature",
        "physics_deviation",
        "severity",
    ]

    results = pd.DataFrame(
        anomaly_records,
        columns=columns,
    )

    results.to_csv(
        OUTPUT_FILE,
        index=False,
    )

    print("\n===== DETECTION SUMMARY =====")

    print(
        f"Total anomaly points detected: {total_detected}"
    )

    print(
        f"Warning points: "
        f"{(results['severity'] == 'WARNING').sum()}"
    )

    print(
        f"Critical points: "
        f"{(results['severity'] == 'CRITICAL').sum()}"
    )

    print(f"Report saved: {OUTPUT_FILE}")


# ==========================================
# 6. MAIN
# ==========================================

if __name__ == "__main__":

    detect_physics_anomalies()