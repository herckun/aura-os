import QtQuick
import QtQuick.Layouts
import "../styles"
import "../core"
import "../components"

Rectangle {
  id: root

  property string icon: ""
  property string name: ""
  property string subtitle: ""
  property bool active: false
  property bool showToggle: false
  property bool toggleChecked: false
  property string actionLabel: ""
  property bool showAction: false
  property string secondaryActionLabel: ""
  property bool showSecondaryAction: false
  property string tagLabel: ""
  property string tagIcon: ""
  property color tagTextColor: Theme.textDisabled
  property real meter: -1
  property bool busy: false
  property string busyLabel: "CONNECTING"

  // Compact/tiled styling shared with the status tooltips.
  property bool compact: false
  property string valueLabel: ""
  property color valueColor: Theme.textDisabled
  property bool showActiveLabel: true
  property int cursorShape: Qt.PointingHandCursor

  signal clicked()
  signal toggled(bool checked)
  signal actionClicked()
  signal secondaryActionClicked()

  height: root.compact ? 34 : Theme.controlHeight + Theme.spaceSm
  radius: Theme.radiusSmall
  antialiasing: true
  color: hoverArea.containsMouse ? Theme.controlBackgroundHover : "transparent"

  Behavior on color {
    enabled: Theme.animationsEnabled
    ColorAnimation { duration: Theme.animationFast }
  }

  MouseArea {
    id: hoverArea
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: root.cursorShape
    z: -1
    onClicked: root.clicked()
  }

  RowLayout {
    anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: Theme.spaceSm }
    spacing: Theme.spaceSm

    // Icon tile — active rows are tinted with the accent.
    Rectangle {
      visible: root.icon !== ""
      Layout.preferredWidth: 26
      Layout.preferredHeight: 26
      radius: Theme.radiusSmall
      antialiasing: true
      color: root.active ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.10) : Theme.backgroundTertiary
      border.width: 1
      border.color: root.active ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.45) : Theme.borderVisible

      Icon {
        anchors.centerIn: parent
        source: Icons.get(root.icon)
        size: root.compact ? 14 : 11
        color: root.active ? Theme.accent : (root.compact ? Theme.textDisabled : Theme.textSecondary)
      }
    }

    Column {
      Layout.fillWidth: true
      spacing: Theme.spaceXxs

      Text {
        width: parent.width
        text: root.compact ? root.name.toUpperCase() : root.name
        color: root.compact
          ? (root.active ? Theme.textDisplay : hoverArea.containsMouse ? Theme.textPrimary : Theme.textDisabled)
          : (root.active ? Theme.accent : Theme.textPrimary)
        font.pixelSize: Theme.fontSizeCaption
        font.family: root.compact ? Theme.fontFamilyMono : Theme.fontFamily
        elide: Text.ElideRight
      }

      Text {
        visible: root.subtitle !== ""
        text: root.subtitle
        color: Theme.textDisabled
        font.pixelSize: Theme.fontSizeMicro
        font.family: Theme.fontFamilyMono
        font.letterSpacing: 0.04
      }
    }

    // Trailing value (volume, signal, etc.) used by the status tooltips.
    Text {
      visible: root.valueLabel !== ""
      text: root.valueLabel
      color: root.valueColor
      font.pixelSize: Theme.fontSizeMicro
      font.family: Theme.fontFamilyMono
      font.weight: root.active ? Font.DemiBold : Font.Normal
      Layout.alignment: Qt.AlignVCenter
    }

    Item {
      visible: root.meter >= 0
      Layout.alignment: Qt.AlignVCenter
      Layout.preferredWidth: 18
      Layout.preferredHeight: 13

      Row {
        anchors.bottom: parent.bottom
        spacing: 2

        Repeater {
          model: root.meter >= 0 ? 4 : 0

          Rectangle {
            required property int index
            width: 3
            height: 4 + index * 3
            radius: 1
            antialiasing: true
            anchors.bottom: parent ? parent.bottom : 0
            color: root.active ? Theme.accent : Theme.textSecondary
            opacity: root.meter >= [15, 40, 65, 85][index] ? 1 : 0.25
          }
        }
      }
    }

    Tag {
      visible: root.tagLabel !== "" && !root.busy
      label: root.tagLabel
      icon: root.tagIcon
      textColor: root.tagTextColor
      Layout.alignment: Qt.AlignVCenter
    }

    Text {
      visible: root.showActiveLabel && root.active && !root.showToggle && !root.showAction && !root.busy && root.valueLabel === ""
      text: "ACTIVE"
      color: Theme.accent
      font.pixelSize: Theme.fontSizeMicro
      font.family: Theme.fontFamilyMono
      font.letterSpacing: 0.06
    }

    RowLayout {
      visible: root.busy
      spacing: Theme.spaceXs
      Layout.alignment: Qt.AlignVCenter

      Spinner {
        spinnerSize: 12
        spinnerColor: Theme.accent
        Layout.alignment: Qt.AlignVCenter
      }

      Text {
        text: root.busyLabel
        color: Theme.accent
        font.pixelSize: Theme.fontSizeMicro
        font.family: Theme.fontFamilyMono
        font.letterSpacing: 0.06
      }
    }

    Button {
      visible: root.showSecondaryAction && !root.busy
      text: root.secondaryActionLabel
      shape: "link"
      size: "sm"
      onClicked: root.secondaryActionClicked()
    }

    Button {
      visible: root.showAction && !root.busy
      text: root.actionLabel
      size: "sm"
      onClicked: root.actionClicked()
    }

    Toggle {
      visible: root.showToggle
      Layout.alignment: Qt.AlignVCenter
      toggleWidth: 28
      toggleHeight: 16
      checked: root.toggleChecked
      onToggled: (v) => root.toggled(v)
    }
  }
}
