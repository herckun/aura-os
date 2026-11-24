import QtQuick
import "../../../../styles"
import "../../../../services"
import "../../../../components"

Item {
  id: root
  implicitWidth: row.implicitWidth
  implicitHeight: 34

  readonly property bool ready: WeatherService.hasData
  readonly property string iconGlyph: ready ? WeatherService.wmoIcon(WeatherService.weatherCode) : "◌"
  readonly property string tempText: ready ? WeatherService.temp : "—"
  readonly property string conditionText: ready ? WeatherService.weather.toUpperCase() : "NO DATA"

  Row {
    id: row
    anchors.verticalCenter: parent.verticalCenter
    spacing: Theme.spaceSm

    Rectangle {
      width: 26
      height: 26
      radius: Theme.radiusSmall
      antialiasing: true
      color: Theme.backgroundTertiary
      anchors.verticalCenter: parent.verticalCenter

      Text {
        anchors.centerIn: parent
        text: root.iconGlyph
        color: Theme.textSecondary
        font.pixelSize: 14
        font.family: Theme.fontFamilyMono
      }
    }

    Column {
      anchors.verticalCenter: parent.verticalCenter
      spacing: 0

      Text {
        text: root.tempText
        color: Theme.textDisplay
        font.pixelSize: Theme.fontSizeTitle
        font.family: Theme.fontFamilyDisplay
        font.weight: Font.DemiBold
      }

      Text {
        text: root.conditionText
        color: Theme.textSecondary
        font.pixelSize: Theme.fontSizeMicro
        font.family: Theme.fontFamilyMono
        font.letterSpacing: 0.06
      }
    }
  }

  MouseArea {
    anchors.fill: parent
    cursorShape: Qt.PointingHandCursor
    onClicked: weatherTooltip.toggle()
  }

  WeatherTooltip {
    id: weatherTooltip
    anchorItem: root
    bottomAnchor: true
  }
}
