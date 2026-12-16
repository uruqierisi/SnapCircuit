"""Splits the approved Home wind turbine (assets/art/home/prop_turbine.webp,
D-074) into a static tower and a rotor that the app turns (Phase 18.11).

The rotor disc is seen at an angle, so the blades are cut out in the
rotor's own plane: an affine map A (fitted to the three blade tips) takes
rotor-plane coordinates to image pixels around the hub. The app rotates
the rotor image with A * R(angle) * A^-1 about the hub. Pixels the blades
covered on the tower and nacelle are filled from the nearest painted
pixel. Prints the hub and A as fractions of the image for
`IslandSpots`. Deterministic.

    python tool/art/split_turbine.py
"""

import pathlib

import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = pathlib.Path(__file__).resolve().parents[2]
SRC = ROOT / "assets/art/home/prop_turbine.webp"

# Measured on the 384 px art (pixels): hub centre and the three tips,
# clockwise from the top blade.
HUB = np.array([177.5, 120.0])
TIPS = np.array([[155.0, 12.0], [292.0, 175.0], [92.0, 192.0]])


def fit_affine():
    # Unit blade directions in the rotor plane, clockwise from "up".
    u = np.array([[0.0, -1.0], [0.866, 0.5], [-0.866, 0.5]])
    v = TIPS - HUB
    sol, *_ = np.linalg.lstsq(u, v, rcond=None)
    return sol.T  # v = A @ u


def main():
    img = Image.open(SRC).convert("RGBA")
    a = np.asarray(img).astype(np.float64)
    h, w = a.shape[:2]
    A = fit_affine()
    inv = np.linalg.inv(A)
    ys, xs = np.mgrid[0:h, 0:w]
    d = np.stack([xs - HUB[0], ys - HUB[1]], -1) @ inv.T  # rotor plane
    r = np.hypot(d[..., 0], d[..., 1])
    rotor = np.zeros((h, w), bool)
    for ux, uy in [(0.0, -1.0), (0.866, 0.5), (-0.866, 0.5)]:
        along = d[..., 0] * ux + d[..., 1] * uy
        across = np.abs(-d[..., 0] * uy + d[..., 1] * ux)
        half = 0.24 - 0.1 * np.clip(along, 0, 1)  # wide root, slim tip
        rotor |= (along > 0.05) & (along < 1.2) & (across < half)
    rotor |= r < 0.17  # the nose cone
    rotor &= a[..., 3] > 8
    # Keep the nacelle (behind the hub, upper right) and the tower column.
    nacelle = (xs >= 186) & (xs <= 238) & (ys >= 62) & (ys <= 126)
    column = (xs >= 163) & (xs <= 202) & (ys >= 133)
    rotor &= ~(nacelle | column)

    rotor_img = a.copy()
    rotor_img[~rotor, 3] = 0
    tower = a.copy()
    hole = rotor.copy()
    # Fill the hole from the nearest painted, non-rotor pixel; keep the
    # hole transparent where the art behind it was sky.
    behind = (~rotor) & (a[..., 3] > 8)
    idx = ndimage.distance_transform_edt(~behind, return_indices=True)[1]
    filled = a[idx[0], idx[1]]
    dist = ndimage.distance_transform_edt(~behind)
    # Only fill a thin band: the tower and nacelle the blades crossed.
    fill = hole & (dist < 6)
    tower[fill] = filled[fill]
    tower[hole & ~fill, 3] = 0

    out_t = Image.fromarray(tower.round().astype(np.uint8), "RGBA")
    out_r = Image.fromarray(rotor_img.round().astype(np.uint8), "RGBA")
    for im, name in [(out_t, "prop_turbine_tower"), (out_r, "prop_turbine_rotor")]:
        dst = SRC.with_name(f"{name}.webp")
        im.save(dst, "WEBP", quality=88, method=6)
        print(dst.relative_to(ROOT), dst.stat().st_size, "bytes")
    print("hub", (HUB / [w, h]).round(4).tolist())
    print("A (fractions)", (A / w).round(4).tolist())


if __name__ == "__main__":
    main()
