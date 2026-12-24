"""No GUI required: verify the actual STL and export a clearly labelled demo."""
import argparse
import json
from pathlib import Path

from .rotor_model import RotorGeometry, demo_frame


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--time", type=float, default=60)
    parser.add_argument("--json", type=Path, help="Optional output file")
    args = parser.parse_args()
    rotor = RotorGeometry.from_stl()
    frame = demo_frame(rotor, args.time)
    print("AeroTwin 24-blade DEMO")
    print("Vertices per blade:", rotor.vertex_count)
    print("Total blade vertices:", rotor.vertex_count * len(frame.temperatures))
    print("Source:", frame.source, "| Unit:", frame.unit)
    for entry in frame.blade_statistics():
        print(f"{entry['blade_id']}  avg={entry['mean_temp']:.2f}  max={entry['max_temp']:.2f}")
    print("Hottest:", frame.hotspot()["blade_id"])
    if args.json:
        args.json.write_text(json.dumps(frame.payload(), indent=2, allow_nan=False),
                             encoding="utf-8")
        print("Exported:", args.json)


if __name__ == "__main__":
    main()
