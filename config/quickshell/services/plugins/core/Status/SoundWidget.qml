import QtQuick
import "../../../../styles"
import "../../../../core"
import "../../../../services"
import "../../../../components"

Item {
  id: root

  readonly property bool muted: AudioService.muted || AudioService.volume === 0

  MouseArea {
    anchors.fill: parent
    cursorShape: Qt.PointingHandCursor
    onClicked: soundTooltip.toggle()
    onWheel: (wheel) => {
      var d = wheel.angleDelta.y > 0 ? 0.05 : -0.05
      AudioService.setVolume(AudioService.volume + d)
    }
  }

  SoundTooltip {
    id: soundTooltip
    anchorItem: root
  }

  implicitWidth: 20
  implicitHeight: 22

  Icon {
    anchors.centerIn: parent
    source: Icons.get(root.muted ? "volume-mute"
      : AudioService.volume > 0.5 ? "speaker-low" : "speaker-high")
    size: 14
    color: root.muted ? Theme.textDisabled : Theme.textSecondary
  }
}
