"""Measure CPU inference latency for the simulation heat-basis adapter."""
import argparse
import json
import math
import platform
import statistics
import time
from pathlib import Path

import torch

from heat_basis_adapter import load_heat_basis, predict_monitoring_grid
from heat_basis_points import predict_heat_point, predict_heat_points


def measure(call, repeats, warmup):
    for _ in range(warmup):
        call()
    samples = []
    for _ in range(repeats):
        start = time.perf_counter_ns()
        call()
        samples.append((time.perf_counter_ns() - start) / 1_000_000)
    ordered = sorted(samples)
    return {
        'repeats': repeats,
        'median_ms': statistics.median(samples),
        'p95_ms': ordered[math.ceil(0.95 * repeats) - 1],
    }


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--project', type=Path, default=Path(__file__).resolve().parent)
    parser.add_argument('--output', type=Path)
    parser.add_argument('--repeats', type=int, default=100)
    parser.add_argument('--warmup', type=int, default=5)
    parser.add_argument('--batch-size', type=int, default=256)
    args = parser.parse_args()
    if args.repeats < 1 or args.warmup < 0 or args.batch_size < 1:
        parser.error('repeats and batch-size must be positive; warmup cannot be negative')
    project = args.project.resolve()
    torch.set_num_threads(1)
    checkpoint = project / 'results/heat_basis_experiment/heat_basis.pt'
    start = time.perf_counter_ns()
    model = load_heat_basis(checkpoint)
    load_ms = (time.perf_counter_ns() - start) / 1_000_000
    points = [[(i % 51) * 0.01, ((i // 51) % 51) * 0.01, (i % 11)]
              for i in range(args.batch_size)]
    report = {
        'scope': 'Local CPU simulation inference, including adapter overhead',
        'platform': platform.system(),
        'torch_version': str(torch.__version__),
        'torch_threads': torch.get_num_threads(),
        'warmup_calls_per_measurement': args.warmup,
        'model_load_ms': load_ms,
        'single_point': measure(lambda: predict_heat_point(model, 0.25, 0.25, 1),
                                args.repeats, args.warmup),
        'batch': {'points': len(points), **measure(
            lambda: predict_heat_points(model, points), args.repeats, args.warmup)},
        'grid': {'points': 2601, **measure(
            lambda: predict_monitoring_grid(model, 1), args.repeats, args.warmup)},
    }
    output = args.output or project / 'results/heat_basis_experiment/benchmark.json'
    output.parent.mkdir(parents=True, exist_ok=True)
    with output.open('w', encoding='utf-8') as file:
        json.dump(report, file, indent=2)
    print(json.dumps(report, indent=2))


if __name__ == '__main__':
    main()
