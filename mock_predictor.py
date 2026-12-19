import numpy as np


class MockPredictor:

    def __init__(self, base=300.0, peak=900.0, tau=50.0):
        self.base = base
        self.peak = peak
        self.tau = tau

    def predict_grid(self, t, n=21):

        x = np.linspace(0, 1, n)

        X, Y = np.meshgrid(x, x)

        shape = np.sin(np.pi * X) * np.sin(np.pi * Y)

        temperature = (
            self.base
            + (self.peak - self.base)
            * (1 - np.exp(-t / self.tau))
            * shape
        )

        return temperature


if __name__ == "__main__":

    predictor = MockPredictor()

    temperature_grid = predictor.predict_grid(t=50)

    print("===== MOCK PREDICTOR TEST =====")
    print("Grid shape:", temperature_grid.shape)
    print("Maximum temperature:", temperature_grid.max())
    print("Minimum temperature:", temperature_grid.min())

    print("Mock Predictor working successfully!")