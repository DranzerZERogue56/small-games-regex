"""Draws the basic-office sprites and writes PNGs, manifest.json and a self-contained preview.html.

Run from the repo root:   python tools/office_assets/make_assets.py
Needs: Pillow. Output:    assets/office/*.png, assets/office/manifest.json, tools/office_assets/preview.html

Style rules live in the vault note "art_style_template.md". Coordinates below are in *layout units*
(a 270 x 300 grid from the approved scene); S converts them to native 360-scale pixels.
Every sprite is cut to its own bounding box and exported as a transparent PNG.
"""
import base64
import json
import math
from pathlib import Path

from PIL import Image, ImageDraw

S = 360 / 270  # layout units -> native px
ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets" / "office"
PREVIEW = Path(__file__).resolve().parent / "preview.html"


def hexa(c):
    if isinstance(c, tuple):
        return c
    c = c.lstrip("#")
    if len(c) == 3:
        c = "".join(ch * 2 for ch in c)
    return (int(c[0:2], 16), int(c[2:4], 16), int(c[4:6], 16), 255)


class Rnd:
    """Same generator as the approved scene, so results are repeatable."""

    def __init__(self, seed):
        self.s = seed

    def __call__(self):
        self.s = (self.s * 16807) % 2147483647
        return self.s / 2147483647


class Cv:
    """A transparent canvas covering a bounding box given in layout units."""

    def __init__(self, a, b, w, h):
        self.x0 = math.floor(a * S)
        self.y0 = math.floor(b * S)
        x1 = math.ceil((a + w) * S)
        y1 = math.ceil((b + h) * S)
        self.w, self.h = x1 - self.x0, y1 - self.y0
        self.img = Image.new("RGBA", (self.w, self.h), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.img)

    def R(self, a, b, w, h, col):
        X0 = math.floor(a * S) - self.x0
        Y0 = math.floor(b * S) - self.y0
        X1 = math.ceil((a + w) * S) - self.x0
        Y1 = math.ceil((b + h) * S) - self.y0
        X0, Y0 = max(X0, 0), max(Y0, 0)
        X1, Y1 = min(X1, self.w), min(Y1, self.h)
        if X1 > X0 and Y1 > Y0:
            self.d.rectangle([X0, Y0, X1 - 1, Y1 - 1], fill=hexa(col))


SHADOW = (70, 40, 15, 90)  # translucent so it works on any desk tier


# ---------------------------------------------------------------- assets
def wall_floor():
    c = Cv(0, 0, 270, 300)
    R = c.R
    rnd = Rnd(7)
    R(0, 0, 270, 204, "#dcc59a")
    for i in range(0, 270, 9):
        R(i, 0, 4, 196, "#d8c096")
    for _ in range(90):
        R(rnd() * 268, rnd() * 190, 1, 1, "#d0b88c")
    R(0, 0, 270, 4, "#c9b084"); R(0, 4, 270, 4, "#d0b78b"); R(0, 8, 270, 3, "#d5bd91")
    R(0, 194, 270, 10, "#b88f62"); R(0, 194, 270, 1, "#d6b07e"); R(0, 203, 270, 1, "#7d5535"); R(0, 196, 270, 1, "#c79d6c")
    R(0, 204, 270, 96, "#8c6a48")
    tones = ["#8c6a48", "#94704c", "#86653f", "#90704f"]
    k = 0
    for y in range(204, 300, 12):
        R(0, y, 270, 12, tones[k % 4]); R(0, y, 270, 1, "#6f5238"); R(0, y + 11, 270, 1, "#7a5c3e")
        for xx in range((k % 2) * 34, 270, 68):
            R(xx, y, 1, 12, "#6f5238")
        for _ in range(7):
            R(rnd() * 250, y + 2 + rnd() * 8, 10 + rnd() * 22, 1, "#7d5e3f" if rnd() < .5 else "#9c7a55")
        k += 1
    # outlet + switch
    R(150, 181, 6, 10, "#efe6d2"); R(151, 183, 1, 2, "#b9ad92"); R(154, 183, 1, 2, "#b9ad92"); R(151, 187, 1, 2, "#b9ad92"); R(154, 187, 1, 2, "#b9ad92"); R(150, 191, 6, 1, "#c9bda5")
    R(232, 150, 6, 10, "#efe6d2"); R(234, 152, 2, 6, "#d9ccb0"); R(232, 160, 6, 1, "#c9bda5")
    return c


