import json
from pathlib import Path

DEFAULTS = {"warning": 75.0, "critical": 90.0}   # provisional values
CONFIG_PATH = Path(__file__).resolve().parent.parent / "config.json"

# Change these two names to match Sureshni's config.json keys
WARNING_KEY = "warning_threshold"
CRITICAL_KEY = "critical_threshold"


def load_limits() -> dict:
    try:
        with open(CONFIG_PATH, encoding="utf-8") as f:
            cfg = json.load(f)
        return {"warning": float(cfg[WARNING_KEY]),
                "critical": float(cfg[CRITICAL_KEY])}
    except Exception:
        return dict(DEFAULTS)