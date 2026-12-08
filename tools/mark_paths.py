#!/usr/bin/env python3
"""Regenerate the chevron outline used by AtoshellMark.qml.

The bar mark is drawn on a 12x12 grid (Omarchy's bar icon size, so one unit is
one logical pixel). The chevron is one brush stroke written like a mirrored く:
a round press at the top left, a fold at the point and a harai sweep that thins
to a tip at the bottom left. The chevron keeps to the upper left (x 0-7,
y 0-9.4) so the underline sits beside and below it, like `>_`. This script
turns its centreline and width profile into the filled outline that
AtoshellMark.qml stores in PathSvg; the underline is built in QML because its
edges are snapped to device pixels at runtime.

    python3 tools/mark_paths.py            # print the chevron path
    python3 tools/mark_paths.py --svg F    # also write a 12x12 preview SVG
"""
import argparse
import math


def bez(p0, p1, p2, p3, t):
    u = 1 - t
    return tuple(u*u*u*a + 3*u*u*t*b + 3*u*t*t*c + t*t*t*d for a, b, c, d in zip(p0, p1, p2, p3))


def _sweep(a0, a1, pts):
    """Angle from a0 to a1 going round the back of the stroke's start."""
    d = a1 - a0
    while d <= -math.pi:
        d += 2*math.pi
    while d > math.pi:
        d -= 2*math.pi
    back = math.atan2(pts[0][1]-pts[1][1], pts[0][0]-pts[1][0])
    if math.cos(a0 + d/2 - back) < 0:
        d = d - 2*math.pi if d > 0 else d + 2*math.pi
    return d


def brush(segments, widths, n=16, round_start=True):
    """Outline of one stroke along cubic segments, mitred where segments meet."""
    pts = []
    for si, seg in enumerate(segments):
        for i in range(0 if si == 0 else 1, n+1):
            pts.append(bez(*seg, i/n))
    last = len(pts) - 1

    def unit(a, b):
        dx, dy = b[0]-a[0], b[1]-a[1]
        length = math.hypot(dx, dy) or 1
        return dx/length, dy/length

    left, right = [], []
    for i, p in enumerate(pts):
        d_in = unit(pts[i-1], p) if i > 0 else unit(p, pts[i+1])
        d_out = unit(p, pts[i+1]) if i < last else d_in
        n1 = (-d_in[1], d_in[0])
        n2 = (-d_out[1], d_out[0])
        mx, my = n1[0]+n2[0], n1[1]+n2[1]
        length = math.hypot(mx, my) or 1
        mx, my = mx/length, my/length
        w = widths(i/last) / 2 / max(0.45, mx*n1[0] + my*n1[1])
        left.append((p[0]+mx*w, p[1]+my*w))
        right.append((p[0]-mx*w, p[1]-my*w))
    poly = left + right[::-1]
    if round_start:
        p, r = pts[0], widths(0) / 2
        a0 = math.atan2(right[0][1]-p[1], right[0][0]-p[0])
        a1 = math.atan2(left[0][1]-p[1], left[0][0]-p[0])
        sweep = _sweep(a0, a1, pts)
        poly += [(p[0]+r*math.cos(a0 + sweep*k/8), p[1]+r*math.sin(a0 + sweep*k/8)) for k in range(1, 8)]
    return poly


def chevron():
    upper = ((1.1, 1.15), (2.9, 2.05), (4.6, 3.3), (5.9, 4.75))
    lower = ((5.9, 4.75), (4.4, 6.3), (2.8, 7.7), (0.55, 9.3))

    def width(t):
        if t <= 0.5:
            return 2.0 - 0.6 * (t/0.5)       # press 2.0 thinning to 1.4 at the fold
        s = (t-0.5)/0.5
        return 1.4 * (1 - s)**0.75 + 0.1    # harai: thins to a point
    return brush([upper, lower], width)


def path(poly):
    return "M" + " L".join("%.2f %.2f" % p for p in poly) + " Z"


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--svg")
    args = ap.parse_args()
    d = path(chevron())
    print(d)
    if args.svg:
        with open(args.svg, "w") as f:
            f.write('<svg xmlns="http://www.w3.org/2000/svg" width="12" height="12" viewBox="0 0 12 12">'
                    '<path d="%s" fill="currentColor"/></svg>\n' % d)
