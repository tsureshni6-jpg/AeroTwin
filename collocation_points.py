import torch

from derivatives import calculate_physics_loss


def generate_collocation_points(num_points=1000):
    # Normalized input columns: x, y, time
    return torch.rand(num_points, 3)


def collocation_physics_loss(
    model,
    thermal_diffusivity,
    num_points=1000,
):
    points = generate_collocation_points(num_points)

    return calculate_physics_loss(
        model,
        points,
        thermal_diffusivity,
    )