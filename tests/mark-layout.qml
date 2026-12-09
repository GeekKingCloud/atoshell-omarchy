import QtQuick 2.15
import QtQuick.Window 2.15
import "../MarkLayout.js" as MarkLayout

// The bar mark's device-pixel layout: whole pixels only, inside the icon box,
// a closed box, and the prompt clear of it, at every scale the bar can use.
Window {
  visible: false

  function fail(label) {
    console.error("mark layout: " + label)
    Qt.exit(1)
    throw new Error(label) // stop here: Qt.exit only takes effect later
  }

  function ascii(span) {
    var grid = []
    for (var y = 0; y < span; y++) {
      var row = []
      for (var x = 0; x < span; x++) row.push(".")
      grid.push(row)
    }
    var rects = MarkLayout.rects(span)
    for (var i = 0; i < rects.length; i++) {
      var r = rects[i]
      for (var yy = r.y; yy < r.y + r.h; yy++)
        for (var xx = r.x; xx < r.x + r.w; xx++) {
          if (yy < 0 || yy >= span || xx < 0 || xx >= span) fail(span + " px: ink outside the icon box")
          if (grid[yy][xx] !== ".") fail(span + " px: overlapping pixels at " + xx + "," + yy)
          grid[yy][xx] = r.part === "frame" ? "#" : "o"
        }
    }
    return grid.map(function(row) { return row.join("") })
  }

  function checkSpan(span) {
    var rects = MarkLayout.rects(span)
    var frame = rects.filter(function(r) { return r.part === "frame" })
    var prompt = rects.filter(function(r) { return r.part === "prompt" })
    if (frame.length !== 4 || prompt.length < 4) fail(span + " px: expected a box and a prompt")
    rects.forEach(function(r) {
      [r.x, r.y, r.w, r.h].forEach(function(v) {
        if (v !== Math.floor(v)) fail(span + " px: fractional pixel " + v)
      })
      if (r.w < 1 || r.h < 1) fail(span + " px: empty rectangle")
    })
    var top = frame[0], left = frame[2], right = frame[3], bottom = frame[1]
    var line = top.h
    var expectedLine = Math.max(1, Math.floor(span / 12 + 0.01))
    if (line !== expectedLine || bottom.h !== line || left.w !== line || right.w !== line)
      fail(span + " px: box lines are not " + expectedLine + " px")
    if (left.y !== top.y + line || left.y + left.h !== bottom.y || right.x + right.w !== top.x + top.w)
      fail(span + " px: box is not closed")
    var extent = top.w
    if (extent > span - 1 || extent < span - Math.max(1, Math.round(span / 12)))
      fail(span + " px: box should stay a pixel short of the icon box, got " + extent)
    if (bottom.y + bottom.h - top.y >= extent) fail(span + " px: box should be wider than tall")
    prompt.forEach(function(r) {
      if (r.x <= left.x + line || r.x + r.w >= right.x || r.y <= top.y + line || r.y + r.h >= bottom.y)
        fail(span + " px: prompt touches the box")
    })
    ascii(span)
  }

  function expect(span, rows) {
    var actual = ascii(span)
    if (actual.join("\n") !== rows.join("\n"))
      fail(span + " px layout changed:\n" + actual.join("\n"))
  }

  Timer {
    interval: 0
    running: true
    repeat: false
    onTriggered: {
      // Bar icon at 1x, 1.25x, 1.5x, 1.75x, 2x, 3x; panel header (30 px) at 1x and 1.5x.
      [12, 15, 18, 21, 24, 36, 30, 45].forEach(checkSpan)
      expect(12, [
        "............",
        "###########.",
        "#.........#.",
        "#.........#.",
        "#.o.......#.",
        "#..o......#.",
        "#...o.....#.",
        "#..o......#.",
        "#.o..ooo..#.",
        "#.........#.",
        "###########.",
        "............"
      ])
      expect(18, [
        "..................",
        ".################.",
        ".#..............#.",
        ".#..............#.",
        ".#..............#.",
        ".#..o...........#.",
        ".#...o..........#.",
        ".#....o.........#.",
        ".#.....o........#.",
        ".#....o.........#.",
        ".#...o..........#.",
        ".#..o...ooooo...#.",
        ".#..............#.",
        ".#..............#.",
        ".#..............#.",
        ".################.",
        "..................",
        ".................."
      ])
      console.log("mark layout: ok")
      Qt.quit()
    }
  }
}
