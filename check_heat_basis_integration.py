"""Check the adapter against the team's warning logic on simulation data."""
import argparse
import contextlib
import csv
import importlib.util
import io
import json
import subprocess
from pathlib import Path

import torch

from heat_basis_adapter import load_heat_basis, predict_monitoring_grid


def load_backend_module(project, name):
    path = project / 'backend' / 'physics' / f'{name}.py'
    if path.is_file():
        spec = importlib.util.spec_from_file_location(f'team_{name}', path)
        module = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(module)
        return vars(module), 'local backend'
    source = subprocess.check_output(
        ['git', 'show', f'origin/sureshni:backend/physics/{name}.py'],
        cwd=project, text=True, encoding='utf-8')
    namespace = {}
    exec(compile(source, f'{name}.py', 'exec'), namespace)
    return namespace, 'origin/sureshni backend'


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--project', type=Path, default=Path(__file__).resolve().parent)
    parser.add_argument('--output', type=Path)
    args = parser.parse_args()
    project = args.project.resolve()
    torch.set_num_threads(1)
    warning_module, backend = load_backend_module(project, 'early_warning')
    hotspot_module, _ = load_backend_module(project, 'hotspot_detection')
    warning = warning_module['EarlyWarningSystem'](warning_threshold=70, critical_threshold=90)
    model = load_heat_basis(project / 'results/heat_basis_experiment/heat_basis.pt')

    observed = {}
    for split in ('training', 'validation', 'test'):
        with (project / 'data' / f'pinn_{split}_data.csv').open(
            newline='', encoding='utf-8'
        ) as f:
            for row in csv.DictReader(f):
                key = (float(row['t']), round(float(row['x']), 4), round(float(row['y']), 4))
                observed[key] = float(row['temperature'])

    checks = []
    for time in (0, 1, 5, 10):
        records = predict_monitoring_grid(model, time)
        expected = [observed[(float(time), round(r['x'], 4), round(r['y'], 4))]
                    for r in records]
        predicted_max = max(r['temperature'] for r in records)
        actual_max = max(expected)
        with contextlib.redirect_stdout(io.StringIO()):
            predicted_status = warning.check_temperature(predicted_max)
            actual_status = warning.check_temperature(actual_max)
        buffer = io.StringIO()
        with contextlib.redirect_stdout(buffer):
            hotspot_module['detect_hotspots'](records, selected_time=time,
                                              warning_threshold=70, critical_threshold=90)
        hotspot_status = next(line.split(':', 1)[1].strip()
                              for line in buffer.getvalue().splitlines()
                              if 'Overall Status' in line)
        checks.append({'time_seconds': time, 'grid_rows': len(records),
                       'predicted_max': predicted_max, 'reference_max': actual_max,
                       'predicted_status': predicted_status, 'reference_status': actual_status,
                       'hotspot_status': hotspot_status,
                       'status_matches': predicted_status == actual_status == hotspot_status})

    result = {
        'backend': backend,
        'scope': 'Simulation adapter check only; thresholds 70/90 are existing demo values',
        'physical_validation': 'Pending authoritative material and unit specifications',
        'simulation_assumptions': {'alpha': 0.0001, 'normalized_alpha': 0.004,
                                  'dx': 0.01, 'dy': 0.01, 'dt_seconds': 0.1,
                                  'boundary': 'fixed 25',
                                  'initial': 'central 5x5 at 100, background 25',
                                  'temperature_unit': 'physically unconfirmed'},
        'checks': checks,
    }
    out = args.output or project / 'results/heat_basis_experiment/integration_check.json'
    out.parent.mkdir(parents=True, exist_ok=True)
    with out.open('w', encoding='utf-8') as f:
        json.dump(result, f, indent=2)
    print(json.dumps(result, indent=2))
    if not all(c['status_matches'] for c in checks):
        raise SystemExit('Warning status mismatch')


if __name__ == '__main__':
    main()
