import csv
import time
from pathlib import Path

import torch

from pinn_model import PINN
from prediction import predict_temperatures


project = Path(__file__).resolve().parent
test_file = project / "data" / "pinn_test_data.csv"
model_file = project / "models" / "aerotwin_pinn_2d.pth"

with open(test_file, newline="", encoding="utf-8") as file:
    rows = list(csv.DictReader(file))

coordinates = [
    [
        float(row["x_norm"]),
        float(row["y_norm"]),
        float(row["t_norm"]),
    ]
    for row in rows
]
actual_temperatures = [
    float(row["temperature"]) for row in rows
]

model = PINN()
model.load_state_dict(torch.load(model_file, map_location="cpu"))

start_time = time.perf_counter()
predicted_temperatures = predict_temperatures(model, coordinates)
elapsed = time.perf_counter() - start_time

test_mse = sum(
    (predicted - actual) ** 2
    for predicted, actual in zip(predicted_temperatures, actual_temperatures)
) / len(actual_temperatures)

print("Test rows:", len(rows))
print(f"Test MSE: {test_mse:.6f}")
print(f"Batch prediction time: {elapsed:.6f} seconds")
print("First 5 predictions:", predicted_temperatures[:5])