import QtQuick
import Quickshell
import "../../core"
import "../../services"
import "../../overlays/osd"
import "../../overlays/toast"

/**
 * Non-shelf shell furniture that used to live inside Bar.qml: the volume /
 * brightness OSD, the notification toast stack, and their signal hooks.
 * Instantiated once, independent of how many shelves exist.
 */
Item {
  id: chrome

  function nextNotifPopup(): var {
    var popups = [toast0, toast1, toast2, toast3]
    for (var i = 0; i < popups.length; i++)
      if (!popups[i].shown) return popups[i]
    return popups[0]
  }

  OSD { id: osdOverlay }

  Toast { id: toast0 }
  Toast { id: toast1; stackOffset: toast0.stackHeight }
  Toast { id: toast2; stackOffset: toast0.stackHeight + toast1.stackHeight }
  Toast { id: toast3; stackOffset: toast0.stackHeight + toast1.stackHeight + toast2.stackHeight }

  // Direct property handlers — no QQmlConnections (Qt 6.11 bug, see Badge.qml).
  property real volumeProbe: AudioService.volume
  onVolumeProbeChanged: _showVolume()

  property bool muteProbe: AudioService.muted
  onMuteProbeChanged: _showVolume()

  property real brightnessProbe: BrightnessService.brightness
  onBrightnessProbeChanged: {
    osdOverlay.show("brightness", BrightnessService.brightness,
                    "BRIGHTNESS " + BrightnessService.brightnessPct + "%")
  }

  property var notifProbe: NotificationService.notifications[0]
  onNotifProbeChanged: {
    var notif = notifProbe
    if (!notif) return
    var p = chrome.nextNotifPopup()
    p.show(notif.summary || "", notif.body || "", notif.icon || "",
           notif.appName || "", notif.urgency || 1, notif.actions || [])
  }

  function _showVolume(): void {
    var icon = AudioService.muted ? "volume-mute" : "volume"
    osdOverlay.show(icon, AudioService.volume / 1.0, "")
  }
}
