import json
from pathlib import Path

MODEL_INFO_PATH = Path(__file__).resolve().parent.parent / "data" / "model_info.json"

DEFAULTS = {
    "model_name": "2D transient heat PINN",
    "architecture": "3-32-32-1",
    "activation": "Tanh",
    "checkpoint_file": "aerotwin_pinn_2d.pth",
    "status": "NOT VALIDATED",
    "validated": False,
    "unit": "C",
    "unit_note": "provisional, to be confirmed",
    "optimizer": "Adam",
    "learning_rate": 0.001,
    "collocation_points_per_epoch": 128,
    "dataset": {
        "temperature_min": 25,
        "temperature_max": 100,
        "x_min": 0,
        "x_max": 0.5,
        "y_min": 0,
        "y_max": 0.5,
        "t_min": 0,
        "t_max": 10,
        "t_unit": "s",
    },
    "pushed_checkpoint": {
        "name": "aerotwin_pinn_2d.pth",
        "label": "Pushed checkpoint",
        "test_mse": 171.437,
        "test_rmse": 13.093,
        "relative_l2": 0.5023,
    },
    "extra_run": {
        "name": "extra_run_300ep (experiment)",
        "label": "Experiment",
        "is_experiment": True,
        "epochs": 300,
        "final_train_loss": 167.212,
        "test_rmse": 12.979,
        "relative_l2": 0.4979,
    },
}


def load_model_info() -> dict:
    try:
        with open(MODEL_INFO_PATH, encoding="utf-8") as f:
            data = json.load(f)
        if not isinstance(data, dict):
            return dict(DEFAULTS)
        merged = dict(DEFAULTS)
        for key, value in data.items():
            if isinstance(value, dict) and isinstance(merged.get(key), dict):
                sub = dict(merged[key])
                sub.update(value)
                merged[key] = sub
            else:
                merged[key] = value
        return merged
    except Exception:
        return dict(DEFAULTS)
