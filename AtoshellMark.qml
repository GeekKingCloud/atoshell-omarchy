import QtQuick
import QtQuick.Shapes
import Quickshell
import qs.Commons

Item {
    id: root

    // The Atoshell prompt drawn as brush strokes (the "kana" variant): a く-like
    // chevron pressed at its start, folded at the point and swept out, and an
    // underline written like 一 beside it and lower down, so the pair reads as
    // `>_`. Together they fill the 12x12 icon box. No frame, so it sits in the bar like any other
    // single-colour icon. `cursorColor` tints only the underline.
    property color color: Color.foreground
    property color cursorColor: color
    property bool componentReady: false
    property bool shapeRebuildPending: false

    // Device pixels per logical pixel: the window's real (possibly fractional)
    // ratio. Qt's Screen ratio is a whole number at fractional scales.
    readonly property real dpr: {
        var w = root.QsWindow ? root.QsWindow.window : null
        var r = w && w.devicePixelRatio > 0 ? w.devicePixelRatio : Screen.devicePixelRatio
        return r > 0 ? r : 1
    }

    // The 12-unit design grid's origin in device pixels, and device pixels per
    // grid unit. Reading every ancestor's geometry makes this re-run whenever
    // the bar moves the icon, so the strokes stay on the pixel grid.
    readonly property var placement: {
        for (var it = grid; it; it = it.parent) {
            it.x; it.y; it.width; it.height; it.scale
        }
        var a = grid.mapToItem(null, 0, 0)
        var b = grid.mapToItem(null, 12, 0)
        var s = (b.x - a.x) / 12 * root.dpr
        return { x: a.x * root.dpr, y: a.y * root.dpr, scale: s > 0 ? s : root.dpr }
    }

    // Applied one event-loop turn later, outside the bar's own bounds pass: the
    // bar sizes the icon from its bounds, so reading position while it measures
    // would be a binding loop. Before layout the grid is near zero size; leave
    // the mark unshifted until it is real.
    property real devScale: dpr
    property real snapX: 0
    property real snapY: 0

    onPlacementChanged: Qt.callLater(root.remeasure)

    function remeasure() {
        var p = placement
        if (!(p.scale > 0.25)) {
            snapX = 0
            snapY = 0
            return
        }
        devScale = p.scale
        snapX = (Math.round(p.x) - p.x) / p.scale
        snapY = (Math.round(p.y) - p.y) / p.scale
    }

    function snap(v, s) {
        return Math.round(v * s) / s
    }

    // 一 with a tome: an entry press tipped up-left, a flat body whose top and
    // bottom edges sit on device pixels, and a slight swell into a rounded stop.
    // It starts just right of the chevron's point and below its tail, clear of
    // both, like the cursor after a prompt.
    function underlinePath(s) {
        var bot = snap(12, s)
        var top = bot - Math.max(1, Math.round(1.5 * s)) / s
        var x0 = 7.3, x1 = 12
        return "M" + [x0, top - 0.35]
            + " C" + [x0 + 0.6, top - 0.35, x0 + 1.0, top, x0 + 1.8, top]
            + " L" + [x1 - 2.2, top]
            + " C" + [x1 - 1.5, top, x1 - 1.2, top - 0.4, x1 - 0.6, top - 0.4]
            + " C" + [x1 + 0.05, top - 0.4, x1 + 0.1, bot, x1 - 0.8, bot]
            + " L" + [x0 + 1.0, bot]
            + " C" + [x0 + 0.3, bot, x0 - 0.2, top + 0.2, x0, top - 0.35] + " Z"
    }

    function scheduleShapeRebuild() {
        if (!componentReady || shapeRebuildPending)
            return ;

        shapeRebuildPending = true;
        shapeLoader.active = false;
        Qt.callLater(function() {
            shapeLoader.active = true;
            shapeRebuildPending = false;
        });
    }

    Component.onCompleted: {
        componentReady = true
        Qt.callLater(root.remeasure)
    }
    onColorChanged: scheduleShapeRebuild()
    onCursorColorChanged: scheduleShapeRebuild()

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

            Loader {
                id: shapeLoader

                width: 12
                height: 12

                sourceComponent: Component {
                    Shape {
                        width: 12
                        height: 12
                        preferredRendererType: Shape.CurveRenderer

                        ShapePath {
                            fillColor: root.color
                            strokeWidth: -1

                            PathSvg {
                                path: "M0.64 2.04 L0.98 2.19 L1.30 2.34 L1.62 2.51 L1.94 2.68 L2.26 2.85 L2.57 3.04 L2.88 3.23 L3.18 3.43 L3.48 3.63 L3.77 3.84 L4.05 4.06 L4.33 4.28 L4.61 4.50 L4.87 4.74 L5.13 4.97 L4.93 4.74 L5.11 4.53 L4.85 4.84 L4.59 5.14 L4.33 5.44 L4.06 5.74 L3.78 6.05 L3.49 6.35 L3.20 6.65 L2.90 6.96 L2.59 7.27 L2.27 7.58 L1.94 7.90 L1.60 8.22 L1.25 8.55 L0.88 8.89 L0.52 9.26 L0.58 9.34 L1.05 9.11 L1.48 8.87 L1.90 8.62 L2.31 8.37 L2.70 8.12 L3.08 7.86 L3.45 7.61 L3.81 7.36 L4.16 7.11 L4.50 6.85 L4.84 6.60 L5.17 6.34 L5.49 6.07 L5.81 5.81 L6.13 5.54 L6.87 4.76 L6.17 3.99 L5.92 3.69 L5.65 3.41 L5.37 3.13 L5.09 2.85 L4.80 2.58 L4.50 2.32 L4.20 2.06 L3.88 1.81 L3.57 1.57 L3.24 1.33 L2.91 1.10 L2.58 0.88 L2.24 0.66 L1.89 0.46 L1.56 0.26 L1.18 0.15 L0.79 0.20 L0.45 0.39 L0.21 0.69 L0.10 1.07 L0.15 1.46 L0.34 1.80 Z"
                            }

                        }

                        ShapePath {
                            fillColor: root.cursorColor
                            strokeWidth: -1

                            PathSvg {
                                path: root.underlinePath(root.devScale)
                            }

                        }

                    }

                }

            }

        }

    }

}
