import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import "../../../../styles"
import "../../../../core"
import "../../../../lib"
import "../../../../services"
import "../../../../components"

PanelWindow {
  id: batteryPopup

  implicitWidth: 320
  implicitHeight: contentCol.implicitHeight + Theme.spaceMd * 2

  anchors { top: true; left: true }
  margins.top: PopupPositioner.belowBar()
  margins.left: popupX
  exclusiveZone: 0
  color: "transparent"
  visible: false

  mask: Region { item: bg }

  property Item anchorItem: null
  property real popupX: PopupPositioner.anchorRightX(anchorItem, batteryPopup.width, batteryPopup.screen ? batteryPopup.screen.width : 0)

  function _recalcPopupX() {
    popupX = PopupPositioner.anchorRightX(anchorItem, batteryPopup.width, batteryPopup.screen ? batteryPopup.screen.width : 0)
  }

  onWidthChanged: _recalcPopupX()
  onScreenChanged: _recalcPopupX()

  property real animFrame: 0
  NumberAnimation on animFrame {
    id: chargeAnim
    from: 0; to: 1; duration: Theme.animationSlow * 3; loops: Animation.Infinite
    running: false
  }

  onVisibleChanged: {
    if (visible) { _recalcPopupX(); chargeAnim.start() }
    else chargeAnim.stop()
  }

  HyprlandFocusGrab {
    windows: [batteryPopup]
    active: batteryPopup.visible
    onCleared: batteryPopup.visible = false
  }

  function toggle(): void { visible = !visible }

  function _dur(sec: real): string {
    if (sec === undefined || sec === null || sec < 0) return "\u2014"
    return Helpers.formatDurationHm(sec)
  }

  Timer {
    id: leaveTimer
    interval: 2000
    onTriggered: batteryPopup.visible = false
  }

  HoverHandler {
    onHoveredChanged: {
      if (hovered) leaveTimer.stop()
      else if (batteryPopup.visible) leaveTimer.restart()
    }
  }

  Surface {
    id: bg
    anchors.fill: parent
    color: Qt.rgba(Theme.background.r, Theme.background.g, Theme.background.b,
                   Theme.blurEnabled ? 0.78 : 0.9)

    Column {
      id: contentCol
      anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: Theme.spaceMd }
      spacing: Theme.spaceSm

      // ── Header: status + date ───────────────────────────────────
      RowLayout {
        width: parent.width
        spacing: Theme.spaceXs

        Rectangle {
          width: 6; height: 6; radius: 3
          color: BatteryService.charging ? Theme.success :
                 BatteryService.lowBattery ? Theme.error : Theme.accent
          Layout.alignment: Qt.AlignVCenter
        }

        Text {
          text: BatteryService.charging ? "CHARGING" :
                BatteryService.discharging ? "DISCHARGING" : "FULL"
          color: Theme.textSecondary
          font.pixelSize: Theme.fontSizeMicro
          font.family: Theme.fontFamilyMono
          font.letterSpacing: 0.1
          Layout.fillWidth: true
        }

        Text {
          text: DateTimeService.format("ddd d MMM  \u00b7  HH:mm").toUpperCase()
          color: Theme.textDisabled
          font.pixelSize: Theme.fontSizeMicro
          font.family: Theme.fontFamilyMono
          font.letterSpacing: 0.04
        }
      }

      // ── Ring gauge ──────────────────────────────────────────────
      Item {
        width: 156
        height: 156
        anchors.horizontalCenter: parent.horizontalCenter

        Canvas {
          id: ring
          anchors.fill: parent
          property real pct: BatteryService.percentage / 100
          property bool charging: BatteryService.charging
          property real anim: batteryPopup.animFrame
          onPctChanged: requestPaint()
          onChargingChanged: requestPaint()
          onAnimChanged: requestPaint()

          onPaint: {
            var ctx = getContext("2d")
            ctx.reset()
            var cx = width / 2, cy = height / 2, r = 62, lw = 8
            var col = pct < 0.2 ? Theme.error : pct < 0.5 ? Theme.warning : Theme.success

            // Track.
            ctx.beginPath()
            ctx.arc(cx, cy, r, 0, Math.PI * 2)
            ctx.lineWidth = lw
            ctx.strokeStyle = Theme.backgroundTertiary
            ctx.stroke()

            // Subtle quarter ticks.
            for (var k = 0; k < 12; k++) {
              var a = -Math.PI / 2 + k * Math.PI / 6
              var x1 = cx + Math.cos(a) * (r - lw / 2 - 5)
              var y1 = cy + Math.sin(a) * (r - lw / 2 - 5)
              var x2 = cx + Math.cos(a) * (r - lw / 2 - 9)
              var y2 = cy + Math.sin(a) * (r - lw / 2 - 9)
              ctx.beginPath()
              ctx.moveTo(x1, y1); ctx.lineTo(x2, y2)
              ctx.lineWidth = 1
              ctx.strokeStyle = Qt.alpha(Theme.borderVisible, 0.7)
              ctx.stroke()
            }

            // Arc.
            var start = -Math.PI / 2
            var end = start + Math.PI * 2 * Math.max(0.004, Math.min(1, pct))
            var grad = ctx.createLinearGradient(0, 0, width, height)
            grad.addColorStop(0, col)
            grad.addColorStop(1, Qt.lighter(col, 1.35))
            ctx.beginPath()
            ctx.arc(cx, cy, r, start, end)
            ctx.lineWidth = lw
            ctx.lineCap = "round"
            ctx.strokeStyle = grad
            ctx.stroke()

            // Charging head pulse.
            if (charging) {
              var hx = cx + Math.cos(end) * r
              var hy = cy + Math.sin(end) * r
              ctx.beginPath()
              ctx.arc(hx, hy, 12 + Math.sin(anim * Math.PI * 2) * 4, 0, Math.PI * 2)
              ctx.fillStyle = Qt.rgba(col.r, col.g, col.b, 0.14)
              ctx.fill()
              ctx.beginPath()
              ctx.arc(hx, hy, 4.5, 0, Math.PI * 2)
              ctx.fillStyle = col
              ctx.fill()
            }
          }

          Component.onCompleted: requestPaint()
        }

        Column {
          anchors.centerIn: parent
          spacing: 0

          Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 2

            Text {
              text: Math.round(BatteryService.percentage)
              color: Theme.textDisplay
              font.pixelSize: Theme.fontSizeDisplayLarge
              font.family: Theme.fontFamilyDisplay
              font.weight: Font.DemiBold
            }

            Text {
              text: "%"
              color: Theme.textDisabled
              font.pixelSize: Theme.fontSizeCaption
              font.family: Theme.fontFamilyMono
              anchors.bottom: parent.bottom
              anchors.bottomMargin: 6
            }
          }

          Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: BatteryService.energy > 0 ? BatteryService.energy.toFixed(0) + " Wh" : ""
            color: Theme.textDisabled
            font.pixelSize: Theme.fontSizeMicro
            font.family: Theme.fontFamilyMono
            visible: text !== ""
          }
        }
      }

      // ── Forecast headline ───────────────────────────────────────
      Column {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: Theme.space2

        Text {
          anchors.horizontalCenter: parent.horizontalCenter
          text: BatteryService.discharging
            ? _dur(BatteryLabService.smartTimeToEmpty)
            : BatteryService.charging ? _dur(BatteryService.timeToFull) : "\u2014"
          color: BatteryService.lowBattery ? Theme.error : Theme.textDisplay
          font.pixelSize: Theme.fontSizeTitle
          font.family: Theme.fontFamilyDisplay
          font.weight: Font.DemiBold
        }

        Text {
          anchors.horizontalCenter: parent.horizontalCenter
          text: BatteryService.charging ? "UNTIL FULL" :
                BatteryService.discharging ? "SMART TIME TO EMPTY" : "FULLY CHARGED"
          color: Theme.textDisabled
          font.pixelSize: Theme.fontSizeMicro
          font.family: Theme.fontFamilyMono
          font.letterSpacing: 0.08
        }
      }

      Rectangle {
        width: parent.width
        height: 1
        color: Theme.borderVisible
        opacity: 0.5
      }

      // ── Three quiet metrics ─────────────────────────────────────
      RowLayout {
        width: parent.width
        spacing: Theme.spaceXs

        Metric {
          label: "SINCE 90%"
          value: _dur(BatteryLabService.since90)
        }
        Metric {
          label: "SESSION"
          value: BatteryLabService.sessionWh > 0 ? BatteryLabService.sessionWh.toFixed(1) + " Wh" : "\u2014"
        }
        Metric {
          label: "TYPICAL"
          value: _dur(BatteryLabService.typicalEndurance)
        }
      }

      // ── Footer ──────────────────────────────────────────────────
      Text {
        width: parent.width
        text: (BatteryService.modelName || "BATTERY").toUpperCase() + "  \u00b7  " +
              (BatteryService.healthSupported ? Math.round(BatteryService.healthPercentage) + "% HEALTH" : "HEALTH N/A") +
              "  \u00b7  " + (Math.abs(BatteryService.changeRate) > 0
                ? Helpers.formatWatts(BatteryService.changeRate) : "IDLE")
        color: Theme.textDisabled
        font.pixelSize: Theme.fontSizeMicro
        font.family: Theme.fontFamilyMono
        elide: Text.ElideMiddle
        horizontalAlignment: Text.AlignHCenter
      }
    }
  }

  component Metric: Column {
    property string label: ""
    property string value: ""
    Layout.fillWidth: true
    spacing: Theme.space2

    Text {
      anchors.horizontalCenter: parent.horizontalCenter
      text: label
      color: Theme.textDisabled
      font.pixelSize: Theme.fontSizeMicro
      font.family: Theme.fontFamilyMono
      font.letterSpacing: 0.06
    }

    Text {
      anchors.horizontalCenter: parent.horizontalCenter
      text: value
      color: Theme.textPrimary
      font.pixelSize: Theme.fontSizeCaption
      font.family: Theme.fontFamilyMono
      font.weight: Font.DemiBold
    }
  }
}
