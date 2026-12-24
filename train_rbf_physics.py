import argparse
import csv
import json
from pathlib import Path

import numpy as np
from scipy.linalg import solve
from scipy.spatial.distance import cdist
from threadpoolctl import threadpool_limits


def load_data(project, split):
    with (project / 'data' / f'pinn_{split}_data.csv').open(
        newline='', encoding='utf-8'
    ) as file:
        rows = list(csv.DictReader(file))
    x = np.array([[float(r[k]) for k in ('x_norm', 'y_norm', 't_norm')]
                  for r in rows])
    y = np.array([float(r['temperature']) for r in rows])
    return x, y


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--project', type=Path, default=Path.cwd())
    project = parser.parse_args().project.resolve()
    x, y = load_data(project, 'training')
    vx, vy = load_data(project, 'validation')

    rng = np.random.default_rng(42)
    hot = np.flatnonzero(y > 30)
    if len(hot) == 0:
        raise ValueError('No training rows above 30 for selecting RBF centers')
    centers = x[rng.choice(hot, min(250, len(hot)), replace=False)]
    scale = np.array([0.04, 0.04, 0.12])
    alpha = 0.01  # Provisional, in normalized coordinates.
    penalty = 1e-6  # Selected in a preliminary validation experiment.
    offset = 25.0

    def features(z):
        distance = cdist(z / scale, centers / scale, 'sqeuclidean')
        return np.column_stack([np.ones(len(z)), np.exp(-0.5 * distance)])

    points = np.vstack([rng.random((2048, 3)), x[rng.choice(hot, 2048)]])
    delta = points[:, None, :] - centers[None, :, :]
    phi = np.exp(-0.5 * ((delta / scale) ** 2).sum(2))
    dt = -delta[:, :, 2] / scale[2] ** 2 * phi
    dxx = (delta[:, :, 0] ** 2 / scale[0] ** 4 - 1 / scale[0] ** 2) * phi
    dyy = (delta[:, :, 1] ** 2 / scale[1] ** 4 - 1 / scale[1] ** 2) * phi
    residual_features = np.column_stack([np.zeros(len(points)), dt - alpha * (dxx + dyy)])

    with threadpool_limits(limits=1):
        a, b = features(x), features(vx)
        gram = a.T @ a + 0.01 * np.eye(a.shape[1])
        gram += penalty * len(x) / len(points) * (residual_features.T @ residual_features)
        weights = solve(gram, a.T @ (y - offset), assume_a='pos')
        predictions = offset + b @ weights

    results = {
        'experiment': 'RBF with provisional heat residual penalty',
        'alpha': alpha,
        'alpha_note': 'Unconfirmed; normalized coordinate software experiment',
        'temperature_unit': 'Unconfirmed',
        'physics_penalty_weight': penalty,
    }
    for name, mask in [('all', np.ones(len(vy), dtype=bool)),
                       ('above_50', vy > 50), ('above_75', vy > 75)]:
        errors = predictions[mask] - vy[mask]
        results[name] = {'rows': len(errors)}
        if len(errors):
            results[name].update(mae=float(np.abs(errors).mean()),
                                 rmse=float(np.sqrt((errors ** 2).mean())))

    (project / 'models').mkdir(exist_ok=True)
    (project / 'results').mkdir(exist_ok=True)
    np.savez(project / 'models' / 'rbf_physics_experiment.npz', centers=centers,
             scale=scale, weights=weights, temperature_offset=offset)
    with (project / 'results' / 'rbf_physics_validation.json').open('w', encoding='utf-8') as file:
        json.dump(results, file, indent=2)
    print(json.dumps(results, indent=2))


if __name__ == '__main__':
    main()
