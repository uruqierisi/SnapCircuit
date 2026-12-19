"""Split a generated crate sheet (base left, lid right) into layered assets.

Usage:
    python tool/art/crate_layers.py <sheet.png> <out-dir> <tier> [--width 512]
        [--preview <composite.png>]

Both layers keep the SAME pixel scale (unlike split_sheet.py, which fits
each object to its own square), so the lid can be placed on the base in
code. Writes <tier>_base.webp and <tier>_lid.webp, and prints the layer
geometry the Dart table `CrateLayers` needs, all as fractions of the base
width: lid width, lid height, base height and the rim line (the top of
the base's opaque walls, below its interior glow).

Provenance: tool/art/phase18_manifest.json (AI-assisted via Figma, D-074).
"""

from __future__ import annotations

import argparse
import json
from pathlib import Path

import numpy as np
from PIL import Image

from cutout import cut, keep_main_parts
from dehalo import unwhite


def _trim(image: Image.Image) -> Image.Image:
    box = image.getbbox()
    if box is None:
        raise SystemExit("empty layer")
    return image.crop(box)


def rim_row(base: Image.Image) -> int:
    """First row where the opaque walls span most of the base's width."""
    alpha = np.asarray(base.getchannel("A")) > 200
    widest = alpha.sum(axis=1).max()
    for y, row in enumerate(alpha):
        if row.sum() >= 0.7 * widest:
            return y
    return 0


def strip_haze(base: Image.Image, until: int) -> Image.Image:
    """Removes the generated interior glow above row [until].

    The generator painted a light plume rising from the open crate; the
    cut-out keeps it as semi-transparent white haze, which would show as
    a pale band under the lid. The game draws the interior light itself.
    """
    rgba = np.asarray(base).astype(np.float32)
    rgb, alpha = rgba[..., :3], rgba[..., 3]
    hi, lo = rgb.max(axis=2), rgb.min(axis=2)
    sat = np.where(hi > 0, (hi - lo) / np.maximum(hi, 1), 0)
    rows = np.arange(base.height)[:, None] < until
    haze = rows & (alpha < 250) & (hi > 150) & (sat < 0.45)
    out = rgba.copy()
    out[..., 3] = np.where(haze, 0, alpha)
    return Image.fromarray(out.astype(np.uint8), "RGBA")


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("sheet")
    parser.add_argument("out")
    parser.add_argument("tier")
    parser.add_argument("--width", type=int, default=512)
    parser.add_argument("--tolerance", type=int, default=18)
    parser.add_argument("--quality", type=int, default=90)
    parser.add_argument("--preview")
    parser.add_argument(
        "--seat",
        type=float,
        default=0.3,
        help="lid bottom below the back rim, as a fraction of the base width",
    )
    args = parser.parse_args()

    sheet = cut(Image.open(args.sheet), args.tolerance)
    half = sheet.width // 2
    base = _trim(keep_main_parts(sheet.crop((0, 0, half, sheet.height))))
    lid = _trim(keep_main_parts(sheet.crop((half, 0, sheet.width, sheet.height))))

    scale = args.width / base.width
    size = lambda im: (round(im.width * scale), round(im.height * scale))
    base = base.resize(size(base), Image.LANCZOS)
    lid = lid.resize(size(lid), Image.LANCZOS)

    rim = rim_row(base)
    base = unwhite(strip_haze(base, rim + round((args.seat + 0.06) * base.width)))
    lid = unwhite(lid)

    out = Path(args.out)
    out.mkdir(parents=True, exist_ok=True)
    base.save(out / f"crate_{args.tier}_base.webp", quality=args.quality, method=6)
    lid.save(out / f"crate_{args.tier}_lid.webp", quality=args.quality, method=6)

    geometry = {
        "tier": args.tier,
        "baseAspect": round(base.height / base.width, 4),
        "lidWidth": round(lid.width / base.width, 4),
        "lidAspect": round(lid.height / lid.width, 4),
        "rim": round(rim / base.width, 4),
        "seat": args.seat,
    }
    print(json.dumps(geometry))

    if args.preview:
        # The closed crate as the game composes it: the lid's lower edge
        # sits `seat` base widths below the back rim (the front rim).
        lid_y = rim + round(args.seat * base.width) - lid.height
        top = min(0, lid_y)
        canvas = Image.new("RGBA", (base.width, base.height - top), (0, 0, 0, 0))
        canvas.alpha_composite(base, (0, -top))
        canvas.alpha_composite(lid, ((base.width - lid.width) // 2, lid_y - top))
        canvas.save(args.preview)


if __name__ == "__main__":
    main()
