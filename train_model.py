import argparse
import csv
import json
from pathlib import Path

import torch
import torch.nn.functional as F

from collocation_points import collocation_physics_loss
from pinn_model import PINN


def load_data(path):
    with open(path, newline="", encoding="utf-8") as file:
        rows = list(csv.DictReader(file))

    inputs = torch.tensor(
        [
            [
                float(row["x_norm"]),
                float(row["y_norm"]),
                float(row["t_norm"]),
            ]
            for row in rows
        ],
        dtype=torch.float32,
    )
    temperatures = torch.tensor(
        [[float(row["temperature"])] for row in rows],
        dtype=torch.float32,
    )
    return inputs, temperatures


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--alpha", type=float, required=True)
    parser.add_argument("--epochs", type=int, default=300)
    args = parser.parse_args()

    project = Path(__file__).resolve().parent
    data = project / "data"

    train_x, train_y = load_data(data / "pinn_training_data.csv")
    val_x, val_y = load_data(data / "pinn_validation_data.csv")
    test_x, test_y = load_data(data / "pinn_test_data.csv")

    model = PINN()
    optimizer = torch.optim.Adam(model.parameters(), lr=0.001)

    best_val_loss = float("inf")
    best_weights = None

    for epoch in range(args.epochs):
        model.train()
        optimizer.zero_grad()

        data_loss = F.mse_loss(model(train_x), train_y)
        physics_loss = collocation_physics_loss(
            model,
            thermal_diffusivity=args.alpha,
            num_points=128,
        )
        loss = data_loss + physics_loss

        loss.backward()
        optimizer.step()

        model.eval()
        with torch.no_grad():
            val_loss = F.mse_loss(model(val_x), val_y).item()

        if val_loss < best_val_loss:
            best_val_loss = val_loss
            best_weights = {
                name: value.detach().clone()
                for name, value in model.state_dict().items()
            }

        if (epoch + 1) % 50 == 0:
            print(
                f"Epoch {epoch + 1}/{args.epochs} "
                f"train_loss={loss.item():.6f} "
                f"val_loss={val_loss:.6f}"
            )

    model.load_state_dict(best_weights)
    model.eval()

    with torch.no_grad():
        test_loss = F.mse_loss(model(test_x), test_y).item()

    model_dir = project / "models"
    results_dir = project / "results"
    model_dir.mkdir(exist_ok=True)
    results_dir.mkdir(exist_ok=True)

    torch.save(model.state_dict(), model_dir / "aerotwin_pinn_2d.pth")

    results = {
        "alpha_used": args.alpha,
        "alpha_note": "Provisional software-test value; physical value unconfirmed",
        "temperature_unit": "Unconfirmed in dataset",
        "best_validation_mse": best_val_loss,
        "test_mse": test_loss,
    }
    with open(results_dir / "pinn_2d_metrics.json", "w", encoding="utf-8") as file:
        json.dump(results, file, indent=2)

    print("Training finished.")
    print("Saved model: models/aerotwin_pinn_2d.pth")
    print("Saved metrics: results/pinn_2d_metrics.json")
    print(f"Test MSE: {test_loss:.6f}")


if __name__ == "__main__":
    main()