.pragma library

// The bar's Atoshell mark, drawn pixel by pixel: the old box as the three
// brush strokes of the kanji 口 with the `>_` prompt inside. The hand-drawn
// paths cannot be scaled to 12 px (they fall on fractions of pixels and draw
// jagged), so the brush is redrawn by hand for each device-pixel size the bar
// really uses: 12 px (1x) and 18 px (1.5x).
//
// Each mask is one row of text per device-pixel row:
//   #      box, solid          1-9  box, partial (tenths of full opacity)
//   o      prompt, solid       a-i  prompt, partial (a = 0.1 ... i = 0.9)
//   .      empty
//
// Stroke bodies are whole pixels; partial pixels appear only where a brush
// stroke lands, presses or lifts (the entry tick, the shoulder, the bottom
// stroke's start, the tail), never as softening along a line. The top edge
// rises to the right in clean one-pixel steps, and the right side, the
// stroke that turns at the shoulder, runs a little past the bottom.
//
// At 12 px the brush stays in the box and its nubs, and the prompt is a plain
// pixel stair so `>_` reads first. At 18 px the chevron's upper arm carries
// the pressed weight and the lower arm thins out, as in the artwork.
var MASKS = {
    12: [
        "............",
        "......#####5",
        "5#####....#.",
        ".#........#.",
        ".#.o......#.",
        ".#..o.....#.",
        ".#...o....#.",
        ".#..o.....#.",
        ".#.o..ooo.#.",
        ".#........#.",
        "4##########.",
        "..........4."
    ],
    18: [
        "..................",
        "..................",
        "............####6.",
        ".3.....#####...##.",
        "3######........##.",
        ".##............##.",
        "..#.c..........##.",
        "..#.oo.........##.",
        "..#..oo........##.",
        "..#...oo.......##.",
        "..#....oe......##.",
        "..#...o........##.",
        "..#..o.........##.",
        "..#.d....ooooo.##.",
        "..#............##.",
        ".5###############.",
        "...............#5.",
        "...............4.."
    ]
}

// Which drawing an icon box of `span` device pixels gets: the 12 or 18 px one
// at the largest whole-number zoom that fits (24 px is the 12 px drawing
// doubled, 36 px the 18 px one doubled), centred. Spans in between (15 px at
// 1.25x) get the next smaller drawing with a margin, never a fractional zoom.
function pick(span) {
    var best = null
    ;[18, 12].forEach(function(base) {
        var zoom = Math.floor(span / base)
        if (zoom >= 1 && (!best || base * zoom > best.size))
            best = { base: base, zoom: zoom, size: base * zoom }
    })
    return best || { base: 12, zoom: 1, size: 12 }
}

// `span` is the icon box's size in device pixels (12 at 1x, 18 at 1.5x, 24 at
// 2x for the bar's 12 px icon). Returns [{ x, y, w, h, part, alpha }] in
// device pixels, where part is "frame" (the box) or "prompt" (the `>_`) and
// alpha is the pixel's coverage, 0-1. A run of equal pixels on a row is one
// rectangle.
function rects(span) {
    span = Math.max(12, Math.round(span))
    var p = pick(span)
    var rows = MASKS[p.base]
    var origin = Math.floor((span - p.size) / 2)
    var out = []

    function cell(c) {
        if (c === "#") return { part: "frame", alpha: 1 }
        if (c === "o") return { part: "prompt", alpha: 1 }
        if (c >= "1" && c <= "9") return { part: "frame", alpha: (c.charCodeAt(0) - 48) / 10 }
        if (c >= "a" && c <= "i") return { part: "prompt", alpha: (c.charCodeAt(0) - 96) / 10 }
        return null
    }

    for (var y = 0; y < rows.length; y++) {
        var row = rows[y]
        var x = 0
        while (x < row.length) {
            var c = cell(row[x])
            var end = x + 1
            while (end < row.length && row[end] === row[x])
                end++
            if (c)
                out.push({
                    x: origin + x * p.zoom,
                    y: origin + y * p.zoom,
                    w: (end - x) * p.zoom,
                    h: p.zoom,
                    part: c.part,
                    alpha: c.alpha
                })
            x = end
        }
    }
    return out
}

// Device pixels per unit of the mark's 12-unit grid on a screen of `dpr`
// device pixels per logical pixel, for a bar that draws icons `iconSize`
// logical pixels wide (12 * 1.5 / 12 = 1.5 on the 1.5x laptop panel).
function deviceScale(dpr, iconSize) {
    var r = dpr > 0 ? dpr : 1
    var size = iconSize > 0 ? iconSize : 12
    return size * r / 12
}

// The sub-pixel shift, in grid units, that puts the drawn grid's origin on
// whole device pixels, or null when the grid is not drawn at rest: before
// layout (near zero scale) or mid-animation (the bar's press scale), when the
// shift found would differ every frame. Only an exact match counts as rest: at
// 0.999 of the resting scale the origin can still round to the neighbouring
// pixel, and the mark would hop a pixel as the press animation settles. `placement` is the grid origin in
// device pixels and device pixels per grid unit as drawn now ({ x, y, scale });
// `devScale` is the resting scale, from deviceScale().
function snap(placement, devScale) {
    var s = placement ? placement.scale : 0
    if (!(s > 0.25) || !(devScale > 0) || Math.abs(s / devScale - 1) > 1e-6)
        return null
    return {
        x: (Math.round(placement.x) - placement.x) / s,
        y: (Math.round(placement.y) - placement.y) / s
    }
}