def window_view():
    c = Cv(38, 26, 76, 98)
    R = c.R
    R(42, 26, 68, 88, "#c9bda5"); R(44, 28, 64, 84, "#f3ebd9")
    sky = ["#8fc0e0", "#9cc9e6", "#a9d1ea", "#b8d9ea", "#c6e0ec", "#d3e6ee"]
    for y in range(34, 106):
        R(50, y, 52, 1, sky[min(5, (y - 34) // 12)])
    R(58, 50, 18, 4, "#fff"); R(62, 46, 12, 4, "#fff"); R(58, 54, 18, 1, "#e3eef5")
    R(82, 66, 16, 4, "#fff"); R(86, 62, 9, 4, "#fff"); R(82, 70, 16, 1, "#e3eef5")
    R(50, 92, 52, 14, "#7ea67f")
    for i in range(8):
        R(50 + i * 7, 89 + ((i * 5) % 4), 9, 6, "#7ea67f")
    R(50, 98, 52, 8, "#6c9470")
    for i in range(6):
        R(52 + i * 9, 95 + ((i * 3) % 3), 8, 6, "#6c9470")
    R(50, 102, 52, 4, "#5a8060")
    R(74, 34, 3, 72, "#f3ebd9"); R(75, 34, 1, 72, "#d9ccb0"); R(50, 68, 52, 3, "#f3ebd9"); R(50, 70, 52, 1, "#d9ccb0")
    R(50, 34, 52, 1, "#d9ccb0"); R(50, 34, 1, 72, "#d9ccb0")
    R(38, 112, 76, 5, "#efe6d2"); R(38, 112, 76, 1, "#fff8e6"); R(38, 117, 76, 3, "#b9ad92"); R(40, 120, 72, 2, "#a89d84")
    return c


def curtains(closed):
    c = Cv(31, 21, 90, 102)
    R = c.R
    R(34, 23, 84, 3, "#6b4a2e"); R(34, 23, 84, 1, "#8a6240"); R(31, 21, 4, 8, "#8a6240"); R(117, 21, 4, 8, "#8a6240")
    cf = ["#e9dab3", "#dccb9f", "#cdb98e", "#dccb9f"]
    if not closed:
        for i in range(15):
            R(36 + i, 27, 1, 94, cf[i % 4]); R(97 + i, 27, 1, 94, cf[(i + 2) % 4])
        R(36, 119, 15, 3, "#b9a577"); R(97, 119, 15, 3, "#b9a577"); R(36, 27, 15, 2, "#cdb98e"); R(97, 27, 15, 2, "#cdb98e")
    else:
        for i in range(76):
            R(36 + i, 27, 1, 94, cf[i % 4])
        R(36, 119, 76, 3, "#b9a577"); R(36, 27, 76, 2, "#cdb98e"); R(73, 27, 1, 94, "#b9a577"); R(74, 27, 1, 94, "#e9dab3")
    return c


def lamp(on):
    c = Cv(6, 100, 38, 104)
    R = c.R
    R(22, 128, 4, 72, "#6b4a2e"); R(22, 128, 1, 72, "#8a6240"); R(25, 128, 1, 72, "#4a3321")
    R(14, 198, 21, 4, "#4a3321"); R(14, 198, 21, 1, "#6b4a2e")
    if on:
        ramp = ("#fbe8b0", "#f3d98f", "#ecc872", "#e0b45a"); stripe = "#fff3c4"; rim = "#c9a04a"; bulb = "#fff3c4"
    else:
        ramp = ("#d8c9a0", "#cdbb8c", "#c2ae7e", "#b49f6c"); stripe = "#e6dab8"; rim = "#a89060"; bulb = "#cfc09a"
    for i in range(22):
        w = 13 + i
        col = ramp[0] if i < 3 else (ramp[1] if i < 10 else (ramp[2] if i < 17 else ramp[3]))
        x = round(24.5 - w / 2)
        R(x, 103 + i, w, 1, col)
        R(x + math.floor(w * .35), 103 + i, max(1, math.floor(w * .18)), 1, stripe)
    R(13, 124, 23, 2, rim); R(22, 126, 6, 4, bulb)
    return c


def hutch():
    c = Cv(116, 48, 64, 158)
    R = c.R
    rnd = Rnd(11)
    R(118, 50, 60, 6, "#b88a5c"); R(118, 50, 60, 1, "#d6a672"); R(118, 55, 60, 1, "#7d5535")
    R(120, 56, 56, 148, "#9a6b43")
    for _ in range(26):
        R(121 + rnd() * 52, 57 + rnd() * 144, 1, 6 + rnd() * 18, "#8a5d38" if rnd() < .5 else "#a97849")
    R(120, 56, 2, 148, "#b88a5c"); R(174, 56, 2, 148, "#7d5535")
    R(124, 62, 48, 70, "#4a3421"); R(124, 62, 48, 3, "#3b2a1a")
    R(124, 86, 48, 3, "#9a6b43"); R(124, 86, 48, 1, "#b88a5c"); R(124, 89, 48, 2, "#3b2a1a")
    R(124, 108, 48, 3, "#9a6b43"); R(124, 108, 48, 1, "#b88a5c"); R(124, 111, 48, 2, "#3b2a1a")
    for i in range(4):
        R(127 + i * 11, 76, 8, 10, "#f2efe6"); R(128 + i * 11, 78, 6, 2, "#4a7fb0"); R(128 + i * 11, 81, 6, 1, "#c9c5b8")
        R(127 + i * 11, 77, 1, 7, "#fff"); R(127 + i * 11, 85, 8, 1, "#2a1d12")
    for i in range(3):
        R(130 + i * 14, 98, 8, 10, "#e7ddc8"); R(132 + i * 14, 98, 4, 3, "#c0563b"); R(130 + i * 14, 99, 1, 7, "#fbf6e8"); R(130 + i * 14, 107, 8, 1, "#2a1d12")
    R(128, 120, 10, 12, "#cfc7b0"); R(129, 121, 1, 9, "#e6dec8"); R(142, 122, 8, 10, "#b8c8d0"); R(143, 123, 1, 7, "#d9e6ec")
    R(154, 118, 14, 14, "#e2c27a"); R(155, 119, 3, 11, "#f0d596")
    R(122, 134, 52, 3, "#7d5535"); R(122, 134, 52, 1, "#b88a5c")
    for s in range(2):
        bx = 124 + s * 26
        R(bx, 138, 22, 62, "#8a5d38"); R(bx + 2, 140, 18, 58, "#9a6b43"); R(bx + 2, 140, 18, 1, "#b88a5c"); R(bx + 2, 197, 18, 1, "#7d5535")
        R(bx + 5, 146, 12, 46, "#a97849"); R(bx + 5, 146, 12, 1, "#c08a58"); R(bx + 5, 191, 12, 1, "#7d5535")
    R(141, 168, 2, 6, "#d8b860"); R(141, 168, 1, 2, "#fff3c4"); R(153, 168, 2, 6, "#d8b860"); R(153, 168, 1, 2, "#fff3c4")
    return c


def cabinet():
    c = Cv(182, 120, 42, 86)
    R = c.R
    R(184, 124, 38, 80, "#8e979c"); R(184, 122, 38, 3, "#b3bcc0"); R(184, 122, 38, 1, "#d3dadd")
    R(184, 125, 1, 79, "#aab3b7"); R(221, 125, 1, 79, "#6f777b")
    for d in range(2):
        dy = 129 + d * 38
        R(187, dy, 32, 34, "#7d868b"); R(187, dy, 32, 1, "#a8b1b5"); R(187, dy + 33, 32, 1, "#5f676b")
        R(187, dy, 1, 34, "#8f989c"); R(218, dy, 1, 34, "#6a7276")
        R(197, dy + 4, 12, 6, "#efefe6"); R(198, dy + 5, 10, 1, "#b9b9ae"); R(198, dy + 7, 6, 1, "#b9b9ae")
        R(198, dy + 13, 10, 3, "#cdd4d7"); R(198, dy + 13, 10, 1, "#f1f5f6"); R(198, dy + 16, 10, 1, "#8f989c")
    R(184, 200, 38, 4, "#6f777b")
    return c


def desk():
    c = Cv(18, 206, 236, 94)
    R = c.R
    rnd = Rnd(23)
    # translucent floor shadow
    R(24, 286, 224, 10, (40, 25, 10, 130)); R(20, 294, 232, 5, (40, 25, 10, 80))
    R(36, 232, 200, 52, "#4a3421"); R(36, 232, 200, 5, "#352616")
    R(32, 232, 10, 54, "#a67c52"); R(32, 232, 2, 54, "#c39a68"); R(230, 232, 10, 54, "#a67c52"); R(238, 232, 2, 54, "#8a6240")
    R(170, 232, 60, 54, "#b88b5e"); R(170, 232, 60, 1, "#d1a574"); R(170, 232, 1, 54, "#c39a68")
    for d in range(2):
        yy = 238 + d * 24
        R(174, yy, 52, 20, "#a67c52"); R(174, yy, 52, 1, "#c9a074"); R(174, yy + 19, 52, 1, "#7d5535")
        R(176, yy + 2, 48, 16, "#b08358"); R(196, yy + 7, 8, 3, "#d8b860"); R(196, yy + 7, 8, 1, "#fff3c4"); R(196, yy + 10, 8, 1, "#9c7a2a")
    R(24, 208, 222, 18, "#d2a878"); R(24, 208, 222, 2, "#e8c598"); R(24, 209, 222, 1, "#dcb584")
    for _ in range(40):
        R(26 + rnd() * 210, 210 + rnd() * 14, 8 + rnd() * 24, 1, "#c39a68" if rnd() < .5 else "#dcb584")
    R(24, 226, 222, 6, "#a67c52"); R(24, 226, 222, 1, "#8a6240"); R(24, 231, 222, 1, "#6f4e30"); R(24, 227, 222, 1, "#b88b5e")
    return c


def tower():
    c = Cv(128, 160, 30, 52)
    R = c.R
    R(130, 162, 26, 48, "#d8cdb4"); R(130, 162, 26, 2, "#efe6d0"); R(130, 162, 2, 48, "#c4b99f"); R(154, 162, 2, 48, "#b3a88f"); R(130, 208, 26, 2, "#a89d84")
    R(134, 170, 18, 5, "#8d8470"); R(135, 171, 16, 1, "#6f6755"); R(134, 180, 18, 5, "#8d8470"); R(135, 181, 16, 1, "#6f6755"); R(136, 176, 14, 2, "#a89d84")
    for i in range(4):
        R(134, 190 + i * 2, 12, 1, "#b3a88f")
    R(134, 198, 4, 4, "#4cd16f"); R(134, 198, 4, 1, "#9bf0b3"); R(142, 198, 8, 3, "#a89d84"); R(142, 198, 8, 1, "#c4b99f")
    return c


def crt(on):
    c = Cv(54, 146, 68, 66)
    R = c.R
    R(56, 148, 64, 56, "#d8cdb4"); R(56, 148, 64, 3, "#efe6d0"); R(56, 148, 3, 56, "#c4b99f"); R(117, 148, 3, 56, "#b3a88f"); R(56, 202, 64, 2, "#a89d84")
    R(61, 153, 54, 44, "#bfb59c"); R(61, 153, 54, 1, "#a89d84"); R(61, 196, 54, 1, "#efe6d0")
    R(63, 155, 50, 40, "#10201a")
    R(63, 155, 2, 2, "#bfb59c"); R(111, 155, 2, 2, "#bfb59c"); R(63, 193, 2, 2, "#bfb59c"); R(111, 193, 2, 2, "#bfb59c")
    if on:
        for y in range(156, 195, 2):
            R(65, y, 46, 1, "#0d1a15")
        lw = [28, 36, 22, 32, 14, 26]
        for i in range(6):
            R(67, 159 + i * 5.5, lw[i], 2, "#5fe08a"); R(67, 161 + i * 5.5, lw[i], 1, "#2f7a4a")
        R(67, 192, 3, 2, "#9ff0b8")
    else:
        R(63, 155, 50, 40, "#0b1511")
    R(66, 157, 16, 1, (255, 255, 255, 64)); R(66, 158, 10, 1, (255, 255, 255, 40)); R(66, 159, 5, 1, (255, 255, 255, 24))
    R(82, 199, 14, 2, "#a89d84"); R(108, 198, 3, 3, "#e0a030" if on else "#6f6755"); R(108, 198, 3, 1, "#ffd27a" if on else "#8a7f68")
    for i in range(4):
        R(114, 168 + i * 3, 3, 1, "#b3a88f")
    R(78, 204, 20, 5, "#cbbfa4"); R(78, 204, 20, 1, "#e0d6bd"); R(70, 208, 36, 3, "#a89d84")
    return c


def keyboard():
    c = Cv(60, 214, 60, 13)
    R = c.R
    R(62, 216, 56, 9, "#cfc3a8"); R(62, 216, 56, 1, "#e6dcc4"); R(62, 224, 56, 2, "#a89d84")
    for row in range(3):
        n = 6 if row == 2 else 11
        for i in range(n):
            kx = 66 + i * 8.5 if row == 2 else 63.5 + i * 4.8
            if row == 2 and i == 5:
                R(kx - 2, 222, 8, 1.6, "#ebe3cc")
            else:
                R(kx, 217.4 + row * 2.3, 3.3, 1.7, "#ebe3cc"); R(kx, 218.9 + row * 2.3, 3.3, .5, "#b3a88f")
    return c


def mouse():
    c = Cv(120, 208, 18, 21)
    R = c.R
    R(126, 217, 9, 11, "#cfc3a8"); R(126, 217, 9, 1, "#e6dcc4"); R(130, 217, 1, 5, "#a89d84"); R(126, 227, 9, 1, "#a89d84")
    R(131, 214, 1, 3, "#8a7f68"); R(122, 210, 10, 1, "#8a7f68"); R(122, 210, 1, 5, "#8a7f68")
    return c


def duck():
    c = Cv(206, 186, 32, 24)
    R = c.R
    R(212, 196, 15, 11, "#ffd93b"); R(212, 205, 15, 2, "#e8b81f"); R(212, 196, 15, 1, "#ffe87a")
    R(221, 188, 10, 10, "#ffd93b"); R(221, 188, 10, 1, "#ffe87a"); R(223, 189, 3, 2, "#fff3a8")
    R(231, 193, 5, 3, "#ff9d2e"); R(231, 193, 5, 1, "#ffc06a"); R(231, 195, 5, 1, "#d9801c")
    R(225, 191, 2, 2, "#fff"); R(226, 191, 1, 2, "#222")
    R(208, 198, 5, 5, "#ffd93b"); R(208, 198, 5, 1, "#ffe87a")
    R(215, 199, 8, 4, "#f0c52a"); R(215, 202, 8, 1, "#d9a91a")
    R(212, 207, 15, 1, "#a8780e")
    return c


def shadow(a, b, w, h):
    c = Cv(a - 1, b - 1, w + 2, h + 2)
    c.R(a, b, w, h, SHADOW)
    return c


def dispatcher():
    """Placeholder 48 x 48 portrait of the dispatcher (headset, red-brown cardigan). Design not final."""
    img = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    def r(x, y, w, h, col):
        d.rectangle([x, y, x + w - 1, y + h - 1], fill=hexa(col))

    skin, skin_hi, skin_sh = "#e8b27a", "#f3c896", "#c98f5c"
    hair, hair_hi = "#3b2a21", "#5a4033"
    shirt, shirt_hi, shirt_sh = "#c0563b", "#d9735a", "#9a3f2a"
    band, band_hi, tip = "#4a4f57", "#6b717b", "#2a2d33"
    # shoulders and collar
    r(6, 36, 36, 12, shirt); r(8, 34, 32, 3, shirt); r(6, 36, 2, 12, shirt_hi); r(40, 38, 2, 10, shirt_sh)
    r(20, 34, 8, 4, "#f6e9cf"); r(22, 38, 4, 2, "#e0d2b4")
    # neck
    r(21, 28, 6, 7, skin_sh)
    # head
    r(14, 12, 20, 17, skin); r(14, 14, 2, 13, skin_hi); r(32, 14, 2, 13, skin_sh); r(16, 28, 16, 1, skin_sh)
    r(14, 12, 2, 2, (0, 0, 0, 0)); r(32, 12, 2, 2, (0, 0, 0, 0))
    # hair
    r(13, 7, 22, 7, hair); r(12, 10, 3, 10, hair); r(33, 10, 2, 8, hair); r(16, 8, 10, 1, hair_hi)
    r(14, 12, 8, 3, hair); r(26, 12, 8, 2, hair)
    # face
    r(19, 20, 3, 3, "#ffffff"); r(20, 20, 2, 3, "#3a2a1c"); r(26, 20, 3, 3, "#ffffff"); r(27, 20, 2, 3, "#3a2a1c")
    r(18, 17, 5, 1, hair); r(26, 17, 5, 1, hair)
    r(24, 23, 2, 3, skin_sh); r(21, 26, 7, 1, "#a8503a"); r(20, 25, 1, 1, "#a8503a"); r(28, 25, 1, 1, "#a8503a")
    r(17, 24, 3, 2, "#e89a7a"); r(30, 24, 3, 2, "#e89a7a")
    # headset
    r(12, 6, 24, 2, band); r(12, 6, 24, 1, band_hi); r(11, 8, 3, 10, band)
    r(10, 17, 5, 8, band); r(10, 17, 5, 1, band_hi); r(34, 17, 5, 8, band); r(34, 17, 5, 1, band_hi)
    r(12, 25, 2, 5, band); r(12, 29, 10, 2, band); r(20, 29, 4, 3, tip)
    return img


# ---------------------------------------------------------------- outline for hover/tap hints
def outline(img):
    """1 px cream outline around the opaque pixels, drawn outside them (canvas padded by 1)."""
    w, h = img.size
    pad = Image.new("L", (w + 2, h + 2), 0)
    pad.paste(img.split()[3].point(lambda v: 255 if v > 0 else 0), (1, 1))
    src = pad.load()
    out = Image.new("RGBA", (w + 2, h + 2), (0, 0, 0, 0))
    o = out.load()
    for y in range(h + 2):
        for x in range(w + 2):
            if src[x, y]:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < w + 2 and 0 <= ny < h + 2 and src[nx, ny]:
                    o[x, y] = (255, 233, 168, 255)
                    break
    return out


# ---------------------------------------------------------------- build
def main():
    OUT.mkdir(parents=True, exist_ok=True)
    files = {}

    def save(name, cv):
        cv.img.save(OUT / f"{name}.png")
        files[name] = {"file": f"{name}.png", "x": cv.x0, "y": cv.y0, "w": cv.w, "h": cv.h}

    save("room_wall_floor", wall_floor())
    save("window_view", window_view())
    save("curtains_open", curtains(False)); save("curtains_closed", curtains(True))
    save("lamp_off", lamp(False)); save("lamp_on", lamp(True))
    save("hutch", hutch())
    save("filing_cabinet", cabinet())
    save("desk", desk())
    save("shadow_monitor", shadow(54, 207, 70, 3))
    save("shadow_tower", shadow(128, 209, 32, 3))
    save("shadow_keyboard", shadow(60, 224, 60, 2))
    save("shadow_mouse", shadow(124, 225, 12, 2))
    save("shadow_duck", shadow(208, 206, 20, 3))
    save("computer_tower", tower())
    save("computer_crt_on", crt(True)); save("computer_crt_off", crt(False))
    save("keyboard", keyboard())
    save("mouse", mouse())
    save("duck", duck())

    chars = ROOT / "assets" / "characters"
    chars.mkdir(parents=True, exist_ok=True)
    dispatcher().save(chars / "dispatcher_portrait.png")

    # hover/tap-hint outlines for interactive sprites (padded by 1 px, so offset by -1)
    for name in ("lamp_off", "lamp_on", "curtains_open", "curtains_closed", "computer_crt_on", "computer_crt_off", "duck", "filing_cabinet"):
        im = Image.open(OUT / f"{name}.png")
        o = outline(im)
        o.save(OUT / f"{name}_outline.png")
        f = files[name]
        files[f"{name}_outline"] = {"file": f"{name}_outline.png", "x": f["x"] - 1, "y": f["y"] - 1, "w": f["w"] + 2, "h": f["h"] + 2}

    # draw order (back to front); state groups pick one file by state
    order = [
        "room_wall_floor", "window_view",
        {"group": "curtains", "state_key": "curtains", "states": {"open": "curtains_open", "closed": "curtains_closed"}},
        {"group": "lamp", "state_key": "lamp", "states": {"off": "lamp_off", "on": "lamp_on"}},
        "hutch", "filing_cabinet", "desk",
        "shadow_monitor", "shadow_tower", "shadow_keyboard", "shadow_mouse", "shadow_duck",
        "computer_tower",
        {"group": "computer", "state_key": "computer", "states": {"on": "computer_crt_on", "off": "computer_crt_off"}},
        "keyboard", "mouse", "duck",
    ]
    manifest = {
        "canvas": [360, 400],
        "scale": "native pixels at 360 x 400; scale up by whole numbers only (3x on a 1080-wide phone)",
        "files": files,
        "order": order,
        "defaults": {"curtains": "open", "lamp": "on", "computer": "on"},
        "interactions": [
            {"id": "lamp", "sprite_group": "lamp", "type": "toggle",
             "toggles": "lamp", "values": ["on", "off"],
             "effects": ["lamp glow light on/off", "shade changes between lit and unlit"],
             "persist": "profile.office.lamp"},
            {"id": "window", "sprite_group": "curtains", "type": "toggle",
             "toggles": "curtains", "values": ["open", "closed"],
             "effects": ["window light beam and dust motes on/off", "room dims when closed"],
             "persist": "profile.office.curtains"},
            {"id": "computer", "sprite_group": "computer", "type": "action", "action": "open_tasks",
             "effects": ["opens the task list: the day's batches and lessons"]},
            {"id": "duck", "sprite": "duck", "type": "action", "action": "open_notes",
             "effects": ["opens notes and ideas"], "sound": "squeak (to be added)"},
            {"id": "filing_cabinet", "sprite": "filing_cabinet", "type": "action", "action": "open_records",
             "effects": ["opens saved gameplay records: fastest, most efficient, best stars"]},
        ],
        "not_interactive_yet": ["hutch", "keyboard", "mouse", "computer_tower", "desk"],
    }
    (OUT / "manifest.json").write_text(json.dumps(manifest, indent=2), encoding="utf-8")
    write_preview(manifest)
    print(f"wrote {len(files)} sprites, manifest.json and preview.html")


def write_preview(manifest):
    data = {}
    for k, v in manifest["files"].items():
        data[k] = "data:image/png;base64," + base64.b64encode((OUT / v["file"]).read_bytes()).decode()
    html = PREVIEW_HTML.replace("__MANIFEST__", json.dumps(manifest)).replace("__DATA__", json.dumps(data))
    PREVIEW.write_text(html, encoding="utf-8")


PREVIEW_HTML = r"""<!doctype html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Office assets preview</title>
<style>
body{margin:0;background:#1d1510;color:#f6e9cf;font-family:system-ui,sans-serif;display:flex;flex-direction:column;align-items:center}
.stage{position:relative;width:min(100vw,420px);aspect-ratio:360/400;margin-top:10px;border:3px solid #24170f;border-radius:14px;overflow:hidden;touch-action:manipulation}
.stage canvas{position:absolute;left:0;top:0;width:100%;height:100%}
#px{image-rendering:pixelated;image-rendering:crisp-edges}
.bar{display:flex;gap:8px;margin:10px;width:min(100vw,420px);padding:0 6px;box-sizing:border-box}
button{flex:1;padding:10px;border-radius:8px;border:2px solid #cfb98d;background:#f6e9cf;font:700 13px system-ui;color:#3a2a1c}
.panel{position:absolute;left:10px;right:10px;bottom:10px;background:#fbf6ea;color:#3a2a1c;border:2px solid #cfb98d;border-radius:10px;padding:10px 12px;font:13px/1.4 system-ui;display:none}
.panel b{font:700 14px Georgia}
p.note{font-size:12px;color:#b9a587;max-width:420px;padding:0 12px;text-align:center}
</style></head><body>
<div class="stage" id="stage">
 <canvas id="px" width="360" height="400"></canvas>
 <canvas id="hint" width="360" height="400" style="image-rendering:pixelated;pointer-events:none"></canvas>
 <canvas id="fx" width="720" height="800" style="pointer-events:none"></canvas>
 <div class="panel" id="panel"></div>
</div>
<div class="bar"><button onclick="hints()">Show what's tappable</button><button onclick="reset()">Reset</button></div>
<p class="note">Tap the lamp, the window curtains, the computer or the duck. Each sprite is its own PNG, composed from manifest.json. Lighting is a separate layer.</p>
<script>
var M=__MANIFEST__, D=__DATA__;
var imgs={}, loaded=0, total=Object.keys(D).length;
for(var k in D){(function(k){var i=new Image();i.onload=function(){if(++loaded==total)go();};i.src=D[k];imgs[k]=i;})(k);}
var st=Object.assign({},M.defaults);
var px=document.getElementById('px'),pc=px.getContext('2d');pc.imageSmoothingEnabled=false;
var hc=document.getElementById('hint').getContext('2d');
var fxc=document.getElementById('fx'),g=fxc.getContext('2d');
function fileFor(e){return typeof e=='string'?e:e.states[st[e.state_key]];}
function draw(){pc.clearRect(0,0,360,400);M.order.forEach(function(e){var f=fileFor(e),m=M.files[f];pc.drawImage(imgs[f],m.x,m.y);});}
var lit={};
function mk(fn){var c=document.createElement('canvas');c.width=720;c.height=800;fn(c.getContext('2d'));return c;}
function build(){
 lit.lamp=mk(function(l){var r=l.createRadialGradient(65,336,8,65,336,440);r.addColorStop(0,'rgba(255,214,140,.55)');r.addColorStop(.5,'rgba(255,190,110,.18)');r.addColorStop(1,'rgba(40,20,0,0)');l.fillStyle=r;l.fillRect(0,0,720,800);});
 lit.screen=mk(function(l){var m=l.createRadialGradient(235,470,6,235,470,150);m.addColorStop(0,'rgba(120,255,170,.22)');m.addColorStop(1,'rgba(120,255,170,0)');l.fillStyle=m;l.fillRect(0,0,720,800);});
 lit.window=mk(function(l){var w=l.createLinearGradient(120,120,360,700);w.addColorStop(0,'rgba(190,225,255,.26)');w.addColorStop(1,'rgba(190,225,255,0)');l.fillStyle=w;l.beginPath();l.moveTo(116,230);l.lineTo(290,230);l.lineTo(470,700);l.lineTo(180,700);l.closePath();l.fill();});
 lit.vig=mk(function(l){var v=l.createRadialGradient(360,400,230,360,400,560);v.addColorStop(0,'rgba(0,0,0,0)');v.addColorStop(1,'rgba(20,8,0,.5)');l.fillStyle=v;l.fillRect(0,0,720,800);});
}
var motes=[];for(var i=0;i<16;i++)motes.push({x:130+Math.random()*180,y:240+Math.random()*320,s:.15+Math.random()*.3,r:1+Math.random()*1.4,p:Math.random()*6});
var dim=0;
function frame(t){
 g.clearRect(0,0,720,800);
 var target=(st.curtains=='closed'?.28:0)+(st.lamp=='off'?.22:0);dim+=(target-dim)*.12;
 if(st.lamp=='on')g.drawImage(lit.lamp,0,0);
 if(st.computer=='on')g.drawImage(lit.screen,0,0);
 if(st.curtains=='open'){g.drawImage(lit.window,0,0);
  for(var i=0;i<motes.length;i++){var m=motes[i];var yy=(m.y+t*.1*m.s)%560+220;var xx=m.x+Math.sin(t/1400+m.p)*10+(yy-220)*.25;g.fillStyle='rgba(255,246,214,'+(.35+.25*Math.sin(t/700+m.p))+')';g.beginPath();g.arc(xx,yy,m.r,0,6.3);g.fill();}}
 g.drawImage(lit.vig,0,0);
 if(dim>.01){g.fillStyle='rgba(15,8,2,'+dim+')';g.fillRect(0,0,720,800);}
 requestAnimationFrame(frame);
}
function opaque(file,x,y){var m=M.files[file];var lx=x-m.x,ly=y-m.y;if(lx<0||ly<0||lx>=m.w||ly>=m.h)return false;
 var c=opaque.c||(opaque.c=document.createElement('canvas'));c.width=m.w;c.height=m.h;var cx=c.getContext('2d');cx.clearRect(0,0,m.w,m.h);cx.drawImage(imgs[file],0,0);return cx.getImageData(lx,ly,1,1).data[3]>0;}
function groupEntry(name){return M.order.filter(function(e){return typeof e!='string'&&e.group==name;})[0];}
function spriteFile(it){return it.sprite_group?fileFor(groupEntry(it.sprite_group)):it.sprite;}
function hit(x,y){var list=M.interactions.slice().reverse();
 for(var i=0;i<list.length;i++){var it=list[i];var m=M.files[spriteFile(it)];if(x>=m.x-4&&x<m.x+m.w+4&&y>=m.y-4&&y<m.y+m.h+4)return it;}
 // tap targets are the sprite's bounding box plus 4 px (easy to hit with a thumb); the window also has a wider area
 if(x>=42&&x<=152&&y>=30&&y<=165)return M.interactions.filter(function(i){return i.id=='window';})[0];
 return null;}
var panel=document.getElementById('panel');
function show(h){panel.innerHTML=h;panel.style.display='block';clearTimeout(show.t);show.t=setTimeout(function(){panel.style.display='none';},3200);}
function act(it){
 if(it.type=='toggle'){var a=it.values;st[it.toggles]=st[it.toggles]==a[0]?a[1]:a[0];draw();show('<b>'+it.id+'</b>: '+st[it.toggles]);}
 else if(it.action=='open_tasks'){show('<b>Tasks</b><br>Batch 001 waiting<br>Level 1 · Lesson A: highlight the digits<br><i>(this would open the lesson list)</i>');}
 else if(it.action=='open_records'){show('<b>Records</b><br>Fastest, most efficient, best stars.<br><i>(this would open the saved gameplay records)</i>');}
 else if(it.action=='open_notes'){show('<b>Notes &amp; ideas</b><br>Your saved patterns and thoughts live here.<br><i>(this would open the notepad; squeak sound)</i>');}
}
document.getElementById('stage').addEventListener('click',function(e){
 var r=px.getBoundingClientRect();var x=Math.floor((e.clientX-r.left)/r.width*360),y=Math.floor((e.clientY-r.top)/r.height*400);
 var it=hit(x,y);if(it)act(it);});
function hints(){hc.clearRect(0,0,360,400);M.interactions.forEach(function(it){var f=spriteFile(it)+'_outline';var m=M.files[f];if(m)hc.drawImage(imgs[f],m.x,m.y);});
 if(M.interactions.some(function(i){return i.id=='window';}))drawWin();
 clearTimeout(hints.t);hints.t=setTimeout(function(){hc.clearRect(0,0,360,400);},1800);}
function drawWin(){var f=fileFor(groupEntry('curtains'))+'_outline';var m=M.files[f];hc.drawImage(imgs[f],m.x,m.y);}
function reset(){st=Object.assign({},M.defaults);draw();}
function go(){build();draw();requestAnimationFrame(frame);}
</script></body></html>
"""

if __name__ == "__main__":
    main()
