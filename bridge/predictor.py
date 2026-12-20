UNIT = "C"   # to be confirmed with the team (Celsius or Kelvin)

def predict(x: float, y: float, minutes_ahead: float) -> dict:
    """DEMO version. Replace the body with Sindhu's predict_temperature(...)."""
    base = 60 + 10 * x + 5 * y
    return {"predicted": round(base + minutes_ahead * 0.4, 1),
            "unit": UNIT, "is_demo": True}