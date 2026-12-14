"""Cut generated Phase 18 artwork out of its flat background.

Usage:
    python tool/art/cutout.py <in.png> <out.webp> [--size 512] [--bg white|auto]
        [--tolerance 18] [--quality 88] [--keep-bg]

The generator returns opaque images on a flat background. This removes the
background by flood-filling from the border (so light areas inside the
subject that do not touch the border survive), feathers the edge, trims to
the subject, fits it in a square canvas of --size pixels and writes a WebP
with alpha. --keep-bg skips the cut-out (for full-bleed scenes) and only
resizes.

Provenance: see docs/ASSET_INVENTORY.md (Phase 18, AI-assisted via Figma).
"""

from __future__ import annotations

import argparse
from collections import deque

import numpy as np
from PIL import Image, ImageFilter


def _border_background(rgb: np.ndarray, tolerance: int) -> np.ndarray:
    """Boolean mask of background pixels connected to the image border."""
    h, w, _ = rgb.shape
    corners = np.array([rgb[0, 0], rgb[0, -1], rgb[-1, 0], rgb[-1, -1]])
    bg = np.median(corners, axis=0)
    close = np.abs(rgb.astype(np.int16) - bg.astype(np.int16)).max(axis=2)
    close = close <= tolerance
    mask = np.zeros((h, w), dtype=bool)
    queue: deque[tuple[int, int]] = deque()
    for x in range(w):
        for y in (0, h - 1):
            if close[y, x] and not mask[y, x]:
                mask[y, x] = True
                queue.append((y, x))
    for y in range(h):
        for x in (0, w - 1):
            if close[y, x] and not mask[y, x]:
                mask[y, x] = True
                queue.append((y, x))
    while queue:
        y, x = queue.popleft()
        for ny, nx in ((y - 1, x), (y + 1, x), (y, x - 1), (y, x + 1)):
            if 0 <= ny < h and 0 <= nx < w and close[ny, nx] and not mask[ny, nx]:
                mask[ny, nx] = True
                queue.append((ny, nx))
    return mask


def _native_alpha(image: Image.Image, lo: int, hi: int) -> Image.Image | None:
    """The generator often returns real transparency with a soft glow
    haze. Keep the subject, fade the haze: alpha below [lo] goes to 0,
    above [hi] to 255, smoothstep in between."""
    if image.mode != "RGBA":
        return None
    a = np.asarray(image)[:, :, 3].astype(np.float32)
    if (a == 0).mean() < 0.2:
        return None
    t = np.clip((a - lo) / float(hi - lo), 0, 1)
    t = t * t * (3 - 2 * t)
    out = image.copy()
    out.putalpha(Image.fromarray((t * 255).astype(np.uint8)))
    return out


def keep_main_parts(image: Image.Image, share: float = 0.04) -> Image.Image:
    """Drop disconnected fragments smaller than [share] of the largest
    part (neighbour bits from a sprite sheet, stray sparks)."""
    a = np.asarray(image)[:, :, 3]
    solid = a > 24
    h, w = solid.shape
    labels = np.zeros((h, w), dtype=np.int32)
    sizes = [0]
    for y0 in range(h):
        row = solid[y0]
        for x0 in np.nonzero(row & (labels[y0] == 0))[0]:
            if labels[y0, x0]:
                continue
            label = len(sizes)
            labels[y0, x0] = label
            queue = deque([(y0, x0)])
            count = 0
            while queue:
                y, x = queue.popleft()
                count += 1
                for ny, nx in ((y - 1, x), (y + 1, x), (y, x - 1), (y, x + 1)):
                    if 0 <= ny < h and 0 <= nx < w and solid[ny, nx] and not labels[ny, nx]:
                        labels[ny, nx] = label
                        queue.append((ny, nx))
            sizes.append(count)
    if len(sizes) <= 2:
        return image
    largest = max(sizes)
    keep = np.array([s >= largest * share for s in sizes])
    keep[0] = False
    mask = keep[labels]
    # Keep the soft edge pixels next to kept parts.
    mask_img = Image.fromarray((mask * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(5))
    alpha = np.minimum(a, np.asarray(mask_img))
    out = image.copy()
    out.putalpha(Image.fromarray(alpha.astype(np.uint8)))
    return out


def cut(image: Image.Image, tolerance: int, lo: int = 70, hi: int = 200) -> Image.Image:
    native = _native_alpha(image, lo, hi)
    if native is not None:
        return native
    rgb = np.asarray(image.convert("RGB"))
    background = _border_background(rgb, tolerance)
    alpha = Image.fromarray(np.where(background, 0, 255).astype(np.uint8))
    # Feather: shrink by one pixel then blur, so no light halo remains.
    alpha = alpha.filter(ImageFilter.MinFilter(3)).filter(
        ImageFilter.GaussianBlur(0.8)
    )
    out = image.convert("RGBA")
    out.putalpha(alpha)
    return out


def fit(image: Image.Image, size: int, margin: float = 0.02) -> Image.Image:
    box = image.getbbox()
    if box:
        image = image.crop(box)
    inner = int(size * (1 - 2 * margin))
    scale = inner / max(image.size)
    image = image.resize(
        (max(1, round(image.width * scale)), max(1, round(image.height * scale))),
        Image.LANCZOS,
    )
    canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    canvas.paste(
        image, ((size - image.width) // 2, (size - image.height) // 2), image
    )
    return canvas


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("src")
    parser.add_argument("dst")
    parser.add_argument("--size", type=int, default=512)
    parser.add_argument("--tolerance", type=int, default=18)
    parser.add_argument("--quality", type=int, default=88)
    parser.add_argument("--keep-bg", action="store_true")
    parser.add_argument("--width", type=int, default=0)
    args = parser.parse_args()

    image = Image.open(args.src)
    if args.keep_bg:
        width = args.width or args.size
        height = round(image.height * width / image.width)
        out = image.convert("RGB").resize((width, height), Image.LANCZOS)
        out.save(args.dst, quality=args.quality, method=6)
        return
    out = fit(keep_main_parts(cut(image, args.tolerance)), args.size)
    out.save(args.dst, quality=args.quality, method=6)


if __name__ == "__main__":
    main()
