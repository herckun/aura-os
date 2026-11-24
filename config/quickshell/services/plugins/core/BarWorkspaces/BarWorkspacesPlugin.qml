pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import "../../../../styles"
import "../../../../components"
import "../../../../services"
import "../../../../core"
import "../../../"

BasePlugin {
  id: root

  // ── Manifest ────────────────────────────────────────────────────
  pluginId: "bar-workspaces"
  manifest: ({
    author: "herckun",
    version: "1.0",
    shellVersion: "2.0",
    name: "Workspaces",
    description: "Workspace indicators and window title",
    icon: "grid",
    locations: ["shelf_top"],
    defaultLayout: { "shelf_top": { order: 10, group: "left" } },
    settings: []
  })

  // ── Public state ─────────────────────────────────────────────────

  // ── Internal state ───────────────────────────────────────────────

  // ── Signal handlers ──────────────────────────────────────────────

  // ── Public API ───────────────────────────────────────────────────
  function getActiveClientTitle(): string {
    var c = HyprlandService.activeClient
    
    if (c && c.title) {
      if (c.title.length > 25) {
        return c.title.substring(0, 10) + "..." + c.title.substring(c.title.length - 5, c.title.length)
      } else {
        return c.title
      }
    } else {
      return AppInfo.displayName
    }
  }

  // ── Helpers ──────────────────────────────────────────────────────

  // ── Timers ───────────────────────────────────────────────────────

  // ── Lifecycle ────────────────────────────────────────────────────

  // ── UI components ────────────────────────────────────────────────
  // Workspace dots and a single readable title — no pills or dividers.
  property Component barComponent: Row {
    spacing: Theme.spaceMd

    WorkspacesWidget { anchors.verticalCenter: parent.verticalCenter }

    Text {
      anchors.verticalCenter: parent.verticalCenter
      text: {
        var t = getActiveClientTitle()
        return t.length > 10 ? t.substring(0, 10) + "\u2026" : t
      }
      color: Theme.textPrimary
      font.pixelSize: Theme.fontSizeCaption
      font.family: Theme.fontFamilyMono
      font.weight: Font.Medium
      font.letterSpacing: 0.08
      maximumLineCount: 1
    }
  }
}
