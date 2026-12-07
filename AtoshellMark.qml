import QtQuick
import QtQuick.Shapes
import Quickshell
import qs.Commons

Item {
    id: root

    // The Atoshell prompt drawn as brush strokes (the "kana" variant): a く-like
    // chevron pressed at its start, folded at the point and swept out, and an
    // underline written like 一. No frame, so it sits in the bar like any other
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
    function underlinePath(s) {
        var bot = snap(12, s)
        var top = bot - Math.max(1, Math.round(1.5 * s)) / s
        var x0 = 5.4, x1 = 12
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
                                path: "M0.64 2.04 L1.04 2.22 L1.43 2.41 L1.82 2.61 L2.21 2.81 L2.60 3.03 L2.99 3.26 L3.37 3.49 L3.76 3.74 L4.13 3.99 L4.51 4.25 L4.88 4.52 L5.24 4.80 L5.59 5.08 L5.93 5.37 L6.27 5.67 L6.10 5.48 L6.24 5.33 L5.88 5.70 L5.53 6.07 L5.17 6.43 L4.81 6.79 L4.44 7.16 L4.07 7.52 L3.70 7.88 L3.32 8.24 L2.93 8.60 L2.54 8.96 L2.14 9.33 L1.74 9.70 L1.33 10.07 L0.92 10.45 L0.52 10.86 L0.58 10.94 L1.09 10.67 L1.57 10.39 L2.04 10.09 L2.51 9.80 L2.96 9.50 L3.41 9.20 L3.85 8.90 L4.29 8.60 L4.72 8.29 L5.15 7.98 L5.57 7.67 L5.98 7.35 L6.40 7.03 L6.81 6.71 L7.21 6.38 L8.10 5.52 L7.28 4.66 L6.95 4.30 L6.60 3.96 L6.25 3.62 L5.88 3.29 L5.51 2.97 L5.13 2.66 L4.74 2.35 L4.35 2.06 L3.96 1.77 L3.56 1.49 L3.16 1.23 L2.76 0.97 L2.35 0.72 L1.95 0.48 L1.56 0.26 L1.18 0.15 L0.79 0.20 L0.45 0.39 L0.21 0.69 L0.10 1.07 L0.15 1.46 L0.34 1.80 Z"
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
