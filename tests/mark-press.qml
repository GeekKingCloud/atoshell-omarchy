import QtQuick 2.15
import QtQuick.Window 2.15
import "../MarkLayout.js" as MarkLayout
import ".."

// A held bar icon: Omarchy's BarIconButton shrinks the icon to 0.9 while the
// pointer is down and eases back on release. The mark must scale as one
// picture through that, like every other bar icon: the same drawing and the
// same pixel snap on every frame, never re-picked from the transient scale.
// Run with -I tests/stubs (stand-ins for Quickshell and qs.Commons).
Window {
  id: win
  visible: false
  width: 80
  height: 40

  function fail(label) {
    console.error("mark press: " + label)
    Qt.exit(1)
    throw new Error(label) // stop here: Qt.exit only takes effect later
  }

  function near(a, b) { return Math.abs(a - b) < 1e-9 }

  // The bar's press scale, around the icon canvas's centre, as WidgetButton.
  Item {
    id: press
    x: 20.3
    y: 7.6
    width: 16
    height: 16

    // BarIconContent: scales the 16 px canvas so the mark's 12x12 box is
    // drawn iconSize logical pixels wide.
    Item {
      id: content
      transformOrigin: Item.TopLeft
      scale: mark.iconSize / 16
      width: 16
      height: 16

      AtoshellMark {
        id: mark
        anchors.fill: parent
        // Qt's own Color helper shadows a stand-in qs.Commons Color.
        frameColor: "#e0a040"
        promptColor: "#ffffff"
      }
    }
  }

  property var rest: null
  // Press, ease down, hold, ease back up, as the bar's 160 ms animation does,
  // including frames a hair off rest that must not snap differently.
  property var frames: [0.999, 0.98, 0.95, 0.92, 0.9, 0.9, 0.93, 0.97, 0.99, 0.999, 0.9999]
  property int step: -1

  function state() {
    return {
      devScale: mark.devScale,
      rects: JSON.stringify(mark.pixelRects),
      snapX: mark.snapX,
      snapY: mark.snapY
    }
  }

  function same(label, a, b) {
    if (!near(a.devScale, b.devScale)) fail(label + ": device scale moved " + a.devScale + " -> " + b.devScale)
    if (a.rects !== b.rects) fail(label + ": the drawing was re-picked")
    if (!near(a.snapX, b.snapX) || !near(a.snapY, b.snapY))
      fail(label + ": the pixel snap moved (" + a.snapX + "," + a.snapY + " -> " + b.snapX + "," + b.snapY + ")")
  }

  function checkResting(label) {
    var p = mark.placement
    if (!near(p.scale, mark.devScale)) fail(label + ": resting scale " + p.scale + " is not " + mark.devScale)
    var ox = p.x + mark.snapX * p.scale, oy = p.y + mark.snapY * p.scale
    if (!near(ox, Math.round(ox)) || !near(oy, Math.round(oy)))
      fail(label + ": the resting mark is off the pixel grid at " + ox + "," + oy)
  }

  // One check per timer turn, so each scale's deferred remeasure has run.
  Timer {
    id: ticker
    interval: 5
    repeat: true
    property var sizes: [12, 18]
    property int size: 0
    onTriggered: {
      if (win.step < 0) {
        mark.iconSize = sizes[size]
        press.scale = 1
        win.step = 0
        return
      }
      if (win.step === 0) {
        var want = MarkLayout.deviceScale(Screen.devicePixelRatio > 0 ? Screen.devicePixelRatio : 1, mark.iconSize)
        if (!near(mark.devScale, want)) fail("device scale " + mark.devScale + " is not " + want)
        checkResting(mark.iconSize + " px at rest")
        win.rest = win.state()
      } else if (win.step <= win.frames.length) {
        win.same(mark.iconSize + " px held at " + press.scale, win.rest, win.state())
      } else {
        win.same(mark.iconSize + " px released", win.rest, win.state())
        checkResting(mark.iconSize + " px released")
        if (++size < sizes.length) {
          win.step = -1
          return
        }
        stop()
        console.log("mark press: ok")
        Qt.quit()
        return
      }
      press.scale = win.step < win.frames.length ? win.frames[win.step] : 1
      win.step++
    }
  }

  Component.onCompleted: {
    // The pure rules first: the drawing comes from the screen and the bar's
    // icon size, and only an exact resting scale snaps.
    if (!near(MarkLayout.deviceScale(1.5, 12), 1.5)) fail("1.5x laptop panel: not 18 px")
    if (!near(MarkLayout.deviceScale(1, 12), 1)) fail("1x monitor: not 12 px")
    if (!near(MarkLayout.deviceScale(0, 12), 1)) fail("an unknown ratio is not treated as 1x")
    if (MarkLayout.snap({ x: 10.4, y: 3.2, scale: 1.5 * 0.9 }, 1.5) !== null) fail("snapped mid-press")
    if (MarkLayout.snap({ x: 10.4, y: 3.2, scale: 1.5 * 0.999 }, 1.5) !== null) fail("snapped while settling")
    if (MarkLayout.snap({ x: 1, y: 1, scale: 0.001 }, 1) !== null) fail("snapped before layout")
    var s = MarkLayout.snap({ x: 10.4, y: 3.2, scale: 1.5 }, 1.5)
    if (!s || !near(s.x, -0.4 / 1.5) || !near(s.y, -0.2 / 1.5)) fail("resting snap is not to the nearest pixel")
    ticker.start()
  }
}
