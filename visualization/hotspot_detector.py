import numpy as np


def find_hotspot(temperatures, threshold=750.0):
    values = np.asarray(temperatures, dtype=float)

    if values.ndim != 1 or values.size == 0:
        raise ValueError("Expected a non-empty temperature array")

    if not np.isfinite(values).all():
        raise ValueError("Invalid temperature values")

    if not np.isfinite(threshold):
        raise ValueError("Invalid threshold")

    index = int(np.argmax(values))
    maximum = float(values[index])

    return {
        "index": index,
        "temperature": maximum,
        "count": int(np.count_nonzero(values >= threshold)),
        "status": "WARNING" if maximum >= threshold else "NORMAL"
    }


if __name__ == "__main__":
    result = find_hotspot([300, 450, 650, 850])

    assert result["index"] == 3
    assert result["temperature"] == 850
    assert result["status"] == "WARNING"

    print("Hotspot detection test passed")
    print(result)
