"""Live test of the exported model on a PC, with the glove on USB serial.

    python predict_from_serial.py --port COM3

Uses the same files the app uses (assets/gesture_model.tflite, labels and
scaler.json), so if it works here it behaves the same on the phone.
"""
import argparse
import json
from pathlib import Path

import numpy as np
import serial
import tensorflow as tf

from collect_data import parse_line

ASSETS = Path(__file__).resolve().parent.parent / "assets"


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--port", required=True)
    ap.add_argument("--baud", type=int, default=115200)
    ap.add_argument("--min-confidence", type=float, default=0.80)
    args = ap.parse_args()

    scaler = json.loads((ASSETS / "scaler.json").read_text(encoding="utf-8"))
    labels = [l for l in (ASSETS / "gesture_labels.txt").read_text(encoding="utf-8").splitlines() if l]
    mean, std = np.array(scaler["mean"]), np.array(scaler["std"])

    interpreter = tf.lite.Interpreter(model_path=str(ASSETS / "gesture_model.tflite"))
    interpreter.allocate_tensors()
    inp = interpreter.get_input_details()[0]["index"]
    out = interpreter.get_output_details()[0]["index"]

    with serial.Serial(args.port, args.baud, timeout=2) as ser:
        print("Waiting for glove data...")
        while True:
            values = parse_line(ser.readline().decode(errors="ignore").strip())
            if values is None:
                continue
            x = (np.array([values[k] for k in scaler["features"]]) - mean) / std
            interpreter.set_tensor(inp, x.astype(np.float32)[None, :])
            interpreter.invoke()
            probs = interpreter.get_tensor(out)[0]
            i = int(probs.argmax())
            mark = "" if probs[i] >= args.min_confidence else "   (low confidence)"
            print(f"{labels[i]:<14} {probs[i]:6.1%}{mark}")


if __name__ == "__main__":
    main()
