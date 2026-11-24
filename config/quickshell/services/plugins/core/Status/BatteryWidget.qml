import QtQuick
import Quickshell
import "../../../../styles"
import "../../../../core"
import "../../../../services"
import "../../../../components"

Item {
  id: root

  implicitWidth: 24
  implicitHeight: 22
  visible: BatteryService.hasBattery

  Icon {
    anchors.centerIn: parent
    source: Icons.get(BatteryService.charging ? "bolt"
      : BatteryService.percentage < 20 ? "battery-low"
      : BatteryService.percentage < 50 ? "battery-medium" : "battery-full")
    size: 14
    color: BatteryService.lowBattery ? Theme.error
      : BatteryService.charging ? Theme.success : Theme.textSecondary
  }

  MouseArea {
    anchors.fill: parent
    cursorShape: Qt.PointingHandCursor
    onClicked: batteryTooltip.toggle()
  }

  BatteryTooltip {
    id: batteryTooltip
    anchorItem: root
  }
}
