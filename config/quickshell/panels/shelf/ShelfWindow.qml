import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../../styles"
import "../../core"
import "../../services"

/**
 * One window for any shelf descriptor. With style "islands", flex spacers
 * split the shelf into separate glass panels (satellite / island / satellite).
 * With "tray", everything renders as a single centred glass panel.
 */
PanelWindow {
  id: win

  required property var shelf
  required property var modelData
  screen: modelData

  readonly property bool isTop: shelf.edge === "top"
  readonly property bool isPrimary: shelf.primary === true
  readonly property bool floating: AppearanceService.barFloating
  readonly property int barH: Theme.barHeight
  readonly property int heightUI: isTop ? (floating ? barH + Theme.spaceSm : barH) : barH
  readonly property string styleName: shelf.style || (isTop ? "islands" : "tray")

  readonly property var items: PluginService.itemsForLocation(shelf.location)
  readonly property var segments: win._segments(win.items)

  function _hasPlugins(list: var): bool {
    for (var i = 0; i < list.length; i++)
      if (list[i].kind === "plugin") return true
    return false
  }

  function _segments(list: var): var {
    var out = []
    if (win.styleName === "tray") {
      var plain = []
      for (var k = 0; k < list.length; k++)
        if (!(list[k].kind === "spacer" && list[k].spacerKind === "flex"))
          plain.push(list[k])
      out.push({ type: "flex" })
      out.push({ type: "group", items: plain })
      out.push({ type: "flex" })
      return out
    }

    var current = []
    for (var i = 0; i < list.length; i++) {
      var it = list[i]
      if (it.kind === "spacer" && it.spacerKind === "flex") {
        out.push({ type: "group", items: current })
        out.push({ type: "flex" })
        current = []
      } else {
        current.push(it)
      }
    }
    out.push({ type: "group", items: current })
    return out
  }

  readonly property bool hasPlugins: win._hasPlugins(win.items)
  readonly property bool shouldShow: (isTop ? ModeService.barActuallyVisible : true) && hasPlugins

  WlrLayershell.layer: isTop ? WlrLayer.Top : WlrLayer.Bottom
  WlrLayershell.namespace: "quickshell"
  exclusiveZone: win.zone
  focusable: false
  color: "transparent"
  visible: win.shouldShow

  // Static from creation: Hyprland ignores exclusive zones changed after the
  // layer surface is mapped.
  readonly property int zone: isPrimary
    ? (floating ? barH + Theme.spaceSm + Theme.spaceXs : barH + Theme.spaceXs)
    : (shelf.reserve === true ? barH + Theme.spaceXs : 0)

  // Consistent breathing room inside every panel.
  readonly property real padH: Theme.spaceSm
  readonly property real padV: 2

  implicitHeight: heightUI + 4
  implicitWidth: shelf.width > 0 ? shelf.width : (win.screen ? win.screen.width : 0)

  // Three anchors are required for exclusiveZone to take effect. The tray
  // window spans the full width and its panel is centred by flex spacers.
  anchors { top: isTop; bottom: !isTop; left: true; right: true }

  margins.top: isTop && floating ? Theme.spaceSm : 0
  margins.bottom: !isTop && floating ? Theme.spaceSm : 0
  margins.left: isTop && floating ? Theme.spaceSm : 0
  margins.right: isTop && floating ? Theme.spaceSm : 0

  // ── Geometry published for popups / desktop widgets ────────────
  function _sync(): void {
    if (!isPrimary) return
    BarService.updateBar(
      0,
      isTop ? (floating ? Theme.spaceSm : 0) : 0,
      win.width > 0 ? win.width : (win.screen ? win.screen.width : 0),
      heightUI,
      floating,
      Theme.spaceXs
    )
  }

  Component.onCompleted: _sync()
  onWidthChanged: _sync()
  onHeightChanged: _sync()
  onVisibleChanged: {
    if (!visible && isPrimary)
      BarService.updateBar(0, 0, 0, 0, floating, Theme.spaceXs)
    else
      _sync()
  }

  // ── Segments: glass panels separated by flex spacers ───────────
  RowLayout {
    anchors.fill: parent
    spacing: 0

    Repeater {
      model: win.segments

      delegate: Loader {
        required property var modelData

        Layout.alignment: Qt.AlignVCenter
        Layout.fillWidth: modelData.type === "flex"
        sourceComponent: modelData.type === "flex" ? flexComp : panelComp

        Component { id: flexComp; Item {} }

        Component {
          id: panelComp
          Rectangle {
            id: panel
            implicitWidth: strip.implicitWidth + win.padH * 2
            implicitHeight: Math.max(win.heightUI - 4, strip.implicitHeight + win.padV * 2)
            width: implicitWidth
            height: implicitHeight
            clip: false
            radius: win.styleName === "tray" ? Theme.radiusMedium : Theme.radiusLarge
            antialiasing: true
            color: Qt.rgba(Theme.background.r, Theme.background.g, Theme.background.b,
                           Theme.blurEnabled ? 0.78 : 0.9)
            border.width: Theme.borderWidth
            border.color: Theme.borderVisible

            ShelfStrip {
              id: strip
              anchors {
                fill: parent
                leftMargin: win.padH
                rightMargin: win.padH
                topMargin: win.padV
                bottomMargin: win.padV
              }
              location: win.shelf.location
              items: modelData.items
            }
          }
        }
      }
    }
  }
}
