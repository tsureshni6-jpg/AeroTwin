# AeroTwin – Day 1 (Physics Module)

This starter project is for the first individual task: understanding and experimenting with the 2D heat equation.

## What this code does
- Creates a simple 2D temperature grid.
- Starts with a hot region in the middle.
- Simulates heat spreading through a material over time.
- Displays and saves a temperature-distribution plot.

**Important:** This is a basic numerical heat-equation simulation, not the PINN model. The PINN will be developed later and can use this physics model as a reference.

## 1. Install Python packages
Open the VS Code terminal in this project folder and run:

```bash
python -m pip install -r requirements.txt
```

## 2. Run the program

```bash
python main.py
```

A temperature plot should appear. The image is also saved as `temperature_distribution.png` in the project folder.

## 3. Main file
Open `backend/physics/heat_equation.py` to study the heat equation implementation.

## Heat equation used
For a 2D material with constant thermal diffusivity:

dT/dt = alpha * (d²T/dx² + d²T/dy²)

- T: temperature
- t: time
- x and y: position
- alpha: thermal diffusivity (m²/s)

The example uses an illustrative diffusivity and temperatures. They are not measured turbine-blade values.

## Suggested Git commit after you run and understand it
```bash
git add .
git commit -m "Add basic 2D heat equation simulation"
git push origin sureshni
```

Only commit after you have actually run and checked the files.
