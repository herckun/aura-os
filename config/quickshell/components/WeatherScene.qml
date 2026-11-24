import QtQuick
import "../styles"

/**
 * Small animated weather vignette: glowing sun/moon, drifting cloud bands and
 * rain/snow particles when relevant. Runs only while the tooltip is visible.
 */
Item {
  id: scene

  property int code: -1
  property real phase: 0
  readonly property bool night: false
  readonly property bool rainy: code >= 51 && code <= 67 || code >= 80 && code <= 82
  readonly property bool snowy: code >= 71 && code <= 77 || code >= 85 && code <= 86
  readonly property bool stormy: code >= 95
  readonly property bool cloudy: code >= 1 && code <= 3 || code >= 45 && code <= 49

  onPhaseChanged: canvas.requestPaint()
  onCodeChanged: canvas.requestPaint()

  Canvas {
    id: canvas
    anchors.fill: parent

    onPaint: {
      var ctx = getContext("2d")
      ctx.reset()
      var w = width, h = height
      var cx = w / 2, cy = h * 0.42
      var t = scene.phase

      // Ambient glow.
      var glow = ctx.createRadialGradient(cx, cy, 0, cx, cy, w * 0.5)
      glow.addColorStop(0, Qt.rgba(1, 0.82, 0.42, 0.30))
      glow.addColorStop(1, Qt.rgba(1, 0.82, 0.42, 0))
      ctx.fillStyle = glow
      ctx.fillRect(0, 0, w, h)

      // Sun core + rotating rays.
      var r = w * 0.16
      var rayCount = 12
      for (var i = 0; i < rayCount; i++) {
        var a = (i / rayCount) * Math.PI * 2 + t * 0.35
        var inner = r * 1.35
        var outer = r * (1.75 + Math.sin(t * 2 + i) * 0.12)
        ctx.beginPath()
        ctx.moveTo(cx + Math.cos(a) * inner, cy + Math.sin(a) * inner)
        ctx.lineTo(cx + Math.cos(a) * outer, cy + Math.sin(a) * outer)
        ctx.lineWidth = 2
        ctx.strokeStyle = Qt.rgba(1, 0.86, 0.5, 0.75)
        ctx.stroke()
      }
      ctx.beginPath()
      ctx.arc(cx, cy, r, 0, Math.PI * 2)
      ctx.fillStyle = "#ffd479"
      ctx.fill()

      // Drifting cloud bands.
      if (scene.cloudy || scene.rainy || scene.stormy || scene.snowy) {
        for (var c = 0; c < 3; c++) {
          var offset = ((t * (18 + c * 6) + c * 47) % (w + 60)) - 30
          var y = h * (0.42 + c * 0.13)
          ctx.beginPath()
          ctx.ellipse(offset, y, 26, 9, 0, 0, Math.PI * 2)
          ctx.fillStyle = Qt.rgba(0.82, 0.88, 0.96, 0.22 - c * 0.04)
          ctx.fill()
        }
      }

      // Rain / snow particles.
      if (scene.rainy || scene.snowy || scene.stormy) {
        ctx.strokeStyle = scene.snowy ? Qt.rgba(1, 1, 1, 0.7) : Qt.rgba(0.6, 0.82, 1, 0.7)
        ctx.lineWidth = scene.snowy ? 2 : 1.4
        for (var p = 0; p < 14; p++) {
          var px = (p * 37) % w
          var speed = 40 + (p % 4) * 12
          var py = ((t * speed + p * 23) % (h * 0.55)) + h * 0.34
          if (scene.snowy) {
            ctx.beginPath()
            ctx.arc(px, py, 1.4, 0, Math.PI * 2)
            ctx.fillStyle = Qt.rgba(1, 1, 1, 0.7)
            ctx.fill()
          } else {
            ctx.beginPath()
            ctx.moveTo(px, py)
            ctx.lineTo(px - 3, py + 8)
            ctx.stroke()
          }
        }
      }

      // Lightning flash for storms.
      if (scene.stormy && Math.sin(t * 6) > 0.96) {
        ctx.beginPath()
        ctx.moveTo(w * 0.62, h * 0.3)
        ctx.lineTo(w * 0.54, h * 0.52)
        ctx.lineTo(w * 0.62, h * 0.52)
        ctx.lineTo(w * 0.55, h * 0.74)
        ctx.lineWidth = 2
        ctx.strokeStyle = Qt.rgba(1, 0.95, 0.6, 0.9)
        ctx.stroke()
      }
    }
  }
}
