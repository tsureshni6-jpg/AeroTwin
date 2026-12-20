import torch

from physics_loss import heat_equation_loss


def calculate_temperature_derivatives(model, coordinates):
    coordinates = torch.as_tensor(
        coordinates, dtype=torch.float32
    ).clone().detach().requires_grad_(True)

    temperature = model(coordinates)

    first = torch.autograd.grad(
        temperature,
        coordinates,
        grad_outputs=torch.ones_like(temperature),
        create_graph=True,
    )[0]

    dT_dx = first[:, 0:1]
    dT_dy = first[:, 1:2]
    dT_dt = first[:, 2:3]

    d2T_dx2 = torch.autograd.grad(
        dT_dx,
        coordinates,
        grad_outputs=torch.ones_like(dT_dx),
        create_graph=True,
    )[0][:, 0:1]

    d2T_dy2 = torch.autograd.grad(
        dT_dy,
        coordinates,
        grad_outputs=torch.ones_like(dT_dy),
        create_graph=True,
    )[0][:, 1:2]

    return dT_dt, d2T_dx2, d2T_dy2


def calculate_physics_loss(model, coordinates, thermal_diffusivity):
    derivatives = calculate_temperature_derivatives(model, coordinates)

    return heat_equation_loss(
        derivatives[0],
        derivatives[1],
        derivatives[2],
        thermal_diffusivity,
    )