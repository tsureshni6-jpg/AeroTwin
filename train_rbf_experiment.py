import csv
import json
from pathlib import Path

import numpy as np
from scipy.linalg import solve
from scipy.spatial.distance import cdist
from threadpoolctl import threadpool_limits

project = Path(__file__).resolve().parent


def load_data(split):
    path = project / "data" / f"pinn_{split}_data.csv"

    with open(path, newline="", encoding="utf-8") as file:
        rows = list(csv.DictReader(file))

    x = np.array([
        [float(r[k]) for k in ("x_norm", "y_norm", "t_norm")]
        for r in rows
    ])
    y = np.array([float(r["temperature"]) for r in rows])
    return x, y


train_x, train_y = load_data("training")
val_x, val_y = load_data("validation")

rng = np.random.default_rng(42)
hot_indices = np.flatnonzero(train_y > 30)
centers = train_x[
    rng.choice(hot_indices, size=min(250, len(hot_indices)), replace=False)
]
scale = np.array([0.04, 0.04, 0.12])


def features(x):
    distances = cdist(x / scale, centers / scale, "sqeuclidean")
    return np.column_stack([
        np.ones(len(x)),
        np.exp(-0.5 * distances),
    ])


with threadpool_limits(limits=1):
    a = features(train_x)
    b = features(val_x)
    regularization = np.eye(a.shape[1]) * 0.01

    weights = solve(
        a.T @ a + regularization,
        a.T @ (train_y - 25.0),
        assume_a="pos",
    )
    predictions = 25.0 + b @ weights

results = {
    "experiment": "RBF regression baseline",
    "temperature_unit": "Unconfirmed",
    "physics_loss": "Not included",
}

for name, mask in [
    ("all", np.ones(len(val_y), dtype=bool)),
    ("above_50", val_y > 50),
    ("above_75", val_y > 75),
]:
    errors = predictions[mask] - val_y[mask]

    if len(errors) == 0:
        results[name] = {"rows": 0}
        continue

    results[name] = {
        "rows": len(errors),
        "mae": float(np.abs(errors).mean()),
        "mse": float((errors ** 2).mean()),
        "rmse": float(np.sqrt((errors ** 2).mean())),
    }

model_dir = project / "models"
results_dir = project / "results"
model_dir.mkdir(exist_ok=True)
results_dir.mkdir(exist_ok=True)

np.savez(
    model_dir / "rbf_experiment.npz",
    centers=centers,
    scale=scale,
    weights=weights,
    temperature_offset=25.0,
)

with open(results_dir / "rbf_validation.json", "w", encoding="utf-8") as file:
    json.dump(results, file, indent=2)

print(json.dumps(results, indent=2))