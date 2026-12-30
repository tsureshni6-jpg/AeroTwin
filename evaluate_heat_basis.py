"""Evaluate the heat-basis surrogate on the simulation splits.

Warning thresholds are the team's current demo values, not physical limits.
"""
import argparse
import csv
import json
from pathlib import Path

import torch

from heat_basis_adapter import load_heat_basis


def evaluate(model, path):
    with path.open(newline='', encoding='utf-8') as file:
        rows = list(csv.DictReader(file))
    if not rows:
        raise ValueError(f'Empty dataset: {path}')
    x = torch.tensor([[float(r[k]) for k in ('x_norm', 'y_norm', 't_norm')]
                      for r in rows], dtype=torch.float64)
    actual = torch.tensor([float(r['temperature']) for r in rows], dtype=torch.float64)
    with torch.no_grad():
        predicted = torch.cat([model(batch).flatten() for batch in x.split(1024)])
    error = predicted - actual

    def metrics(mask):
        e = error[mask]
        if not len(e):
            return {'rows': 0}
        mse = e.square().mean().item()
        return {'rows': len(e), 'mae': e.abs().mean().item(),
                'mse': mse, 'rmse': mse ** 0.5}

    thresholds = {}
    for name, threshold in (('warning', 70), ('critical', 90)):
        truth, forecast = actual >= threshold, predicted >= threshold
        thresholds[name] = {
            'threshold': threshold,
            'true_positive': int((truth & forecast).sum()),
            'false_positive': int((~truth & forecast).sum()),
            'false_negative': int((truth & ~forecast).sum()),
            'true_negative': int((~truth & ~forecast).sum()),
        }
    return {
        'all': metrics(torch.ones(len(actual), dtype=torch.bool)),
        'above_50': metrics(actual > 50),
        'above_75': metrics(actual > 75),
        'relative_l2': (error.norm() / actual.norm()).item() if actual.norm() else None,
        'prediction_min': predicted.min().item(),
        'prediction_max': predicted.max().item(),
        'demo_threshold_checks': thresholds,
    }


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--project', type=Path, default=Path(__file__).resolve().parent)
    parser.add_argument('--output', type=Path)
    args = parser.parse_args()
    project = args.project.resolve()
    torch.set_num_threads(1)
    checkpoint = project / 'results/heat_basis_experiment/heat_basis.pt'
    model = load_heat_basis(checkpoint)
    result = {
        'model': 'Heat basis surrogate',
        'scope': 'Simulation grid only; physical units and alpha unconfirmed',
        'threshold_note': 'Existing demo thresholds, not validated turbine limits',
        'splits': {split: evaluate(model, project / 'data' / f'pinn_{split}_data.csv')
                   for split in ('validation', 'test')},
    }
    output = args.output or project / 'results/heat_basis_experiment/evaluation.json'
    output.parent.mkdir(parents=True, exist_ok=True)
    with output.open('w', encoding='utf-8') as file:
        json.dump(result, file, indent=2)
    print(json.dumps(result, indent=2))


if __name__ == '__main__':
    main()
