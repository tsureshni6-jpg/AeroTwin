import torch
from pinn_model import PINN


def predict_temperature(model, x, y, z, time):
    model.eval()

    inputs = torch.tensor(
        [[x, y, z, time]],
        dtype=torch.float32,
    )

    with torch.no_grad():
        temperature = model(inputs)

    return temperature.item()


if __name__ == "__main__":
    model = PINN()

    result = predict_temperature(
        model=model,
        x=0.1,
        y=0.2,
        z=0.3,
        time=0.0,
    )

    print("Predicted temperature:", result)