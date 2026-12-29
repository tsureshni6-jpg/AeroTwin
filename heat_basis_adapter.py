"""Adapter for the simulation-only heat basis model and monitoring records."""
from pathlib import Path

import torch

from train_heat_basis import HeatBasisModel


def load_heat_basis(checkpoint=None):
    if checkpoint is None:
        checkpoint = (Path(__file__).resolve().parent / 'results' /
                      'heat_basis_experiment' / 'heat_basis.pt')
    model = HeatBasisModel()
    state = torch.load(checkpoint, map_location='cpu', weights_only=True)
    model.load_state_dict(state)
    return model.eval()


def predict_monitoring_grid(model, time_seconds):
    """Return {time, x, y, temperature} records for the simulation grid."""
    time_seconds = float(time_seconds)
    if not 0 <= time_seconds <= 10:
        raise ValueError('Simulation time must be between 0 and 10 seconds')
    axis = torch.linspace(0, 1, 51, dtype=torch.float64)
    yy, xx = torch.meshgrid(axis, axis, indexing='ij')
    coords = torch.stack((xx.flatten(), yy.flatten(),
                          torch.full_like(xx.flatten(), time_seconds / 10)), dim=1)
    with torch.no_grad():
        values = model(coords).flatten().tolist()
    return [{'time': time_seconds, 'x': (i % 51) * 0.01,
             'y': (i // 51) * 0.01, 'temperature': value}
            for i, value in enumerate(values)]
