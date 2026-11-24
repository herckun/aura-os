pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import "../../../../styles"
import "../../../../core"
import "../../../../services"
import "../../../../components"

PanelWindow {
  id: weatherPopup

  implicitWidth: 340
  implicitHeight: contentCol.implicitHeight + Theme.spaceMd * 2

  property bool bottomAnchor: false
  anchors { top: !bottomAnchor; bottom: bottomAnchor; left: true }
  margins.top: bottomAnchor ? 0 : PopupPositioner.belowBar()
  margins.bottom: bottomAnchor ? Theme.spaceMd : 0
  margins.left: popupX
  exclusiveZone: 0
  color: "transparent"
  visible: false

  mask: Region { item: bg }

  property Item anchorItem: null
  property real scenePhase: 0
  NumberAnimation on scenePhase {
    running: weatherPopup.visible
    from: 0
    to: 100
    duration: 40000
    loops: Animation.Infinite
  }
  property real popupX: PopupPositioner.anchorCenterX(anchorItem, weatherPopup.width, weatherPopup.screen ? weatherPopup.screen.width : 0)

  function _recalcPopupX() {
    popupX = PopupPositioner.anchorCenterX(anchorItem, weatherPopup.width, weatherPopup.screen ? weatherPopup.screen.width : 0)
  }

  onWidthChanged: _recalcPopupX()
  onScreenChanged: _recalcPopupX()
  onVisibleChanged: if (visible) _recalcPopupX()

  function toggle(): void { visible = !visible }

  HyprlandFocusGrab {
    windows: [weatherPopup]
    active: weatherPopup.visible
    onCleared: weatherPopup.visible = false
  }

  Timer {
    id: leaveTimer
    interval: 2500
    onTriggered: weatherPopup.visible = false
  }

  HoverHandler {
    onHoveredChanged: {
      if (hovered) leaveTimer.stop()
      else if (weatherPopup.visible) leaveTimer.restart()
    }
  }

  Surface {
    id: bg
    anchors.fill: parent
    radius: Theme.radiusLarge
    antialiasing: true
    color: Qt.rgba(Theme.background.r, Theme.background.g, Theme.background.b,
                   Theme.blurEnabled ? 0.78 : 0.9)

    // Condition-tinted wash behind the hero.
    Rectangle {
      anchors { left: parent.left; right: parent.right; top: parent.top }
      height: Math.min(160, parent.height * 0.55)
      radius: Theme.radiusLarge
      opacity: 0.35
      color: WeatherService.weatherCode <= 1 ? Qt.rgba(0.95, 0.72, 0.25, 0.16)
           : WeatherService.weatherCode <= 3 ? Qt.rgba(0.6, 0.72, 0.85, 0.16)
           : Qt.rgba(0.45, 0.65, 0.95, 0.18)
    }

    Column {
      id: contentCol
      anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: Theme.spaceMd }
      spacing: Theme.spaceSm

      // ── Header ──────────────────────────────────────
      RowLayout {
        width: parent.width
        Text {
          text: "WEATHER  \u00b7  " + (WeatherService.location || "—").toUpperCase()
          color: Theme.textDisabled
          font.pixelSize: Theme.fontSizeMicro
          font.family: Theme.fontFamilyMono
          font.letterSpacing: 0.1
          Layout.fillWidth: true
          elide: Text.ElideRight
        }
        Button {
          shape: "icon"
          icon: "refresh"
          size: "xs"
          showBackground: false
          enabled: !WeatherService.fetching
          onClicked: WeatherService.fetch()
        }
      }

      // ── Hero ────────────────────────────────────────
      RowLayout {
        width: parent.width
        spacing: Theme.spaceMd

        Item {
          Layout.preferredWidth: 84
          Layout.preferredHeight: 84
          width: 84
          height: 84

          Rectangle {
            anchors.fill: parent
            radius: 28
            antialiasing: true
            color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.08)
            border.width: 1
            border.color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.22)
          }

          WeatherScene {
            anchors.fill: parent
            anchors.margins: 4
            code: WeatherService.weatherCode
            phase: scenePhase
          }

        }

        Column {
          Layout.fillWidth: true
          spacing: 0

          Text {
            text: WeatherService.temp
            color: Theme.textDisplay
            font.pixelSize: 46
            font.family: Theme.fontFamilyDisplay
            font.weight: Font.DemiBold
            lineHeight: 0.95
          }

          Text {
            text: (WeatherService.weather || "—").toUpperCase()
            color: Theme.textSecondary
            font.pixelSize: Theme.fontSizeCaption
            font.family: Theme.fontFamilyMono
            font.letterSpacing: 0.08
          }

          Text {
            text: "FEELS LIKE  " + WeatherService.feelsLike
            color: Theme.textDisabled
            font.pixelSize: Theme.fontSizeMicro
            font.family: Theme.fontFamilyMono
            font.letterSpacing: 0.06
          }
        }
      }

      // ── Hourly strip ────────────────────────────────
      Rectangle {
        width: parent.width
        height: hourlyRow.implicitHeight + Theme.spaceXs * 2
        radius: Theme.radiusSmall
        color: Qt.rgba(1, 1, 1, 0.03)
        border.width: 1
        border.color: Theme.borderVisible
        clip: true

        Row {
          id: hourlyRow
          anchors.centerIn: parent
          spacing: Theme.spaceXs

          Repeater {
            model: WeatherService.hourly.slice(0, 6)
            delegate: Column {
              required property var modelData
              spacing: 2
              width: 40

              Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: modelData.hour
                color: Theme.textDisabled
                font.pixelSize: Theme.fontSizeMicro
                font.family: Theme.fontFamilyMono
              }
              Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: WeatherService.wmoIcon(modelData.code)
                color: Theme.textSecondary
                font.pixelSize: 13
                font.family: Theme.fontFamilyMono
              }
              Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: modelData.temp
                color: Theme.textDisplay
                font.pixelSize: Theme.fontSizeCaption
                font.family: Theme.fontFamilyMono
                font.weight: Font.DemiBold
              }
              Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 24
                height: 2
                radius: 1
                color: Qt.rgba(0.45, 0.72, 0.95, 0.5)
                Text {
                  anchors.horizontalCenter: parent.horizontalCenter
                  y: -10
                  text: modelData.precip > 0 ? modelData.precip + "%" : ""
                  color: Theme.textSecondary
                  font.pixelSize: 7
                  font.family: Theme.fontFamilyMono
                }
              }
            }
          }
        }
      }

      // ── Daily outlook ───────────────────────────────
      RowLayout {
        width: parent.width
        spacing: Theme.spaceXs
        visible: WeatherService.daily.length > 0

        Repeater {
          model: WeatherService.daily.slice(0, 5)
          delegate: Column {
            required property var modelData
            Layout.fillWidth: true
            spacing: 2

            Text {
              anchors.horizontalCenter: parent.horizontalCenter
              text: modelData.day
              color: Theme.textDisabled
              font.pixelSize: 7
              font.family: Theme.fontFamilyMono
              font.letterSpacing: 0.06
            }
            Text {
              anchors.horizontalCenter: parent.horizontalCenter
              text: WeatherService.wmoIcon(modelData.code)
              color: Theme.textSecondary
              font.pixelSize: 13
              font.family: Theme.fontFamilyMono
            }
            Text {
              anchors.horizontalCenter: parent.horizontalCenter
              text: modelData.max + "  " + modelData.min
              color: Theme.textPrimary
              font.pixelSize: Theme.fontSizeMicro
              font.family: Theme.fontFamilyMono
              font.weight: Font.DemiBold
            }
            Rectangle {
              width: Math.min(26, parent.width - 4)
              height: 2
              radius: 1
              anchors.horizontalCenter: parent.horizontalCenter
              color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.45)
            }
          }
        }
      }

      // ── Metrics ─────────────────────────────────────
      GridLayout {
        width: parent.width
        columns: 4
        rowSpacing: Theme.spaceXs
        columnSpacing: Theme.space2

        Metric { label: "HUMIDITY"; value: WeatherService.humidity }
        Metric { label: "WIND"; value: WeatherService.windSpeed + " " + WeatherService.windDir }
        Metric { label: "UV INDEX"; value: WeatherService.uvIndex }
        Metric { label: "PRESSURE"; value: WeatherService.pressure }
      }

      // ── Sun path ────────────────────────────────────
      Item {
        width: parent.width
        height: 58

        Canvas {
          anchors.fill: parent
          property string rise: WeatherService.sunrise
          property string set: WeatherService.sunset

          onRiseChanged: requestPaint()
          onSetChanged: requestPaint()

          onPaint: {
            var ctx = getContext("2d")
            ctx.reset()
            var w = width, h = height
            var baseline = h - 16
            var r = w * 0.36

            ctx.beginPath()
            ctx.arc(w / 2, baseline, r, Math.PI, 0)
            ctx.lineWidth = 1.5
            ctx.strokeStyle = Qt.rgba(1, 0.83, 0.45, 0.5)
            ctx.stroke()

            // Dashed horizon.
            ctx.beginPath()
            ctx.moveTo(8, baseline)
            ctx.lineTo(w - 8, baseline)
            ctx.setLineDash([3, 4])
            ctx.lineWidth = 1
            ctx.strokeStyle = Theme.borderVisible
            ctx.stroke()
            ctx.setLineDash([])

            var parts = function (s) {
              var p = (s || "06:00").split(":")
              return parseInt(p[0], 10) * 60 + (parseInt(p[1], 10) || 0)
            }
            var now = new Date()
            var mins = now.getHours() * 60 + now.getMinutes()
            var a = parts(rise), b = parts(set)
            var pct = b > a ? Math.max(0, Math.min(1, (mins - a) / (b - a))) : 0.5
            var ang = Math.PI + Math.PI * pct
            var sx = w / 2 + Math.cos(ang) * r
            var sy = baseline - Math.sin(ang) * r

            ctx.beginPath()
            ctx.arc(sx, sy, 5, 0, Math.PI * 2)
            ctx.fillStyle = "#ffd479"
            ctx.shadowColor = "rgba(255,212,121,0.8)"
            ctx.shadowBlur = 10
            ctx.fill()
            ctx.shadowBlur = 0
          }
        }

        Text {
          anchors { left: parent.left; bottom: parent.bottom }
          text: "\u2197  " + WeatherService.sunrise
          color: Theme.textDisabled
          font.pixelSize: Theme.fontSizeMicro
          font.family: Theme.fontFamilyMono
        }
        Text {
          anchors { right: parent.right; bottom: parent.bottom }
          text: WeatherService.sunset + "  \u2198"
          color: Theme.textDisabled
          font.pixelSize: Theme.fontSizeMicro
          font.family: Theme.fontFamilyMono
        }
      }
    }
  }

  component Metric: Column {
    property string label: ""
    property string value: ""
    Layout.fillWidth: true
    spacing: Theme.space2
    Text {
      width: parent.width
      text: label
      color: Theme.textDisabled
      font.pixelSize: 7
      font.family: Theme.fontFamilyMono
      font.letterSpacing: 0.08
      elide: Text.ElideRight
    }
    Text {
      width: parent.width
      text: value
      color: Theme.textPrimary
      font.pixelSize: Theme.fontSizeCaption
      font.family: Theme.fontFamilyMono
      font.weight: Font.DemiBold
      elide: Text.ElideRight
    }
  }
}
