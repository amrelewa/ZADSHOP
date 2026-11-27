"""Generates the demo 360° panoramas + thumbnails used by the web preview.

    python3 tools/demo_assets/generate.py

Outputs assets/demo/pano_*.jpg (2048x1024 equirectangular) and
assets/demo/thumb_*.jpg (640x360 perspective views rendered from them).
Purely procedural, no external images, so they're free to ship.
"""
import math
import os
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

W, H = 2048, 1024
OUT = os.path.join(os.path.dirname(__file__), '..', '..', 'assets', 'demo')
os.makedirs(OUT, exist_ok=True)


def lon_x(lon_deg):
    return int((lon_deg / 360 + 0.5) * W) % W


def lat_y(lat_deg):
    return int((0.5 - lat_deg / 180) * H)


def vgradient(top, bottom, y0=0, y1=H):
    arr = np.zeros((H, W, 3), np.float32)
    for y in range(H):
        t = min(1, max(0, (y - y0) / max(1, y1 - y0)))
        arr[y] = np.array(top) * (1 - t) + np.array(bottom) * t
    return arr


def to_img(arr):
    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8))


def wrap_polygon(draw, pts, fill):
    """Draw a polygon given in (lon, lat) degrees, wrapping around the seam."""
    for shift in (-360, 0, 360):
        draw.polygon([(lon_x(l + shift) if -180 <= l + shift <= 180 else (l + shift + 180) / 360 * W, lat_y(a))
                      for l, a in pts], fill=fill)


def mountains(draw, base_lat, amp, color, seed, step=4):
    rnd = random.Random(seed)
    pts = [(-180, -90)]
    h = 0
    for lon in range(-180, 181, step):
        h = max(0, min(amp, h + rnd.uniform(-amp / 4, amp / 4)))
        pts.append((lon, base_lat + h))
    pts.append((180, -90))
    draw.polygon([((l + 180) / 360 * W, lat_y(a)) for l, a in pts], fill=color)


