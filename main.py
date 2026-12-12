from backend.physics.temperature_analysis import analyze_temperature

from backend.physics.heat_equation import (
    create_initial_temperature,
    simulate_heat_diffusion,
    plot_temperature,
)


def main():

    # Simulation configuration
    rows = 51
    cols = 51

    alpha = 1.0e-4
    dx = 0.01
    dy = 0.01
    total_time = 5.0

    # Create initial temperature distribution
    initial_temperature = create_initial_temperature(
        rows=rows,
        cols=cols,
        background_temp=25.0,
        hot_temp=100.0,
    )

    # Simulate heat diffusion
    final_temperature = simulate_heat_diffusion(
        initial_temperature=initial_temperature,
        alpha=alpha,
        dx=dx,
        dy=dy,
        total_time=total_time,
    )

    # Display simulation results
    print("\n========== AEROTWIN SIMULATION ==========")

    print(f"Simulation Time: {total_time:.2f} seconds")

    print(
        f"Initial Maximum Temperature: "
        f"{initial_temperature.max():.2f} °C"
    )

    print(
        f"Final Maximum Temperature: "
        f"{final_temperature.max():.2f} °C"
    )

    print("Temperature diffusion simulation completed.")

    # Analyze temperature distribution
    analyze_temperature(final_temperature)

    # Generate temperature heatmap
    plot_temperature(
        temperature=final_temperature,
        output_path="temperature_distribution.png",
    )


if __name__ == "__main__":
    main()