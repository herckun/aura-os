pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import "../../../../styles"
import "../../../../core"
import "../../../../services"
import "../../../../components"

PanelWindow {
  id: weatherPopup

  implicitWidth: 360
  implicitHeight: WeatherService.hasData
    ? contentCol.implicitHeight + Theme.spaceMd * 2
    : emptyCol.implicitHeight + Theme.spaceXl * 2

  readonly property bool hasData: WeatherService.hasData
  readonly property var hours: WeatherService.hourly.slice(0, 5)
  readonly property var temps: {
    var out = []
    for (var i = 0; i < weatherPopup.hours.length; i++)
      out.push(parseFloat(weatherPopup.hours[i].temp) || 0)
    return out
  }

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
  property real popupX: PopupPositioner.anchorCenterX(anchorItem, weatherPopup.width, weatherPopup.screen ? weatherPopup.screen.width : 0)

  function _recalcPopupX() {
    popupX = PopupPositioner.anchorCenterX(anchorItem, weatherPopup.width, weatherPopup.screen ? weatherPopup.screen.width : 0)
  }

  onWidthChanged: _recalcPopupX()
  onScreenChanged: _recalcPopupX()
  onVisibleChanged: if (visible) _recalcPopupX()

  function toggle(): void { visible = !visible }

  IpcHandler {
    target: "weather"
    function toggle(): void { weatherPopup.toggle() }
  }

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
                   Theme.blurEnabled ? 0.84 : 0.92)

    // ── Empty state ─────────────────────────────────
    Column {
      id: emptyCol
      anchors.centerIn: parent
      spacing: Theme.spaceSm
      visible: !weatherPopup.hasData

      Rectangle {
        width: 64; height: 64; radius: 20
        anchors.horizontalCenter: parent.horizontalCenter
        color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.10)
        border.width: 1
        border.color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.22)
        Text {
          anchors.centerIn: parent
          text: "\u2601"
          color: Theme.textSecondary
          font.pixelSize: 30
          font.family: Theme.fontFamilyMono
        }
      }
      Text {
        anchors.horizontalCenter: parent.horizontalCenter
        text: "WEATHER UNAVAILABLE"
        color: Theme.textDisplay
        font.pixelSize: Theme.fontSizeLabel
        font.family: Theme.fontFamilyDisplay
        font.weight: Font.DemiBold
        font.letterSpacing: 0.06
      }
      Text {
        width: 230
        anchors.horizontalCenter: parent.horizontalCenter
        text: "Waiting for a connection to load conditions for your location."
        color: Theme.textSecondary
        font.pixelSize: Theme.fontSizeCaption
        font.family: Theme.fontFamilyMono
        wrapMode: Text.WordWrap
        horizontalAlignment: Text.AlignHCenter
      }
      Button {
        anchors.horizontalCenter: parent.horizontalCenter
        label: "RETRY"
        icon: "arrow-clockwise"
        variant: "accent"
        size: "sm"
        onClicked: WeatherService.fetch()
      }
    }

    // ── Loaded state — curve first ──────────────────
    Column {
      id: contentCol
      visible: weatherPopup.hasData
      anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: Theme.spaceMd }
      spacing: Theme.spaceSm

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

      // Temperature + condition overview.
      RowLayout {
        width: parent.width
        spacing: Theme.spaceMd

        Column {
          Layout.fillWidth: true
          spacing: 0
          Text {
            text: WeatherService.temp
            color: Theme.textDisplay
            font.pixelSize: 48
            font.family: Theme.fontFamilyDisplay
            font.weight: Font.Light
            lineHeight: 0.95
          }
          Text {
            text: (WeatherService.weather || "—").toUpperCase() + "  \u00b7  FEELS " + WeatherService.feelsLike
            color: Theme.textSecondary
            font.pixelSize: Theme.fontSizeMicro
            font.family: Theme.fontFamilyMono
            font.letterSpacing: 0.06
            elide: Text.ElideRight
            width: parent.width
          }
        }

        Text {
          text: "NOW"
          color: Theme.textDisabled
          font.pixelSize: Theme.fontSizeMicro
          font.family: Theme.fontFamilyMono
          font.letterSpacing: 0.12
          anchors.verticalCenter: parent.verticalCenter
        }
      }

      // Trend curve.
      TempCurve {
        width: parent.width
        values: weatherPopup.temps
        nowIndex: 0
        lineColor: Theme.accent
      }

      // Hour labels aligned with the curve.
      Row {
        width: parent.width
        spacing: 0
        Repeater {
          model: weatherPopup.hours.length

          delegate: Item {
            required property int index
            width: parent.width / weatherPopup.hours.length
            height: 28
            Text {
              anchors.horizontalCenter: parent.horizontalCenter
              text: weatherPopup.hours[index].hour
              color: index === 0 ? Theme.textDisplay : Theme.textDisabled
              font.pixelSize: Theme.fontSizeMicro
              font.family: Theme.fontFamilyMono
              font.weight: index === 0 ? Font.DemiBold : Font.Normal
            }
            Text {
              anchors.horizontalCenter: parent.horizontalCenter
              anchors.top: parent.top
              anchors.topMargin: 12
              text: weatherPopup.hours[index].temp
              color: index === 0 ? Theme.accent : Theme.textSecondary
              font.pixelSize: Theme.fontSizeCaption
              font.family: Theme.fontFamilyMono
              font.weight: Font.DemiBold
            }
          }
        }
      }

      Rectangle {
        width: parent.width
        height: 1
        color: Theme.borderVisible
      }

      // Compact stats, single line.
      RowLayout {
        width: parent.width
        spacing: Theme.space2

        Text {
          text: "HUM " + WeatherService.humidity
          color: Theme.textSecondary
          font.pixelSize: Theme.fontSizeMicro
          font.family: Theme.fontFamilyMono
          Layout.fillWidth: true
          elide: Text.ElideRight
        }
        Text {
          text: "WIND " + WeatherService.windSpeed + " " + WeatherService.windDir
          color: Theme.textSecondary
          font.pixelSize: Theme.fontSizeMicro
          font.family: Theme.fontFamilyMono
          Layout.fillWidth: true
          elide: Text.ElideRight
        }
        Text {
          text: "UV " + WeatherService.uvIndex
          color: Theme.textSecondary
          font.pixelSize: Theme.fontSizeMicro
          font.family: Theme.fontFamilyMono
          Layout.fillWidth: true
          elide: Text.ElideRight
        }
        Text {
          text: WeatherService.pressure
          color: Theme.textSecondary
          font.pixelSize: Theme.fontSizeMicro
          font.family: Theme.fontFamilyMono
          Layout.fillWidth: true
          elide: Text.ElideRight
        }
      }

      // Sunrise / sunset footer.
      RowLayout {
        width: parent.width
        Text {
          text: "\u2197  " + WeatherService.sunrise
          color: Theme.textDisabled
          font.pixelSize: Theme.fontSizeMicro
          font.family: Theme.fontFamilyMono
        }
        Rectangle { Layout.fillWidth: true; height: 1; color: Theme.borderVisible }
        Text {
          text: WeatherService.sunset + "  \u2198"
          color: Theme.textDisabled
          font.pixelSize: Theme.fontSizeMicro
          font.family: Theme.fontFamilyMono
        }
      }
    }
  }
}
