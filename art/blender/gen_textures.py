"""Procedural crochet textures for Knit (run with normal Python: needs numpy + Pillow).

Writes greyscale stitch textures that the model's material tints with the yarn colour,
so the in-game yarn colour choice still works:
  crochet_albedo.png / crochet_normal.png  - rows of single-crochet V stitches (body, limbs)
  wound_albedo.png   / wound_normal.png    - wound strands for the curled-up ball of yarn
"""
import sys
import numpy as np
from PIL import Image

OUT = sys.argv[1] if len(sys.argv) > 1 else "."
N = 1024


def ply_twist(u, v, freq, angle):
    """Fine diagonal ply lines inside a strand, 0..1."""
    t = (u * np.cos(angle) + v * np.sin(angle)) * freq
    return 0.5 + 0.5 * np.cos(t * 2 * np.pi)


def crochet_height():
    y, x = np.mgrid[0:N, 0:N] / N
    cols, rows = 16, 16  # stitches per tile
    cu = (x * cols) % 1.0
    rv = (y * rows) % 1.0
    row = np.floor(y * rows)
    cu = (cu + 0.5 * (row % 2)) % 1.0  # offset every other row like real crochet
    h = np.zeros_like(x)
    for side in (-1, 1):  # the two legs of the V
        cx = 0.5 + side * 0.2
        lx = (cu - cx)
        ly = (rv - 0.5)
        a = side * 0.55  # legs lean in toward the bottom of the V
        rx = lx * np.cos(a) - ly * np.sin(a)
        ry = lx * np.sin(a) + ly * np.cos(a)
        d = (rx / 0.2) ** 2 + (ry / 0.5) ** 2
        lobe = np.clip(1.0 - d, 0, 1) ** 0.6
        ply = ply_twist(rx, ry, 9.0, 1.1 * side)
        h = np.maximum(h, lobe * (0.82 + 0.18 * ply))
    # the horizontal loop running between rows
    band = np.clip(1.0 - ((rv - 0.02) / 0.09) ** 2, 0, 1) * 0.55
    h = np.maximum(h, band)
    return h


def wound_height():
    y, x = np.mgrid[0:N, 0:N] / N
    h = np.zeros_like(x)
    for k, ang in enumerate((0.35, -0.5, 1.25)):  # three winding directions crossing over
        t = (x * np.cos(ang) + y * np.sin(ang)) * 22.0 + k * 0.33
        f = (t % 1.0) - 0.5
        strand = np.clip(1.0 - (f / 0.42) ** 2, 0, 1) ** 0.5
        ply = ply_twist(x, y, 140.0, ang + 1.0)
        h = np.maximum(h * 0.92, strand * (0.85 + 0.15 * ply) * (1.0 - 0.12 * k))
    return h


def save(h, name):
    h = (h - h.min()) / (h.max() - h.min() + 1e-6)
    # albedo: deep crevices dark, fibre tops bright, a touch of fuzz noise
    rng = np.random.default_rng(7)
    fuzz = rng.normal(0, 0.035, h.shape)
    alb = np.clip(0.58 + 0.42 * h ** 0.8 + fuzz, 0, 1)
    Image.fromarray((alb * 255).astype(np.uint8), "L").convert("RGB").save(f"{OUT}/{name}_albedo.png")
    # tangent-space normal map from the height field (wraps, so it tiles)
    s = 6.0
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * s
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * s
    nz = np.ones_like(h)
    ln = np.sqrt(dx * dx + dy * dy + nz * nz)
    nrm = np.stack([-dx / ln, dy / ln, nz / ln], -1) * 0.5 + 0.5
    Image.fromarray((nrm * 255).astype(np.uint8), "RGB").save(f"{OUT}/{name}_normal.png")


def ply_height():
    """Twisted plies running along a strand (u = along the strand): used on every modelled stitch."""
    y, x = np.mgrid[0:N, 0:N] / N
    t = (x * 6.0 + y * 3.0) % 1.0
    strand = np.clip(1.0 - ((t - 0.5) / 0.48) ** 2, 0, 1) ** 0.5
    fibre = ply_twist(x, y, 90.0, 0.4)
    return strand * (0.88 + 0.12 * fibre)


save(crochet_height(), "crochet")
save(ply_height(), "ply")
# the shadowed gaps between modelled stitches
g_ = crochet_height() * 0.25
Image.fromarray((np.clip(0.3 + g_, 0, 1) * 255).astype(np.uint8), "L").convert("RGB").save(f"{OUT}/gap_albedo.png")
Image.open(f"{OUT}/crochet_normal.png").save(f"{OUT}/gap_normal.png")
save(wound_height(), "wound")
print("textures ok")
