import QtQuick 2.15
import QtQuick.Window 2.15
import "../MarkLayout.js" as MarkLayout

// The bar mark's device-pixel drawing: whole pixels inside the icon box, a
// box that closes around the prompt, brush nubs only where a stroke ends, and
// a `>_` that still reads as a prompt, at every scale the bar can use.
Window {
  visible: false

  function fail(label) {
    console.error("mark layout: " + label)
    Qt.exit(1)
    throw new Error(label) // stop here: Qt.exit only takes effect later
  }

  // span x span cells of { part, alpha } (null = empty), checking every
  // rectangle on the way.
  function cells(span) {
    var grid = []
    for (var y = 0; y < span; y++) {
      var row = []
      for (var x = 0; x < span; x++) row.push(null)
      grid.push(row)
    }
    MarkLayout.rects(span).forEach(function(r) {
      [r.x, r.y, r.w, r.h].forEach(function(v) {
        if (v !== Math.floor(v)) fail(span + " px: fractional pixel " + v)
      })
      if (r.w < 1 || r.h < 1) fail(span + " px: empty rectangle")
      if (r.part !== "frame" && r.part !== "prompt") fail(span + " px: unknown part " + r.part)
      if (!(r.alpha > 0 && r.alpha <= 1)) fail(span + " px: coverage out of range " + r.alpha)
      for (var yy = r.y; yy < r.y + r.h; yy++)
        for (var xx = r.x; xx < r.x + r.w; xx++) {
          if (yy < 0 || yy >= span || xx < 0 || xx >= span) fail(span + " px: ink outside the icon box")
          if (grid[yy][xx]) fail(span + " px: overlapping pixels at " + xx + "," + yy)
          grid[yy][xx] = { part: r.part, alpha: r.alpha }
        }
    })
    return grid
  }

  function ascii(span) {
    return cells(span).map(function(row) {
      return row.map(function(c) {
        if (!c) return "."
        var tenths = Math.round(c.alpha * 10)
        if (c.part === "frame") return tenths === 10 ? "#" : String(tenths)
        return tenths === 10 ? "o" : String.fromCharCode(96 + tenths)
      }).join("")
    })
  }

  function solid(grid, x, y, part) {
    return y >= 0 && y < grid.length && x >= 0 && x < grid.length
      && grid[y][x] !== null && grid[y][x].part === part && grid[y][x].alpha === 1
  }

  function checkSpan(span) {
    var grid = cells(span)
    var zoom = MarkLayout.pick(span).zoom
    var prompt = [], partial = 0, solidInk = 0
    for (var y = 0; y < span; y++)
      for (var x = 0; x < span; x++) {
        var c = grid[y][x]
        if (!c) continue
        if (c.part === "prompt") prompt.push({ x: x, y: y, solid: c.alpha === 1 })
        if (c.alpha === 1) { solidInk++; continue }
        partial++
        // A brush nub: a partial pixel always sits on its own stroke's body.
        var touches = false
        for (var dy = -zoom; dy <= zoom; dy++)
          for (var dx = -zoom; dx <= zoom; dx++)
            if ((dx || dy) && solid(grid, x + dx, y + dy, c.part)) touches = true
        if (!touches) fail(span + " px: stray partial pixel at " + x + "," + y)
      }
    if (prompt.length < 6) fail(span + " px: expected a prompt")
    // Partial pixels mark where strokes land, press and lift; a blur is many.
    if (partial * 8 > solidInk) fail(span + " px: too many partial pixels (" + partial + ")")

    // The box closes: from outside the icon, moving through anything but the
    // solid box, the prompt cannot be reached.
    var seen = {}, queue = []
    function visit(x, y) {
      if (x < 0 || y < 0 || x >= span || y >= span || seen[x + "," + y] || solid(grid, x, y, "frame")) return
      seen[x + "," + y] = true
      queue.push({ x: x, y: y })
    }
    for (var i = 0; i < span; i++) { visit(i, 0); visit(i, span - 1); visit(0, i); visit(span - 1, i) }
    while (queue.length) {
      var p = queue.shift()
      visit(p.x + 1, p.y); visit(p.x - 1, p.y); visit(p.x, p.y + 1); visit(p.x, p.y - 1)
    }
    prompt.forEach(function(q) {
      if (seen[q.x + "," + q.y]) fail(span + " px: the box does not close around the prompt")
      for (var dy = -1; dy <= 1; dy++)
        for (var dx = -1; dx <= 1; dx++)
          if (grid[q.y + dy] && grid[q.y + dy][q.x + dx] && grid[q.y + dy][q.x + dx].part === "frame")
            fail(span + " px: prompt touches the box at " + q.x + "," + q.y)
    })

    // `>_`: the underscore is the prompt's widest solid run, on the chevron's
    // last row and wholly to the right of the chevron's point, never under it.
    var best = null
    for (y = 0; y < span; y++)
      for (x = 0; x < span; x++) {
        if (!solid(grid, x, y, "prompt") || solid(grid, x - 1, y, "prompt")) continue
        var end = x
        while (solid(grid, end + 1, y, "prompt")) end++
        if (!best || end - x > best.end - best.x) best = { x: x, end: end, y: y }
      }
    var stroke = best.end - best.x + 1
    var chevron = prompt.filter(function(q) {
      return !(q.y >= best.y && q.y < best.y + zoom && q.x >= best.x && q.x <= best.end)
    })
    var point = Math.max.apply(null, chevron.map(function(q) { return q.x }))
    var bottom = Math.max.apply(null, chevron.map(function(q) { return q.y }))
    if (stroke < 3 * zoom) fail(span + " px: underscore too short")
    if (best.x <= point) fail(span + " px: underscore tucked under the chevron")
    if (bottom < best.y || bottom >= best.y + zoom) fail(span + " px: underscore not on the chevron's last row")
  }

  function expect(span, rows) {
    var actual = ascii(span)
    if (actual.join("\n") !== rows.join("\n"))
      fail(span + " px drawing changed:\n" + actual.join("\n"))
  }

  // Other boxes reuse a drawing at a whole-number zoom, pixel for pixel, centred.
  function expectZoom(span, base, zoom) {
    var big = ascii(span), small = ascii(base)
    var off = Math.floor((span - base * zoom) / 2)
    for (var y = 0; y < span; y++)
      for (var x = 0; x < span; x++) {
        var sx = Math.floor((x - off) / zoom), sy = Math.floor((y - off) / zoom)
        var want = x >= off && y >= off && sx < base && sy < base ? small[sy][sx] : "."
        if (big[y][x] !== want) fail(span + " px is not the " + base + " px drawing at " + zoom + "x")
      }
  }

  Timer {
    interval: 0
    running: true
    repeat: false
    onTriggered: {
      // The bar icon at 1x, 1.25x, 1.5x, 1.75x, 2x, 2.5x, 3x and 3.75x.
      [12, 15, 18, 21, 24, 30, 36, 45].forEach(checkSpan)
      expect(12, [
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
      ])
      expect(18, [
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
      ])
      // Sizes without a drawing of their own reuse the 12 or 18 px one.
      expectZoom(15, 12, 1)
      expectZoom(21, 18, 1)
      expectZoom(24, 12, 2)
      expectZoom(30, 12, 2)
      expectZoom(36, 18, 2)
      expectZoom(45, 18, 2)
      console.log("mark layout: ok")
      Qt.quit()
    }
  }
}
