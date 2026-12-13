import csv


def load_temperature_data(filename):

    records = []

    with open(filename, "r", newline="") as file:
        reader = csv.DictReader(file)

        for row in reader:
            records.append({
                "time": float(row["time_seconds"]),
                "temperature": float(row["temperature"])
            })

    return records


def analyze_temperature_trend(records):

    # Group temperatures by simulation time.
    time_data = {}

    for item in records:

        time_value = item["time"]
        temperature = item["temperature"]

        if time_value not in time_data:
            time_data[time_value] = []

        time_data[time_value].append(temperature)

    print("\n========== AEROTWIN TEMPERATURE TREND ==========")

    previous_max = None
    maximum_values = []

    for time_value in sorted(time_data):

        current_max = max(time_data[time_value])
        maximum_values.append(current_max)

        print(
            f"Time: {time_value:.1f}s | "
            f"Maximum Temperature: {current_max:.2f} °C"
        )

        if previous_max is not None:

            change = current_max - previous_max

            if change > 0:
                trend = "RISING"
            elif change < 0:
                trend = "FALLING"
            else:
                trend = "STABLE"

            print(
                f"Temperature Change: {change:.2f} °C | "
                f"Trend: {trend}"
            )

        previous_max = current_max

    print("\n========== TREND SUMMARY ==========")

    print(f"Initial Maximum: {maximum_values[0]:.2f} °C")
    print(f"Final Maximum  : {maximum_values[-1]:.2f} °C")

    total_change = maximum_values[-1] - maximum_values[0]

    print(f"Total Change   : {total_change:.2f} °C")

    if total_change > 0:
        print("Overall Trend  : RISING")
    elif total_change < 0:
        print("Overall Trend  : FALLING")
    else:
        print("Overall Trend  : STABLE")

    print("===================================")


if __name__ == "__main__":

    data = load_temperature_data("spatial_temperature_data.csv")

    analyze_temperature_trend(data)