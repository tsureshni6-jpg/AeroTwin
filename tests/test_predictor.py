from bridge.predictor import predict


def test_predict_returns_expected_keys():
    result = predict(1.0, 2.0, 10.0)
    assert "predicted" in result
    assert "unit" in result
    assert "is_demo" in result
    assert isinstance(result["predicted"], float)
    assert isinstance(result["unit"], str)
    assert result["is_demo"] is True
