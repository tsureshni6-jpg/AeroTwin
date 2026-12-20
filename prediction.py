import torch


def predict_temperatures(model, coordinates):
    inputs = torch.as_tensor(coordinates, dtype=torch.float32)

    if inputs.ndim == 1:
        inputs = inputs.unsqueeze(0)

    if inputs.ndim != 2 or inputs.shape[1] != 3:
        raise ValueError(
            "coordinates must contain rows of [x, y, time]"
        )

    model.eval()

    with torch.no_grad():
        temperatures = model(inputs).squeeze(-1)

    return temperatures.cpu().tolist()


def predict_temperature(model, x, y, time):
    return predict_temperatures(model, [[x, y, time]])[0]