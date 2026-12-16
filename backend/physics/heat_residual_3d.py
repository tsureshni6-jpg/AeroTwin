
import torch
from pathlib import Path
import sys

# Import PINN model
PINN_PATH = Path("../AeroTwin-sindhu-test").resolve()
sys.path.insert(0, str(PINN_PATH))

from pinn_model import PINN

# Load trained model
model = PINN()

model_path = Path("models/aerotwin_pinn_3d.pth")
model.load_state_dict(torch.load(model_path, map_location="cpu"))
model.eval()

# Provisional thermal diffusivity for a software test only
ALPHA = 1e-4

# Physical coordinate dimensions
L_X = 0.5
L_Y = 0.5
L_Z = 0.2
T_MAX = 10.0

# Normalized sample input
inputs = torch.tensor(
    [[0.5, 0.5, 0.5, 0.5]],
    dtype=torch.float32,
    requires_grad=True
)

# Predict temperature
temperature = model(inputs)

# First derivatives with respect to normalized coordinates
first_grad = torch.autograd.grad(
    temperature,
    inputs,
    grad_outputs=torch.ones_like(temperature),
    create_graph=True
)[0]

# Convert first derivatives to physical coordinates
dT_dx = first_grad[:, 0:1] / L_X
dT_dy = first_grad[:, 1:2] / L_Y
dT_dz = first_grad[:, 2:3] / L_Z
dT_dt = first_grad[:, 3:4] / T_MAX

# Calculate second derivatives
second_x = torch.autograd.grad(
    first_grad[:, 0:1], inputs,
    grad_outputs=torch.ones_like(temperature),
    create_graph=True
)[0][:, 0:1] / (L_X ** 2)

second_y = torch.autograd.grad(
    first_grad[:, 1:2], inputs,
    grad_outputs=torch.ones_like(temperature),
    create_graph=True
)[0][:, 1:2] / (L_Y ** 2)

second_z = torch.autograd.grad(
    first_grad[:, 2:3], inputs,
    grad_outputs=torch.ones_like(temperature),
    create_graph=True
)[0][:, 2:3] / (L_Z ** 2)

# 3D heat equation residual
residual = dT_dt - ALPHA * (
    second_x + second_y + second_z
)

print("\n===== 3D HEAT EQUATION RESIDUAL =====")
print("Predicted Temperature:", temperature.item())
print("Time Derivative:", dT_dt.item())
print("Spatial Laplacian:", (second_x + second_y + second_z).item())
print("Thermal Diffusivity (provisional):", ALPHA)
print("Physics Residual:", residual.item())
print("Residual Squared:", residual.item() ** 2)
