# AeroTwin

Desktop application for **turbine blade temperature monitoring and prediction** using a
Physics-Informed Neural Network (PINN), with an early warning system.

Built with Python, PySide6 and QML. Infotact Solutions internship project (Data Science and Machine Learning).

> **Status: mid-review build.** Parts of the app use demo data. See [Data status](#data-status) before drawing any conclusion from the numbers.

## Features

- Secure login: passwords stored as PBKDF2-SHA256 hashes with a random salt; optional Windows Hello (PIN)
- Dashboard with several pages, dark and light theme, per-user profile, guided tour
- Live blade temperature cards and a live 60-second chart for 24 blades
- Prediction page: x, y and time inputs, result card and chart, powered by the trained 2D PINN checkpoint
- Alerts page: one alert per escalation (no repeats), history table, Acknowledge
- Opens Karthik's 24-blade 3D thermal viewer from the Live Monitoring page
- Automated tests (pytest)

## Requirements

- Windows 10/11
- Python 3.12 or newer (tested with Python 3.13)
- About 2 GB free disk space (PyTorch and VTK are large)

## Setup

```powershell
python -m venv .venv
Set-ExecutionPolicy -Scope Process Bypass
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
```

If `pip install torch` fails, install the CPU build separately:

```powershell
pip install torch --index-url https://download.pytorch.org/whl/cpu
```

## Run

```powershell
python main_login.py
```

- `main_login.py` starts the login screen, then the dashboard (use this one).
- `main_qml.py` opens the dashboard directly, without login or the live feed.
- A demo account is created on the first run: `demo@sky.com` / `Fly@1234`. You can also create your own account on the Sign Up side.
- The app starts the monitoring backend (`MonitoringFeed`). If it cannot start, it falls back to the demo feed and prints a message in the terminal.

## Tests

```powershell
python -m pytest tests
```

## Project structure

```
main_login.py            start here (login, then dashboard)
main_qml.py              dashboard only
login_window.py, auth.py, hello.py   login, password hashing, Windows Hello
temperature_feed.py      demo temperature feed (fallback)
monitoring_feed.py, monitor.py, monitoring_adapter.py, mock_predictor.py, config_loader.py, config.json
                         monitoring backend (Sureshni)
prediction.py, pinn_model.py, models/aerotwin_pinn_2d.pth
                         PINN model and trained checkpoint (Sindhu)
visualization/           3D thermal viewer (Karthik)
bridge/                  Python objects used by the screens:
                         predictor.py (the only file that calls the model), prediction_bridge.py,
                         limits.py, alert_manager.py, viewer_launcher.py
qml/                     Main.qml, Theme.qml, AppState.qml, pages/, components/
frontend/login/          animated login page
assets/, data/, tests/
```

`main.py` is an early prototype window and is not used.

## Data status

| Part | Status |
|---|---|
| Dashboard, login, profiles, alerts logic, connections, tests | Real (implemented) |
| Blade temperatures on the dashboard (about 60-100) | **Demo**: the monitoring backend uses a mock predictor |
| Thresholds 75 (warning) / 90 (critical) | **Demo placeholders**. `config.json` has 700 / 850, also provisional |
| 3D viewer values (300-900) | **Demo**: synthetic, labelled DEMO in the viewer |
| Prediction page | Output of the trained checkpoint, **not validated**. It predicts about 13 while the dataset ranges from 25 to 100 (relative L2 about 0.50) |
| Temperature unit | Provisionally Celsius, **not confirmed** |
| Blade-to-coordinate mapping | **Placeholder** |
| Flow, Validation, Training, Export pages | Sample content unless stated otherwise in the app |

None of these values are validated turbine measurements or safety limits.

## Known limitations

- The PINN checkpoint is not validated and misses hotspots.
- The unit, final thresholds and blade coordinate mapping still have to be agreed by the team.
- The 3D viewer is a separate window and uses its own demo values until the shared temperature frame is connected.
- Live temperature history is kept in memory only.

## Privacy and files created while running

`users.json`, `hello_links.json`, `profiles.json` and `alert_history.csv` are created at runtime and are listed in `.gitignore`. Never commit them, and never commit API keys or `.env` files.

## Team

| Member | Role |
|---|---|
| Sureshni | Mathematical modelling, monitoring backend and early warning |
| Sindhu | PINN model development and training |
| Rithika | Desktop application and dashboard |
| Karthik | 3D turbine blade visualization |
