pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../../core"
import "../../lib"

/**
 * BatteryLab — long-lived, compact battery telemetry and predictions.
 *
 * Storage is an adaptive-resolution ring buffer: instead of growing forever,
 * samples are halved (every 2nd sample kept, neighbours averaged) whenever the
 * array is full. The interval doubles with each compaction, so a fixed ~4000
 * sample budget covers hours at first and weeks/months later. Bytes stay flat
 * while history depth grows logarithmically.
 *
 * On disk everything lives in one small base36-encoded text file, written at
 * most once a minute (and on state changes), so reads/writes stay cheap.
 *
 * "Since 90%" is the primary top-of-charge anchor. 100% is a poor anchor: the
 * last 10% is a variable trickle-tail and plenty of machines cap charge at
 * 80-90%. 90% is reproducible across charge-limited and normal batteries.
 */
Singleton {
  id: lab

  // ── Public state ─────────────────────────────────────────────────
  readonly property bool ready: _loaded
  readonly property int sampleCount: _samples.length
  readonly property int intervalSeconds: Math.round(_intervalMs / 1000)
  readonly property int sessionCount: _sessions.length

  readonly property real drainRate: _drainPctH          // %/hour, smoothed
  readonly property real drainWatts: _drainWatts
  readonly property real confidence: _confidence        // 0..1
  readonly property real smartTimeToEmpty: _smartTte    // seconds
  readonly property real typicalWatts: _typicalWatts
  readonly property real typicalEndurance: _typicalEndurance

  readonly property real sessionSeconds: _sessionSec
  readonly property real sessionWh: _sessionWh
  readonly property real sessionPctUsed: _sessionPct
  readonly property real sinceUnplug: _sinceUnplug
  readonly property real since90: _since90
  readonly property real sinceFull: _sinceFull

  readonly property string anchorLabel: "SINCE 90%"
  readonly property var chart: _chart
  readonly property int historyHours: _samples.length > 0
    ? Math.round((_samples[_samples.length - 1][0] - _samples[0][0]) / 360) / 10 : 0

  // FX triggers consumed by the overlay.
  signal chargerPlugged()
  signal chargerUnplugged()
  signal saverEngaged()
  signal saverReleased()
  signal milestone(int percent)

  // ── Internal state ──────────────────────────────────────────────
  property bool _loaded: false
  property int _intervalMs: 30000
  property real _baseSec: 0
  property var _samples: []          // [dtSec, pct*10, watts*10 (signed), state]
  property var _sessions: []         // [startSec, endSec, pctStart*10, pctEnd*10, wh*10, avgW*10]
  property var _chart: []

  property real _drainPctH: 0
  property real _drainWatts: 0
  property real _confidence: 0
  property real _smartTte: 0
  property real _typicalWatts: 0
  property real _typicalEndurance: 0

  property real _sessionSec: 0
  property real _sessionWh: 0
  property real _sessionPct: 0
  property real _sinceUnplug: 0
  property real _since90: -1
  property real _sinceFull: -1
  property real _sessionStartSec: 0
  property real _lastSampleSec: 0
  property real _sessionStartPct: 0
  property real _sessionWhAcc: 0
  property real _sessionPowerAcc: 0
  property int _sessionSamples: 0
  property int _lastState: -1
  property int _lastMilestone: -1
  property bool _dirty: false
  property bool _saverWasActive: false

  readonly property int _maxSamples: 4000
  readonly property int _maxSessions: 200

  // ── Sampling ────────────────────────────────────────────────────
  // Warm-up samples every 6s until we have a real estimate, then settle into
  // the profile-scaled cadence. Guarantees a number within seconds, not minutes.
  Timer {
    interval: 6000
    repeat: true
    running: lab._loaded && BatteryService.discharging && lab._drainPctH <= 0
    onTriggered: lab._sample()
  }

  Timer {
    interval: PerformanceService.scaleInterval(15000)
    repeat: true
    triggeredOnStart: true
    running: lab._loaded && BatteryService.hasBattery
    onTriggered: lab._sample()
  }

  Timer {
    id: saveTimer
    interval: 60000
    repeat: false
    onTriggered: lab._flush()
  }

  FileView {
    id: storeFile
    path: AppInfo.configHome + "/" + AppInfo.name + "/battery-lab.v1"
    atomicWrites: true
    printErrors: false
    onLoaded: lab._ingest(storeFile.text())
    onLoadFailed: lab._startFresh()
  }

  // ── Public API ──────────────────────────────────────────────────
  function forceSave(): void { _flush() }

  function clearHistory(): void {
    _samples = []
    _sessions = []
    _chart = []
    _baseSec = Math.floor(Date.now() / 1000)
    _intervalMs = 30000
    _sessionStartSec = 0
    _sessionWhAcc = 0
    _sessionPowerAcc = 0
    _sessionSamples = 0
    _dirty = true
    _recompute()
    _flush()
  }

  // ── Sampling / session lifecycle ───────────────────────────────
  function _nowSec(): real { return Date.now() / 1000 }

  function _state(): int {
    if (BatteryService.charging) return 1
    if (BatteryService.fullyCharged) return 2
    return 0 // discharging / empty
  }

  // UPower pushes state changes over D-Bus. React to them immediately instead
  // of waiting for the next telemetry tick (up to 90s away in battery saver).
  function _detectStateChange(): void {
    if (!_loaded || !BatteryService.hasBattery) return
    if (_state() === _lastState) return
    _onStateChange(_state(), _nowSec(), BatteryService.percentage)
    _sample() // pin the transition in history right away
  }

  function _sample(): void {
    if (!BatteryService.hasBattery) return
    var now = _nowSec()
    var st = _state()
    var pct = BatteryService.percentage
    var watts = BatteryService.changeRate || 0

    if (_baseSec <= 0) _baseSec = Math.floor(now)

    if (_lastState !== st) _onStateChange(st, now, pct)
    if (st === 0 && _sessionStartSec === 0) {
      _sessionStartSec = now
      _sessionStartPct = pct
    }

    var s = [Math.round(now - _baseSec), Math.round(pct * 10), Math.round(watts * 10), st]
    var arr = _samples
    arr.push(s)
    _samples = arr

    if (st === 0) {
      var dt = _lastSampleSec > 0 ? now - _lastSampleSec : _intervalMs / 1000
      _sessionWhAcc += Math.abs(watts) * dt / 3600
      _sessionPowerAcc += Math.abs(watts)
      _sessionSamples++
      _sessionSec = now - _sessionStartSec
      _sessionPct = Math.max(0, _sessionStartPct - pct)
      _sessionWh = _sessionWhAcc
      _sinceUnplug = _sessionSec
    }

    var marks = [90, 75, 50, 25, 10]
    if (st === 0) {
      for (var k = 0; k < marks.length; k++) {
        if (pct <= marks[k] && _lastMilestone !== marks[k] &&
            (_lastMilestone < 0 || marks[k] < _lastMilestone)) {
          _lastMilestone = marks[k]
          milestone(marks[k])
          break
        }
      }
    } else {
      _lastMilestone = -1
    }

    _lastSampleSec = now
    _compact()
    _recompute()
    _dirty = true
    if (!saveTimer.running) saveTimer.restart()
  }

  function _onStateChange(st: int, now: real, pct: real): void {
    // Both the polling timer and the immediate state handler can land here.
    // Only the first transition counts.
    if (_lastState === st) return
    var prev = _lastState
    _lastState = st

    if (prev === 0) {
      // Discharge session ended.
      _sessionSec = _sessionStartSec > 0 ? now - _sessionStartSec : _sessionSec
      var avgW = _sessionSamples > 0 ? _sessionPowerAcc / _sessionSamples : 0
      if (_sessionSec > 60 && _sessionPct > 0) {
        var sess = [
          Math.round(_sessionStartSec - _baseSec), Math.round(now - _baseSec),
          Math.round(_sessionStartPct), Math.round(pct * 10),
          Math.round(_sessionWhAcc * 10), Math.round(avgW * 10)
        ]
        var ss = _sessions
        ss.push(sess)
        if (ss.length > _maxSessions) ss.splice(0, ss.length - _maxSessions)
        _sessions = ss
      }
      _sessionStartSec = 0
    }

    if (st !== 0) {
      // Don't fire the flash on the very first sample after a shell restart.
      if (prev >= 0 && (prev === 0 || prev === 2)) chargerPlugged()
      _sinceUnplug = 0
      _lastMilestone = -1
    } else {
      _sessionStartSec = now
      _sessionStartPct = pct
      _sessionWhAcc = 0
      _sessionPowerAcc = 0
      _sessionSamples = 0
      if (prev === 1 || prev === 2) chargerUnplugged()
    }
  }

  // ── Adaptive downsampling ──────────────────────────────────────
  function _compact(): void {
    var arr = _samples
    if (arr.length <= _maxSamples) return
    var next = []
    for (var i = 0; i < arr.length; i += 2) {
      var a = arr[i]
      var b = arr[i + 1] || a
      next.push([
        a[0],
        Math.round((a[1] + b[1]) / 2),
        Math.round((a[2] + b[2]) / 2),
        b[3]
      ])
    }
    _samples = next
    _intervalMs *= 2
    _dirty = true
  }

  // ── Prediction ─────────────────────────────────────────────────
  function _median(v: var): real {
    if (!v || v.length === 0) return 0
    var a = v.slice().sort(function (x, y) { return x - y })
    var m = Math.floor(a.length / 2)
    return a.length % 2 ? a[m] : (a[m - 1] + a[m]) / 2
  }

  function _recompute(): void {
    _recomputeRate()
    _recomputeAnchors()
    _recomputeTypical()
    _refreshChart()
  }

  // Last-resort estimate when there is no usable history and no UPower value.
  function _fallbackTte(): real {
    if (BatteryService.timeToEmpty > 0) return BatteryService.timeToEmpty
    var w = Math.abs(BatteryService.changeRate)
    if (BatteryService.energy > 0 && w > 0.1)
      return BatteryService.energy / w * 3600
    return 0
  }

  function _recomputeRate(): void {
    var arr = _samples
    var rates = []
    // Walk backwards through the most recent ~20 minutes of discharge data.
    // Sample timestamps are already absolute seconds; compaction widens the gap.
    var windowSec = 1200
    var newest = arr.length ? arr[arr.length - 1][0] : 0
    for (var i = arr.length - 1; i > 0; i--) {
      var newer = arr[i], older = arr[i - 1]
      if (newer[3] !== 0 || older[3] !== 0) continue
      if (newest - older[0] > windowSec) break
      var dp = (older[1] - newer[1]) / 10
      var dt = newer[0] - older[0]
      if (dp > 0 && dt > 0) rates.push(dp * 3600 / dt)
    }
    if (rates.length === 0) {
      // Percentage only has 1% resolution, so short samples often show no
      // change. Use the instantaneous power draw immediately instead of
      // waiting minutes for enough history to accumulate.
      var w = Math.abs(BatteryService.changeRate)
      _drainWatts = w
      _drainPctH = (BatteryService.energyCapacity > 0 && w > 0.1)
        ? w / BatteryService.energyCapacity * 100 : 0
      _confidence = 0
      _smartTte = _fallbackTte()
      return
    }

    var med = _median(rates)
    var devs = []
    for (var j = 0; j < rates.length; j++) devs.push(Math.abs(rates[j] - med))
    var mad = _median(devs)
    _drainPctH = med
    _confidence = Math.max(0, Math.min(1, 1 - (mad / Math.max(1, med)) * 1.5))
    _drainWatts = BatteryService.energyCapacity > 0
      ? BatteryService.energyCapacity * med / 100 : 0

    // Blend three independent estimates, weighting our history-derived median
    // by how stable it is. UPower and the energy/current ratio act as anchors
    // while history is thin or noisy.
    var historical = med > 0.2 ? BatteryService.percentage / med * 3600 : 0
    var upower = BatteryService.timeToEmpty > 0 ? BatteryService.timeToEmpty : 0
    var energy = (BatteryService.energy > 0 && Math.abs(BatteryService.changeRate) > 0.1)
      ? BatteryService.energy / Math.abs(BatteryService.changeRate) * 3600 : 0

    var weighted = 0
    var total = 0
    if (historical > 0) { weighted += historical * (0.4 + _confidence * 0.6); total += 0.4 + _confidence * 0.6 }
    if (upower > 0) { weighted += upower * 0.4; total += 0.4 }
    if (energy > 0) { weighted += energy * 0.3; total += 0.3 }
    _smartTte = total > 0 ? weighted / total : _fallbackTte()
  }

  function _recomputeAnchors(): void {
    var arr = _samples
    // Measure from wall-clock now, not the last sample — the file may be hours
    // old when the shell starts.
    var nowRel = _nowSec() - _baseSec
    var found90 = -1, foundFull = -1
    for (var i = arr.length - 1; i >= 0; i--) {
      var s = arr[i]
      if (found90 < 0 && s[1] >= 900) found90 = nowRel - s[0]
      if (foundFull < 0 && (s[3] === 2 || s[1] >= 995)) foundFull = nowRel - s[0]
      if (found90 >= 0 && foundFull >= 0) break
    }
    _since90 = found90 >= 0 ? found90 : -1
    _sinceFull = foundFull >= 0 ? foundFull : -1
  }

  function _recomputeTypical(): void {
    var ss = _sessions
    var last = ss.slice(-40)
    var ws = [], durs = []
    for (var i = 0; i < last.length; i++) {
      var s = last[i]
      var dur = s[1] - s[0]
      if (dur <= 0) continue
      durs.push(dur)
      if (s[4] > 0) ws.push(s[4] / 10 / (dur / 3600))
    }
    _typicalWatts = _median(ws)
    _typicalEndurance = _median(durs)
  }

  function _refreshChart(): void {
    var arr = _samples
    var out = []
    var start = Math.max(0, arr.length - 80)
    for (var i = start; i < arr.length; i++) out.push(arr[i][1] / 10)
    _chart = out
  }

  // ── Persistence ────────────────────────────────────────────────
  function _b36(n: int): string {
    var v = Math.round(n) || 0
    return v < 0 ? "-" + Math.abs(v).toString(36) : v.toString(36)
  }

  function _ingest(txt: string): void {
    _loaded = true
    if (!txt || txt.indexOf("BTL1|") !== 0) { _startFresh(); return }
    try {
      var lines = txt.trim().split("\n")
      var head = lines[0].split("|")
      _intervalMs = parseInt(head[1], 36) || 30000
      _baseSec = parseInt(head[2], 36) || Math.floor(Date.now() / 1000)

      var samples = []
      if (lines[1] && lines[1] !== "-") {
        var rawS = lines[1].split(";")
        for (var i = 0; i < rawS.length; i++) {
          var f = rawS[i].split(",")
          if (f.length < 4) continue
          samples.push([
            parseInt(f[0], 36), parseInt(f[1], 36),
            parseInt(f[2], 36) || 0, parseInt(f[3], 36) || 0
          ])
        }
      }
      _samples = samples

      var sess = []
      if (lines[2] && lines[2] !== "-") {
        var rawSess = lines[2].split(";")
        for (var j = 0; j < rawSess.length; j++) {
          var g = rawSess[j].split(",")
          if (g.length < 6) continue
          sess.push([
            parseInt(g[0], 36), parseInt(g[1], 36), parseInt(g[2], 36),
            parseInt(g[3], 36), parseInt(g[4], 36) || 0, parseInt(g[5], 36) || 0
          ])
        }
      }
      _sessions = sess
      _lastState = _samples.length ? _samples[_samples.length - 1][3] : -1
      _recompute()
    } catch (e) {
      _startFresh()
    }
  }

  function _startFresh(): void {
    _loaded = true
    _baseSec = Math.floor(Date.now() / 1000)
    _samples = []
    _sessions = []
    _lastSampleSec = 0
    _recompute()
  }

  function _flush(): void {
    if (!_dirty || !_loaded) return
    var out = ["BTL1|" + _b36(_intervalMs) + "|" + _b36(_baseSec)]

    var enc = []
    var arr = _samples
    for (var i = 0; i < arr.length; i++) {
      var s = arr[i]
      enc.push(_b36(s[0]) + "," + _b36(s[1]) + "," + _b36(s[2]) + "," + _b36(s[3]))
    }
    out.push(enc.length ? enc.join(";") : "-")

    var se = []
    for (var j = 0; j < _sessions.length; j++) {
      var q = _sessions[j]
      se.push(_b36(q[0]) + "," + _b36(q[1]) + "," + _b36(q[2]) + "," +
              _b36(q[3]) + "," + _b36(q[4]) + "," + _b36(q[5]))
    }
    out.push(se.length ? se.join(";") : "-")

    storeFile.setText(out.join("\n"))
    _dirty = false
  }

  // ── FX hooks ───────────────────────────────────────────────────
  // Direct property handlers (no Connections element — see Badge.qml note).
  property bool plugProbe: BatteryService.charging || BatteryService.fullyCharged
  onPlugProbeChanged: _detectStateChange()

  property bool saverProbe: PerformanceService.batterySaver
  onSaverProbeChanged: {
    if (saverProbe && !_saverWasActive) saverEngaged()
    if (!saverProbe && _saverWasActive) saverReleased()
    _saverWasActive = saverProbe
  }

  Component.onCompleted: {
    storeFile.reload()
    // Never let a FileView quirk stall telemetry: start sampling regardless.
    bootFallback.start()
  }

  Timer {
    id: bootFallback
    interval: 1500
    repeat: false
    onTriggered: { if (!lab._loaded) lab._startFresh() }
  }
}
