import json
from pathlib import Path


def load_config(path="config.json"):

    config_path = Path(path)

    if not config_path.exists():
        raise FileNotFoundError(
            f"Configuration file not found: {config_path}"
        )

    with config_path.open("r", encoding="utf-8") as file:
        cfg = json.load(file)

    required_keys = {
        "temperature_unit",
        "warning_threshold",
        "critical_threshold",
        "risk_weights",
        "alert_csv_path"
    }

    missing_keys = required_keys - cfg.keys()

    if missing_keys:
        raise ValueError(
            f"Missing configuration keys: {missing_keys}"
        )

    if cfg["temperature_unit"] not in ("C", "K"):
        raise ValueError("Temperature unit must be C or K.")

    if cfg["warning_threshold"] >= cfg["critical_threshold"]:
        raise ValueError(
            "Warning threshold must be less than critical threshold."
        )

    weights = cfg["risk_weights"]

    if set(weights) != {"temperature", "rise_rate", "hotspot"}:
        raise ValueError("Invalid risk weight keys.")

    if any(value < 0 for value in weights.values()):
        raise ValueError("Risk weights cannot be negative.")

    if abs(sum(weights.values()) - 1.0) > 1e-6:
        raise ValueError("Risk weights must sum to 1.")

    return cfg


if __name__ == "__main__":
    configuration = load_config()
    print("===== AEROTWIN CONFIGURATION =====")
    print(json.dumps(configuration, indent=4))
    print("\nConfiguration validation successful!")
