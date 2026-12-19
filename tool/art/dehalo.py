"""Remove white halos from generated cut-outs (Phase 18B).

Usage:
    python tool/art/dehalo.py <in.webp> [<out.webp>] [--quality 90]

The generator renders on white, so soft edges and contact shadows keep
white in them and glow on dark screens. See unwhite().
"""

from __future__ import annotations

import argparse

import numpy as np
from PIL import Image


def _pale_fringe(rgb: np.ndarray, alpha: np.ndarray) -> np.ndarray:
    """Opaque near-white pixels connected to the transparent outside.

    The flood fill stops at the soft white contact shadow; grow the
    outside through pale, desaturated pixels so only that fringe is
    caught, never white panels enclosed by the object's own edges.
    """
    hi, lo = rgb.max(axis=2), rgb.min(axis=2)
    pale = (lo > 190) & ((hi - lo) < 28)
    region = alpha < 8
    while True:
        grown = region.copy()
        grown[1:] |= region[:-1]
        grown[:-1] |= region[1:]
        grown[:, 1:] |= region[:, :-1]
        grown[:, :-1] |= region[:, 1:]
        grown &= pale | region
        if (grown == region).all():
            return region & ~(alpha < 8)
        region = grown


def unwhite(
    image: Image.Image, opaque: int = 250, fringe: bool = True
) -> Image.Image:
    """Colour-to-alpha from white on the soft (semi-transparent) pixels.

    The generator renders on white, so soft edges and contact shadows are
    blended with white and halo on dark screens. Each soft pixel becomes
    the least transparent colour that, over white, gives the same result;
    opaque pixels are untouched.
    """
    rgba = np.asarray(image).astype(np.float32)
    rgb, alpha = rgba[..., :3], rgba[..., 3]
    soft = alpha < opaque
    if fringe:
        soft |= _pale_fringe(rgb, alpha)
    need = ((255 - rgb) / 255).max(axis=2)  # 0 for white, 1 for any black
    a = np.clip(need, 1e-3, 1)
    fg = np.clip((rgb - (1 - a[..., None]) * 255) / a[..., None], 0, 255)
    out = rgba.copy()
    out[..., :3] = np.where(soft[..., None], fg, rgb)
    out[..., 3] = np.where(soft, np.minimum(alpha, need * 255), alpha)
    return Image.fromarray(out.astype(np.uint8), "RGBA")


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("src")
    parser.add_argument("dst", nargs="?")
    parser.add_argument("--quality", type=int, default=90)
    parser.add_argument(
        "--no-fringe",
        action="store_true",
        help="soft edges only (white surfaces touch the background)",
    )
    args = parser.parse_args()
    out = unwhite(Image.open(args.src).convert("RGBA"), fringe=not args.no_fringe)
    out.save(args.dst or args.src, quality=args.quality, method=6)


if __name__ == "__main__":
    main()
