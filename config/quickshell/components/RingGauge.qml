import QtQuick
import "../styles"

/**
 * Slim progress ring with centred content. Used by tooltip heroes so the
 * sound / network / battery popups share one visual language.
 */
Item {
  id: gauge

  property real value: 0            // 0..1
  property color color: Theme.accent
  property int diameter: 84
  property int thickness: 7
  default property alias content: holder.data

  implicitWidth: diameter
  implicitHeight: diameter

  Canvas {
    anchors.fill: parent
    property real v: gauge.value
    property color c: gauge.color
    onVChanged: requestPaint()
    onCChanged: requestPaint()

    onPaint: {
      var ctx = getContext("2d")
      ctx.reset()
      var w = width, h = height
      var cx = w / 2, cy = h / 2
      var r = Math.min(w, h) / 2 - gauge.thickness / 2 - 2
      var start = -Math.PI / 2
      var end = start + Math.PI * 2 * Math.max(0.002, Math.min(1, v))

      ctx.beginPath()
      ctx.arc(cx, cy, r, 0, Math.PI * 2)
      ctx.lineWidth = gauge.thickness
      ctx.strokeStyle = Qt.rgba(Theme.backgroundTertiary.r, Theme.backgroundTertiary.g,
                                Theme.backgroundTertiary.b, 0.9)
      ctx.stroke()

      ctx.beginPath()
      ctx.arc(cx, cy, r, start, end)
      ctx.lineWidth = gauge.thickness
      ctx.lineCap = "round"
      ctx.strokeStyle = c
      ctx.stroke()
    }
  }

  Item {
    id: holder
    anchors.fill: parent
  }
}
