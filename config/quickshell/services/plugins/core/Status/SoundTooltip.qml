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
  id: sndPopup

  implicitWidth: 300
  implicitHeight: inner.implicitHeight + Theme.spaceMd * 2

  anchors { top: true; left: true }
  margins.top: PopupPositioner.belowBar()
  margins.left: popupX
  exclusiveZone: 0
  color: "transparent"
  visible: false

  mask: Region { item: bg }

  property Item anchorItem: null
  property real popupX: PopupPositioner.anchorRightX(anchorItem, sndPopup.width, sndPopup.screen ? sndPopup.screen.width : 0)

  function _recalcPopupX() {
    popupX = PopupPositioner.anchorRightX(anchorItem, sndPopup.width, sndPopup.screen ? sndPopup.screen.width : 0)
  }
  onWidthChanged: _recalcPopupX()
  onScreenChanged: _recalcPopupX()
  onVisibleChanged: if (visible) _recalcPopupX()

  function toggle(): void { visible = !visible }

  IpcHandler {
    target: "sound"
    function toggle(): void { sndPopup.toggle() }
  }

  HyprlandFocusGrab {
    windows: [sndPopup]
    active: sndPopup.visible
    onCleared: sndPopup.visible = false
  }

  Timer { id: leaveTimer; interval: 2500; onTriggered: sndPopup.visible = false }
  HoverHandler {
    onHoveredChanged: {
      if (hovered) leaveTimer.stop()
      else if (sndPopup.visible) leaveTimer.restart()
    }
  }

  Surface {
    id: bg
    anchors.fill: parent
    radius: Theme.radiusLarge
    antialiasing: true
    color: Qt.rgba(Theme.background.r, Theme.background.g, Theme.background.b,
                   Theme.blurEnabled ? 0.84 : 0.92)

    Column {
      id: inner
      anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: Theme.spaceMd }
      spacing: Theme.spaceXs

      // ── Header with a readable settings button ─────
      RowLayout {
        width: parent.width
        Row {
          spacing: 6
          anchors.verticalCenter: parent.verticalCenter
          Rectangle { width: 5; height: 5; radius: 3; color: Theme.accent; anchors.verticalCenter: parent.verticalCenter }
          Text {
          text: "OUTPUT"
          color: Theme.textDisabled
          font.pixelSize: Theme.fontSizeMicro
          font.family: Theme.fontFamilyMono
          font.letterSpacing: 0.14
          }
        }
        Item { Layout.fillWidth: true }
        Button {
          shape: "icon"
          icon: "gear"
          size: "sm"
          width: 30; height: 30
          showBackground: false
          onClicked: {
            sndPopup.visible = false
            IpcService.navigatePanel("settings", "audio")
          }
        }
      }

      // ── Selectors first ─────────────────────────────
      Repeater {
        model: AudioService.outputDevices.slice(0, 3)

        delegate: DeviceRow {
          required property var modelData
          readonly property bool isActive: modelData.isDefault === true
          readonly property string lowerName: (modelData.name || "").toLowerCase()

          width: parent ? parent.width : 0
          compact: true
          icon: /headphone|buds|wh-|airpod/.test(lowerName) ? "bluetooth" : "speaker-high"
          name: /easy effects/.test(lowerName) ? "EFFECTS SINK"
              : /headphone|buds|wh-|airpod/.test(lowerName) ? "HEADPHONES"
              : (modelData.name || "OUTPUT")
          active: isActive
          valueLabel: isActive ? Math.round(AudioService.volume * 100) + "%" : ""
          valueColor: Theme.accent
          showActiveLabel: false
          cursorShape: isActive ? Qt.ArrowCursor : Qt.PointingHandCursor

          onClicked: { if (!isActive) AudioService.setOutputDevice(modelData.node) }
        }
      }

      // ── Stats on a raised surface ──────────────────
      Surface {
        width: parent.width
        implicitHeight: statsCol.implicitHeight + Theme.spaceSm * 2
        level: 2
        bordered: false
        radius: Theme.radiusMedium
        padding: Theme.spaceSm

        Column {
          id: statsCol
          anchors.fill: parent
          spacing: Theme.spaceXs

          // ── State + compact number, no bar ──────────────
          Text {
            width: parent.width
            text: AudioService.muted ? "MUTED" : "MASTER VOLUME"
            color: Theme.textDisabled
            font.pixelSize: Theme.fontSizeMicro
            font.family: Theme.fontFamilyMono
            font.letterSpacing: 0.1
          }

          Row {
            spacing: 3
            Text {
              text: AudioService.muted ? "M" : Math.round(AudioService.volume * 100)
              color: AudioService.muted ? Theme.warning : Theme.accent
              font.pixelSize: Theme.fontSizeTitle
              font.family: Theme.fontFamilyDisplay
              font.weight: Font.DemiBold
            }
            Text {
              text: AudioService.muted ? "UTED" : "%"
              color: Theme.textDisabled
              font.pixelSize: Theme.fontSizeCaption
              font.family: Theme.fontFamilyMono
              anchors.bottom: parent.bottom
              anchors.bottomMargin: 3
            }
          }

          // ── Details ─────────────────────────────────────
          RowLayout {
            width: parent.width
            Text {
              text: "MIC"
              color: Theme.textDisabled
              font.pixelSize: Theme.fontSizeMicro
              font.family: Theme.fontFamilyMono
              Layout.fillWidth: true
            }
            Text {
              text: AudioService.micMuted ? "MUTED" : Math.round(AudioService.micVolume * 100) + "%"
              color: AudioService.micMuted ? Theme.warning : Theme.textPrimary
              font.pixelSize: Theme.fontSizeCaption
              font.family: Theme.fontFamilyMono
              font.weight: Font.DemiBold
            }
          }

          RowLayout {
            width: parent.width
            Text {
              text: "EFFECTS"
              color: Theme.textDisabled
              font.pixelSize: Theme.fontSizeMicro
              font.family: Theme.fontFamilyMono
              Layout.fillWidth: true
            }
            Text {
              text: AudioService.effectsActive ? "ON" : "OFF"
              color: AudioService.effectsActive ? Theme.success : Theme.textDisabled
              font.pixelSize: Theme.fontSizeCaption
              font.family: Theme.fontFamilyMono
              font.weight: Font.DemiBold
            }
          }
        }
      }
    }
  }
}
