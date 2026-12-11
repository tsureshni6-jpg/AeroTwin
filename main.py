from backend.physics.heat_equation import (
    create_initial_temperature,
    simulate_heat_diffusion,
    plot_temperature,
)


def main():
    # Grid and material settings (illustrative values for learning)
    rows = 51
    cols = 51
    alpha = 1.0e-4  # thermal diffusivity in m^2/s
    dx = 0.01       # distance between grid points in x (m)
    dy = 0.01       # distance between grid points in y (m)
    total_time = 5.0  # simulation time in seconds

    # Create a cool plate with a hot spot in the middle.
    initial_temperature = create_initial_temperature(
        rows=rows,
        cols=cols,
        background_temp=25.0,
        hot_temp=100.0,
    )

    final_temperature = simulate_heat_diffusion(
        initial_temperature=initial_temperature,
        alpha=alpha,
        dx=dx,
        dy=dy,
        total_time=total_time,
    )

    print("AeroTwin Day 1: 2D Heat Equation Demo")
    print(f"Initial maximum temperature: {initial_temperature.max():.2f} °C")
    print(f"Final maximum temperature:   {final_temperature.max():.2f} °C")
    print("The hot region should spread out and become less concentrated.")

    plot_temperature(
        temperature=final_temperature,
        output_path="temperature_distribution.png",
    )


if __name__ == "__main__":
    main()
