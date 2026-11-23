import QtQuick
import Quickshell

// One click-through overlay per screen. Plug / saver cues are drawn on a Canvas
// so the effect costs nothing while idle (the window is only visible during a
// ~3.2s burst) and needs no persistent animation loop.
Variants {
  model: Quickshell.screens

  BatteryFxWindow {}
}
