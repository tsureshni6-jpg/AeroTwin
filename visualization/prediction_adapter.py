import numpy as np


def demo_predictor(points, time):
    z = points[:, 2]
    height = (z - z.min()) / max(np.ptp(z), 1e-8)
    return 300 + 600 * height * (1 - np.exp(-time / 30))


def predict_temperature(points, time, predictor=None):
    points = np.asarray(points, dtype=float)

    if points.ndim != 2 or points.shape[1] != 3:
        raise ValueError("Expected coordinates with shape (N, 3)")

    if not np.isfinite(points).all():
        raise ValueError("Invalid coordinates")

    if not np.isfinite(time) or time < 0:
        raise ValueError("Invalid simulation time")

    model = predictor if predictor is not None else demo_predictor
    temperatures = np.asarray(model(points, time), dtype=float)

    if temperatures.shape not in [(len(points),), (len(points), 1)]:
        raise ValueError("Prediction count must match blade vertices")

    if not np.isfinite(temperatures).all():
        raise ValueError("Invalid predicted temperatures")

    return temperatures.reshape(-1)


if __name__ == "__main__":
    points = np.array([[0, 0, 0], [0, 0, 1], [0, 0, 3]])
    values = predict_temperature(points, 60)

    assert len(values) == len(points)
    assert np.isfinite(values).all()

    print("Prediction adapter test passed")
    print("Demo temperatures:", values)
