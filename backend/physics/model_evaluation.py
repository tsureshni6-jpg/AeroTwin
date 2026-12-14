import numpy as np


def evaluate_model(actual, predicted):
    """
    Evaluate temperature prediction performance using:
    MAE, RMSE, and Maximum Absolute Error.
    """

    actual = np.asarray(actual, dtype=float)
    predicted = np.asarray(predicted, dtype=float)

    if actual.size == 0 or predicted.size == 0:
        raise ValueError("Actual and predicted values cannot be empty.")

    if actual.shape != predicted.shape:
        raise ValueError("Actual and predicted values must have the same shape.")

    if not np.all(np.isfinite(actual)) or not np.all(np.isfinite(predicted)):
        raise ValueError("Values must contain only finite numbers.")

    errors = actual - predicted
    absolute_errors = np.abs(errors)

    mae = np.mean(absolute_errors)
    rmse = np.sqrt(np.mean(errors ** 2))
    max_error = np.max(absolute_errors)

    return {
        "MAE": float(mae),
        "RMSE": float(rmse),
        "Maximum Absolute Error": float(max_error)
    }


if __name__ == "__main__":

    # Demonstration values only, not actual PINN predictions.
    actual_temperatures = [25, 40, 60, 80]
    predicted_temperatures = [27, 38, 63, 75]

    results = evaluate_model(
        actual_temperatures,
        predicted_temperatures
    )

    print("Model Evaluation Results")
    print("------------------------")

    for metric, value in results.items():
        print(f"{metric}: {value:.4f}")