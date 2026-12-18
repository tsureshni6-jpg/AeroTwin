import numpy as np


def check_temperatures(temps):

    try:
        temps = np.asarray(temps, dtype=float)
    except (TypeError, ValueError) as error:
        raise ValueError("Temperature values must be numeric.") from error

    if temps.size == 0:
        raise ValueError("Temperature array is empty.")

    if not np.all(np.isfinite(temps)):
        raise ValueError("Temperature contains NaN or infinite values.")

    return temps


def check_positive_rate(rise_rate):

    try:
        rise_rate = float(rise_rate)
    except (TypeError, ValueError) as error:
        raise ValueError("Temperature rise rate must be numeric.") from error

    if not np.isfinite(rise_rate):
        raise ValueError("Temperature rise rate must be finite.")

    if rise_rate <= 1e-9:
        return None

    return rise_rate


if __name__ == "__main__":

    print("===== INPUT VALIDATION TEST =====")

    print(check_temperatures([40, 50, 60]))
    print("Valid temperature input: PASSED")

    print("Non-positive rate:", check_positive_rate(0))

    print("Input validation module ready!")
