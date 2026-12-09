import QtQuick
import Quickshell
import qs.Commons
import "MarkLayout.js" as MarkLayout

Item {
    id: root

    // The bar's Atoshell mark: the brush-drawn box (the strokes of 口) with
    // the `>_` prompt inside. The box carries the theme accent and the prompt
    // stays ordinary foreground, so the mark reads as a logo, not a terminal
    // affordance.
    //
    // MarkLayout.js draws it pixel by pixel for the screen's own scale (12 px
    // at 1x, 18 px at 1.5x), and the resting mark's origin snaps to the pixel
    // grid, so every stroke lands on whole device pixels on a 1x monitor and a
    // 1.5x laptop panel alike. The canonical hand-drawn paths, scaled down to
    // 12 px, fell on fractions of pixels and drew jagged.
    property color frameColor: Color.accent
    property color promptColor: Color.foreground

    // Device pixels per logical pixel: the window's real (possibly fractional)
    // ratio. Qt's Screen ratio is a whole number at fractional scales.
    readonly property real dpr: {
        var w = root.QsWindow ? root.QsWindow.window : null
        var r = w && w.devicePixelRatio > 0 ? w.devicePixelRatio : Screen.devicePixelRatio
        return r > 0 ? r : 1
    }

    // The logical size the bar draws every icon at, whatever canvas it hands
    // the icon: BarIconContent scales the mark's 12x12 box to this.
    property real iconSize: Style.bar.iconSize

    // Device pixels per grid unit, and so which drawing the mark uses: from the
    // screen's ratio and the bar's icon size only. Never from the mark's live
    // on-screen transform: the bar shrinks a held icon to 0.9 and back over a
    // few frames, and a drawing re-picked per frame swaps the 18 px drawing for
    // the 12 px one mid-press, so the mark jumps while the other icons just
    // scale. The held mark scales as one picture, like them.
    readonly property real devScale: MarkLayout.deviceScale(root.dpr, root.iconSize)
    readonly property var pixelRects: MarkLayout.rects(Math.round(12 * devScale))

    // The 12-unit design grid's origin in device pixels, and device pixels per
    // grid unit as drawn right now. Reading every ancestor's geometry makes
    // this re-run whenever the bar moves the icon, so the lines stay on the
    // pixel grid.
    readonly property var placement: {
        for (var it = grid; it; it = it.parent) {
            it.x; it.y; it.width; it.height; it.scale
        }
        var a = grid.mapToItem(null, 0, 0)
        var b = grid.mapToItem(null, 12, 0)
        return { x: a.x * root.dpr, y: a.y * root.dpr, scale: (b.x - a.x) / 12 * root.dpr }
    }

    // Applied one event-loop turn later, outside the bar's own bounds pass: the
    // bar sizes the icon from its bounds, so reading position while it measures
    // would be a binding loop.
    property real snapX: 0
    property real snapY: 0

    onPlacementChanged: Qt.callLater(root.remeasure)
    onDevScaleChanged: Qt.callLater(root.remeasure)
    Component.onCompleted: Qt.callLater(root.remeasure)

    function remeasure() {
        // Snap only at rest. Before layout, and while a press animation scales
        // the icon, the shift found would differ every frame: keep the last
        // resting one, which the transient scale carries with the picture.
        var snap = MarkLayout.snap(placement, devScale)
        if (!snap)
            return
        snapX = snap.x
        snapY = snap.y
    }

    Item {
        id: grid

        width: 12
        height: 12
        // Never 0, even before layout: the bar measures icon bounds through
        // this scale, and a zero-scale start leaves those bounds empty.
        scale: Math.max(0.01, Math.min(root.width, root.height) / 12)
        transformOrigin: Item.TopLeft
        x: (root.width - 12 * scale) / 2
        y: (root.height - 12 * scale) / 2

        Item {
            // Shifts the whole mark by under a device pixel so its origin lands
            // on the pixel grid. The transparent box gives the bar a fixed 12x12
            // ink box to size and centre from, whatever the shift.
            width: 12
            height: 12
            transform: Translate {
                x: root.snapX
                y: root.snapY
            }

            Rectangle {
                width: 12
                height: 12
                color: "transparent"
            }

            Repeater {
                model: root.pixelRects

                Rectangle {
                    required property var modelData
                    x: modelData.x / root.devScale
                    y: modelData.y / root.devScale
                    width: modelData.w / root.devScale
                    height: modelData.h / root.devScale
                    color: modelData.part === "frame" ? root.frameColor : root.promptColor
                    // A brush nub's partial pixel: its coverage, drawn as opacity.
                    opacity: modelData.alpha
                    antialiasing: false
                }
            }
        }
    }
}
