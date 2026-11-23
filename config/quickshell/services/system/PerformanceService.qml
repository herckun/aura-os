pragma Singleton
import QtQml
import QtQuick
import Quickshell
import Quickshell.Io
import "../../core"

/**
 * Power profiles. Each mode applies its whole stack automatically — there are
 * no separate tuning knobs. Everything here works without root:
 *
 *   - TLP (via tlpctl + polkit) owns governor, EPP, boost, PCIe/USB runtime PM,
 *     Wi-Fi powersave, disk APM and the platform profile.
 *   - The shell adds the levers TLP doesn't touch: screen brightness, peripheral
 *     policy and how often the shell itself wakes up to poll.
 *
 * Performance = maximum responsiveness. Balanced = all-day endurance that still
 * feels normal. Battery Saver = squeeze out every last minute.
 */
Singleton {
  id: svc

  enum Profile { Performance = 0, Balanced = 1, BatterySaver = 2 }

  readonly property int profile: Store.performance.profile
  readonly property bool batterySaver: profile === 2

  readonly property real pollIntervalMultiplier: {
    switch (svc.profile) {
      case 0: return 0.5 // snappy when plugged in and chasing performance
      case 1: return 1.5 // stretch idle polls — biggest free win on battery
      case 2: return 3.0 // wake as little as possible
      default: return 1.0
    }
  }

  readonly property real balancedBrightnessCap: 0.80
  readonly property real saverBrightnessCap: 0.30

  function scaleInterval(base: int): int {
    return Math.round(base * pollIntervalMultiplier)
  }

  function switchProfile(p: int): void {
    Store.performance.profile = p
  }

  // ── Internal state ──────────────────────────────────────────────
  property bool _ready: false
  property int _prevProfile: 1
  property var _tlpHandle: null

  property real _preCapBrightness: -1
  property real _appliedCap: -1
  property bool _capActive: false
  property bool _savedBluetooth: false

  // ── TLP ─────────────────────────────────────────────────────────
  function _applyTLP(p: int): void {
    if (_tlpHandle && ProcessPool.isRunning(_tlpHandle))
      ProcessPool.stop(_tlpHandle)
    var onBattery = BatteryService.hasBattery && !BatteryService.charging && !BatteryService.fullyCharged
    // Balanced opts into TLP's frugal CPU policy on battery: longest runtime,
    // while brightness, animations and peripherals stay at normal levels.
    var name = p === 0 ? "performance" : p === 2 ? "power-saver"
      : (onBattery ? "power-saver" : "balanced")
    _tlpHandle = ProcessPool.runTracked("Perf: TLP", "tlpctl " + name + " 2>/dev/null", {
      id: "perf-tlp",
      shell: true,
      silent: true,
      callback: function () { _tlpHandle = null }
    })
  }

  // ── Brightness ──────────────────────────────────────────────────
  function _applyBrightness(p: int): void {
    // Undo the previous cap, unless the user changed brightness by hand.
    if (_capActive) {
      var cur = BrightnessService.brightness
      var untouched = Math.abs(cur - _appliedCap) < 0.02
      if (untouched && _preCapBrightness > 0)
        BrightnessService.setBrightness(_preCapBrightness)
      _capActive = false
      _preCapBrightness = -1
      _appliedCap = -1
    }

    var cap = p === 0 ? -1 : (p === 1 ? balancedBrightnessCap : saverBrightnessCap)
    if (cap < 0) return // performance: back to the user's own level

    var start = BrightnessService.brightness
    if (start <= 0.01) start = 0.7
    _preCapBrightness = start
    _appliedCap = cap
    _capActive = true
    if (start > cap) BrightnessService.setBrightness(cap)
  }

  // ── Peripherals ─────────────────────────────────────────────────
  function _applyPeripherals(p: int, prev: int): void {
    if (p === 2) {
      if (prev !== 2) {
        svc._savedBluetooth = BluetoothService.enabled
        if (svc._savedBluetooth) BluetoothService.setPower(false)
      }
    } else if (prev === 2 && svc._savedBluetooth) {
      BluetoothService.setPower(true)
    }
  }

  function _applyProfile(p: int, prev: int): void {
    _applyTLP(p)
    _applyBrightness(p)
    _applyPeripherals(p, prev)
  }

  // ── Automatic saver at low charge ───────────────────────────────
  readonly property bool autoSaverEngage: Store.power.autoBatterySaver
      && BatteryService.hasBattery
      && BatteryService.discharging
      && BatteryService.percentage <= Store.power.autoBatterySaverThreshold
  property bool _autoSaverActive: false
  property int _profileBeforeSaver: 1

  onAutoSaverEngageChanged: {
    if (!svc._ready) return
    if (svc.autoSaverEngage && svc.profile !== 2) {
      svc._profileBeforeSaver = svc.profile
      svc._autoSaverActive = true
      svc.switchProfile(2)
    } else if (!svc.autoSaverEngage && svc._autoSaverActive) {
      svc._autoSaverActive = false
      if (svc.profile === 2) svc.switchProfile(svc._profileBeforeSaver)
    }
  }

  onProfileChanged: {
    if (!svc._ready) {
      svc._prevProfile = svc.profile
      return
    }
    svc._applyProfile(svc.profile, svc._prevProfile)
    svc._prevProfile = svc.profile
  }

  Component.onCompleted: {
    svc._prevProfile = svc.profile
    svc._ready = true
    svc._applyProfile(svc.profile, svc.profile)
  }
}
