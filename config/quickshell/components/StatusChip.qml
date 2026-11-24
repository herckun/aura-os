import QtQuick
import QtQuick.Layouts
import "../styles"

/**
 * Compact status element: a quiet icon followed by a confident value.
 * Shared by the sound, network and battery satellites so they read as one set.
 */
Row {
  id: chip

  property url icon: ""
  property string value: ""
  property color iconColor: Theme.textSecondary
  property color valueColor: Theme.textDisplay
  property int iconSize: 16
  property int valueSize: Theme.fontSizeBody
  property bool dimmed: false

  spacing: Theme.spaceXs + 2

  Icon {
    source: chip.icon
    size: chip.iconSize
    color: chip.dimmed ? Theme.textDisabled : chip.iconColor
    anchors.verticalCenter: parent.verticalCenter
  }

  Text {
    text: chip.value
    color: chip.dimmed ? Theme.textDisabled : chip.valueColor
    font.pixelSize: chip.valueSize
    font.family: Theme.fontFamilyMono
    font.weight: Font.DemiBold
    anchors.verticalCenter: parent.verticalCenter
  }
}
