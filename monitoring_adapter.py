import json
from pathlib import Path

from monitor import evaluate
CONFIG_PATH = Path(__file__).resolve().parent / "config.json"


def load_config():
    with open(CONFIG_PATH, "r", encoding="utf-8") as file:
        return json.load(file)


def monitor_temperature(temperature_grid, time_value, previous_state=None):
    config = load_config()

    result, new_state = evaluate(
        temperature_grid,
        time_value,
        config,
        previous_state
    )

    return result, new_state