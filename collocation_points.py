import torch
from derivatives import calculate_physics_loss

def generate_collocation_points(num_points=1000):
    # Normalized sample range: x, y, z, time each from 0 to 1
    points = torch.rand(num_points, 4)

    return points
    def collocation_physics_loss(model, thermal_diffusivity, num_points=1000):
    points = generate_collocation_points(num_points)

    return calculate_physics_loss(
        model=model,
        coordinates=points,
        thermal_diffusivity=thermal_diffusivity,
    )