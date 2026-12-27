# -*- coding: utf-8 -*-
"""Generate all artwork, music, sound effects and short videos for the
Wuxia Jianghu (武侠仿真) zContextEngine sample project.

Everything is procedural (no AI image generation, no external downloads).
Run:  python gen_assets.py
"""
import math
import os
import random
import struct
import wave
from array import array

from PIL import Image, ImageDraw, ImageFilter
import imageio_ffmpeg

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
RES = os.path.join(ROOT, "resources")
IMG_DIR = os.path.join(RES, "img")
AUD_DIR = os.path.join(RES, "audio")
VID_DIR = os.path.join(RES, "video")
for d in (IMG_DIR, AUD_DIR, VID_DIR):
    os.makedirs(d, exist_ok=True)

W, H = 720, 420
random.seed(20261228)


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def vgrad(size, top, bottom):
    w, h = size
    img = Image.new("RGB", size, bottom)
    px = img.load()
    for y in range(h):
        c = lerp(top, bottom, y / max(1, h - 1))
        for x in range(w):
            px[x, y] = c
    return img


def glow(img, xy, radius, color, alpha=180):
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    x, y = xy
    for i in range(8, 0, -1):
        r = int(radius * i / 8)
        a = int(alpha * (1 - i / 9) ** 1.5)
        d.ellipse([x - r, y - r, x + r, y + r], fill=color + (a,))
    layer = layer.filter(ImageFilter.GaussianBlur(max(2, radius // 7)))
    img.paste(layer, (0, 0), layer)


def mountains(d, base_y, color, seed, amp=110, step=70, width=W):
    rnd = random.Random(seed)
    pts = [(-40, base_y)]
    x = -40
    while x < width + 60:
        peak = base_y - rnd.randint(amp // 2, amp)
        pts.append((x + step // 2, peak))
        pts.append((x + step, base_y - rnd.randint(10, amp // 3)))
        x += step
    pts += [(width + 40, base_y), (width + 40, H + 10), (-40, H + 10)]
    d.polygon(pts, fill=color)


def add_clouds(img, seed, color=(230, 220, 200), alpha=36, count=7):
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    rnd = random.Random(seed)
    for _ in range(count):
        cx = rnd.randint(-40, W + 40)
        cy = rnd.randint(30, 190)
        for k in range(rnd.randint(3, 6)):
            rx = rnd.randint(50, 130)
            ry = rnd.randint(12, 30)
            ox = cx + rnd.randint(-90, 90)
            oy = cy + rnd.randint(-16, 16)
            d.ellipse([ox - rx, oy - ry, ox + rx, oy + ry], fill=color + (alpha,))
    layer = layer.filter(ImageFilter.GaussianBlur(10))
    img.paste(layer, (0, 0), layer)


def save(img, name, quality=92):
    p = os.path.join(IMG_DIR, name)
    img.save(p, "PNG", optimize=True)
    print("img", name, os.path.getsize(p))


def draw_roof(d, cx, y, w, color=(14, 12, 12)):
    d.polygon([(cx - w // 2 - 16, y + 14), (cx, y), (cx + w // 2 + 16, y + 14),
               (cx + w // 2, y + 22), (cx - w // 2, y + 22)], fill=color)


def scene_inn(t=0.0):
    img = vgrad((W, H), (24, 20, 34), (70, 43, 32)).convert("RGB")
    glow(img, (150, 110), 130, (245, 200, 120), 70)
    d = ImageDraw.Draw(img)
    mountains(d, 290, (23, 20, 26), 11, amp=80, step=95)
    # ground
    d.rectangle([0, 338, W, H], fill=(30, 23, 19))
    # inn building
    bx, by, bw = 360, 180, 330
    top = 196
    d.rectangle([bx - bw // 2, top, bx + bw // 2, 342], fill=(42, 28, 20))
    d.rectangle([bx - bw // 2, top, bx + bw // 2, top + 12], fill=(24, 16, 12))
    draw_roof(d, bx, top - 40, bw + 30)
    draw_roof(d, bx - bw // 2 + 4, top + 14, 150, (17, 13, 11))
    draw_roof(d, bx + bw // 2 - 4, top + 14, 150, (17, 13, 11))
    # windows warm
    for i in range(5):
        wx = bx - bw // 2 + 34 + i * 62
        d.rectangle([wx, top + 56, wx + 40, top + 102], fill=(255, 190, 90))
        d.line([wx + 20, top + 56, wx + 20, top + 102], fill=(80, 42, 18), width=3)
        d.line([wx, top + 79, wx + 40, top + 79], fill=(80, 42, 18), width=3)
    # door
    d.rectangle([bx - 30, top + 104, bx + 30, 342], fill=(92, 48, 23))
    d.line([bx, top + 104, bx, 342], fill=(40, 20, 10), width=3)
    glow(img, (bx - 115, top + 34), 40, (255, 150, 60), 150)
    glow(img, (bx + 115, top + 34), 40, (255, 150, 60), 150)
    d = ImageDraw.Draw(img)
    for lx in (bx - 115, bx + 115):
        d.line([lx, top + 34, lx, top + 66], fill=(60, 30, 15), width=3)
        d.ellipse([lx - 11, top + 64, lx + 11, top + 86], fill=(235, 90, 40))
        glow(img, (lx, top + 75), 30, (255, 140, 50), 140)
        d = ImageDraw.Draw(img)
    # banner / sign
    d.rectangle([bx - 54, top + 20, bx + 54, top + 54], fill=(30, 18, 12), outline=(160, 108, 58), width=2)
    for i in range(3):
        cx = bx - 28 + i * 28
        d.line([cx, top + 27, cx + 8, top + 48], fill=(236, 190, 110), width=3)
    # road foreground
    d.rectangle([0, 338, W, H], fill=(25, 20, 18))
    add_clouds(img, 5, alpha=22)
    return img


def scene_road(t=0.0):
    img = vgrad((W, H), (18, 30, 46), (98, 82, 68))
    glow(img, (580, 88), 95, (230, 232, 215), 150)
    d = ImageDraw.Draw(img)
    d.ellipse([556, 64, 604, 112], fill=(240, 236, 210))
    mountains(d, 270, (30, 42, 56), 21, amp=150, step=88)
    mountains(d, 318, (40, 46, 48), 22, amp=105, step=70)
    d.polygon([(0, 350), (240, 300), (430, 342), (720, 312), (720, H), (0, H)], fill=(84, 70, 51))
    d.polygon([(230, H), (350, 330), (420, 330), (560, H)], fill=(118, 99, 72))
    # pine silhouettes
    for x, s in ((70, 1.0), (130, 0.7), (660, 0.9)):
        base = 330
        d.rectangle([x - 5, base - 120 * s, x + 5, base], fill=(18, 24, 24))
        for k in range(4):
            yy = base - 110 * s + k * 28 * s
            ww = 42 * s - k * 6 * s
            d.polygon([(x - ww, yy + 30 * s), (x, yy), (x + ww, yy + 30 * s)], fill=(20, 30, 28))
    # drifting leaves

    rnd = random.Random(77)
    for _ in range(18):
        x = (rnd.randint(0, W) + int(t * 90)) % W
        y = (rnd.randint(180, 390) + int(t * 40)) % 390
        d.ellipse([x, y, x + 6, y + 3], fill=(196, 138, 50))
    add_clouds(img, 3, (210, 220, 235), 30, 4)
    return img


def scene_stronghold(t=0.0):
    img = vgrad((W, H), (20, 16, 20), (64, 38, 28))
    glow(img, (360, 280), 180, (240, 130, 50), 50)
    d = ImageDraw.Draw(img)
    mountains(d, 260, (26, 20, 20), 41, amp=130, step=80)
    # palisade wall
    d.rectangle([0, 300, W, H], fill=(34, 24, 20))
    for x in range(20, W, 34):
        d.rectangle([x, 250, x + 20, 360], fill=(54, 37, 27))
        d.polygon([(x, 250), (x + 10, 230), (x + 20, 250)], fill=(64, 44, 31))
    # gate tower
    gx = 360
    d.rectangle([gx - 120, 170, gx + 120, 360], fill=(45, 30, 22))
    draw_roof(d, gx, 140, 280)
    draw_roof(d, gx, 204, 220, (20, 15, 12))
    d.rectangle([gx - 48, 240, gx + 48, 360], fill=(24, 17, 13))
    for i in range(-1, 2):
        for j in range(4):
            d.ellipse([gx + i * 24 - 4, 255 + j * 22, gx + i * 24 + 4, 263 + j * 22], fill=(150, 112, 62))
    for lx in (gx - 150, gx + 150):
        d.rectangle([lx - 3, 170, lx + 3, 300], fill=(30, 20, 15))
        f = int(8 + 4 * math.sin(t * 8 + lx))
        glow(img, (lx, 190), 55 + f, (255, 130, 40), 150)
        d = ImageDraw.Draw(img)
        d.polygon([(lx - 12, 200), (lx, 164 - f), (lx + 12, 200)], fill=(255, 150, 50))
        d.polygon([(lx - 6, 200), (lx, 178 - f), (lx + 6, 200)], fill=(255, 225, 120))
    add_clouds(img, 9, (80, 60, 60), 22, 5)
    return img


def scene_well(t=0.0):
    img = vgrad((W, H), (30, 42, 52), (92, 96, 82))
    d = ImageDraw.Draw(img)
    mountains(d, 230, (36, 52, 58), 51, amp=120, step=86)
    d.rectangle([0, 330, W, H], fill=(64, 58, 45))
    # village roofs
    for cx, cy, w in ((100, 290, 130), (600, 280, 150)):
        d.rectangle([cx - w // 2, cy, cx + w // 2, 345], fill=(72, 54, 40))
        draw_roof(d, cx, cy - 24, w, (38, 32, 28))
        d.rectangle([cx - 14, cy + 28, cx + 14, 345], fill=(34, 26, 20))
    # old tree
    d.rectangle([260, 200, 284, 370], fill=(42, 30, 22))
    d.line([272, 260, 200, 190], fill=(42, 30, 22), width=14)
    d.line([276, 230, 350, 160], fill=(42, 30, 22), width=12)
    rnd = random.Random(4)
    for _ in range(26):
        x = rnd.randint(170, 380)
        y = rnd.randint(130, 230)
        d.ellipse([x, y, x + 38, y + 24], fill=(44, 66, 48))
    # stone well
    wx, wy = 470, 322
    d.ellipse([wx - 68, wy - 24, wx + 68, wy + 24], fill=(108, 102, 90), outline=(70, 66, 58), width=4)
    d.rectangle([wx - 64, wy, wx + 64, wy + 58], fill=(96, 92, 82))
    for k in range(5):
        x = wx - 60 + k * 26
        d.line([x, wy + 2, x, wy + 56], fill=(70, 67, 60), width=2)
    d.ellipse([wx - 50, wy - 14, wx + 50, wy + 14], fill=(18, 50, 62))
    d.ellipse([wx - 30, wy - 6, wx + 20, wy + 8], fill=(40, 110, 120))
    # rope and bucket
    d.line([wx, 208, wx, 300], fill=(160, 130, 90), width=4)
    d.rectangle([wx - 16, 300, wx + 16, 330], fill=(104, 72, 42), outline=(56, 36, 22), width=2)
    # poles
    d.rectangle([wx - 84, 196, wx - 76, 350], fill=(50, 36, 26))
    d.rectangle([wx + 76, 196, wx + 84, 350], fill=(50, 36, 26))
    d.rectangle([wx - 90, 190, wx + 90, 202], fill=(58, 42, 30))
    add_clouds(img, 12, (210, 220, 220), 24, 4)
    return img


def scene_well_glow(t=0.0):
    img = scene_well(t).convert("RGB")
    glow(img, (470, 326), 90, (70, 210, 220), 170)
    d = ImageDraw.Draw(img)
    d.ellipse([440, 318, 500, 338], fill=(80, 210, 214), outline=(170, 250, 250), width=2)
    d.ellipse([458, 323, 478, 333], fill=(225, 255, 250))
    return img


def scene_temple(t=0.0):
    img = vgrad((W, H), (22, 18, 30), (66, 48, 52))
    glow(img, (520, 96), 100, (220, 210, 200), 80)
    d = ImageDraw.Draw(img)
    d.ellipse([500, 74, 544, 118], fill=(224, 216, 200))
    mountains(d, 250, (30, 26, 36), 61, amp=120, step=85)
    d.rectangle([0, 328, W, H], fill=(44, 36, 32))
    # ruined temple
    bx = 340
    d.rectangle([bx - 150, 200, bx + 150, 360], fill=(62, 46, 40))
    draw_roof(d, bx, 150, 360, (22, 18, 18))
    # broken roof gap
    d.polygon([(bx + 60, 150), (bx + 150, 164), (bx + 150, 178), (bx + 100, 170)], fill=(30, 26, 34))
    # pillars
    for px in (bx - 150, bx - 72, bx + 72, bx + 150):
        d.rectangle([px - 11, 200, px + 11, 360], fill=(80, 36, 28))
    # dark door and broken wall
    d.rectangle([bx - 50, 228, bx + 50, 360], fill=(18, 14, 14))
    d.polygon([(bx + 80, 360), (bx + 150, 300), (bx + 150, 360)], fill=(34, 28, 28))
    # murals on side wall
    d.rectangle([bx - 138, 236, bx - 86, 330], fill=(88, 68, 54), outline=(40, 30, 25), width=2)
    for k in range(4):
        d.line([bx - 130 + k * 10, 250 + k * 12, bx - 100 + k * 4, 330], fill=(190, 150, 86), width=2)
    # hanging bell
    d.line([bx + 100, 200, bx + 100, 228], fill=(90, 80, 70), width=3)
    d.polygon([(bx + 86, 252), (bx + 100, 226), (bx + 114, 252)], fill=(86, 74, 54))
    # glowing sword shadow silhouette in doorway
    glow(img, (bx, 300), 70, (120, 190, 220), 70)
    d = ImageDraw.Draw(img)
    d.line([bx - 8, 336, bx + 10, 270], fill=(190, 232, 240), width=3)
    add_clouds(img, 15, (200, 190, 210), 26, 4)
    return img


def scene_temple_mural(t=0.0):
    img = scene_temple(t)
    d = ImageDraw.Draw(img)
    # highlight mural
    d.rectangle([190, 230, 280, 350], outline=(250, 200, 110), width=3)
    glow(img, (235, 290), 70, (255, 200, 100), 90)
    return img


def scene_mural_detail(t=0.0):
    img = vgrad((W, H), (74, 56, 42), (38, 30, 24))
    d = ImageDraw.Draw(img)
    # aged parchment texture borders
    for i in range(60):
        x = random.randint(0, W)
        y = random.randint(0, H)
        d.line([x, y, x + random.randint(4, 24), y + random.randint(-3, 3)], fill=(92, 70, 50), width=1)
    d.rectangle([40, 30, W - 40, H - 30], outline=(170, 130, 80), width=4)
    # stylized figure with sword and clouds
    for k in range(5):
        d.arc([80 + k * 36, 60 + k * 8, 300 + k * 30, 180 + k * 8], 190, 350, fill=(200, 160, 96), width=3)
    d.ellipse([350, 80, 382, 112], fill=(228, 190, 120))
    d.line([366, 112, 356, 210], fill=(236, 200, 130), width=7)
    d.line([356, 210, 330, 300], fill=(236, 200, 130), width=6)
    d.line([356, 210, 390, 300], fill=(236, 200, 130), width=6)
    d.line([356, 150, 300, 120], fill=(236, 200, 130), width=5)
    d.line([330, 118, 230, 150], fill=(250, 230, 170), width=4)
    d.line([250, 146, 235, 130], fill=(250, 230, 170), width=6)
    # radiating strokes
    for k in range(12):
        a = k * math.pi / 6
        x1 = 320 + int(90 * math.cos(a))
        y1 = 190 + int(90 * math.sin(a))
        x2 = 320 + int(150 * math.cos(a))
        y2 = 190 + int(150 * math.sin(a))
        d.line([x1, y1, x2, y2], fill=(180, 140, 84), width=2)
    d.rectangle([60, 336, 250, 382], outline=(180, 140, 84), width=2)
    for k in range(6):
        d.line([75 + k * 28, 348, 75 + k * 28 + 12, 372], fill=(220, 180, 110), width=2)
    return img


def scene_finale(t=0.0):
    img = vgrad((W, H), (34, 26, 54), (200, 106, 62))
    sun_y = int(250 - 50 * t)
    glow(img, (360, sun_y), 180, (255, 190, 90), 170)
    d = ImageDraw.Draw(img)
    d.ellipse([320, sun_y - 40, 400, sun_y + 40], fill=(255, 224, 150))
    mountains(d, 300, (58, 42, 54), 71, amp=150, step=90)
    mountains(d, 345, (34, 28, 38), 72, amp=95, step=70)
    # traveling swordsman silhouette on hill
    hx, hy = 360, 300
    d.ellipse([hx - 9, hy - 76, hx + 9, hy - 54], fill=(18, 14, 18))
    d.polygon([(hx - 14, hy - 54), (hx + 14, hy - 54), (hx + 20, hy), (hx - 20, hy)], fill=(18, 14, 18))
    d.line([hx + 16, hy - 46, hx + 54, hy - 96], fill=(230, 220, 200), width=3)
    d.line([hx + 40, hy - 82, hx + 58, hy - 100], fill=(230, 220, 200), width=5)
    # birds
    for bx, by in ((230, 120), (260, 100), (500, 130)):
        off = int(10 * math.sin(t * 6 + bx))
        d.line([bx - 12, by - off, bx, by, bx + 12, by - off], fill=(30, 24, 32), width=3)
    add_clouds(img, 19, (255, 210, 170), 36, 6)
    return img


def avatar(kind):
    size = 220
    if kind == "hero":
        bg = ((40, 52, 70), (120, 140, 150))
        robe = (44, 78, 110)
        accent = (210, 190, 150)
        hat = False
    elif kind == "bandit":
        bg = ((46, 32, 26), (110, 74, 46))
        robe = (78, 52, 34)
        accent = (190, 60, 40)
        hat = True
    elif kind == "chief":
        bg = ((58, 24, 22), (130, 54, 38))
        robe = (104, 34, 30)
        accent = (232, 180, 70)
        hat = True
    else:
        bg = ((16, 18, 28), (54, 62, 86))
        robe = (20, 22, 34)
        accent = (170, 210, 230)
        hat = True
    img = vgrad((size, size), bg[0], bg[1])
    d = ImageDraw.Draw(img)
    # shoulders / robe
    d.ellipse([45, 150, 175, 270], fill=robe)
    d.polygon([(70, 190), (110, 160), (150, 190), (140, 220), (80, 220)], fill=tuple(min(255, c + 18) for c in robe))
    # neck
    d.rectangle([96, 132, 124, 162], fill=(206, 162, 120))
    # head
    d.ellipse([72, 52, 148, 140], fill=(222, 178, 134))
    # hair / hat
    d.pieslice([66, 42, 154, 126], 180, 360, fill=(22, 18, 18))
    if hat:
        d.polygon([(40, 70), (110, 18), (180, 70)], fill=(38, 30, 26))
        if kind == "chief":
            d.rectangle([96, 48, 124, 60], fill=accent)
        if kind == "swordsman":
            d.polygon([(40, 70), (110, 18), (180, 70), (160, 82), (110, 46), (60, 82)], fill=(16, 18, 26))
    # eyes
    eye_col = (24, 20, 20) if kind != "swordsman" else (170, 230, 245)
    d.line([88, 94, 102, 94], fill=eye_col, width=4)
    d.line([118, 94, 132, 94], fill=eye_col, width=4)
    # brows
    d.line([84, 82, 104, 78], fill=(40, 30, 26), width=4)
    d.line([116, 78, 136, 82], fill=(40, 30, 26), width=4)
    # mouth
    if kind == "bandit":
        d.line([100, 118, 124, 114], fill=(90, 50, 40), width=3)
    else:
        d.line([102, 116, 120, 116], fill=(120, 74, 60), width=3)
    if kind == "hero":
        d.line([110, 52, 104, 34], fill=(30, 24, 24), width=5)
        d.ellipse([98, 26, 114, 42], fill=(30, 24, 24))
    if kind in ("bandit", "chief"):
        # scar
        d.line([130, 100, 138, 114], fill=(150, 80, 70), width=2)
    if kind == "chief":
        d.polygon([(92, 124), (110, 136), (128, 124)], fill=(50, 32, 26))
    # sword hilt for hero / swordsman
    if kind in ("hero", "swordsman"):
        d.line([154, 142, 196, 100], fill=accent, width=6)
        d.line([146, 118, 170, 142], fill=(240, 220, 170), width=5)
    img = img.resize((200, 200), Image.LANCZOS)
    save(img, kind + ".png")


# ---------------- audio ----------------

RATE = 22050


def write_wav(name, samples, rate=RATE):
    p = os.path.join(AUD_DIR, name)
    peak = max(1, max(abs(s) for s in samples)) if samples else 1
    scale = 1.0
    if peak > 30000:
        scale = 30000.0 / peak
    data = array("h", (int(max(-32767, min(32767, s * scale))) for s in samples))
    with wave.open(p, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(rate)
        w.writeframes(data.tobytes())
    print("wav", name, os.path.getsize(p))


def mix_sequence(total_sec, add_fn, rate=RATE):
    n = int(total_sec * rate)
    buf = [0.0] * n
    add_fn(buf, rate)
    return buf


def add_pluck(buf, rate, start, freq, dur, amp=16000, wave_type="sine", decay=3.5):
    i0 = int(start * rate)
    n = int(dur * rate)
    for i in range(n):
        idx = i0 + i
        if idx < 0 or idx >= len(buf):
            break
        t = i / rate
        env = math.exp(-decay * t / dur) * (1 - math.exp(-t * 600))
        if wave_type == "sine":
            s = math.sin(2 * math.pi * freq * t) + 0.35 * math.sin(2 * math.pi * freq * 2 * t) * math.exp(-t * 4)
        elif wave_type == "guzheng":
            s = (math.sin(2 * math.pi * freq * t) + 0.5 * math.sin(2 * math.pi * freq * 2 * t)
                 + 0.25 * math.sin(2 * math.pi * freq * 3 * t) + 0.12 * math.sin(2 * math.pi * freq * 4 * t))
        else:
            s = math.sin(2 * math.pi * freq * t)
        buf[idx] += s * env * amp


def add_noise_sweep(buf, rate, start, dur, amp=14000, f0=1800, f1=300, seed=1):
    rnd = random.Random(seed)
    i0 = int(start * rate)
    n = int(dur * rate)
    phase = 0.0
    lp = 0.0
    for i in range(n):
        idx = i0 + i
        if idx < 0 or idx >= len(buf):
            break
        t = i / n
        freq = f0 + (f1 - f0) * t
        phase += 2 * math.pi * freq / rate
        s = math.sin(phase) * 0.55 + (rnd.random() * 2 - 1) * 0.45
        lp = lp * 0.55 + s * 0.45
        env = math.sin(math.pi * t) ** 0.7 * math.exp(-t * 1.2)
        buf[idx] += lp * env * amp


def add_drum(buf, rate, start, amp=18000, f0=120, dur=0.28):
    i0 = int(start * rate)
    n = int(dur * rate)
    phase = 0.0
    for i in range(n):
        idx = i0 + i
        if idx < 0 or idx >= len(buf):
            break
        t = i / n
        f = f0 * (1.0 + 1.6 * math.exp(-t * 12))
        phase += 2 * math.pi * f / rate
        buf[idx] += math.sin(phase) * math.exp(-t * 6) * amp


def bgm_file(name, notes, tempo=0.42, wave_type="guzheng", drone=0.0, seed=5):
    total = len(notes) * tempo + 1.4
    buf = [0.0] * int(total * RATE)
    for i, n in enumerate(notes):
        if n:
            add_pluck(buf, RATE, i * tempo, n, tempo * 2.6, 12000, wave_type, decay=3.0)
            if i % 4 == 0:
                add_pluck(buf, RATE, i * tempo, n / 2, tempo * 4.0, 7000, "sine", decay=2.0)
    if drone:
        n = int(total * RATE)
        for i in range(n):
            t = i / RATE
            buf[i] += math.sin(2 * math.pi * drone * t) * 1600 * (0.7 + 0.3 * math.sin(t * 0.8))
    # short fade to avoid clicks on loop
    fade = int(0.05 * RATE)
    for i in range(fade):
        buf[i] *= i / fade
        buf[-1 - i] *= i / fade
    write_wav(name, buf)


def make_audio():
    # pentatonic C D E G A in different octaves
    D4, E4, G4, A4, C5, D5, E5, G5, A5 = 293.66, 329.63, 392.0, 440.0, 523.25, 587.33, 659.25, 783.99, 880.0
    G3, A3, C4 = 196.0, 220.0, 261.63
    # inn theme: gentle guzheng
    bgm_file("theme.wav", [G4, A4, C5, D5, E5, D5, C5, A4, G4, A4, C5, A4, G4, E4, D4, G3,
                           G4, A4, C5, D5, G5, E5, D5, C5, A4, C5, D5, E5, D5, C5, A4, G4],
             tempo=0.40, drone=G3 / 2)
    # road: brisker
    bgm_file("road.wav", [D4, G4, A4, D5, E5, D5, A4, G4, A4, C5, D5, G5, E5, D5, C5, A4,
                          D4, G4, A4, C5, D5, E5, G5, E5, D5, C5, A4, G4, A4, D4, G4, A4],
             tempo=0.30, drone=D4 / 2)
    # village: airy
    bgm_file("village.wav", [E4, G4, A4, C5, E5, C5, A4, G4, E4, D4, E4, G4, A4, G4, E4, D4,
                             E4, G4, C5, D5, E5, G5, E5, D5, C5, A4, G4, E4, G4, A4, C5, E4],
             tempo=0.44, wave_type="sine", drone=A3 / 2)
    # temple: mysterious minor
    bgm_file("temple.wav", [E4, G4, A4, C5, D5, C5, A4, G4, E4, D4, E4, G4, A4, C5, A4, G4,
                            E5, D5, C5, A4, G4, E4, D4, E4, G4, A4, C5, A4, G4, E4, D4, E4],
             tempo=0.46, wave_type="guzheng", drone=E4 / 4)
    # victory: bright major/pentatonic fanfare
    bgm_file("victory.wav", [C5, E5, G5, A5, G5, E5, D5, E5, G5, C5 * 2, A5, G5, E5, D5, C5, G4,
                             C5, D5, E5, G5, A5, C5 * 2, A5, G5, E5, G5, A5, G5, E5, D5, C5, E5],
             tempo=0.34, drone=C4 / 2)
    # SFX
    buf = [0.0] * int(0.12 * RATE)
    add_pluck(buf, RATE, 0.0, 880, 0.10, 9000, "sine", decay=8)
    write_wav("click.wav", buf)
    buf = [0.0] * int(0.42 * RATE)
    add_noise_sweep(buf, RATE, 0.0, 0.38, 15000, 2600, 380, 3)
    add_pluck(buf, RATE, 0.02, 1320, 0.2, 7000, "sine", decay=9)
    write_wav("sword.wav", buf)
    buf = [0.0] * int(0.36 * RATE)
    add_drum(buf, RATE, 0.0, 18000, 140, 0.2)
    add_noise_sweep(buf, RATE, 0.0, 0.18, 6000, 500, 180, 4)
    write_wav("guard.wav", buf)
    buf = [0.0] * int(0.75 * RATE)
    for k, f in enumerate((440, 554, 659, 880)):
        add_pluck(buf, RATE, k * 0.10, f, 0.5, 9000, "sine", decay=4)
    write_wav("heal.wav", buf)
    buf = [0.0] * int(0.85 * RATE)
    add_noise_sweep(buf, RATE, 0.0, 0.75, 15000, 400, 3200, 6)
    add_pluck(buf, RATE, 0.5, 1318, 0.25, 9000, "sine", decay=8)
    write_wav("skill.wav", buf)
    buf = [0.0] * int(0.5 * RATE)
    add_pluck(buf, RATE, 0.0, 1568, 0.18, 12000, "sine", decay=10)
    add_pluck(buf, RATE, 0.09, 1976, 0.25, 12000, "sine", decay=9)
    write_wav("coin.wav", buf)
    buf = [0.0] * int(0.8 * RATE)
    for k in range(3):
        t0 = 0.05 + k * 0.2
        n = int(0.16 * RATE)
        for i in range(n):
            t = i / RATE
            f = 620 + 900 * t
            buf[int(t0 * RATE) + i] += math.sin(2 * math.pi * f * t) * math.exp(-t * 28) * 13000
    write_wav("well.wav", buf)


# ---------------- video ----------------

def make_video(name, frame_fn, frames=28, fps=12):
    p = os.path.join(VID_DIR, name)
    w = imageio_ffmpeg.write_frames(
        p, (480, 270), fps=fps, codec="libx264", pix_fmt_out="yuv420p",
        macro_block_size=1,
        output_params=["-preset", "veryfast", "-crf", "24", "-movflags", "+faststart"],
    )
    w.send(None)
    try:
        for i in range(frames):
            t = i / max(1, frames - 1)
            im = frame_fn(t).resize((480, 270), Image.LANCZOS).convert("RGB")
            w.send(im.tobytes())
    finally:
        w.close()
    print("mp4", name, os.path.getsize(p))


def make_videos():
    make_video("road_intro.mp4", lambda t: scene_road(t), frames=30, fps=12)
    make_video("gate.mp4", lambda t: scene_stronghold(t), frames=30, fps=12)
    make_video("finale.mp4", lambda t: scene_finale(t), frames=36, fps=12)

    def sword_frames(t):
        img = scene_temple(0.0).copy()
        d = ImageDraw.Draw(img)
        # moving sword light slash
        cx = int(160 + 400 * t)
        cy = int(120 + 120 * t)
        glow(img, (cx, cy), 80, (150, 230, 250), 150)
        d = ImageDraw.Draw(img)
        d.line([cx - 110, cy + 60, cx + 110, cy - 60], fill=(230, 250, 255), width=5)
        d.line([cx - 70, cy + 95, cx + 70, cy - 15], fill=(140, 210, 235), width=2)
        return img
    make_video("sword_shadow.mp4", sword_frames, frames=30, fps=12)


def main():
    for fn in (scene_inn, scene_road, scene_stronghold, scene_well, scene_well_glow,
               scene_temple, scene_temple_mural, scene_mural_detail, scene_finale):
        save(fn(0.0).convert("RGB"), fn.__name__.replace("scene_", "") + ".png")
    for k in ("hero", "bandit", "chief", "swordsman"):
        avatar(k)
    make_audio()
    make_videos()
    print("done ->", RES)


if __name__ == "__main__":
    main()