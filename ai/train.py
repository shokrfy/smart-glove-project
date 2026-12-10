"""Train the gesture classifier and export everything the app needs.

    python train.py

Reads gesture_data.csv (one row per glove sample, labelled) and writes:
    ../assets/gesture_model.tflite   the model the app runs on the phone
    ../assets/gesture_labels.txt     class names, one per line, in output order
    ../assets/scaler.json            mean/std per input, so the app scales
                                     live readings exactly like training did
    confusion_matrix.png             test-set confusion matrix
    report.txt                       accuracy and per-class precision/recall
"""
import json
from pathlib import Path

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np
import pandas as pd
import tensorflow as tf
from sklearn.metrics import ConfusionMatrixDisplay, classification_report, confusion_matrix
from sklearn.model_selection import train_test_split
from sklearn.preprocessing import LabelEncoder, StandardScaler

HERE = Path(__file__).resolve().parent
ASSETS = HERE.parent / "assets"

# Order matters: it's the order the app feeds values to the model.
FEATURES = ["Flex1", "Flex2", "Flex3", "Flex4", "Flex5",
            "AccX", "AccY", "AccZ", "GyroX", "GyroY", "GyroZ"]

# Spelling variants that ended up in the recordings as separate classes.
LABEL_FIXES = {
    "I need Help": "I Need Help",
    "I'm Thirsity": "I'm Thirsty",
}

SEED = 42


def load_data() -> pd.DataFrame:
    df = pd.read_csv(HERE / "gesture_data.csv")
    df["Gesture_Label"] = df["Gesture_Label"].str.strip().replace(LABEL_FIXES)
    return df[["Gesture_Label", *FEATURES]].dropna()


def build_model(n_inputs: int, n_classes: int) -> tf.keras.Model:
    model = tf.keras.Sequential([
        tf.keras.layers.Input(shape=(n_inputs,)),
        tf.keras.layers.Dense(128, activation="relu"),
        tf.keras.layers.Dropout(0.3),
        tf.keras.layers.Dense(64, activation="relu"),
        tf.keras.layers.Dropout(0.3),
        tf.keras.layers.Dense(32, activation="relu"),
        tf.keras.layers.Dense(n_classes, activation="softmax"),
    ])
    model.compile(optimizer="adam", loss="sparse_categorical_crossentropy", metrics=["accuracy"])
    return model


def main() -> None:
    tf.keras.utils.set_random_seed(SEED)
    df = load_data()
    print(f"{len(df)} samples, {df['Gesture_Label'].nunique()} gestures")

    encoder = LabelEncoder()
    y = encoder.fit_transform(df["Gesture_Label"])
    X = df[FEATURES].to_numpy(dtype=np.float32)

    X_train, X_test, y_train, y_test = train_test_split(
        X, y, test_size=0.2, random_state=SEED, stratify=y)

    # Fit the scaler on the training split only, then reuse it everywhere.
    scaler = StandardScaler().fit(X_train)
    # A sensor that never moved has std 0: keep it from dividing by zero.
    scale = np.where(scaler.scale_ == 0, 1.0, scaler.scale_)
    X_train_s = (X_train - scaler.mean_) / scale
    X_test_s = (X_test - scaler.mean_) / scale

    model = build_model(len(FEATURES), len(encoder.classes_))
    model.fit(
        X_train_s, y_train,
        epochs=150, batch_size=16, verbose=0,
        validation_data=(X_test_s, y_test),
        callbacks=[tf.keras.callbacks.EarlyStopping(
            monitor="val_accuracy", patience=25, restore_best_weights=True)],
    )

    y_pred = model.predict(X_test_s, verbose=0).argmax(axis=1)
    accuracy = float((y_pred == y_test).mean())
    report = classification_report(y_test, y_pred, target_names=encoder.classes_, zero_division=0)
    print(f"test accuracy: {accuracy:.1%}\n{report}")
    (HERE / "report.txt").write_text(
        f"samples: {len(df)} ({len(X_train)} train / {len(X_test)} test)\n"
        f"test accuracy: {accuracy:.1%}\n\n{report}", encoding="utf-8")

    cm = confusion_matrix(y_test, y_pred, labels=range(len(encoder.classes_)))
    fig, ax = plt.subplots(figsize=(11, 9))
    ConfusionMatrixDisplay(cm, display_labels=encoder.classes_).plot(
        ax=ax, xticks_rotation=60, cmap="Blues", values_format="d", colorbar=False)
    ax.set_title(f"Gesture model, test set ({len(X_test)} samples, accuracy {accuracy:.1%})")
    fig.tight_layout()
    fig.savefig(HERE / "confusion_matrix.png", dpi=110)

    # ---- export for the app
    ASSETS.mkdir(exist_ok=True)
    tflite = tf.lite.TFLiteConverter.from_keras_model(model).convert()
    (ASSETS / "gesture_model.tflite").write_bytes(tflite)
    (ASSETS / "gesture_labels.txt").write_text("\n".join(encoder.classes_) + "\n", encoding="utf-8")
    (ASSETS / "scaler.json").write_text(json.dumps({
        "features": FEATURES,
        "mean": [round(float(v), 6) for v in scaler.mean_],
        "std": [round(float(v), 6) for v in scale],
    }, indent=2), encoding="utf-8")
    print(f"exported model ({len(tflite) // 1024} KB), labels and scaler to {ASSETS}")


if __name__ == "__main__":
    main()
