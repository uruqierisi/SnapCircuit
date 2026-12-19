"""Turns a pale generated contact shadow into a dark soft shadow.

Image models often light the floor shadow under an object white; on the
game's dark reward scenes it reads as a ragged white band. Below the
object's lowest strongly coloured pixel in each column (plus a margin),
pale low-saturation pixels keep their alpha but take the shadow colour.

    python tool/art/darken_shadow.py assets/art/rewards/crate_spark_base.webp

Deterministic; overwrites the file.
"""
import argparse

import numpy as np
from PIL import Image

SHADOW = np.array([8, 10, 18])


def darken(image: Image.Image, margin: int = 6) -> Image.Image:
    a = np.asarray(image.convert("RGBA")).astype(int)
    r, g, b, alpha = a[..., 0], a[..., 1], a[..., 2], a[..., 3]
    hi = a[..., :3].max(axis=2)
    lo = a[..., :3].min(axis=2)
    sat = (hi - lo) / np.maximum(hi, 1)
    coloured = (b - np.maximum(r, g) > 50) & (alpha > 200)
    pale = (hi > 140) & (sat < 0.05) & (alpha > 0)
    h = a.shape[0]
    rows = np.arange(h)[:, None]
    has = coloured.any(axis=0)
    bottom = np.where(has, h - 1 - np.argmax(coloured[::-1], axis=0), h)
    below = rows > (bottom[None, :] + margin)
    fix = pale & below
    out = a.copy()
    out[fix, :3] = SHADOW
    out[fix, 3] = (alpha[fix] * 0.55).astype(int)
    return Image.fromarray(out.astype(np.uint8), "RGBA")


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("path")
    parser.add_argument("--margin", type=int, default=6)
    args = parser.parse_args()
    image = Image.open(args.path)
    darken(image, args.margin).save(args.path, lossless=False, quality=92, method=6)


if __name__ == "__main__":
    main()
