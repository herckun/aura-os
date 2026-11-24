pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import "../../../../styles"
import "../../../../core"
import "../../../../lib"
import "../../../../services"
import "../../../../components"

PanelWindow {
  id: battPopup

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
  property real popupX: PopupPositioner.anchorRightX(anchorItem, battPopup.width, battPopup.screen ? battPopup.screen.width : 0)

  readonly property string stateLabel: BatteryService.charging ? "CHARGING"
    : BatteryService.fullyCharged ? "FULLY CHARGED"
    : BatteryService.discharging ? "DRAINING" : "IDLE"

  readonly property color stateColor: BatteryService.lowBattery ? Theme.error
    : BatteryService.charging ? Theme.success : Theme.warning

  readonly property string forecast: BatteryService.charging
    ? (BatteryService.timeToFull > 0 ? Helpers.formatDurationHm(BatteryService.timeToFull) : "ESTIMATING\u2026")
    : BatteryService.discharging
      ? (BatteryLabService.smartTimeToEmpty > 0 ? _dur(BatteryLabService.smartTimeToEmpty) : "ESTIMATING\u2026")
      : "ON AC POWER"

  function _dur(sec: real): string {
    if (sec === undefined || sec === null || sec < 0) return "\u2014"
    return Helpers.formatDurationHm(sec)
  }

  function _recalcPopupX() {
    popupX = PopupPositioner.anchorRightX(anchorItem, battPopup.width, battPopup.screen ? battPopup.screen.width : 0)
  }
  onWidthChanged: _recalcPopupX()
  onScreenChanged: _recalcPopupX()
  onVisibleChanged: if (visible) _recalcPopupX()

  function toggle(): void { visible = !visible }

  IpcHandler {
    target: "battery"
    function toggle(): void { battPopup.toggle() }
  }

  HyprlandFocusGrab {
    windows: [battPopup]
    active: battPopup.visible
    onCleared: battPopup.visible = false
  }

  Timer { id: leaveTimer; interval: 2500; onTriggered: battPopup.visible = false }
  HoverHandler {
    onHoveredChanged: {
      if (hovered) leaveTimer.stop()
      else if (battPopup.visible) leaveTimer.restart()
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

      // ── Header with readable settings button ───────
      RowLayout {
        width: parent.width
        Row {
          spacing: 6
          anchors.verticalCenter: parent.verticalCenter
          Rectangle { width: 5; height: 5; radius: 3; color: Theme.accent; anchors.verticalCenter: parent.verticalCenter }
          Text {
          text: "BATTERY"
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
            battPopup.visible = false
            IpcService.navigatePanel("settings", "power")
          }
        }
      }

      // ── Selector-style status rows first ───────────
      Item {
        width: parent.width
        height: 34
        RowLayout {
          anchors.fill: parent
          spacing: Theme.spaceSm
          Rectangle {
            Layout.preferredWidth: 26; Layout.preferredHeight: 26
            radius: Theme.radiusSmall
            color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.10)
            border.width: 1
            border.color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.45)
            Icon { anchors.centerIn: parent; source: Icons.get("bolt"); size: 14; color: Theme.accent }
          }
          Text {
            Layout.fillWidth: true
            text: battPopup.stateLabel.toUpperCase() + "  \u00b7  " + (BatteryService.modelName || "BATTERY").toUpperCase()
            color: Theme.textDisplay
            font.pixelSize: Theme.fontSizeCaption
            font.family: Theme.fontFamilyMono
            elide: Text.ElideRight
          }
          Text { text: Math.round(BatteryService.energy) + " Wh"; color: Theme.textDisabled; font.pixelSize: Theme.fontSizeMicro; font.family: Theme.fontFamilyMono }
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
            text: BatteryService.charging ? "CHARGING" : BatteryService.discharging ? "DRAINING" : "IDLE"
            color: battPopup.stateColor
            font.pixelSize: Theme.fontSizeMicro
            font.family: Theme.fontFamilyMono
            font.letterSpacing: 0.1
          }

          Row {
            spacing: 3
            Text {
              text: Math.round(BatteryService.percentage)
              color: BatteryService.lowBattery ? Theme.error : Theme.accent
              font.pixelSize: Theme.fontSizeTitle
              font.family: Theme.fontFamilyDisplay
              font.weight: Font.DemiBold
            }
            Text {
              text: "%"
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
            Text { text: "FORECAST"; color: Theme.textDisabled; font.pixelSize: Theme.fontSizeMicro; font.family: Theme.fontFamilyMono; Layout.fillWidth: true }
            Text { text: battPopup.forecast; color: Theme.textPrimary; font.pixelSize: Theme.fontSizeCaption; font.family: Theme.fontFamilyMono; font.weight: Font.DemiBold }
          }
          RowLayout {
            width: parent.width
            Text { text: "SINCE 90%"; color: Theme.textDisabled; font.pixelSize: Theme.fontSizeMicro; font.family: Theme.fontFamilyMono; Layout.fillWidth: true }
            Text { text: battPopup._dur(BatteryLabService.since90); color: Theme.textPrimary; font.pixelSize: Theme.fontSizeCaption; font.family: Theme.fontFamilyMono; font.weight: Font.DemiBold }
          }
          RowLayout {
            width: parent.width
            Text { text: "POWER"; color: Theme.textDisabled; font.pixelSize: Theme.fontSizeMicro; font.family: Theme.fontFamilyMono; Layout.fillWidth: true }
            Text {
              text: Math.abs(BatteryService.changeRate) > 0 ? Helpers.formatWatts(BatteryService.changeRate) : "\u2014"
              color: Theme.textPrimary; font.pixelSize: Theme.fontSizeCaption; font.family: Theme.fontFamilyMono; font.weight: Font.DemiBold
            }
          }
          RowLayout {
            width: parent.width
            Text { text: "TYPICAL"; color: Theme.textDisabled; font.pixelSize: Theme.fontSizeMicro; font.family: Theme.fontFamilyMono; Layout.fillWidth: true }
            Text { text: battPopup._dur(BatteryLabService.typicalEndurance); color: Theme.textPrimary; font.pixelSize: Theme.fontSizeCaption; font.family: Theme.fontFamilyMono; font.weight: Font.DemiBold }
          }
        }
      }
    }
  }
}
