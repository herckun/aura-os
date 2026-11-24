pragma Singleton
import QtQml
import QtQuick
import Quickshell
import "../../core"

/**
 * The desktop has a single mode: Zen. Other presets were retired — the shell
 * always uses the floating-shelf look with blur, transparency and animations.
 * The IPC endpoints remain as no-ops so existing keybindings stay harmless.
 */
Singleton {
  id: svc

  readonly property int mode: 1
  readonly property string modeKey: "zen"

  readonly property var modeInfo: ({
    1: { name: "ZEN", icon: "sun", description: "Floating shelves, glass and blur" }
  })

  readonly property bool showBar: true
  readonly property bool showHotAreas: true
  readonly property bool minimalBar: false
  readonly property bool fullScreenChrome: false
  readonly property bool mediaChrome: false
  readonly property bool barActuallyVisible: true

  function setMode(m: int): void {}
  function cycleMode(): void {}
}
