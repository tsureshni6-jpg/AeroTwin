"""bridge/model_info.py - exposes data/model_info.json to QML as a QObject property map."""
import json
from pathlib import Path

from PySide6.QtCore import Property, QObject

MODEL_INFO_PATH = Path(__file__).resolve().parent.parent / "data" / "model_info.json"

DEFAULTS = {
    "model_name": "2D transient heat PINN",
    "architecture": "Not available",
    "inputs": "Not available",
    "checkpoint_file": "Not available",
    "optimizer": "Not available",
    "collocation_points": "Not available",
    "dataset_temperature_range": "Not available",
    "temperature_unit": "Not confirmed",
    "status": "NOT VALIDATED",
    "status_note": "Model metadata file (data/model_info.json) is missing or could not be read.",
    "pushed_checkpoint": {
        "label": "Pushed checkpoint",
        "epochs": "Not recorded",
        "test_mse": None,
        "test_rmse": None,
        "relative_l2": None,
        "prediction_range_on_test_set": "Not available",
    },
    "experiment_run": {
        "label": "Experiment run",
        "epochs": "Not recorded",
        "final_training_loss": None,
        "test_rmse": None,
        "relative_l2": None,
    },
    "physics_residual": "Not available",
    "boundary_error": "Not available",
}


def load_model_info() -> dict:
    """Read data/model_info.json (UTF-8) with safe fallback to DEFAULTS."""
    merged = {
        k: (dict(v) if isinstance(v, dict) else v)
        for k, v in DEFAULTS.items()
    }
    try:
        with open(MODEL_INFO_PATH, encoding="utf-8") as f:
            data = json.load(f)
        if not isinstance(data, dict):
            return merged
        for key, value in data.items():
            if isinstance(value, dict) and isinstance(merged.get(key), dict):
                sub = dict(merged[key])
                sub.update(value)
                merged[key] = sub
            else:
                merged[key] = value
        return merged
    except Exception:
        return merged


class ModelInfo(QObject):
    """QObject wrapper exposing data/model_info.json as a QVariantMap to QML."""

    def __init__(self, parent=None):
        super().__init__(parent)
        self._data = load_model_info()

    @Property("QVariantMap", constant=True)
    def data(self):
        return self._data
