pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
  id: store

  property bool freshInstall: false

  property alias appearance: adapter.appearance
  property alias theme: adapter.theme
  property alias shell: adapter.shell
  property alias performance: adapter.performance
  property alias wallpaper: adapter.wallpaper
  property alias media: adapter.media
  property alias network: adapter.network
  property alias vpn: adapter.vpn
  property alias sfx: adapter.sfx
  property alias hotareas: adapter.hotareas
  property alias keybindings: adapter.keybindings
  property alias apps: adapter.apps
  property alias search: adapter.search
  property alias plugins: adapter.plugins
  property alias desktop: adapter.desktop
  property alias lock: adapter.lock
  property alias display: adapter.display
  property alias power: adapter.power

  function toArray(v: var): var {
    var out = []
    if (v && v.length !== undefined)
      for (var i = 0; i < v.length; i++) out.push(v[i])
    return out
  }

  function toObject(v: var): var {
    var out = {}
    if (v) for (var k in v) out[k] = v[k]
    return out
  }

  function mapSet(map: var, key: string, value: var): var {
    var m = Object.assign({}, map || {})
    m[key] = value
    return m
  }

  function mapPatch(map: var, key: string, patch: var): var {
    var m = Object.assign({}, map || {})
    m[key] = Object.assign({}, m[key] || {}, patch)
    return m
  }

  FileView {
    id: file
    path: AppInfo.configHome + "/" + AppInfo.name + "/settings.json"
    blockLoading: true
    watchChanges: true
    atomicWrites: true
    printErrors: true
    onFileChanged: reload()
    onAdapterUpdated: if (!saveTimer.running) saveTimer.start()
    onLoadFailed: (error) => {
      if (error === FileViewError.FileNotFound) {
        store.freshInstall = true
        mkdirProc.running = true
      }
    }
    onSaveFailed: (error) => {
      if (error === FileViewError.FileNotFound && !mkdirProc.running) mkdirProc.running = true
    }

    JsonAdapter {
      id: adapter

      property JsonObject appearance: JsonObject {
        property bool animations: true
        property bool blur: true
        property bool transparency: true
        property bool barFloating: false
        property string barSeparatorStyle: "divider"
        property bool controlCenterToggleLabels: false
        property int blurAmount: 4
        property real fontScale: 1.0
        property string fontUi: ""
        property string fontDisplay: ""
        property string fontMono: ""
      }

      property JsonObject theme: JsonObject {
        property string name: "aura"
        property string accent: "#D71921"
        property bool accentManual: false
        property bool monochrome: false
      }

      property JsonObject shell: JsonObject {
        property int mode: 0
        property var shelves: ([])
      }

      property JsonObject performance: JsonObject {
        property int profile: 1
      }

      property JsonObject wallpaper: JsonObject {
        property bool autoCycle: false
        property int autoCycleMinutes: 30
        property bool carousel: false
        property string carouselProvider: "random"
        property int carouselMinutes: 30
        property bool carouselRemember: false
        property string carouselCurrent: ""
        property var history: ([])
      }

      property JsonObject media: JsonObject {
        property string lastPlayerIdentity: ""
        property var excludePlayers: ([])
      }

      property JsonObject network: JsonObject {
        property string lastConnectionType: ""
        property string lastSsid: ""
        property string lastWiredName: ""
      }

      property JsonObject vpn: JsonObject {
        property string provider: ""
        property string nmConnection: ""
      }

      property JsonObject sfx: JsonObject {
        property bool enabled: true
      }

      property JsonObject hotareas: JsonObject {
        property var enabled: ({})
      }

      property JsonObject keybindings: JsonObject {
        property var overrides: ({})
        property var custom: ([])
      }

      property JsonObject apps: JsonObject {
        property var defaults: ({})
      }

      property JsonObject search: JsonObject {
        property var disabled: ([])
        property var recent: ([])
      }

      property JsonObject plugins: JsonObject {
        property bool resetPending: false
        property var enabled: ({})
        property var order: ({})
        property var settings: ({})
      }

      property JsonObject desktop: JsonObject {
        property var widgets: ({})
      }

      property JsonObject lock: JsonObject {
        property bool autoLock: true
        property int autoLockMinutes: 5
      }

      property JsonObject display: JsonObject {
        property string primary: ""
      }

      property JsonObject power: JsonObject {
        property bool autoSuspend: false
        property int autoSuspendMinutes: 30
        property bool autoBatterySaver: false
        property int autoBatterySaverThreshold: 20
      }
    }
  }

  Timer {
    id: saveTimer
    interval: 150
    repeat: false
    onTriggered: file.writeAdapter()
  }

  Process {
    id: mkdirProc
    command: ["mkdir", "-p", AppInfo.configHome + "/" + AppInfo.name]
    onExited: file.writeAdapter()
  }
}
