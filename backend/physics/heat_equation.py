
"""AeroTwin 2D Heat Diffusion Simulation.

Finite Difference Method (FDM) implementation of:

dT/dt = alpha * (d2T/dx2 + d2T/dy2)

This module provides a physics-based baseline for
temperature distribution and thermal monitoring.
"""

import math
import numpy as np
import matplotlib.pyplot as plt


def create_initial_temperature(
    rows: int = 51,
    cols: int = 51,
    background_temp: float = 25.0,
    hot_temp: float = 100.0,
) -> np.ndarray:
    """Create a 2D plate with a hot square at its centre."""

    if not isinstance(rows, int) or not isinstance(cols, int):
        raise ValueError("rows and cols must be integers.")

    if rows < 3 or cols < 3:
        raise ValueError("rows and cols must both be at least 3.")

    if not math.isfinite(background_temp):
        raise ValueError("background_temp must be finite.")

    if not math.isfinite(hot_temp):
        raise ValueError("hot_temp must be finite.")

    temperature = np.full(
        (rows, cols),
        background_temp,
        dtype=float
    )

    centre_row = rows // 2
    centre_col = cols // 2

    temperature[
        centre_row - 2:centre_row + 3,
        centre_col - 2:centre_col + 3
    ] = hot_temp

    return temperature


def simulate_heat_diffusion(
    initial_temperature: np.ndarray,
    alpha: float,
    dx: float,
    dy: float,
    total_time: float,
) -> np.ndarray:
    """Simulate heat diffusion using an explicit FDM solver.

    Stability condition:

    alpha * dt * (1/dx**2 + 1/dy**2) <= 0.5

    The outer boundary remains fixed.
    """

    # Validate physical parameters
    parameters = {
        "alpha": alpha,
        "dx": dx,
        "dy": dy,
        "total_time": total_time,
    }

    for name, value in parameters.items():

        if not np.isscalar(value):
            raise ValueError(f"{name} must be a scalar.")

        if not math.isfinite(value):
            raise ValueError(f"{name} must be finite.")

    if alpha <= 0:
        raise ValueError("alpha must be greater than zero.")

    if dx <= 0 or dy <= 0:
        raise ValueError("dx and dy must be greater than zero.")

    if total_time < 0:
        raise ValueError("total_time cannot be negative.")

    # Validate initial temperature matrix
    try:
        temperature = np.array(
            initial_temperature,
            dtype=float,
            copy=True
        )
    except (TypeError, ValueError):
        raise ValueError(
            "initial_temperature must contain numeric values."
        )

    if temperature.ndim != 2 or min(temperature.shape) < 3:
        raise ValueError(
            "initial_temperature must be a 2D array at least 3x3."
        )

    if not np.all(np.isfinite(temperature)):
        raise ValueError(
            "initial_temperature must contain only finite values."
        )

    if total_time == 0:
        return temperature

    # Calculate stable time step
    stability_limit = (
        0.45 /
        (alpha * (1.0 / dx**2 + 1.0 / dy**2))
    )

    dt = min(0.1, stability_limit)

    steps = int(np.ceil(total_time / dt))

    dt = total_time / steps

    # Preserve original boundary temperatures
    initial_boundary = temperature.copy()

    # Explicit finite difference simulation
    for _ in range(steps):

        old = temperature.copy()

        d2T_dx2 = (
            old[1:-1, 2:]
            - 2.0 * old[1:-1, 1:-1]
            + old[1:-1, :-2]
        ) / dx**2

        d2T_dy2 = (
            old[2:, 1:-1]
            - 2.0 * old[1:-1, 1:-1]
            + old[:-2, 1:-1]
        ) / dy**2

        temperature[1:-1, 1:-1] = (
            old[1:-1, 1:-1]
            + alpha * dt * (d2T_dx2 + d2T_dy2)
        )

        # Fixed boundary conditions
        temperature[0, :] = initial_boundary[0, :]
        temperature[-1, :] = initial_boundary[-1, :]
        temperature[:, 0] = initial_boundary[:, 0]
        temperature[:, -1] = initial_boundary[:, -1]

    return temperature


def plot_temperature(
    temperature: np.ndarray,
    output_path: str = "temperature_distribution.png",
) -> None:
    """Display and save the temperature distribution heatmap."""

    temperature = np.asarray(temperature, dtype=float)

    if temperature.ndim != 2 or min(temperature.shape) < 1:
        raise ValueError("Temperature must be a valid 2D array.")

    if not np.all(np.isfinite(temperature)):
        raise ValueError("Temperature values must be finite.")

    plt.figure(figsize=(7, 5))

    image = plt.imshow(
        temperature,
        origin="lower",
        cmap="inferno"
    )

    plt.colorbar(image, label="Temperature (°C)")

    plt.title("AeroTwin - 2D Temperature Distribution")

    plt.xlabel("Grid position (x)")
    plt.ylabel("Grid position (y)")

    plt.tight_layout()

    plt.savefig(output_path, dpi=150)

    print(f"Temperature plot saved to: {output_path}")

    plt.show()
