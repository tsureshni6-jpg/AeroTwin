from bridge import limits


def test_load_limits_defaults_without_config(monkeypatch, tmp_path):
    monkeypatch.setattr(limits, "CONFIG_PATH", tmp_path / "missing_config.json")
    result = limits.load_limits()
    assert result["warning"] == 75
    assert result["critical"] == 90
