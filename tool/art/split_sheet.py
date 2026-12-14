"""Split a generated sprite sheet into separately cut-out assets.

Usage:
    python tool/art/split_sheet.py <sheet.png> <out-dir> <name1,name2,...>
        [--cols 3] [--rows 2] [--size 512] [--tolerance 18] [--quality 88]

The sheet is a grid of objects on a flat background. The background is
removed (tool/art/cutout.py), the sheet is divided into its grid cells,
each cell's subject is trimmed and fitted into a square canvas, and saved
as <out-dir>/<name>.webp in row-major order.
"""

from __future__ import annotations

import argparse
from pathlib import Path

from PIL import Image

from cutout import cut, fit, keep_main_parts


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("sheet")
    parser.add_argument("out")
    parser.add_argument("names")
    parser.add_argument("--cols", type=int, default=3)
    parser.add_argument("--rows", type=int, default=2)
    parser.add_argument("--size", type=int, default=512)
    parser.add_argument("--tolerance", type=int, default=18)
    parser.add_argument("--quality", type=int, default=88)
    parser.add_argument("--share", type=float, default=0.04)
    args = parser.parse_args()

    names = args.names.split(",")
    if len(names) != args.cols * args.rows:
        raise SystemExit(f"expected {args.cols * args.rows} names")
    sheet = cut(Image.open(args.sheet), args.tolerance)
    out = Path(args.out)
    out.mkdir(parents=True, exist_ok=True)
    cw, ch = sheet.width / args.cols, sheet.height / args.rows
    for i, name in enumerate(names):
        r, c = divmod(i, args.cols)
        cell = sheet.crop((round(c * cw), round(r * ch), round((c + 1) * cw), round((r + 1) * ch)))
        if cell.getbbox() is None:
            raise SystemExit(f"cell {name} is empty")
        fit(keep_main_parts(cell, args.share), args.size).save(out / f"{name}.webp", quality=args.quality, method=6)


if __name__ == "__main__":
    main()
