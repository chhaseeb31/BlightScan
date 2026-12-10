"""Build a V4 parity fixture manifest from real, user-labelled photos."""
import argparse
import base64
import hashlib
from io import BytesIO
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageOps

try:
    from ai_edge_litert.interpreter import Interpreter
except ImportError:
    from tensorflow.lite import Interpreter


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--healthy", required=True, type=Path)
    parser.add_argument("--possible-disease", required=True, type=Path)
    parser.add_argument("--non-tomato", required=True, type=Path)
    parser.add_argument("--output", required=True, type=Path)
    args = parser.parse_args()
    directory = Path(__file__).resolve().parents[1] / "assets/models/v4"
    metadata = json.loads((directory / "v4_09_export_metadata.json").read_text())
    models = {}
    for key in ("gate", "disease"):
        spec = metadata["models"][metadata[f"{key}_model"]]
        model = (directory / spec["filename"]).read_bytes()
        if hashlib.sha256(model).hexdigest() != spec["sha256"]:
            raise ValueError(f"{key} model checksum mismatch")
        interpreter = Interpreter(model_content=model, num_threads=2)
        interpreter.allocate_tensors()
        models[key] = interpreter

    output = []
    for label, path in (("healthy", args.healthy), ("possible-disease", args.possible_disease),
                        ("non-tomato", args.non_tomato)):
        photo = path.read_bytes()
        with Image.open(BytesIO(photo)) as source:
            source = ImageOps.exif_transpose(source).convert("RGB")
            resized = ImageOps.contain(source, (224, 224), Image.Resampling.LANCZOS)
        canvas = Image.new("RGB", (224, 224), (127, 127, 127))
        canvas.paste(resized, ((224 - resized.width) // 2, (224 - resized.height) // 2))
        pixels = np.asarray(canvas)
        tensor = pixels.astype(np.float32)[None, ...]
        scores = {}
        for key, interpreter in models.items():
            interpreter.set_tensor(interpreter.get_input_details()[0]["index"], tensor)
            interpreter.invoke()
            scores[key] = interpreter.get_tensor(interpreter.get_output_details()[0]["index"])[0].tolist()
        record = {
            "case": label,
            "sha256": hashlib.sha256(photo).hexdigest(),
            "photo": base64.b64encode(photo).decode("ascii"),
            "reference_rgb": base64.b64encode(pixels.tobytes()).decode("ascii"),
            "scores": scores,
        }
        output.append(record)
        print(label, record["sha256"], json.dumps(scores))
    if len({record["sha256"] for record in output}) != 3:
        raise ValueError("Supply three different photos")
    args.output.write_text(json.dumps(output), encoding="utf-8")


if __name__ == "__main__":
    main()
