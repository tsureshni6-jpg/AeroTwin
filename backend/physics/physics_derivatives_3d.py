
import torch
from pathlib import Path
import sys

# Import Sindhu's PINN model
PINN_PATH = Path("../AeroTwin-sindhu-test").resolve()
sys.path.insert(0, str(PINN_PATH))

from pinn_model import PINN

# Load trained model
model = PINN()

model_path = Path("models/aerotwin_pinn_3d.pth")
model.load_state_dict(torch.load(model_path, map_location="cpu"))
model.eval()

# Sample normalized input: x, y, z, time
inputs = torch.tensor(
    [[0.5, 0.5, 0.5, 0.5]],
    dtype=torch.float32,
    requires_grad=True
)

# Predict temperature
temperature = model(inputs)

# First-order derivatives
gradients = torch.autograd.grad(
    temperature,
    inputs,
    grad_outputs=torch.ones_like(temperature),
    create_graph=True
)[0]

dT_dx = gradients[:, 0:1]
dT_dy = gradients[:, 1:2]
dT_dz = gradients[:, 2:3]
dT_dt = gradients[:, 3:4]

# Second-order spatial derivatives
d2T_dx2 = torch.autograd.grad(
    dT_dx, inputs,
    grad_outputs=torch.ones_like(dT_dx),
    create_graph=True
)[0][:, 0:1]

d2T_dy2 = torch.autograd.grad(
    dT_dy, inputs,
    grad_outputs=torch.ones_like(dT_dy),
    create_graph=True
)[0][:, 1:2]

d2T_dz2 = torch.autograd.grad(
    dT_dz, inputs,
    grad_outputs=torch.ones_like(dT_dz),
    create_graph=True
)[0][:, 2:3]

print("\n===== 3D PHYSICS DERIVATIVES =====")

print("Predicted Temperature:", temperature.item())
print("dT/dx:", dT_dx.item())
print("dT/dy:", dT_dy.item())
print("dT/dz:", dT_dz.item())
print("dT/dt:", dT_dt.item())

print("\nSecond-order derivatives:")
print("d²T/dx²:", d2T_dx2.item())
print("d²T/dy²:", d2T_dy2.item())
print("d²T/dz²:", d2T_dz2.item())

print("\nDerivative calculation completed successfully!")
