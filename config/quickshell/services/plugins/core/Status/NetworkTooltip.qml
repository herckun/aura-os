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
  id: netPopup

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
  property real popupX: PopupPositioner.anchorRightX(anchorItem, netPopup.width, netPopup.screen ? netPopup.screen.width : 0)
  property bool hasScanned: false

  readonly property string activeName: {
    if (!NetworkService.online) return "OFFLINE"
    if (NetworkService.ethernetConnected) return NetworkService.ethernetConnection || "Ethernet"
    return NetworkService.primarySsid || "WI-FI"
  }

  // Active network first, then the rest by signal strength.
  readonly property var networkList: {
    var all = (NetworkService.availableNetworks || []).slice()
    all.sort(function (a, b) {
      var aCurrent = a.ssid === NetworkService.primarySsid ? 1 : 0
      var bCurrent = b.ssid === NetworkService.primarySsid ? 1 : 0
      if (aCurrent !== bCurrent) return bCurrent - aCurrent
      return (b.signal || 0) - (a.signal || 0)
    })
    return all.slice(0, 5)
  }

  function _recalcPopupX() {
    popupX = PopupPositioner.anchorRightX(anchorItem, netPopup.width, netPopup.screen ? netPopup.screen.width : 0)
  }
  onWidthChanged: _recalcPopupX()
  onScreenChanged: _recalcPopupX()
  onVisibleChanged: {
    if (!visible) return
    _recalcPopupX()
    // Populate the network list the first time the popup is opened.
    if (!netPopup.hasScanned && NetworkService.wifiEnabled && !NetworkService.scanning) {
      netPopup.hasScanned = true
      NetworkService.scan()
    }
  }

  function toggle(): void { visible = !visible }

  IpcHandler {
    target: "network"
    function toggle(): void { netPopup.toggle() }
  }

  HyprlandFocusGrab {
    windows: [netPopup]
    active: netPopup.visible
    onCleared: netPopup.visible = false
  }

  Timer { id: leaveTimer; interval: 2500; onTriggered: netPopup.visible = false }
  HoverHandler {
    onHoveredChanged: {
      if (hovered) leaveTimer.stop()
      else if (netPopup.visible) leaveTimer.restart()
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

      // ── Header with readable refresh + settings ────
      RowLayout {
        width: parent.width
        Row {
          spacing: 6
          anchors.verticalCenter: parent.verticalCenter
          Rectangle { width: 5; height: 5; radius: 3; color: Theme.accent; anchors.verticalCenter: parent.verticalCenter }
          Text {
          text: "NETWORK"
          color: Theme.textDisabled
          font.pixelSize: Theme.fontSizeMicro
          font.family: Theme.fontFamilyMono
          font.letterSpacing: 0.14
          }
        }
        Item { Layout.fillWidth: true }
        Button {
          shape: "icon"
          icon: "arrow-clockwise"
          size: "sm"
          width: 30; height: 30
          showBackground: false
          enabled: !NetworkService.scanning && NetworkService.wifiEnabled
          onClicked: NetworkService.scan()
        }
        Button {
          shape: "icon"
          icon: "gear"
          size: "sm"
          width: 30; height: 30
          showBackground: false
          onClicked: {
            netPopup.visible = false
            IpcService.navigatePanel("settings", "connectivity")
          }
        }
      }

      // ── Selectors first ─────────────────────────────
      DeviceRow {
        width: parent.width
        visible: NetworkService.ethernetConnected
        compact: true
        icon: "signal"
        name: netPopup.activeName
        active: true
        valueLabel: "ACTIVE"
        valueColor: Theme.accent
        showActiveLabel: false
        cursorShape: Qt.ArrowCursor
      }
      Repeater {
        model: netPopup.networkList

        delegate: DeviceRow {
          required property var modelData
          readonly property bool isActive: !NetworkService.ethernetConnected && modelData.ssid === NetworkService.primarySsid

          width: parent ? parent.width : 0
          compact: true
          icon: modelData.secured ? "lock" : "wifi"
          name: modelData.ssid || "NETWORK"
          active: isActive
          valueLabel: isActive ? "ACTIVE" : modelData.signal + "%"
          valueColor: isActive ? Theme.accent : Theme.textDisabled
          showActiveLabel: false
          cursorShape: isActive ? Qt.ArrowCursor : Qt.PointingHandCursor

          onClicked: { if (!isActive) NetworkService.connectNetwork(modelData.ssid, modelData.secured) }
        }
      }

      Text {
        width: parent.width
        text: NetworkService.scanning ? "SCANNING\u2026"
            : NetworkService.availableNetworks.length === 0 ? "NO NETWORKS FOUND  \u00b7  TAP ↻ TO SCAN" : ""
        color: Theme.textDisabled
        font.pixelSize: Theme.fontSizeMicro
        font.family: Theme.fontFamilyMono
        horizontalAlignment: Text.AlignHCenter
        visible: text !== ""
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
            text: NetworkService.ethernetConnected ? "ETHERNET  ·  LINK UP"
                : NetworkService.online ? "WIRELESS  ·  CONNECTED" : "OFFLINE"
            color: NetworkService.online ? Theme.success : Theme.textDisabled
            font.pixelSize: Theme.fontSizeMicro
            font.family: Theme.fontFamilyMono
            font.letterSpacing: 0.1
          }

          Row {
            spacing: 3
            Text {
              text: NetworkService.ethernetConnected ? "100" : NetworkService.online ? NetworkService.signalStrength : "—"
              color: NetworkService.online ? Theme.accent : Theme.textDisabled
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
            Text { text: "DOWN"; color: Theme.textDisabled; font.pixelSize: Theme.fontSizeMicro; font.family: Theme.fontFamilyMono; Layout.fillWidth: true }
            Text {
              text: NetworkService.downRate >= 0 ? Helpers.formatRate(NetworkService.downRate) : "\u2014"
              color: Theme.textPrimary; font.pixelSize: Theme.fontSizeCaption; font.family: Theme.fontFamilyMono; font.weight: Font.DemiBold
            }
          }
          RowLayout {
            width: parent.width
            Text { text: "PING"; color: Theme.textDisabled; font.pixelSize: Theme.fontSizeMicro; font.family: Theme.fontFamilyMono; Layout.fillWidth: true }
            Text {
              text: NetworkService.pingMs >= 0 ? NetworkService.pingMs + " MS" : "\u2014"
              color: Theme.textPrimary; font.pixelSize: Theme.fontSizeCaption; font.family: Theme.fontFamilyMono; font.weight: Font.DemiBold
            }
          }
        }
      }
    }
  }
}
