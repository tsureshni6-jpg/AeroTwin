import pytest

from bridge.predictor import predict


def test_predict_returns_expected_keys():
    result = predict(0.25, 0.25, 5.0)
    for key in ("predicted", "unit", "is_demo", "validated", "source", "note"):
        assert key in result
    assert isinstance(result["predicted"], float)
    assert isinstance(result["is_demo"], bool)


@pytest.mark.parametrize("args", [(0.6, 0.1, 1.0), (0.1, 0.6, 1.0), (0.1, 0.1, 11.0), (-0.1, 0.1, 1.0)])
def test_predict_rejects_out_of_range(args):
    with pytest.raises(ValueError):
        predict(*args)