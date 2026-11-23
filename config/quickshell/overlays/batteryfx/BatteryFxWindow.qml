import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../styles"
import "../../services"

PanelWindow {
  id: fx

  required property var modelData
  screen: modelData

  WlrLayershell.layer: WlrLayer.Overlay
  // Default namespace picks up the same Hyprland blur rule as the other overlays.
  WlrLayershell.namespace: "quickshell"
  // -1 makes the layer ignore the bar's exclusive zone and span the whole
  // output, exactly like OverlayPanel. 0 left a 70px strip at the top.
  exclusiveZone: -1
  focusable: false
  color: "transparent"
  mask: Region {}
  visible: fx.active

  anchors { top: true; bottom: true; left: true; right: true }

  property bool active: false
  property string mode: "plug"
  property real t: 0
  // Deliberately unhurried: the flash should read as a moment, not a blink.
  property int durationMs: 3200

  readonly property color accent: fx.mode === "plug" ? Theme.success : Theme.warning
  readonly property color accent2: fx.mode === "plug" ? Theme.accent : Theme.error
  readonly property real appear: fx.t < 0.1 ? fx.t / 0.1 : (fx.t > 0.82 ? (1 - fx.t) / 0.18 : 1)

  function play(which: string): void {
    if (fx.mode !== which) fx.mode = which
    fx.active = true
    fx.t = 0
    timeline.restart()
  }

  NumberAnimation on t {
    id: timeline
    from: 0
    to: 1
    duration: fx.durationMs
    easing.type: Easing.OutCubic
    running: false
    onFinished: fx.active = false
  }

  Component.onCompleted: {
    // Imperative connects avoid QQmlConnections (Qt 6.11 connectSignalsToMethods
    // null-deref). The service is a singleton, so this is a one-time hookup.
    BatteryLabService.chargerPlugged.connect(function () { fx.play("plug") })
    BatteryLabService.saverEngaged.connect(function () { fx.play("saver") })
  }

  // Full-screen dim. The quickshell namespace gets Hyprland's layer blur, so
  // the whole desktop softens behind the effect.
  Rectangle {
    anchors.fill: parent
    color: Qt.rgba(Theme.background.r, Theme.background.g, Theme.background.b, 0.55)
    opacity: fx.appear
  }

  Canvas {
    id: scene
    anchors.fill: parent
    property real phase: fx.t
    property string fxMode: fx.mode
    onPhaseChanged: requestPaint()
    onFxModeChanged: requestPaint()

    onPaint: {
      var ctx = getContext("2d")
      ctx.reset()
      if (!fx.active) return

      var w = width, h = height
      var cx = w / 2
      var cy = h / 2
      var t = phase
      var c = fx.accent
      var c2 = fx.accent2
      var fade = fx.appear

      // Wide soft bloom.
      var glow = ctx.createRadialGradient(cx, cy, 0, cx, cy, Math.max(w, h) * 0.55)
      glow.addColorStop(0, Qt.rgba(c.r, c.g, c.b, 0.16 * fade))
      glow.addColorStop(0.45, Qt.rgba(c2.r, c2.g, c2.b, 0.06 * fade))
      glow.addColorStop(1, Qt.rgba(c.r, c.g, c.b, 0))
      ctx.fillStyle = glow
      ctx.fillRect(0, 0, w, h)

      // Expanding shockwave rings.
      for (var i = 0; i < 3; i++) {
        var p = t * 1.35 - i * 0.24
        if (p <= 0 || p >= 1) continue
        ctx.beginPath()
        ctx.arc(cx, cy, 70 + p * Math.min(w, h) * 0.42, 0, Math.PI * 2)
        ctx.lineWidth = Math.max(0.5, 4 * (1 - p))
        ctx.strokeStyle = Qt.rgba(c.r, c.g, c.b, 0.55 * (1 - p) * fade)
        ctx.stroke()
      }

      // Vertical energy beam while plugging in.
      if (fxMode === "plug") {
        var beamW = 70 * (1 - t) + 6
        var beam = ctx.createLinearGradient(0, cy - 150, 0, cy + 150)
        beam.addColorStop(0, Qt.rgba(c.r, c.g, c.b, 0))
        beam.addColorStop(0.5, Qt.rgba(c.r, c.g, c.b, 0.28 * fade))
        beam.addColorStop(1, Qt.rgba(c.r, c.g, c.b, 0))
        ctx.fillStyle = beam
        ctx.fillRect(cx - beamW / 2, cy - 150, beamW, 300)
      }

      // Orbiting sparks.
      var sparks = fxMode === "plug" ? 12 : 8
      for (var s = 0; s < sparks; s++) {
        var ang = (s / sparks) * Math.PI * 2 + t * (fxMode === "plug" ? 2.4 : -1.4)
        var rad = 96 + Math.sin(t * Math.PI) * 90 + (s % 3) * 16
        var sx = cx + Math.cos(ang) * rad
        var sy = cy + Math.sin(ang) * rad * 0.55
        var sr = (s % 2 ? 2.5 : 1.5) * (1 - t * 0.5)
        ctx.beginPath()
        ctx.arc(sx, sy, Math.max(0.4, sr), 0, Math.PI * 2)
        ctx.fillStyle = Qt.rgba(c.r, c.g, c.b, 0.85 * fade)
        ctx.fill()
      }

      // Core disc.
      ctx.beginPath()
      ctx.arc(cx, cy, 46 + Math.sin(t * Math.PI) * 8, 0, Math.PI * 2)
      ctx.fillStyle = Qt.rgba(Theme.background.r, Theme.background.g, Theme.background.b, 0.82 * fade)
      ctx.fill()
      ctx.lineWidth = 1.5
      ctx.strokeStyle = Qt.rgba(c.r, c.g, c.b, 0.9 * fade)
      ctx.stroke()

      // Glyph: lightning bolt / leaf-shield.
      ctx.save()
      ctx.translate(cx, cy)
      ctx.globalAlpha = fade
      ctx.fillStyle = c
      ctx.beginPath()
      if (fxMode === "plug") {
        ctx.moveTo(3, -22); ctx.lineTo(-11, 3); ctx.lineTo(-1, 3)
        ctx.lineTo(-4, 22); ctx.lineTo(12, -4); ctx.lineTo(1, -4)
      } else {
        ctx.moveTo(0, -21); ctx.lineTo(15, -14); ctx.lineTo(14, 5)
        ctx.quadraticCurveTo(11, 16, 0, 21)
        ctx.quadraticCurveTo(-11, 16, -14, 5)
        ctx.lineTo(-15, -14)
      }
      ctx.closePath()
      ctx.fill()
      ctx.restore()
    }
  }

  // Caption under the glyph.
  Column {
    anchors { horizontalCenter: parent.horizontalCenter; top: parent.top }
    anchors.topMargin: fx.height / 2 + 92
    spacing: Theme.spaceXs
    opacity: fx.appear

    Text {
      anchors.horizontalCenter: parent.horizontalCenter
      text: fx.mode === "plug" ? "CHARGER CONNECTED" : "POWER SAVER ON"
      color: fx.accent
      font.pixelSize: Theme.fontSizeLabel
      font.family: Theme.fontFamilyDeco
      font.letterSpacing: 3
      font.weight: Font.DemiBold
    }

    Text {
      anchors.horizontalCenter: parent.horizontalCenter
      text: fx.mode === "plug"
        ? "CHARGING  \u00b7  " + Math.round(BatteryService.percentage) + "%"
        : "LIMITING DRAW TO EXTEND RUNTIME"
      color: Theme.textSecondary
      font.pixelSize: Theme.fontSizeMicro
      font.family: Theme.fontFamilyMono
      font.letterSpacing: 1.2
    }
  }
}
