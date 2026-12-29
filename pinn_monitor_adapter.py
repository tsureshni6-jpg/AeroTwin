import json
import numpy as np
import torch

from pinn_model import PINN
from prediction import predict_temperatures
from monitor import evaluate


MODEL_PATH = "models/aerotwin_pinn_2d.pth"
CONFIG_PATH = "config.json"


# 1. Load trained PINN model
def load_pinn_model():
    model = PINN()

    state = torch.load(
        MODEL_PATH,
        map_location="cpu",
        weights_only=True
    )

    model.load_state_dict(state)
    model.eval()

    return model


# 2. Generate temperature prediction grid
def predict_temperature_grid(model, time_value, grid_size=51):

    if not 0 <= time_value <= 10:
        raise ValueError("Time must be between 0 and 10 seconds.")

    x = np.linspace(0, 0.5, grid_size)
    y = np.linspace(0, 0.5, grid_size)

    X, Y = np.meshgrid(x, y)

    coordinates = np.column_stack((
        X.ravel() / 0.5,
        Y.ravel() / 0.5,
        np.full(X.size, time_value / 10)
    ))

    predictions = predict_temperatures(model, coordinates)

    temperature_grid = np.array(predictions).reshape(
        grid_size,
        grid_size
    )

    return temperature_grid


# 3. Connect PINN predictions to monitoring system
def monitor_pinn_temperature(model, time_value, previous_state=None):

    with open(CONFIG_PATH, "r") as file:
        config = json.load(file)

    temperatures = predict_temperature_grid(
        model,
        time_value
    )

    result, new_state = evaluate(
        temperatures,
        time_value,
        config,
        previous_state
    )

    return result, new_state


# 4. Sequential monitoring test
if __name__ == "__main__":

    model = load_pinn_model()

    state = None

    print("\nAEROTWIN - PINN TEMPERATURE MONITORING")
    print("-" * 75)

    print(
        f"{'TIME':<10}"
        f"{'MAX TEMP':<15}"
        f"{'RISK':<12}"
        f"{'TREND':<15}"
        f"{'ALERT'}"
    )

    print("-" * 75)

    for t in range(11):

        result, state = monitor_pinn_temperature(
            model,
            t,
            state
        )

        print(
            f"{t:<10}"
            f"{result['max_temp']:<15.4f}"
            f"{result['risk_level']:<12}"
            f"{result['trend']:<15}"
            f"{result['alert']}"
        )

    print("-" * 75)
    print("Sequential monitoring test completed.")