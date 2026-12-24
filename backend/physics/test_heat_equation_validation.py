import numpy as np
import pytest

from backend.physics.heat_equation import (
    create_initial_temperature,
    simulate_heat_diffusion
)


def test_initial_temperature_shape():
    temperature = create_initial_temperature(51, 51)

    assert temperature.shape == (51, 51)
    assert temperature[25, 25] == 100.0


def test_invalid_grid_size():
    with pytest.raises(ValueError):
        create_initial_temperature(2, 51)


def test_nan_temperature_rejected():
    temperature = np.ones((10, 10))
    temperature[5, 5] = np.nan

    with pytest.raises(ValueError):
        simulate_heat_diffusion(temperature, 0.01, 0.1, 0.1, 1.0)


def test_infinite_temperature_rejected():
    temperature = np.ones((10, 10))
    temperature[5, 5] = np.inf

    with pytest.raises(ValueError):
        simulate_heat_diffusion(temperature, 0.01, 0.1, 0.1, 1.0)


def test_invalid_alpha_rejected():
    temperature = np.ones((10, 10))

    with pytest.raises(ValueError):
        simulate_heat_diffusion(temperature, 0, 0.1, 0.1, 1.0)


def test_zero_time_preserves_temperature():
    temperature = np.full((10, 10), 50.0)

    result = simulate_heat_diffusion(
        temperature, 0.01, 0.1, 0.1, 0
    )

    np.testing.assert_array_equal(result, temperature)


def test_fixed_boundary_conditions():
    temperature = np.full((10, 10), 25.0)
    temperature[4:6, 4:6] = 100.0

    result = simulate_heat_diffusion(
        temperature, 0.01, 0.1, 0.1, 1.0
    )

    np.testing.assert_array_equal(result[0, :], temperature[0, :])
    np.testing.assert_array_equal(result[-1, :], temperature[-1, :])
    np.testing.assert_array_equal(result[:, 0], temperature[:, 0])
    np.testing.assert_array_equal(result[:, -1], temperature[:, -1])


def test_temperature_diffuses_from_hotspot():
    temperature = np.full((21, 21), 25.0)
    temperature[10, 10] = 100.0

    result = simulate_heat_diffusion(
        temperature, 0.01, 0.1, 0.1, 0.5
    )

    assert result[10, 10] < 100.0
    assert result[10, 9] > 25.0