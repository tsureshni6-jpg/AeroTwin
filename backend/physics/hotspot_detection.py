import csv


def load_temperature_data(filename):
    """Read spatial temperature readings from CSV."""

    records = []

    with open(filename, "r", newline="") as file:
        reader = csv.DictReader(file)

        for row in reader:
            records.append({
                "time": float(row["time_seconds"]),
                "x": float(row["x_position"]),
                "y": float(row["y_position"]),
                "temperature": float(row["temperature"]),
            })

    return records


def detect_hotspots(
    records,
    selected_time=0,
    warning_threshold=70,
    critical_threshold=90,
):
    """Identify hotspots and classify temperature severity."""

    if critical_threshold <= warning_threshold:
        raise ValueError(
            "Critical threshold must be greater than warning threshold."
        )

    # Select readings from the requested simulation time.
    current_records = [
        item for item in records
        if item["time"] == selected_time
    ]

    if not current_records:
        raise ValueError(
            f"No temperature data found for time {selected_time} seconds."
        )

    # Find the hottest location.
    hottest = max(
        current_records,
        key=lambda item: item["temperature"]
    )

    max_temperature = hottest["temperature"]

    # Count locations exceeding thresholds.
    warning_count = sum(
        item["temperature"] >= warning_threshold
        for item in current_records
    )

    critical_count = sum(
        item["temperature"] >= critical_threshold
        for item in current_records
    )

    # Classify severity based on maximum temperature.
    if max_temperature >= critical_threshold:
        status = "CRITICAL"
    elif max_temperature >= warning_threshold:
        status = "WARNING"
    else:
        status = "NORMAL"

    # Find the five hottest locations.
    top_five = sorted(
        current_records,
        key=lambda item: item["temperature"],
        reverse=True
    )[:5]

    print("\n========== AEROTWIN HOTSPOT ANALYSIS ==========")
    print(f"Simulation Time       : {selected_time} seconds")
    print(f"Maximum Temperature   : {max_temperature:.2f} °C")
    print(f"Hotspot X Coordinate  : {hottest['x']:.4f}")
    print(f"Hotspot Y Coordinate  : {hottest['y']:.4f}")
    print(f"Warning Locations     : {warning_count}")
    print(f"Critical Locations    : {critical_count}")
    print(f"Overall Status        : {status}")

    print("\nTOP 5 HOTTEST LOCATIONS")

    for index, item in enumerate(top_five, start=1):
        print(
            f"{index}. Temperature: {item['temperature']:.2f} °C | "
            f"X: {item['x']:.4f} | Y: {item['y']:.4f}"
        )

    print("================================================")


if __name__ == "__main__":

    data = load_temperature_data("spatial_temperature_data.csv")

    detect_hotspots(
        records=data,
        selected_time=0,
        warning_threshold=70,
        critical_threshold=90,
    )