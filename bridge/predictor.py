"""predictor.py - the ONLY file the app uses to get a temperature prediction.

Uses Sindhu's trained 2D PINN checkpoint (models/aerotwin_pinn_2d.pth) through her
prediction.predict_temperature(model, x, y, time). If PyTorch, the checkpoint or her files are
missing, it falls back to a clearly labelled demo formula so the app keeps working.

Inputs (raw units, as Sindhu described): x and y in 0-0.5, time in 0-10 seconds.
They are normalised for the model: x_norm = 2*x, y_norm = 2*y, t_norm = time/10.
The checkpoint is NOT validated for production and the temperature unit is unconfirmed.
"""
import math
import threading
from pathlib import Path

UNIT = "C"            # to be confirmed with the team (Celsius or Kelvin)
USE_MODEL = True      # set False to use the demo formula only

BASE = Path(__file__).resolve().parent.parent
MODEL_PATH = BASE / "models" / "aerotwin_pinn_2d.pth"

X_RANGE = (0.0, 0.5)
Y_RANGE = (0.0, 0.5)
T_RANGE = (0.0, 10.0)   # seconds

_lock = threading.Lock()
_state = {"tried": False, "model": None, "fn": None, "error": None}


def _build_model(checkpoint):
    """Rebuild the network from the checkpoint (a state dict, a wrapped state dict or a model)."""
    import torch
    from torch import nn

    if isinstance(checkpoint, nn.Module):
        return checkpoint

    state = checkpoint
    if isinstance(checkpoint, dict):
        for key in ("model_state_dict", "state_dict", "model"):
            if isinstance(checkpoint.get(key), dict):
                state = checkpoint[key]
                break

    # 1) Try Sindhu's own class first
    try:
        from pinn_model import PINN
        model = PINN()
        model.load_state_dict(state)
        return model
    except Exception:
        pass

    # 2) Otherwise rebuild a tanh MLP from the layer shapes in the checkpoint
    layers = []
    for key, weight in state.items():
        if key.endswith(".weight") and getattr(weight, "ndim", 0) == 2:
            bias = state.get(key[: -len("weight")] + "bias")
            layers.append((weight, bias))
    if not layers:
        raise ValueError("no linear layers found in the checkpoint")
    if layers[0][0].shape[1] != 3:
        raise ValueError(
            f"the checkpoint expects {layers[0][0].shape[1]} inputs, the app sends 3 (x, y, time)")
    if layers[-1][0].shape[0] != 1:
        raise ValueError("the checkpoint must give exactly one output (temperature)")

    modules = []
    for i, (weight, bias) in enumerate(layers):
        linear = nn.Linear(weight.shape[1], weight.shape[0], bias=bias is not None)
        with torch.no_grad():
            linear.weight.copy_(weight)
            if bias is not None:
                linear.bias.copy_(bias)
        modules.append(linear)
        if i < len(layers) - 1:
            modules.append(nn.Tanh())
    return nn.Sequential(*modules)


def _load():
    import torch
    try:
        checkpoint = torch.load(MODEL_PATH, map_location="cpu", weights_only=True)
    except Exception:
        # older style checkpoint with a pickled object; only do this for a file from a teammate
        checkpoint = torch.load(MODEL_PATH, map_location="cpu", weights_only=False)
    model = _build_model(checkpoint)
    model.eval()
    from prediction import predict_temperature   # Sindhu's function
    return model, predict_temperature


def _get_model():
    """Load once (thread safe). Returns (model, function) or None, remembering why."""
    with _lock:
        if not _state["tried"]:
            _state["tried"] = True
            try:
                _state["model"], _state["fn"] = _load()
            except Exception as error:
                _state["error"] = f"{type(error).__name__}: {error}"
        if _state["model"] is None:
            return None
        return _state["model"], _state["fn"]


def model_status():
    """'model' if the PINN is loaded, otherwise the reason it is not (for logs and the UI)."""
    if not USE_MODEL:
        return "demo (USE_MODEL is False)"
    loaded = _get_model()
    return "model" if loaded else (_state["error"] or "model not available")


def _check(value, name, limits, unit=""):
    if not isinstance(value, (int, float)) or not math.isfinite(value):
        raise ValueError(f"{name} must be a number")
    low, high = limits
    if not (low <= value <= high):
        raise ValueError(f"{name} must be between {low} and {high}{unit}")


def predict(x: float, y: float, time_s: float) -> dict:
    """x, y in 0-0.5; time_s in 0-10 seconds. Returns a dict for the Prediction page."""
    x, y, time_s = float(x), float(y), float(time_s)
    _check(x, "x", X_RANGE)
    _check(y, "y", Y_RANGE)
    _check(time_s, "time", T_RANGE, " s")

    note = ""
    if USE_MODEL:
        loaded = _get_model()
        if loaded is not None:
            model, predict_temperature = loaded
            value = float(predict_temperature(model, 2.0 * x, 2.0 * y, time_s / 10.0))
            return {"predicted": round(value, 2), "unit": UNIT, "is_demo": False,
                    "validated": False, "source": "PINN 2D checkpoint (not validated)",
                    "note": ""}
        note = "Model not available, showing demo values: " + (_state["error"] or "unknown reason")

    base = 60 + 20 * x + 10 * y
    return {"predicted": round(base + time_s * 0.8, 2), "unit": UNIT, "is_demo": True,
            "validated": False, "source": "Demo formula", "note": note}

def predict_curve(x: float, y: float, points: int = 21) -> dict:
    """Predicted temperature at `points` times between 0 and 10 s for one position (x, y)."""
    x, y = float(x), float(y)
    _check(x, "x", X_RANGE)
    _check(y, "y", Y_RANGE)
    points = max(2, min(int(points), 101))
    span = T_RANGE[1] - T_RANGE[0]
    times = [round(T_RANGE[0] + i * span / (points - 1), 3) for i in range(points)]

    note = ""
    if USE_MODEL:
        loaded = _get_model()
        if loaded is not None:
            model, _ = loaded
            from prediction import predict_temperatures   # Sindhu's batch function
            rows = [[2.0 * x, 2.0 * y, t / 10.0] for t in times]
            values = [round(float(v), 2) for v in predict_temperatures(model, rows)]
            return {"times": times, "values": values, "unit": UNIT, "is_demo": False,
                    "validated": False, "source": "PINN 2D checkpoint (not validated)",
                    "note": ""}
        note = "Model not available, showing demo values: " + (_state["error"] or "unknown reason")

    values = [round(60 + 20 * x + 10 * y + t * 0.8, 2) for t in times]
    return {"times": times, "values": values, "unit": UNIT, "is_demo": True,
            "validated": False, "source": "Demo formula", "note": note}

