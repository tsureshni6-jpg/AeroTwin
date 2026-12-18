import numpy as np
from backend.physics.heat_equation import simulate_heat_diffusion


def test_heat_equation_matches_analytical():

    alpha = 0.01
    nx = ny = 51

    x = np.linspace(0, 1, nx)
    y = np.linspace(0, 1, ny)

    X, Y = np.meshgrid(x, y)

    # Initial temperature distribution
    u0 = np.sin(np.pi * X) * np.sin(np.pi * Y)

    t_final = 0.5

    dx = x[1] - x[0]
    dy = y[1] - y[0]

    # Numerical solution using existing AeroTwin solver
    u_num = simulate_heat_diffusion(
        u0, alpha, dx, dy, t_final
    )

    # Exact analytical solution
    u_exact = u0 * np.exp(
        -2 * np.pi**2 * alpha * t_final
    )

    # Calculate maximum error
    max_error = np.max(np.abs(u_num - u_exact))

    print("\n===== HEAT SOLVER VALIDATION =====")
    print("Grid size:", nx, "x", ny)
    print("Thermal diffusivity:", alpha)
    print("Simulation time:", t_final)
    print("Maximum error:", max_error)

    assert max_error < 1e-2, "Heat solver validation failed!"

    print("\nHEAT SOLVER VALIDATION PASSED!")


if __name__ == "__main__":
    test_heat_equation_matches_analytical()
