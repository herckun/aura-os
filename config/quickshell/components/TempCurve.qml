import QtQuick
import "../styles"

/**
 * Smooth temperature trend with a soft gradient fill and a "now" marker.
 * Point positions are derived from the data range so any city / scale works.
 */
Item {
  id: curve

  property var values: []          // numbers, in °C
  property real nowIndex: 0        // which point is "now"
  property color lineColor: Theme.accent

  implicitHeight: 72

  onValuesChanged: canvas.requestPaint()
  onLineColorChanged: canvas.requestPaint()

  Canvas {
    id: canvas
    anchors.fill: parent

    onPaint: {
      var ctx = getContext("2d")
      ctx.reset()
      var w = width, h = height
      var v = curve.values || []
      if (v.length < 2) return

      var nums = []
      for (var i = 0; i < v.length; i++) {
        var n = parseFloat(v[i])
        nums.push(isNaN(n) ? 0 : n)
      }

      var min = Math.min.apply(null, nums)
      var max = Math.max.apply(null, nums)
      if (max - min < 1) { max += 0.5; min -= 0.5 }

      var pad = 8
      var usableH = h - pad * 2
      var pts = []
      for (var k = 0; k < nums.length; k++) {
        var x = (k / (nums.length - 1)) * w
        var y = pad + (1 - (nums[k] - min) / (max - min)) * usableH
        pts.push({ x: x, y: y })
      }

      // Smooth path through the points.
      function trace() {
        ctx.moveTo(pts[0].x, pts[0].y)
        for (var i = 1; i < pts.length; i++) {
          var prev = pts[i - 1], cur = pts[i]
          var mx = (prev.x + cur.x) / 2
          ctx.bezierCurveTo(mx, prev.y, mx, cur.y, cur.x, cur.y)
        }
      }

      // Gradient fill under the curve.
      ctx.beginPath()
      trace()
      ctx.lineTo(w, h)
      ctx.lineTo(0, h)
      ctx.closePath()
      var grad = ctx.createLinearGradient(0, 0, 0, h)
      grad.addColorStop(0, Qt.rgba(curve.lineColor.r, curve.lineColor.g, curve.lineColor.b, 0.32))
      grad.addColorStop(1, Qt.rgba(curve.lineColor.r, curve.lineColor.g, curve.lineColor.b, 0))
      ctx.fillStyle = grad
      ctx.fill()

      // Line.
      ctx.beginPath()
      trace()
      ctx.lineWidth = 2
      ctx.strokeStyle = curve.lineColor
      ctx.stroke()

      // "Now" marker.
      var idx = Math.max(0, Math.min(pts.length - 1, Math.round(curve.nowIndex)))
      var p = pts[idx]
      ctx.beginPath()
      ctx.arc(p.x, p.y, 4.5, 0, Math.PI * 2)
      ctx.fillStyle = Theme.textDisplay
      ctx.fill()
      ctx.beginPath()
      ctx.arc(p.x, p.y, 8, 0, Math.PI * 2)
      ctx.lineWidth = 1
      ctx.strokeStyle = Qt.rgba(curve.lineColor.r, curve.lineColor.g, curve.lineColor.b, 0.5)
      ctx.stroke()
    }
  }
}
