"""Fit a heat-informed readout for the AeroTwin simulation grid.

The fixed features propagate 25 initial hot cells with the simulator's
finite-difference update. This is a constrained surrogate, not the MLP PINN.
"""
import argparse
import csv
import json
import math
from pathlib import Path

import torch
from torch import nn


class HeatBasisModel(nn.Module):
    def __init__(self):
        super().__init__()
        # Source simulation: 51x51 grid, fixed boundary 25, alpha=1e-4,
        # dx=dy=0.01, dt=0.1. These are simulation assumptions only.
        grid = torch.zeros((51, 51, 25), dtype=torch.float64)
        for k in range(25):
            grid[23 + k // 5, 23 + k % 5, k] = 1.0
        frames = [grid.clone()]
        r = 1e-4 * 0.1 / 0.01**2
        for step in range(1, 101):
            nxt = grid.clone()
            nxt[1:-1, 1:-1] = (
                grid[1:-1, 1:-1]
                + r * (grid[1:-1, 2:] + grid[1:-1, :-2]
                       + grid[2:, 1:-1] + grid[:-2, 1:-1]
                       - 4 * grid[1:-1, 1:-1])
            )
            grid = nxt
            if step % 10 == 0:
                frames.append(grid.clone())
        self.register_buffer('basis', torch.stack(frames), persistent=False)
        self.amplitudes = nn.Parameter(torch.zeros(25, dtype=torch.float64))

    def features(self, coords):
        coords = torch.as_tensor(coords, dtype=self.basis.dtype, device=self.basis.device)
        if coords.ndim != 2 or coords.shape[1] != 3:
            raise ValueError('Expected normalized rows [x, y, time]')
        if not torch.isfinite(coords).all() or ((coords < -1e-8) | (coords > 1 + 1e-8)).any():
            raise ValueError('Normalized coordinates must be finite and within [0, 1]')
        x, y, t = (coords.clamp(0, 1) * coords.new_tensor([50, 50, 10])).unbind(1)
        x0, y0, t0 = x.floor().long(), y.floor().long(), t.floor().long()
        x1, y1, t1 = (x0 + 1).clamp(max=50), (y0 + 1).clamp(max=50), (t0 + 1).clamp(max=10)
        fx, fy, ft = x - x0, y - y0, t - t0
        result = torch.zeros((len(coords), 25), dtype=coords.dtype, device=coords.device)
        for ti, wt in ((t0, 1-ft), (t1, ft)):
            for yi, wy in ((y0, 1-fy), (y1, fy)):
                for xi, wx in ((x0, 1-fx), (x1, fx)):
                    result = result + (wt * wy * wx)[:, None] * self.basis[ti, yi, xi]
        return result

    def forward(self, coords):
        return (25.0 + self.features(coords) @ self.amplitudes).unsqueeze(1)


def load_data(project, split):
    with (project / 'data' / f'pinn_{split}_data.csv').open(newline='', encoding='utf-8') as f:
        rows = list(csv.DictReader(f))
    x = torch.tensor([[float(r[k]) for k in ('x_norm', 'y_norm', 't_norm')]
                      for r in rows], dtype=torch.float64)
    y = torch.tensor([float(r['temperature']) for r in rows], dtype=torch.float64)
    return x, y


def evaluate(model, x, y):
    with torch.no_grad():
        pred = model(x).squeeze(1)
        error = pred - y
        out = {'rows': len(y), 'mae': error.abs().mean().item(),
               'rmse': error.square().mean().sqrt().item(),
               'relative_l2': (error.norm() / y.norm()).item(),
               'prediction_min': pred.min().item(), 'prediction_max': pred.max().item()}
        for threshold in (50, 75):
            mask = y > threshold
            out[f'above_{threshold}'] = {'rows': int(mask.sum())}
            if mask.any():
                out[f'above_{threshold}']['mae'] = error[mask].abs().mean().item()
        return out


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--project', type=Path, default=Path(__file__).resolve().parent)
    parser.add_argument('--output', type=Path)
    args = parser.parse_args()
    project = args.project.resolve()
    output = args.output or project / 'results' / 'heat_basis_experiment'
    output.mkdir(parents=True, exist_ok=True)
    torch.set_num_threads(1)
    model = HeatBasisModel()
    x, y = load_data(project, 'training')
    # Fit the linear readout using training rows only.
    with torch.no_grad():
        model.amplitudes.copy_(torch.linalg.lstsq(model.features(x), y - 25.0).solution)
    summary = {
        'model': 'Discrete heat basis with fitted linear readout',
        'scope': 'Simulation grid and fixed central 5x5 initial hot region',
        'alpha_simulation': 1e-4, 'alpha_normalized': 0.004,
        'temperature_unit': 'Unconfirmed physically',
        'training': 'Least squares on training split',
        'validation': evaluate(model, *load_data(project, 'validation')),
        'test': evaluate(model, *load_data(project, 'test')),
    }
    torch.save({'amplitudes': model.amplitudes.detach()}, output / 'heat_basis.pt')
    with (output / 'metrics.json').open('w', encoding='utf-8') as f:
        json.dump(summary, f, indent=2)
    print(json.dumps(summary, indent=2))


if __name__ == '__main__':
    main()