def stage():
    img = to_img(vgradient((6, 4, 18), (40, 8, 40), 0, H // 2))
    d = ImageDraw.Draw(img, 'RGBA')
    # Light beams from the stage (in front, lon 0).
    rnd = random.Random(1)
    for i in range(14):
        lon = rnd.uniform(-35, 35)
        col = rnd.choice([(65, 186, 97), (238, 55, 62), (120, 90, 255), (255, 200, 80)])
        d.polygon([(lon_x(lon - 1), lat_y(-2)), (lon_x(lon + rnd.uniform(-60, 60) - 6), lat_y(75)),
                   (lon_x(lon + rnd.uniform(-60, 60) + 6), lat_y(75))], fill=col + (38,))
    # Stage block + screen.
    d.rectangle([lon_x(-40), lat_y(6), lon_x(40), lat_y(-8)], fill=(18, 18, 26))
    d.rectangle([lon_x(-18), lat_y(26), lon_x(18), lat_y(8)], fill=(12, 40, 24))
    d.text((lon_x(-6), lat_y(19)), '360HELM', fill=(65, 186, 97))
    # Crowd: dots below the horizon all around.
    for _ in range(9000):
        lon, lat = rnd.uniform(-180, 180), rnd.uniform(-60, -6)
        r = 2 + (-lat) / 12
        x, y = lon_x(lon), lat_y(lat)
        d.ellipse([x - r, y - r, x + r, y + r], fill=(10 + rnd.randint(0, 25), 8, 20 + rnd.randint(0, 20)))
    # Floor.
    d.rectangle([0, lat_y(-62), W, H], fill=(12, 8, 16))
    return img.filter(ImageFilter.GaussianBlur(0.6))


def desert():
    img = to_img(vgradient((255, 140, 70), (255, 210, 150), 0, H // 2))
    arr = np.array(img).astype(np.float32)
    arr[: H // 4] = arr[: H // 4] * 0.6 + np.array((40, 60, 140)) * 0.4
    img = to_img(arr)
    d = ImageDraw.Draw(img, 'RGBA')
    d.ellipse([lon_x(-6) - 40, lat_y(8) - 40, lon_x(-6) + 40, lat_y(8) + 40], fill=(255, 235, 190))
    mountains(d, 0, 9, (150, 80, 60), 3)
    mountains(d, -2, 5, (205, 130, 80), 4, step=6)
    d.rectangle([0, lat_y(-3), W, H], fill=(214, 160, 100))
    # Road straight ahead (lon 0) and behind (lon 180).
    for c in (0, 180):
        cx = lon_x(c) if c == 0 else W - 1
        d.polygon([(cx - 6, lat_y(-1)), (cx + 6, lat_y(-1)), (cx + 260, H), (cx - 260, H)], fill=(55, 55, 60))
        for k in range(8):
            y0, y1 = lat_y(-2 - k * 10), lat_y(-6 - k * 10)
            d.rectangle([cx - 2 - k, y0, cx + 2 + k, y1], fill=(240, 230, 200))
    # A red car ahead.
    d.rounded_rectangle([lon_x(-3), lat_y(-12), lon_x(5), lat_y(-17)], 8, fill=(238, 55, 62))
    return img


def harbor():
    img = to_img(vgradient((40, 120, 220), (180, 220, 250), 0, H // 2))
    d = ImageDraw.Draw(img, 'RGBA')
    rnd = random.Random(7)
    for _ in range(40):
        lon, lat = rnd.uniform(-180, 180), rnd.uniform(15, 55)
        w = rnd.uniform(40, 140)
        x, y = lon_x(lon), lat_y(lat)
        d.ellipse([x - w, y - w / 4, x + w, y + w / 4], fill=(255, 255, 255, 150))
    mountains(d, 0, 6, (60, 110, 90), 9, step=8)
    d.rectangle([0, lat_y(-1), W, H], fill=(20, 90, 150))
    for y in range(lat_y(-1), H, 6):
        d.line([(0, y), (W, y)], fill=(255, 255, 255, 18))
    for i in range(6):
        lon = -60 + i * 25
        x, y = lon_x(lon), lat_y(-4 - i % 3)
        d.polygon([(x - 30, y), (x + 30, y), (x + 20, y + 10), (x - 20, y + 10)], fill=(245, 245, 245))
        d.polygon([(x, y - 50), (x, y - 2), (x + 26, y - 2)], fill=(238, 55, 62) if i % 2 else (65, 186, 97))
    return img


def site():
    img = to_img(vgradient((120, 130, 145), (200, 205, 210), 0, H // 2))
    d = ImageDraw.Draw(img, 'RGBA')
    rnd = random.Random(11)
    for i in range(36):
        lon = -178 + i * 9.6 + rnd.uniform(0, 1)
        h = rnd.uniform(4, 22)
        d.rectangle([lon_x(lon), lat_y(h), lon_x(lon + rnd.uniform(4, 8)), lat_y(0)],
                    fill=(70 + rnd.randint(0, 40),) * 3)
    # Cranes.
    for lon in (-20, 70, 150):
        x = lon_x(lon)
        d.rectangle([x - 3, lat_y(40), x + 3, lat_y(0)], fill=(255, 190, 40))
        d.rectangle([x - 80, lat_y(40) - 4, x + 140, lat_y(40) + 2], fill=(255, 190, 40))
    d.rectangle([0, lat_y(0), W, H], fill=(110, 100, 90))
    return img


def render_view(pano, yaw_deg, pitch_deg, fov_deg=75, size=(640, 360)):
    """Same projection as shaders/equirect.frag, in numpy."""
    src = np.asarray(pano)
    w, h = size
    xs = (np.arange(w) + 0.5) / w * 2 - 1
    ys = 1 - (np.arange(h) + 0.5) / h * 2
    nx, ny = np.meshgrid(xs, ys)
    t = math.tan(math.radians(fov_deg) / 2)
    d = np.stack([nx * t * w / h, ny * t, -np.ones_like(nx)], -1)
    d /= np.linalg.norm(d, axis=-1, keepdims=True)
    p, y = math.radians(pitch_deg), math.radians(yaw_deg)
    dy = d[..., 1] * math.cos(p) - d[..., 2] * math.sin(p)
    dz = d[..., 1] * math.sin(p) + d[..., 2] * math.cos(p)
    dx = d[..., 0]
    dx, dz = dx * math.cos(y) - dz * math.sin(y), dx * math.sin(y) + dz * math.cos(y)
    u = np.arctan2(dx, -dz) / (2 * math.pi) + 0.5
    v = 0.5 - np.arcsin(np.clip(dy, -1, 1)) / math.pi
    px = np.clip((u * W).astype(int), 0, W - 1)
    py = np.clip((v * H).astype(int), 0, H - 1)
    return Image.fromarray(src[py, px])


SCENES = {'stage': stage, 'desert': desert, 'harbor': harbor, 'site': site}
VIEWS = {  # thumbnail name: (scene, yaw, pitch)
    'stage_front': ('stage', 0, 8), 'stage_crowd': ('stage', 150, -5), 'stage_lights': ('stage', 20, 30),
    'desert_road': ('desert', 0, -4), 'desert_sun': ('desert', -15, 6), 'desert_back': ('desert', 180, -2),
    'harbor_boats': ('harbor', -35, -2), 'harbor_sky': ('harbor', 100, 10),
    'site_crane': ('site', 70, 12), 'site_city': ('site', -100, 4),
}

if __name__ == '__main__':
    panos = {}
    for name, fn in SCENES.items():
        panos[name] = fn().convert('RGB')
        panos[name].save(os.path.join(OUT, f'pano_{name}.jpg'), quality=82, optimize=True)
    for name, (scene, yaw, pitch) in VIEWS.items():
        render_view(panos[scene], yaw, pitch).save(os.path.join(OUT, f'thumb_{name}.jpg'), quality=80, optimize=True)
    print('ok', sorted(os.listdir(OUT)))
