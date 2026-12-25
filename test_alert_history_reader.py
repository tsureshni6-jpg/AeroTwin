import csv
import pytest

from alert_history_reader import load_alert_history


def test_load_alert_history(tmp_path, monkeypatch):

    csv_file = tmp_path / "alerts.csv"

    rows = [
        {
            "time": "1.0",
            "alert_level": "WARNING",
            "max_temp": "750.0",
            "mean_temp": "700.0",
            "trend": "rising",
            "rise_rate": "5.0",
            "risk_score": "0.65",
            "risk_level": "HIGH",
            "message": "WARNING: 750.0 C"
        }
    ]

    with csv_file.open("w", newline="", encoding="utf-8") as file:

        writer = csv.DictWriter(
            file,
            fieldnames=rows[0].keys()
        )

        writer.writeheader()
        writer.writerows(rows)

    import alert_history_reader

    monkeypatch.setattr(
        alert_history_reader,
        "load_config",
        lambda: {"alert_csv_path": str(csv_file)}
    )

    history = load_alert_history()

    assert len(history) == 1
    assert history[0]["alert_level"] == "WARNING"
    assert history[0]["max_temp"] == "750.0"


def test_missing_alert_file(tmp_path, monkeypatch):

    import alert_history_reader

    missing_file = tmp_path / "missing.csv"

    monkeypatch.setattr(
        alert_history_reader,
        "load_config",
        lambda: {"alert_csv_path": str(missing_file)}
    )

    assert load_alert_history() == []


def test_invalid_csv_format(tmp_path, monkeypatch):

    import alert_history_reader

    csv_file = tmp_path / "invalid.csv"
    csv_file.write_text(
        "time,temperature\n1,80\n",
        encoding="utf-8"
    )

    monkeypatch.setattr(
        alert_history_reader,
        "load_config",
        lambda: {"alert_csv_path": str(csv_file)}
    )

    with pytest.raises(ValueError):
        load_alert_history()