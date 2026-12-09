#!/usr/bin/env python3
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
manifest = json.loads((ROOT / "manifest.json").read_text(encoding="utf-8"))
readme = (ROOT / "README.md").read_text(encoding="utf-8")

assert manifest["schemaVersion"] == 1
assert manifest["id"] == "geekkingcloud.atoshell"
assert manifest["name"] == "Atoshell Queue"
assert manifest["version"] == "1.0.0"
assert manifest["license"] == "MIT"
assert set(manifest["kinds"]) == {"bar-widget", "service"}
assert manifest["entryPoints"] == {"barWidget": "BarWidget.qml", "service": "Service.qml"}
assert (ROOT / "LICENSE").read_text(encoding="utf-8").startswith("MIT License")
assert "omarchy plugin remove geekkingcloud.atoshell" in readme
assert "https://github.com/GeekKingCloud/atoshell" in readme
widget = manifest["barWidget"]
assert widget["defaultSection"] == "right"
assert widget["allowMultiple"] is False
schema = {item["key"]: item for item in widget["schema"]}
assert schema["projectPath"]["type"] == "path"
assert schema["refreshIntervalSec"]["type"] == "integer"

for name in ("BarWidget.qml", "Service.qml", "TicketRow.qml", "QueueSummary.qml", "AtoshellMark.qml", "AtoshellLogo.qml", "MarkLayout.js"):
    path = ROOT / name
    assert path.is_file(), f"missing {name}"
    source = path.read_text(encoding="utf-8")
    assert not re.search(r'#[0-9a-fA-F]{6}', source), f"hard-coded color in {name}"

assert (ROOT / "assets" / "atoshell-mark.svg").is_file(), "missing canonical Atoshell vector mark"

mark = (ROOT / "AtoshellMark.qml").read_text(encoding="utf-8")
assert "property color frameColor: Color.accent" in mark
assert "property color promptColor: Color.foreground" in mark
assert 'import "MarkLayout.js" as MarkLayout' in mark
assert "MarkLayout.rects(Math.round(12 * devScale))" in mark, "the mark is laid out in whole device pixels"
assert "antialiasing: false" in mark
assert "opacity: modelData.alpha" in mark, "brush nubs are partial pixels"
assert "PathSvg" not in mark and "Shape" not in mark, "scaled vector paths blur at the bar's 12 px"
assert "devicePixelRatio" in mark and "Translate" in mark, "the bar mark snaps to device pixels"
assert "Math.max(0.01," in mark, "a zero scale before layout leaves the bar's icon bounds empty"
assert "Qt.callLater(root.remeasure)" in mark, "snap after the bar measures icon bounds, never during it"
assert "MarkLayout.deviceScale(root.dpr, root.iconSize)" in mark, "the drawing comes from the screen and bar icon size"
assert "devScale = " not in mark, "a held icon's press scale must not re-pick the drawing"
assert "MarkLayout.snap(placement, devScale)" in mark, "snap only at the resting scale, never mid-press"
assert (ROOT / "MarkLayout.js").read_text(encoding="utf-8").startswith(".pragma library")

logo = (ROOT / "AtoshellLogo.qml").read_text(encoding="utf-8")
assert "property color frameColor: Color.accent" in logo
assert "property color promptColor: Color.foreground" in logo
assert "Shape.CurveRenderer" in logo, "the hand-drawn logo needs antialiased curves"
assert "Math.max(0.01," in logo
canonical = re.findall(r' d="([^"]+)"', (ROOT / "assets" / "atoshell-mark.svg").read_text(encoding="utf-8"))
assert len(canonical) == 3
for d in canonical:
    assert f'path: "{d}"' in logo, "the panel logo is the canonical hand-drawn artwork"

helper = (ROOT / "bin" / "atoshell-snapshot").read_text(encoding="utf-8")
assert 'cd -- "$project"' in helper
assert 'atoshell list "$scope" --json' in helper
assert "timeout --kill-after" in helper

bar = (ROOT / "BarWidget.qml").read_text(encoding="utf-8")
assert "KeyboardPanel" in bar
assert "PanelKeyCatcher" in bar
assert "PanelHero" in bar
assert bar.count("AtoshellMark {") == 1, "the pixel-laid mark is the bar icon only"
assert bar.count("AtoshellLogo {") == 1, "the panel header shows the hand-drawn logo"
assert bar.index("AtoshellMark {") < bar.index("KeyboardPanel {") < bar.index("AtoshellLogo {")
assert bar.count("frameColor: Color.accent") == 2
assert bar.count("promptColor: root.foreground") == 2
assert "useActiveColor" not in bar
assert "activeColor:" not in bar, "queue state must not recolor the mark"
assert 'assets/atoshell-mark.svg' not in bar, "fixed-color brand SVG must not drive the runtime mark"
assert "ACTIVE" in bar and "UP NEXT" in bar and "BLOCKED" in bar
assert "textFormat: Text.PlainText" in bar

service = (ROOT / "Service.qml").read_text(encoding="utf-8")
assert 'command = [root.helperPath, root.projectPath]' in service
assert "StdioCollector" in service
assert "last good" in service.lower()
assert "displayMessage" in service

assert "Model.autoTextSafe" in bar

ticket_row = (ROOT / "TicketRow.qml").read_text(encoding="utf-8")
assert "isBlocked" in ticket_row
assert "Model.blockedReason" in ticket_row

print("plugin contract: ok")
