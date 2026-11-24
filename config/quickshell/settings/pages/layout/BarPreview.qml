import QtQuick
import QtQuick.Layouts
import "../../../styles"
import "../../../services"
import "../../../components"

/**
 * Data-driven shelf editor. One row per shelf descriptor, generated from the
 * same registry the running shell uses — no hardcoded zone list.
 */
Stage {
  id: root

  property Item dragLayer: null
  property string selectedId: ""
  property var modelFor: null

  signal chipClicked(string pluginId, string location)
  signal dropRequested(string pluginId, string fromLocation, string toLocation, int index)

  Column {
    width: parent.width
    spacing: Theme.spaceSm

    Repeater {
      model: ShelfService.shelves

      delegate: Column {
        id: shelfRow
        required property var modelData
        width: parent.width
        spacing: Theme.spaceXs

        Rectangle {
          width: parent.width
          height: shelfBody.implicitHeight + Theme.spaceMd * 2
          radius: Theme.radiusMedium
          antialiasing: true
          color: Theme.panelBackground
          border.width: Theme.borderWidth
          border.color: Theme.borderVisible

          Column {
            id: shelfBody
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.spaceMd }
            spacing: Theme.spaceXs

            RowLayout {
              width: parent.width
              spacing: Theme.spaceSm

              Text {
                text: shelfRow.modelData.label
                color: Theme.textPrimary
                font.pixelSize: Theme.fontSizeCaption
                font.family: Theme.fontFamilyMono
                font.letterSpacing: 0.08
                Layout.fillWidth: true
              }

              Text {
                text: shelfRow.modelData.edge.toUpperCase() + "  \u00b7  " +
                      shelfRow.modelData.mode.toUpperCase()
                color: Theme.textDisabled
                font.pixelSize: Theme.fontSizeMicro
                font.family: Theme.fontFamilyMono
              }

              Button {
                label: "+ FLEX"
                variant: "default"
                size: "xs"
                onClicked: PluginService.addSpacer(shelfRow.modelData.location, "flex")
              }

              Button {
                label: "+ DIVIDER"
                variant: "default"
                size: "xs"
                onClicked: PluginService.addSpacer(shelfRow.modelData.location, "divider")
              }
            }

            DropZone {
              width: parent.width
              height: implicitHeight
              location: shelfRow.modelData.location
              zoneLabel: ""
              bare: true
              centered: true
              model: root.modelFor ? root.modelFor(shelfRow.modelData.location) : []
              dragLayer: root.dragLayer
              selectedId: root.selectedId
              onChipClicked: (pluginId) => root.chipClicked(pluginId, shelfRow.modelData.location)
              onDropRequested: (pluginId, fromLocation, index) =>
                root.dropRequested(pluginId, fromLocation, shelfRow.modelData.location, index)
            }
          }
        }
      }
    }

    RowLayout {
      width: parent.width
      spacing: Theme.spaceSm

      Item { Layout.fillWidth: true }

      Button {
        label: "RESET SHELVES"
        icon: "arrow-counter-clockwise"
        variant: "default"
        size: "sm"
        onClicked: ShelfService.resetDefaults()
      }
    }
  }
}
