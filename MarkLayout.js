.pragma library

// The Atoshell mark laid out in whole device pixels: the box with the `>_`
// prompt inside, as filled rectangles that each start and end on a device
// pixel, so nothing is antialiased or drawn on half pixels.
//
// `span` is the icon box's size in device pixels (12 at 1x, 18 at 1.5x, 24 at
// 2x for the bar's 12 px icon). Returns [{ x, y, w, h, part }] in device
// pixels, where part is "frame" (the box) or "prompt" (the `>_`).
//
//   1x (12 px)          1.5x (18 px)
//   ............        ..................
//   ###########.        .################.
//   #.........#.        .#..............#.
//   #.........#.        .#..............#.
//   #.o.......#.        .#..............#.
//   #..o......#.        .#..o...........#.
//   #...o.....#.        .#...o..........#.
//   #..o......#.        .#....o.........#.
//   #.o..ooo..#.        .#.....o........#.
//   #.........#.        .#....o.........#.
//   ###########.        .#...o..........#.
//   ............        .#..o...ooooo...#.
//                       .#..............#.
//                       ... (16 x 15 box)
//
// The box keeps the canonical mark's proportions, a little wider than tall,
// and stays a pixel short of the icon box like the bar's other drawn icons.
// Its sides are straight: the hand-drawn tilt cannot land on whole pixels.
function rects(span) {
    span = Math.max(10, Math.round(span))
    var s = span / 12
    // 1 px lines up to 2x, then whole multiples: fine, never fractional.
    var line = Math.max(1, Math.floor(s + 0.01))
    var pad = Math.max(1, Math.round(s))
    var bw = span - pad
    var bh = bw - Math.max(1, Math.round(bw / 12))
    var bx = Math.floor(pad / 2)
    var by = Math.floor((span - bh) / 2)
    var out = []

    function add(x, y, w, h, part) {
        out.push({ x: x, y: y, w: w, h: h, part: part })
    }

    // Four sides, not a bordered Rectangle (a border can fill solid at small
    // fractional sizes on some Qt versions).
    add(bx, by, bw, line, "frame")
    add(bx, by + bh - line, bw, line, "frame")
    add(bx, by + line, line, bh - 2 * line, "frame")
    add(bx + bw - line, by + line, line, bh - 2 * line, "frame")

    var ix = bx + line, iy = by + line
    var iw = bw - 2 * line, ih = bh - 2 * line

    // The chevron: a run `line` px wide per row, stepping one pixel per row
    // out to the point and back, so its diagonals are clean pixel stairs.
    var half = Math.max(1, Math.round(2 * s))
    var rows = 2 * half + line
    var chevronWidth = half + line
    var underline = Math.max(2, Math.round(3.2 * s))
    var cx = ix + Math.floor((iw - chevronWidth - underline) / 2)
    var cy = iy + Math.ceil((ih - rows) / 2)
    for (var i = 0; i < rows; i++)
        add(cx + Math.min(i, rows - 1 - i), cy + i, line, 1, "prompt")

    // The underline: beside the chevron's point, on the chevron's last rows.
    add(cx + chevronWidth, cy + rows - line, underline, line, "prompt")
    return out
}
