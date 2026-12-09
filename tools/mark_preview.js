#!/usr/bin/env node
// Print the bar mark's device-pixel layout (MarkLayout.js) as ASCII.
//
//   node tools/mark_preview.js            # 1x, 1.5x and 2x bar sizes
//   node tools/mark_preview.js 15 45      # any icon box sizes in device px
"use strict"
const fs = require("fs")
const path = require("path")

const source = fs.readFileSync(path.join(__dirname, "..", "MarkLayout.js"), "utf8")
  .replace(/^\.pragma library\s*$/m, "")
const rects = new Function(source + "\nreturn rects")()

const spans = process.argv.slice(2).map(Number)
for (const span of spans.length ? spans : [12, 18, 24]) {
  const grid = Array.from({ length: span }, () => Array(span).fill("."))
  for (const r of rects(span))
    for (let y = r.y; y < r.y + r.h; y++)
      for (let x = r.x; x < r.x + r.w; x++)
        grid[y][x] = r.alpha >= 1 ? (r.part === "frame" ? "#" : "o")
          : r.part === "frame" ? String(Math.round(r.alpha * 10)) : String.fromCharCode(96 + Math.round(r.alpha * 10))
  console.log(span + " px")
  console.log(grid.map((row) => row.join("")).join("\n") + "\n")
}
