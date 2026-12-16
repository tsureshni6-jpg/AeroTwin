import torch
from physics_loss import heat_equation_loss

def calculate_temperature_derivatives(model, coordinates):
    coordinates = coordinates.clone().detach().requires_grad_(True)

    temperature = model(coordinates)

    first_derivatives = torch.autograd.grad(
        outputs=temperature,
        inputs=coordinates,
        grad_outputs=torch.ones_like(temperature),
        create_graph=True,
    )[0]

    dT_dx = first_derivatives[:, 0:1]
    dT_dy = first_derivatives[:, 1:2]
    dT_dz = first_derivatives[:, 2:3]
    dT_dt = first_derivatives[:, 3:4]

    d2T_dx2 = torch.autograd.grad(
        dT_dx, coordinates, torch.ones_like(dT_dx), create_graph=True
    )[0][:, 0:1]

    d2T_dy2 = torch.autograd.grad(
        dT_dy, coordinates, torch.ones_like(dT_dy), create_graph=True
    )[0][:, 1:2]

    d2T_dz2 = torch.autograd.grad(
        dT_dz, coordinates, torch.ones_like(dT_dz), create_graph=True
    )[0][:, 2:3]

    return dT_dt, d2T_dx2, d2T_dy2, d2T_dz2
    def calculate_physics_loss(model, coordinates, thermal_diffusivity):
    dT_dt, d2T_dx2, d2T_dy2, d2T_dz2 = (
        calculate_temperature_derivatives(model, coordinates)
    )

    return heat_equation_loss(
        dT_dt,
        d2T_dx2,
        d2T_dy2,
        d2T_dz2,
        thermal_diffusivity,
    )