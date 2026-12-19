"""Split a one-row generated sheet at its empty column gaps (Phase 18B).

Usage:
    python tool/art/split_gaps.py <sheet.png> <out-dir> <name1,name2,...>
        [--size 512] [--tolerance 18] [--quality 88]

Unlike split_sheet.py (equal grid cells), each object is cut where the
sheet is empty between objects, so a wide object is never sliced.
"""

from __future__ import annotations

import argparse
from pathlib import Path

import numpy as np
from PIL import Image

from cutout import cut, fit, keep_main_parts


def spans(alpha: np.ndarray, count: int) -> list[tuple[int, int]]:
    """The [count] widest runs of non-empty columns."""
    used = (alpha > 24).sum(axis=0) > 2
    runs, start = [], None
    for x, on in enumerate(list(used) + [False]):
        if on and start is None:
            start = x
        elif not on and start is not None:
            runs.append((start, x))
            start = None
    runs.sort(key=lambda r: r[1] - r[0], reverse=True)
    return sorted(runs[:count])


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("sheet")
    parser.add_argument("out")
    parser.add_argument("names")
    parser.add_argument("--size", type=int, default=512)
    parser.add_argument("--tolerance", type=int, default=18)
    parser.add_argument("--quality", type=int, default=88)
    args = parser.parse_args()
    names = args.names.split(",")
    sheet = cut(Image.open(args.sheet), args.tolerance)
    runs = spans(np.asarray(sheet.getchannel("A")), len(names))
    if len(runs) != len(names):
        raise SystemExit(f"found {len(runs)} objects, expected {len(names)}")
    out = Path(args.out)
    out.mkdir(parents=True, exist_ok=True)
    for name, (a, b) in zip(names, runs):
        cell = keep_main_parts(sheet.crop((a, 0, b, sheet.height)))
        fit(cell, args.size).save(
            out / f"{name}.webp", quality=args.quality, method=6
        )


if __name__ == "__main__":
    main()
