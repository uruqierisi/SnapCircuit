"""Restores the clipped left tail of the victory ribbons (Phase 18D).

The approved celebrate_sheet ribbon was cut at the sheet edge: its left
swallowtail ends in a straight vertical line at x = 10 while the right tail
is whole. This rebuilds the left tail from the ribbon's own right tail
(mirrored, aligned by the measured offset, cross-faded at a seam inside the
tail), widens the canvas so the tail fits, and scales the result back to
512 px. Cloth, trim, shading and the band are unchanged. Deterministic:

    python tool/art/repair_ribbon_tail.py <original.webp> <out.webp>
"""
import sys

import numpy as np
from PIL import Image, ImageOps

PAD = 20  # px added each side before scaling back
DX, DY = -21, -1  # mirrored right tail onto the left tail (best alpha match)
SEAM, FADE = 58, 14  # cross-fade inside the tail, left of the band


def repair(src: str, dst: str) -> None:
    im = Image.open(src).convert("RGBA")
    w, h = im.size
    base = np.zeros((h, w + 2 * PAD, 4))
    base[:, PAD:PAD + w] = np.array(im)
    mirror = np.zeros_like(base)
    mirror[:, PAD:PAD + w] = np.array(ImageOps.mirror(im))
    mirror = np.roll(np.roll(mirror, DY, 0), DX, 1)
    x = np.arange(w + 2 * PAD)
    k = np.clip((PAD + SEAM - x) / FADE, 0, 1)[None, :, None]
    out = Image.fromarray((base * (1 - k) + mirror * k).clip(0, 255).astype("uint8"), "RGBA")
    scaled_h = round(h * w / (w + 2 * PAD))
    out = out.resize((w, scaled_h), Image.LANCZOS)
    final = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    final.paste(out, (0, (h - scaled_h) // 2))
    final.save(dst, "WEBP", quality=92, method=6)


if __name__ == "__main__":
    repair(sys.argv[1], sys.argv[2])
