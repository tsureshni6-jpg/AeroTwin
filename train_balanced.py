import csv
import json
from pathlib import Path

import torch
import torch.nn.functional as F

from collocation_points import collocation_physics_loss
from pinn_model import PINN


project = Path(__file__).resolve().parent
data_dir = project / "data"


def load_data(filename):
    with open(data_dir / filename, newline="", encoding="utf-8") as file:
        rows = list(csv.DictReader(file))

    x = torch.tensor(
        [[float(r["x_norm"]), float(r["y_norm"]), float(r["t_norm"])]
         for r in rows],
        dtype=torch.float32,
    )
    y = torch.tensor(
        [[float(r["temperature"])] for r in rows],
        dtype=torch.float32,
    )
    return x, y


train_x, train_y = load_data("pinn_training_data.csv")
val_x, val_y = load_data("pinn_validation_data.csv")

# Oversample hotter temperature ranges during training.
bins = torch.where(
    train_y[:, 0] <= 30,
    0,
    torch.where(train_y[:, 0] <= 50, 1,
                torch.where(train_y[:, 0] <= 75, 2, 3)),
)
counts = torch.bincount(bins, minlength=4).float()
weights = 1.0 / torch.sqrt(counts[bins])

model = PINN()
optimizer = torch.optim.Adam(model.parameters(), lr=0.001)
best_val_mse = float("inf")
best_weights = None
epochs = 1000
alpha = 0.01  # Provisional software-test value only.

for epoch in range(epochs):
    # Resample a training set with more representation from hotter bins.
    sample_ids = torch.multinomial(
        weights, num_samples=len(train_y), replacement=True
    )
    sampled_x = train_x[sample_ids]
    sampled_y = train_y[sample_ids]

    model.train()
    optimizer.zero_grad()
    data_loss = F.mse_loss(model(sampled_x), sampled_y)
    physics_loss = collocation_physics_loss(
        model, thermal_diffusivity=alpha, num_points=128
    )
    loss = data_loss + 0.001 * physics_loss
    loss.backward()
    optimizer.step()

    model.eval()
    with torch.no_grad():
        val_mse = F.mse_loss(model(val_x), val_y).item()

    if val_mse < best_val_mse:
        best_val_mse = val_mse
        best_weights = {
            name: value.detach().clone()
            for name, value in model.state_dict().items()
        }

    if (epoch + 1) % 100 == 0:
        print(f"Epoch {epoch + 1}/{epochs} validation MSE={val_mse:.6f}")

model.load_state_dict(best_weights)
model.eval()

with torch.no_grad():
    val_predictions = model(val_x).squeeze(1)

results = {"validation_rows": len(val_y), "best_validation_mse": best_val_mse}

for label, mask in [
    ("all", torch.ones(len(val_y), dtype=torch.bool)),
    ("above_30", val_y[:, 0] > 30),
    ("above_50", val_y[:, 0] > 50),
    ("above_75", val_y[:, 0] > 75),
]:
    actual = val_y[:, 0][mask]
    predicted = val_predictions[mask]
    errors = predicted - actual
    mse = torch.mean(errors ** 2).item()

    results[label] = {
        "rows": len(actual),
        "mae": torch.mean(torch.abs(errors)).item(),
        "mse": mse,
        "rmse": mse ** 0.5,
        "actual_min": actual.min().item() if len(actual) else None,
        "actual_max": actual.max().item() if len(actual) else None,
        "predicted_min": predicted.min().item() if len(predicted) else None,
        "predicted_max": predicted.max().item() if len(predicted) else None,
    }

model_dir = project / "models"
results_dir = project / "results"
model_dir.mkdir(exist_ok=True)
results_dir.mkdir(exist_ok=True)

torch.save(
    model.state_dict(),
    model_dir / "aerotwin_pinn_2d_balanced_experiment.pth",
)
with open(results_dir / "pinn_2d_balanced_validation.json", "w") as file:
    json.dump(results, file, indent=2)

print("Saved separate experimental checkpoint.")
print(json.dumps(results, indent=2))
