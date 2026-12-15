import torch


def heat_equation_loss(
    dT_dt,
    d2T_dx2,
    d2T_dy2,
    d2T_dz2,
    thermal_diffusivity,
):
    residual = dT_dt - thermal_diffusivity * (
        d2T_dx2 + d2T_dy2 + d2T_dz2
    )

    return torch.mean(residual**2)