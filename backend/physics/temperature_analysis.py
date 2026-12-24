
"""AeroTwin Temperature Analysis Module."""

import numpy as np


def analyze_temperature(temperature):
    """
    Calculate temperature statistics and hotspot information.

    Returns:
        dict: Maximum, minimum, average, centre temperature,
              temperature range and hotspot coordinates.
    """

    try:
        temperature = np.asarray(temperature, dtype=float)
    except (TypeError, ValueError):
        raise ValueError("Temperature data must be numeric.")

    if temperature.ndim != 2:
        raise ValueError("Temperature data must be a 2D array.")

    if min(temperature.shape) < 1:
        raise ValueError("Temperature grid cannot be empty.")

    if not np.all(np.isfinite(temperature)):
        raise ValueError("Temperature data must contain finite values.")

    max_temp = float(np.max(temperature))
    min_temp = float(np.min(temperature))
    avg_temp = float(np.mean(temperature))

    rows, cols = temperature.shape

    centre_temp = float(
        temperature[rows // 2, cols // 2]
    )

    temperature_range = max_temp - min_temp

    hotspot = np.unravel_index(
        np.argmax(temperature),
        temperature.shape
    )

    results = {
        "max_temperature": max_temp,
        "min_temperature": min_temp,
        "average_temperature": avg_temp,
        "centre_temperature": centre_temp,
        "temperature_range": float(temperature_range),
        "hotspot_row": int(hotspot[0]),
        "hotspot_col": int(hotspot[1]),
    }

    print("\n===== AEROTWIN TEMPERATURE ANALYSIS =====")
    print(f"Maximum Temperature : {max_temp:.2f} °C")
    print(f"Minimum Temperature : {min_temp:.2f} °C")
    print(f"Average Temperature : {avg_temp:.2f} °C")
    print(f"Centre Temperature  : {centre_temp:.2f} °C")
    print(f"Temperature Range   : {temperature_range:.2f} °C")
    print(f"Hotspot Location    : {hotspot}")
    print("========================================")

    return results
