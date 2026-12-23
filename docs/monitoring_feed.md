# AeroTwin – Monitoring Feed Architecture

## 1. Overview

The Monitoring Feed is a Python-based component responsible for monitoring turbine blade temperatures and communicating temperature updates to the desktop application's QML frontend.

It currently supports 24 simulated turbine blades.

## 2. Main Components

### MonitoringFeed

File: monitoring_feed.py

Responsibilities:
- Maintain temperature readings for 24 blades.
- Generate periodic temperature updates.
- Maintain temperature history for each blade.
- Calculate monitoring results using the backend monitoring system.
- Emit signals when temperature readings or alerts change.

### MockPredictor

File: mock_predictor.py

Responsibilities:
- Generate simulated temperature values.
- Provide temperature data for demonstration and testing.

### Monitoring Adapter

File: monitoring_adapter.py

Responsibilities:
- Load monitoring configuration.
- Pass temperature data to the monitoring evaluation function.
- Maintain previous alert state between evaluations.

### Monitoring System

File: monitor.py

Responsibilities:
- Calculate maximum and average temperatures.
- Analyse temperature trends and rise rates.
- Calculate risk scores.
- Identify warning and critical conditions.
- Maintain alert hysteresis.
- Record alert history.

## 3. QML Communication Interface

The MonitoringFeed provides the following interface:

| Interface | Purpose |
|---|---|
| reading | Emits blade index and temperature |
| backendAlert | Emits new warning or critical alerts |
| snapshot() | Returns current temperatures |
| history(index) | Returns temperature history for a blade |
| names | Provides blade names |
| warnLimit | Warning threshold |
| dangerLimit | Critical threshold |
| startEpoch | Monitoring start time |

Blade names:
Blade_01 to Blade_24.

## 4. Early Warning System

The monitoring system evaluates temperature data and identifies risk conditions.

It considers:
- Maximum temperature.
- Average temperature.
- Temperature trend.
- Temperature rise rate.
- Risk score.
- Hotspot information.

The system supports warning and critical alert levels.

Alert hysteresis helps prevent repeated alerts when temperatures fluctuate around a threshold.

## 5. Frontend Integration

The intended integration connects the Python MonitoringFeed to the QML frontend through the tempFeed context property.

The QML MonitoringPage can then access:
- Individual blade names.
- Live temperature readings.
- Historical temperature data.
- Warning and danger thresholds.

The context-property connection is pending integration by the frontend developer.

## 6. Current Testing Status

Automated test results:

18 tests passed.

The tests cover the existing monitoring backend and MonitoringFeed functionality.

## 7. Current Limitations

- Temperature values are generated using a mock predictor.
- The 24 blade coordinates are temporary demonstration coordinates.
- Warning and critical thresholds are provisional demonstration values.
- Real turbine sensor data is not connected.
- Physical blade mapping from the 3D turbine mesh is pending.
- Full QML integration is pending.

## 8. Future Improvements

- Integrate validated PINN temperature predictions.
- Connect the 3D mesh temperature output.
- Map mesh data to individual turbine blades.
- Integrate the MonitoringFeed with the QML frontend.
- Validate warning thresholds using appropriate turbine engineering data.
- Test the complete desktop application.
