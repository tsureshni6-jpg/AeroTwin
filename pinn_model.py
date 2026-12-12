import torch
import torch.nn as nn


class PINN(nn.Module):
    def __init__(self):
        super().__init__()

        # Inputs: x, y, z, time. Output: predicted temperature.
        self.network = nn.Sequential(
            nn.Linear(4, 32),
            nn.Tanh(),
            nn.Linear(32, 32),
            nn.Tanh(),
            nn.Linear(32, 1),
        )

    def forward(self, inputs):
        return self.network(inputs)


if __name__ == "__main__":
    model = PINN()

    # One sample: x, y, z, time
    sample = torch.tensor([[0.1, 0.2, 0.3, 0.0]])
    predicted_temperature = model(sample)

    print("Predicted temperature:", predicted_temperature.item())