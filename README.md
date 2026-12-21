# AeroTwin – Physics-Informed Neural Network Based Turbine Monitoring System

## Project Overview

AeroTwin is a desktop-based turbine blade temperature monitoring and prediction system that combines Physics-Informed Neural Networks (PINNs) with mathematical heat-transfer modelling.

The system aims to predict temperature distribution, monitor thermal conditions and provide early warnings when abnormal temperature conditions are detected.

## Key Features

- 2D heat diffusion simulation using the heat equation.
- Physics-informed neural network integration.
- Temperature distribution prediction.
- Real-time-style temperature monitoring using simulated data.
- Hotspot detection and temperature trend analysis.
- Configurable warning and critical thresholds.
- Early warning system with hysteresis to prevent alert flickering.
- Alert history logging using CSV files.
- Automated backend testing.

## Technologies Used

- Python
- NumPy
- PyTorch
- Matplotlib
- Pandas
- Pytest
- Git and GitHub
- PySide6 / QML (desktop UI development)

## System Architecture

1. **Physics Modelling:** Simulates heat transfer using the 2D heat equation.
2. **PINN Model:** Predicts temperature values using spatial and time coordinates.
3. **Temperature Monitoring:** Analyses predicted temperature grids.
4. **Early Warning System:** Identifies warning and critical temperature conditions.
5. **Desktop Interface:** Intended to display monitoring results and alerts.

## Mathematical Model

The 2D heat equation:

dT/dt = α (d²T/dx² + d²T/dy²)

Where:

- T = Temperature
- t = Time
- x, y = Spatial coordinates
- α = Thermal diffusivity

The numerical heat simulation provides a physics-based reference for the prediction system.

## Early Warning System

The monitoring module analyses:

- Maximum temperature
- Average temperature
- Hotspot location
- Temperature trend
- Temperature rise rate
- Estimated time to critical temperature
- Thermal risk score

Alert levels:

- LOW – Normal monitoring condition.
- WARNING – Temperature has reached the warning threshold.
- CRITICAL – Temperature has reached the critical threshold.

The system uses hysteresis to avoid repeated alert switching when temperature fluctuates near a threshold.

**Note:** Current thresholds and thermal parameters are provisional software-testing values. They must be validated against actual turbine operating and material specifications before real-world use.

## PINN Integration

The PINN model accepts normalized spatial and time coordinates:

`[x_norm, y_norm, t_norm]`

It predicts temperature values for the requested coordinates.

The monitoring adapter connects the PINN prediction output with the temperature monitoring system.

**Note:** The current PINN checkpoint requires further accuracy validation and retraining before its predictions can be treated as reliable.

## Project Testing

Run the automated tests:

```bash
python -m pytest -v
```

The current test suite contains 10 tests covering:

- Heat solver validation
- PINN integration
- Temperature input validation
- Critical alerts
- Temperature trend analysis
- Hysteresis behaviour
- Alert logging
- Mock predictor integration

## Installation

Install the required Python packages:

```bash
python -m pip install -r requirements.txt
```

## Important Modules

| File | Purpose |
|---|---|
| `monitor.py` | Temperature monitoring and risk analysis |
| `config.json` | Monitoring thresholds and settings |
| `mock_predictor.py` | Generates simulated temperature grids |
| `pinn_model.py` | PINN neural network architecture |
| `prediction.py` | PINN temperature prediction |
| `pinn_monitor_adapter.py` | Connects PINN predictions with monitoring |
| `test_monitor.py` | Monitoring system tests |

## Project Status

- 2D heat equation simulation – Implemented.
- Temperature monitoring – Implemented.
- Early warning system – Implemented.
- Automated backend tests – Passing.
- 2D PINN integration – Implemented; model accuracy validation pending.
- Desktop UI integration – In progress.

## Future Enhancements

- Improve PINN prediction accuracy.
- Integrate the monitoring backend with the desktop interface.
- Develop advanced thermal anomaly detection.
- Improve turbine blade temperature visualisation.
- Validate the system using reliable turbine thermal data.