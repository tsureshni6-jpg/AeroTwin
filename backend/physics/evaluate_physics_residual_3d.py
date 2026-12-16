
import torch
import pandas as pd
from pathlib import Path
import sys

# Import PINN architecture
PINN_PATH = Path("../AeroTwin-sindhu-test").resolve()
sys.path.insert(0, str(PINN_PATH))

from pinn_model import PINN
from backend.physics.pinn_3d_data_loader import load_all_datasets


def evaluate_physics_residual():

    # Provisional value for software testing only
    ALPHA = 1e-4

    # Physical dimensions
    L_X = 0.5
    L_Y = 0.5
    L_Z = 0.2
    T_MAX = 10.0

    # Load test dataset
    (
        train_inputs, train_targets,
        val_inputs, val_targets,
        test_inputs, test_targets
    ) = load_all_datasets()

    # Load trained model
    model = PINN()

    model.load_state_dict(
        torch.load(
            "models/aerotwin_pinn_3d.pth",
            map_location="cpu"
        )
    )

    model.eval()

    # Enable automatic differentiation
    inputs = test_inputs.clone().detach().requires_grad_(True)

    # Predictions
    predictions = model(inputs)

    # First derivatives
    first_grad = torch.autograd.grad(
        predictions,
        inputs,
        grad_outputs=torch.ones_like(predictions),
        create_graph=True
    )[0]

    # Convert to physical coordinate derivatives
    dT_dx = first_grad[:, 0:1] / L_X
    dT_dy = first_grad[:, 1:2] / L_Y
    dT_dz = first_grad[:, 2:3] / L_Z
    dT_dt = first_grad[:, 3:4] / T_MAX

    # Second derivatives
    second_x = torch.autograd.grad(
        first_grad[:, 0:1],
        inputs,
        grad_outputs=torch.ones_like(predictions),
        create_graph=True
    )[0][:, 0:1] / (L_X ** 2)

    second_y = torch.autograd.grad(
        first_grad[:, 1:2],
        inputs,
        grad_outputs=torch.ones_like(predictions),
        create_graph=True
    )[0][:, 1:2] / (L_Y ** 2)

    second_z = torch.autograd.grad(
        first_grad[:, 2:3],
        inputs,
        grad_outputs=torch.ones_like(predictions),
        create_graph=True
    )[0][:, 2:3] / (L_Z ** 2)

    # Calculate physics residual
    laplacian = second_x + second_y + second_z

    residual = dT_dt - ALPHA * laplacian

    # Residual statistics
    mean_abs = torch.mean(torch.abs(residual)).item()

    rmse = torch.sqrt(torch.mean(residual ** 2)).item()

    max_abs = torch.max(torch.abs(residual)).item()

    print("\n===== PHYSICS RESIDUAL ANALYSIS =====")

    print("Number of test points:", len(inputs))
    print("Mean Absolute Residual:", mean_abs)
    print("Residual RMSE:", rmse)
    print("Maximum Absolute Residual:", max_abs)

    # Save residual results
    results = pd.DataFrame({
        "x_norm": inputs[:, 0].detach().numpy(),
        "y_norm": inputs[:, 1].detach().numpy(),
        "z_norm": inputs[:, 2].detach().numpy(),
        "time_norm": inputs[:, 3].detach().numpy(),
        "actual_temperature": test_targets.numpy().flatten(),
        "predicted_temperature": predictions.detach().numpy().flatten(),
        "physics_residual": residual.detach().numpy().flatten()
    })

    output_dir = Path("outputs")
    output_dir.mkdir(exist_ok=True)

    output_path = output_dir / "physics_residual_3d.csv"

    results.to_csv(output_path, index=False)

    print("\nResidual dataset saved:", output_path)


if __name__ == "__main__":
    evaluate_physics_residual()
