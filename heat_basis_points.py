"""Point predictions for the simulation heat-basis model.

Coordinates use the simulation grid's x/y values (0 to 0.5) and time in
seconds (0 to 10). The physical length and temperature units are unconfirmed.
Predictions between grid points use the model's trilinear interpolation.

Example:
    from heat_basis_adapter import load_heat_basis
    from heat_basis_points import predict_heat_point
    model = load_heat_basis()
    temperature = predict_heat_point(model, 0.25, 0.25, 1.0)
"""
import torch


def predict_heat_points(model, coordinates):
    """Return temperatures for rows of [x, y, time_seconds]."""
    points = torch.as_tensor(coordinates, dtype=torch.float64, device=model.basis.device)
    if points.numel() == 0:
        return []
    if points.ndim == 1:
        points = points.unsqueeze(0)
    if points.ndim != 2 or points.shape[1] != 3:
        raise ValueError('Expected rows of [x, y, time_seconds]')
    if not torch.isfinite(points).all():
        raise ValueError('Coordinates must be finite')
    limits = points.new_tensor([0.5, 0.5, 10.0])
    if ((points < 0) | (points > limits)).any():
        raise ValueError('Expected x/y in [0, 0.5] and time in [0, 10] seconds')
    model.eval()
    with torch.no_grad():
        return model(points / limits).flatten().cpu().tolist()


def predict_heat_point(model, x, y, time_seconds):
    """Return one temperature for a simulation coordinate."""
    return predict_heat_points(model, [[x, y, time_seconds]])[0]
