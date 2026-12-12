import numpy as np


def analyze_temperature(temperature):
    """Calculate temperature statistics."""

    max_temp = np.max(temperature)
    min_temp = np.min(temperature)
    avg_temp = np.mean(temperature)

    rows, cols = temperature.shape
    centre_temp = temperature[rows // 2, cols // 2]

    print("\n===== AEROTWIN TEMPERATURE ANALYSIS =====")
    print(f"Maximum Temperature : {max_temp:.2f} °C")
    print(f"Minimum Temperature : {min_temp:.2f} °C")
    print(f"Average Temperature : {avg_temp:.2f} °C")
    print(f"Centre Temperature  : {centre_temp:.2f} °C")
    print("========================================")