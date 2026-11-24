import QtQuick
import "../../../../styles"
import "../../../../core"
import "../../../../services"
import "../../../../components"

Item {
  id: root

  MouseArea {
    anchors.fill: parent
    cursorShape: Qt.PointingHandCursor
    onClicked: networkTooltip.toggle()
  }

  NetworkTooltip {
    id: networkTooltip
    anchorItem: root
  }

  readonly property string iconName: {
    if (!NetworkService.online) return "wifi-off"
    if (NetworkService.ethernetConnected) return "signal"
    if (NetworkService.signalStrength > 70) return "wifi-high"
    return "wifi"
  }

  implicitWidth: 20
  implicitHeight: 22

  Icon {
    anchors.centerIn: parent
    source: Icons.get(root.iconName)
    size: 14
    color: NetworkService.online ? Theme.textSecondary : Theme.textDisabled
  }
}
