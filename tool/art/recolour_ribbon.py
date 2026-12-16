"""Derives the Hard and Super Hard victory ribbons from the approved
Phase 18 ribbon (assets/art/rewards/ribbon.webp, D-074).

Only the blue cloth is re-hued; the gold trim, shading and alpha stay as
drawn. Deterministic: run again to reproduce the files exactly.

    python tool/art/recolour_ribbon.py
"""

import pathlib

import numpy as np
from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parents[2]
SRC = ROOT / "assets/art/rewards/ribbon.webp"

# Target hue (0..1), saturation scale and value scale of each derived
# ribbon. Orange is darkened so the white title keeps AA contrast (4.5:1).
VARIANTS = {
    "ribbon_hard": (0.065, 1.05, 0.8),  # burnt orange
    "ribbon_super": (0.80, 0.95, 1.0),  # violet
}


def _rgb_to_hsv(rgb):
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    mx = rgb.max(-1)
    mn = rgb.min(-1)
    d = mx - mn
    h = np.zeros_like(mx)
    m = d > 1e-6
    rm = m & (mx == r)
    gm = m & (mx == g) & ~rm
    bm = m & ~rm & ~gm
    h[rm] = ((g - b)[rm] / d[rm]) % 6
    h[gm] = (b - r)[gm] / d[gm] + 2
    h[bm] = (r - g)[bm] / d[bm] + 4
    h = h / 6.0
    s = np.where(mx > 1e-6, d / np.maximum(mx, 1e-6), 0)
    return h, s, mx


def _hsv_to_rgb(h, s, v):
    i = np.floor(h * 6).astype(int) % 6
    f = h * 6 - np.floor(h * 6)
    p = v * (1 - s)
    q = v * (1 - f * s)
    t = v * (1 - (1 - f) * s)
    out = np.zeros(h.shape + (3,))
    for k, (a, b, c) in enumerate(
        [(v, t, p), (q, v, p), (p, v, t), (p, q, v), (t, p, v), (v, p, q)]
    ):
        sel = i == k
        out[sel, 0], out[sel, 1], out[sel, 2] = a[sel], b[sel], c[sel]
    return out


def main():
    img = Image.open(SRC).convert("RGBA")
    a = np.asarray(img).astype(np.float64) / 255.0
    h, s, v = _rgb_to_hsv(a[..., :3])
    # The cloth: blue hues (about 0.55..0.72) with real saturation.
    blue = (h > 0.52) & (h < 0.75) & (s > 0.25)
    # Soft edge between cloth and trim.
    weight = np.clip((s - 0.25) / 0.15, 0, 1) * blue
    for name, (hue, sat, val) in VARIANTS.items():
        nh = np.where(blue, hue, h)
        ns = np.where(blue, np.clip(s * sat, 0, 1), s)
        nv = np.where(blue, v * val, v)
        rgb = _hsv_to_rgb(nh, ns, nv)
        mixed = rgb * weight[..., None] + a[..., :3] * (1 - weight[..., None])
        out = np.concatenate([mixed, a[..., 3:]], -1)
        dst = SRC.with_name(f"{name}.webp")
        Image.fromarray((out * 255).round().astype(np.uint8), "RGBA").save(
            dst, "WEBP", quality=90, method=6
        )
        print(dst.relative_to(ROOT), dst.stat().st_size, "bytes")


if __name__ == "__main__":
    main()
