"""Print V3 scores or prepare three small, lossless fixtures for a device comparison."""
import argparse
import base64
import hashlib
import io
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageOps
import tensorflow as tf


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("photo", nargs="?", type=Path)
    parser.add_argument("--parity-output", type=Path,
                        help="Write Flutter dart-define JSON for three synthetic PNG fixtures.")
    args = parser.parse_args()
    model = Path(__file__).resolve().parents[1] / "assets/models/blightscan_v3_demo_float32.tflite"
    interpreter = tf.lite.Interpreter(model_path=str(model), num_threads=2)
    interpreter.allocate_tensors()

    def predict(rgb):
        tensor = tf.image.resize_with_pad(rgb, 224, 224).numpy()[None, ...]
        interpreter.set_tensor(interpreter.get_input_details()[0]["index"], tensor)
        interpreter.invoke()
        return interpreter.get_tensor(interpreter.get_output_details()[0]["index"])[0].tolist()

    if args.parity_output:
        fixtures = []
        for width, height, color in [(43, 67, (28, 123, 55)), (85, 39, (184, 110, 28)),
                                     (50, 50, (199, 205, 150))]:
            rgb = np.full((height, width, 3), color, dtype=np.uint8)
            rgb[height // 3:, width // 4:, 0] //= 2
            buffer = io.BytesIO()
            Image.fromarray(rgb).save(buffer, format="PNG")
            photo = buffer.getvalue()
            fixtures.append(dict(png=base64.b64encode(photo).decode("ascii"),
                                 sha256=hashlib.sha256(photo).hexdigest(), scores=predict(rgb)))
        args.parity_output.write_text(json.dumps({"V3_PARITY": json.dumps(fixtures)}), encoding="utf-8")
        return
    if args.photo:
        with Image.open(args.photo) as image:
            rgb = np.asarray(ImageOps.exif_transpose(image).convert("RGB"))
    else:
        rgb = np.full((120, 180, 3), [20, 150, 60], dtype=np.uint8)
    print(",".join(f"{score:.9g}" for score in predict(rgb)))


if __name__ == "__main__":
    main()
