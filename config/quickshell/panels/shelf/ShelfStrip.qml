import QtQuick
import QtQuick.Layouts
import "../../styles"
import "../../services"

/**
 * Renders an ordered list of shelf items — real plugins and spacers — inside
 * a single glass panel. Spacers with a fixed kind become invisible gaps;
 * "divider" draws a thin rule; "flex" is handled by the parent layout.
 */
RowLayout {
  id: strip

  property string location: ""
  property var items: []
  readonly property int spacingPx: Theme.spaceXs

  spacing: spacingPx

  function spacerWidth(kind: string): int {
    if (kind === "xs") return 6
    if (kind === "sm") return 12
    if (kind === "md") return 24
    if (kind === "lg") return 40
    if (kind === "divider") return 14
    return -1
  }

  Repeater {
    model: strip.items

    delegate: Loader {
      id: slot
      required property var modelData

      readonly property bool spacer: modelData.kind === "spacer"
      readonly property string sk: modelData.spacerKind || ""

      Layout.alignment: Qt.AlignVCenter
      Layout.fillWidth: spacer && sk === "flex"
      Layout.preferredWidth: spacer && sk !== "flex" ? strip.spacerWidth(sk) : -1

      sourceComponent: spacer ? spacerComp : modelData.plugin[PluginService.componentForLocation(strip.location)]

      Component {
        id: spacerComp
        Item {
          implicitHeight: 18
          implicitWidth: slot.sk === "divider" ? 14 : strip.spacerWidth(slot.sk)

          Rectangle {
            anchors.centerIn: parent
            visible: slot.sk === "divider"
            width: 1
            height: 16
            color: Theme.borderVisible
          }
        }
      }
    }
  }
}
