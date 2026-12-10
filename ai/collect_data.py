"""Record labelled training samples from the glove over USB serial.

    python collect_data.py --port COM3 --label "Hello" --samples 50

Hold the gesture while it records. Rows are appended to gesture_data.csv in
the same format train.py reads, so you can add new gestures or more samples
of existing ones and simply retrain.
"""
import argparse
import csv
import time
from pathlib import Path

import serial

HERE = Path(__file__).resolve().parent
CSV_PATH = HERE / "gesture_data.csv"
KEYS = ["Flex1", "Flex2", "Flex3", "Flex4", "Flex5",
        "AccX", "AccY", "AccZ", "GyroX", "GyroY", "GyroZ", "Temp"]
HEADER = ["Timestamp", "Gesture_Label", *KEYS]


def parse_line(line: str) -> dict | None:
    """Turn 'Flex1:3521,Flex2:3329,...' from the firmware into a dict."""
    if line.startswith("#") or ":" not in line:
        return None
    values = {}
    for part in line.split(","):
        key, _, val = part.partition(":")
        if key in KEYS:
            values[key] = float(val)
    return values if len(values) == len(KEYS) else None


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--port", required=True, help="serial port, e.g. COM3 or /dev/ttyUSB0")
    ap.add_argument("--label", required=True, help="gesture name, e.g. 'Hello'")
    ap.add_argument("--samples", type=int, default=50)
    ap.add_argument("--baud", type=int, default=115200)
    args = ap.parse_args()

    new_file = not CSV_PATH.exists()
    with serial.Serial(args.port, args.baud, timeout=2) as ser, \
            CSV_PATH.open("a", newline="", encoding="utf-8") as f:
        writer = csv.writer(f)
        if new_file:
            writer.writerow(HEADER)

        print(f"Get ready to sign '{args.label}'...")
        time.sleep(3)
        ser.reset_input_buffer()

        saved = 0
        while saved < args.samples:
            values = parse_line(ser.readline().decode(errors="ignore").strip())
            if values is None:
                continue
            writer.writerow([int(time.time()), args.label, *(values[k] for k in KEYS)])
            saved += 1
            print(f"\r{saved}/{args.samples}", end="", flush=True)
    print(f"\nSaved {saved} samples of '{args.label}' to {CSV_PATH.name}")


if __name__ == "__main__":
    main()
