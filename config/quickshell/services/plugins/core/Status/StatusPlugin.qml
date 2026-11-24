pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../../../../styles"
import "../../../../components"
import "../../../../services"
import "../../../../core"
import "../../../"

BasePlugin {
  id: root

  // ── Manifest ────────────────────────────────────────────────────
  pluginId: "bar-status"
  manifest: ({
    author: "herckun",
    version: "1.0",
    shellVersion: "2.0",
    name: "Status",
    description: "Sound, network, and battery indicators",
    icon: "signal",
    locations: ["shelf_top"],
    defaultLayout: { "shelf_top": { order: 10, group: "right" } },
    settings: []
  })

  // ── Public state ─────────────────────────────────────────────────

  // ── Internal state ───────────────────────────────────────────────

  // ── Signal handlers ──────────────────────────────────────────────

  // ── Public API ───────────────────────────────────────────────────

  // ── Helpers ──────────────────────────────────────────────────────

  // ── Timers ───────────────────────────────────────────────────────

  // ── Lifecycle ────────────────────────────────────────────────────

  // ── UI components ────────────────────────────────────────────────
  // No pills, no dividers — just generous spacing between compact elements.
  property Component barComponent: Row {
    spacing: Theme.spaceMd

    SoundWidget { }

    NetworkWidget { }

    BatteryWidget { visible: BatteryService.hasBattery }

    Button {
      shape: "icon"
      width: 24; height: 24
      text: "⋮"
      showBackground: false
      onClicked: IpcService.togglePanel("controlcenter")
    }
  }
}
