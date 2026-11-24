import QtQuick
import Quickshell
import "../../../../services"
import "../../../../styles"

/**
 * Minimal workspace indicator: one slim accent pill for the active workspace,
 * quiet dots for the rest. No borders, no numbers — just a clean rhythm.
 */
Item {
  id: root

  readonly property var ws: HyprlandService.workspaces
  readonly property int activeId: HyprlandService.activeWsId

  readonly property var _regularWs: {
    if (!ws) return []
    var result = []
    for (var i = 0; i < ws.length; i++)
      if (ws[i].id >= 0) result.push(ws[i])
    return result
  }

  readonly property var _specialVisible: {
    if (!ws) return []
    var result = []
    for (var i = 0; i < ws.length; i++)
      if (ws[i].id < 0 && (ws[i].id === activeId || ws[i].windows > 0))
        result.push(ws[i])
    return result
  }

  implicitWidth: row.implicitWidth
  implicitHeight: 24

  Row {
    id: row
    anchors.verticalCenter: parent.verticalCenter
    spacing: 6

    Repeater {
      model: root._regularWs.length

      delegate: Item {
        required property int index
        readonly property var w: root._regularWs[index]
        readonly property bool active: w && w.id === root.activeId
        readonly property bool occupied: w && w.windows > 0

        width: active ? 14 : 5
        height: 20

        Rectangle {
          anchors.centerIn: parent
          width: active ? 14 : (occupied ? 5 : 4)
          height: active ? 4 : (occupied ? 5 : 4)
          radius: 2
          antialiasing: true
          color: active ? Theme.accent
               : occupied ? Qt.rgba(Theme.textPrimary.r, Theme.textPrimary.g, Theme.textPrimary.b, 0.55)
               : Qt.alpha(Theme.textDisabled, 0.45)

          Behavior on width {
            enabled: Theme.animationsEnabled
            NumberAnimation { duration: Theme.animationFast; easing.type: Easing.OutCubic }
          }
          Behavior on color {
            enabled: Theme.animationsEnabled
            ColorAnimation { duration: Theme.animationFast }
          }
        }

        MouseArea {
          anchors.fill: parent
          cursorShape: Qt.PointingHandCursor
          onClicked: { if (w) HyprlandService.setWorkspace(w.id) }
        }
      }
    }

    Repeater {
      model: root._specialVisible.length

      delegate: Item {
        required property int index
        readonly property var w: root._specialVisible[index]
        readonly property bool active: w && w.id === HyprlandService.activeSpecialWsId

        width: 8
        height: 20

        Rectangle {
          anchors.centerIn: parent
          width: active ? 7 : 5
          height: active ? 7 : 5
          radius: 3
          antialiasing: true
          color: active ? Theme.accent : Qt.alpha(Theme.textDisabled, 0.5)
        }

        MouseArea {
          anchors.fill: parent
          cursorShape: Qt.PointingHandCursor
          onClicked: { if (w) HyprlandService.setWorkspace(w.id) }
        }
      }
    }
  }
}
