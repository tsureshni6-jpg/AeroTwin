import pytest

from bridge.predictor import predict
from bridge.predictor import predict_curve


def test_predict_curve_shape():
    r = predict_curve(0.25, 0.25, points=11)
    assert len(r["times"]) == 11 and len(r["values"]) == 11
    assert r["times"][0] == 0 and r["times"][-1] == 10


def test_predict_curve_rejects_out_of_range():
    with pytest.raises(ValueError):
        predict_curve(0.9, 0.1)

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

def test_predict_curve_shape():
    r = predict_curve(0.25, 0.25, points=11)
    assert len(r["times"]) == 11 and len(r["values"]) == 11
    assert r["times"][0] == 0 and r["times"][-1] == 10


def test_predict_curve_rejects_out_of_range():
    with pytest.raises(ValueError):
        predict_curve(0.9, 0.1)