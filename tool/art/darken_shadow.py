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


def darken(image: Image.Image, margin: int = 6, solid: bool = False) -> Image.Image:
    """[solid]: the object's bottom is its lowest opaque, non-pale pixel
    (emblems); otherwise its lowest strongly blue pixel (Spark crate)."""
    a = np.asarray(image.convert("RGBA")).astype(int)
    r, g, b, alpha = a[..., 0], a[..., 1], a[..., 2], a[..., 3]
    hi = a[..., :3].max(axis=2)
    lo = a[..., :3].min(axis=2)
    sat = (hi - lo) / np.maximum(hi, 1)
    pale = (hi > 140) & (sat < (0.09 if solid else 0.05)) & (alpha > 0)
    if solid:
        coloured = ~pale & (alpha > 200) & ((sat > 0.12) | (hi < 120))
    else:
        coloured = (b - np.maximum(r, g) > 50) & (alpha > 200)
    h = a.shape[0]
    rows = np.arange(h)[:, None]
    has = coloured.any(axis=0)
    # A column with no object pixel at all is all floor shadow (solid).
    empty = -margin - 1 if solid else h
    bottom = np.where(has, h - 1 - np.argmax(coloured[::-1], axis=0), empty)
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
    parser.add_argument("--solid", action="store_true")
    parser.add_argument("--keep-main", action="store_true", help="drop stray fragments")
    parser.add_argument(
        "--cut-below",
        type=float,
        help="clear everything below this fraction of the height (a stray drip)",
    )
    args = parser.parse_args()
    image = Image.open(args.path).convert("RGBA")
    if args.keep_main:
        from cutout import keep_main_parts

        image = keep_main_parts(image, 0.04)
    if args.cut_below is not None:
        a = np.asarray(image).copy()
        a[round(args.cut_below * a.shape[0]) :, :, 3] = 0
        image = Image.fromarray(a, "RGBA")
    darken(image, args.margin, args.solid).save(args.path, lossless=False, quality=92, method=6)


if __name__ == "__main__":
    main()
