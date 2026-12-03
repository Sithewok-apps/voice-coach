"""App icon and print preview. A Python port of VoiceCoach/Design/PrintGeometry.swift (keep the two in step).

  python3 tools/make_icon.py icon VoiceCoach/Assets.xcassets/AppIcon.appiconset/icon-1024.png
  python3 tools/make_icon.py preview out.png     # a sheet of made-up voices, day and night

The icon is navy ink rings on the paper colour: 1024 x 1024, RGB (no alpha), no text.
"""
import math, sys
from PIL import Image, ImageDraw, ImageFilter, ImageChops

PAPER = (0xEF, 0xE7, 0xD6); INK = (0x1C, 0x2A, 0x4A); DARK = (0x0E, 0x0D, 0x0B)
POINTS = 360; RIPPLE_WAVES = 20.0; MIN_GAP = 0.012


def smooth(values, window):
    n = len(values); half = max(1, window // 2); out = []
    for i in range(n):
        s = w = 0.0
        for o in range(-half, half + 1):
            k = half + 1 - abs(o); s += values[(i + o) % n] * k; w += k
        out.append(s / w)
    return out


def scaled(values):
    scale = 1.6 * math.sqrt(sum(v * v for v in values) / len(values))
    if scale <= 1e-9: return [0.0] * len(values)
    return [min(1, max(-1, v / scale)) for v in values]


def outline(contour, lobes):
    n = POINTS
    if len(contour) < 2: return [0.0] * n
    src = list(contour); blend = max(2, len(src) // 12)
    for step in range(blend):
        i = len(src) - blend + step; t = (step + 1) / (blend + 1); e = t * t * (3 - 2 * t)
        src[i] = src[i] * (1 - e) + src[0] * e
    wrapped = []
    for i in range(n):
        pos = i / n * len(src); lo = min(int(pos), len(src) - 1); hi = (lo + 1) % len(src); t = pos - lo
        wrapped.append(src[lo] * (1 - t) + src[hi] * t)
    lobes = max(lobes, 2)
    wide = smooth(wrapped, n // lobes); fine = smooth(wrapped, max(3, n // (lobes * 5)))
    mean = sum(wide) / n
    broad = scaled([v - mean for v in wide]); detail = scaled([f - w for f, w in zip(fine, wide)])
    return [min(0.5, max(-0.5, 0.36 * b + 0.17 * d)) for b, d in zip(broad, detail)]


def plan(d):
    clamp = lambda v: min(max(v, 0), 1)
    weight = clamp(d.get('weight', 0.5)); shape = outline(d['contour'], d.get('lobes', 6))
    amplitude = 0.15 + 0.85 * clamp(d.get('movement', 0.5))
    ripple = 0.004 + 0.03 * (1 - clamp(d.get('steadiness', 0.5)))
    hole = 0.12 + 0.08 * (1 - weight); gaps = []
    for s, e, depth in d.get('gaps', []):
        if e - s < MIN_GAP: m = (s + e) / 2; s, e = m - MIN_GAP / 2, m + MIN_GAP / 2
        gaps.append((s, e, depth))
    return dict(outline=shape, rings=12 + int(round(16 * weight)), hole=hole, amplitude=amplitude, ripple=ripple,
                band=clamp(d.get('swing', 0)), line=0.0075 + 0.0085 * weight, gaps=gaps,
                reach=hole + 0.62 + max(0.05, max(shape)) * amplitude + ripple)


def level(ring, p):
    even = ring / (p['rings'] - 1) if p['rings'] > 1 else 1
    if p['band'] <= 0: return even
    return min(1, max(0, even + p['band'] * math.sin(even * math.pi * 5) / 5))


def radius(ring, i, p):
    f = level(ring, p)
    wave = math.sin(i / POINTS * 2 * math.pi * RIPPLE_WAVES + ring * 0.9)
    return p['hole'] + f * 0.62 + p['outline'][i] * p['amplitude'] * f * (0.35 + 0.65 * f) + p['ripple'] * wave * f


def segments(ring, p, cx, cy, base):
    """The ring as a list of polylines (more than one when pauses break it)."""
    even = ring / (p['rings'] - 1) if p['rings'] > 1 else 1
    out = []; cur = []
    for step in range(POINTS + 1):
        i = step % POINTS; turn = i / POINTS
        if any(even > depth and s <= turn <= e for s, e, depth in p['gaps']):
            if len(cur) > 1: out.append(cur)
            cur = []; continue
        r = radius(ring, i, p) * base; a = turn * 2 * math.pi - math.pi / 2
        cur.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    if len(cur) > 1: out.append(cur)
    return out


def draw_print(img, d, box, colour, ss, fixed=None):
    """Draws the print into `box` (x, y, side) of a supersampled RGB(A) image. `fixed` = (rings, line width in px)."""
    p = plan(d)
    if fixed: p['rings'] = fixed[0]
    x, y, side = box; half = side / 2; base = half * 0.97 / max(1, p['reach'])
    width = max(1, int(round((fixed[1] if fixed else max(0.6, p['line'] * base)) * ss)))
    dr = ImageDraw.Draw(img)
    for ring in range(p['rings']):
        col = colour(ring / (p['rings'] - 1) if p['rings'] > 1 else 0) if callable(colour) else colour
        for seg in segments(ring, p, (x + half) * ss, (y + half) * ss, base * ss):
            dr.line(seg, fill=col, width=width)
            if width >= 3:  # round joins and ends: a dot at every vertex
                for px, py in seg:
                    dr.ellipse([px - width / 2, py - width / 2, px + width / 2, py + width / 2], fill=col)


def wave(parts, n=180):
    return [sum(a * math.sin(k * (i / n * 2 * math.pi) + ph) for a, k, ph in parts) for i in range(n)]


SAMPLE = dict(contour=wave([(0.52, 3, 0.9), (0.32, 7, 1.9), (0.18, 13, 0.6)]), lobes=7, movement=0.6, weight=0.75, swing=0, steadiness=0.55)


def icon(path):
    size, ss = 1024, 3
    img = Image.new('RGB', (size * ss, size * ss), PAPER)
    # Fewer, heavier, smoother rings than a real print, so the mark still reads at small sizes.
    mark = dict(SAMPLE, movement=0.4, steadiness=1.0)
    draw_print(img, mark, (70, 86, size - 140), INK, ss, fixed=(9, size / 46))
    img = img.resize((size, size), Image.LANCZOS).convert('RGB')
    img.save(path); print(path, img.size, img.mode)


def preview(path):
    voices = [
        ('calm', dict(contour=wave([(0.5, 2, 1.1), (0.3, 3, 2.3), (0.2, 5, 0.8)]), lobes=3, movement=0.08, weight=0.5, steadiness=0.98)),
        ('lively', dict(contour=wave([(0.4, 5, 0.9), (0.4, 9, 1.9), (0.3, 17, 0.6)]), lobes=9, movement=1.0, weight=0.75, steadiness=0.3)),
        ('pauses', dict(contour=wave([(0.5, 3, 2.6), (0.3, 4, 5.4), (0.2, 9, 1.8)]), lobes=4, movement=0.45, weight=0.6, steadiness=0.7,
                        gaps=[(0.14, 0.18, 0.25), (0.43, 0.48, 0.25), (0.73, 0.76, 0.4)])),
        ('soft', dict(contour=wave([(0.4, 3, 4.0), (0.3, 7, 8.4), (0.2, 11, 2.8)]), lobes=5, movement=0.3, weight=0.0, steadiness=0.8)),
        ('dynamic', dict(contour=wave([(0.5, 4, 3.2), (0.3, 6, 6.7), (0.2, 13, 2.2)]), lobes=6, movement=0.6, weight=1.0, swing=1.0, steadiness=0.55)),
        ('clipped', dict(contour=wave([(0.4, 9, 5.3), (0.3, 14, 11.1), (0.3, 23, 3.7)]), lobes=10, movement=0.5, weight=0.4, steadiness=0.1,
                         gaps=[(0.30, 0.31, 0.7), (0.62, 0.63, 0.7), (0.89, 0.90, 0.7)])),
    ]
    cell, ss = 300, 3
    day = Image.new('RGB', (cell * len(voices) * ss, cell * ss), PAPER)
    night = Image.new('RGB', (cell * len(voices) * ss, cell * ss), DARK)
    lines = Image.new('RGB', night.size, (0, 0, 0))
    for n, (_, d) in enumerate(voices):
        draw_print(day, d, (n * cell + 10, 10, cell - 20), INK, ss)
        glow = lambda f: tuple(int(a + (b - a) * f) for a, b in zip((0x5B, 0x9B, 0xF0), (0x94, 0xBE, 0xF5)))
        draw_print(lines, d, (n * cell + 10, 10, cell - 20), glow, ss)
    halo = lines.filter(ImageFilter.GaussianBlur(6 * ss)).point(lambda v: int(v * 0.6))
    night = ImageChops.add(ImageChops.add(night, halo), lines)
    sheet = Image.new('RGB', (day.width, day.height * 2), DARK)
    sheet.paste(day, (0, 0)); sheet.paste(night, (0, day.height))
    sheet = sheet.resize((sheet.width // ss, sheet.height // ss), Image.LANCZOS)
    sheet.save(path); print(path, sheet.size)


if __name__ == '__main__':
    mode = sys.argv[1] if len(sys.argv) > 1 else 'icon'
    out = sys.argv[2] if len(sys.argv) > 2 else 'out.png'
    (preview if mode == 'preview' else icon)(out)
