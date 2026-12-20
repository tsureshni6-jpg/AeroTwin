import json
import numpy as np
import torch

from pinn_model import PINN
from prediction import predict_temperatures
from monitor import evaluate


MODEL_PATH = "models/aerotwin_pinn_2d.pth"
CONFIG_PATH = "config.json"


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


def predict_temperature_grid(model, time_value, grid_size=51):

    if not 0 <= time_value <= 10:
        raise ValueError("Time must be between 0 and 10.")

    x = np.linspace(0, 0.5, grid_size)
    y = np.linspace(0, 0.5, grid_size)

    X, Y = np.meshgrid(x, y)

    coordinates = np.column_stack((
        X.ravel() / 0.5,
        Y.ravel() / 0.5,
        np.full(X.size, time_value / 10)
    ))

    predictions = predict_temperatures(model, coordinates)

    return np.array(predictions).reshape(grid_size, grid_size)


def monitor_pinn_temperature(model, time_value, previous_state=None):

    with open(CONFIG_PATH, "r") as file:
        config = json.load(file)

    temperatures = predict_temperature_grid(model, time_value)

    result, new_state = evaluate(
        temperatures,
        time_value,
        config,
        previous_state
    )

    return result, new_state