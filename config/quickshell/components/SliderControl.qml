import QtQuick
import QtQuick.Layouts
import "../styles"

Column {
    id: root

    property real from: 0
    property real to: 1
    property real value: 0
    property real stepSize: 0.01
    property string label: ""
    property string unit: ""
    property real displayMin: 0
    property real displayMax: 100
    property real dangerThreshold: -1
    property real criticalThreshold: -1
    property real transitionWidth: 0.08
    property string variant: "accent"
    property color normalColor: "transparent"
    property color dangerColor: Theme.warning
    property color criticalColor: Theme.error
    property string iconName: ""
    property color iconColor: Theme.textSecondary
    property bool compact: false
    property bool showHeader: true
    signal moved(real newValue)
    signal iconClicked()

    readonly property color _vn: normalColor.a > 0 ? normalColor : Theme.variantColor(variant)

    readonly property real _ratio: Math.max(0, Math.min(1,
        (root.value - root.from) / (root.to - root.from)))
    readonly property bool _hasThresholds: root.dangerThreshold >= 0 || root.criticalThreshold >= 0

    readonly property real _firstThresholdPos: root.dangerThreshold >= 0 ? root.dangerThreshold :
                                               root.criticalThreshold >= 0 ? root.criticalThreshold : 1.0
    readonly property real _firstTransitionStart: Math.max(0, root._firstThresholdPos - root.transitionWidth)
    readonly property real _secondTransitionStart: root.criticalThreshold >= 0 ?
        Math.max(root.dangerThreshold >= 0 ? root.dangerThreshold : 0, root.criticalThreshold - root.transitionWidth) : 1.0
    readonly property color _firstThresholdColor: root.dangerThreshold >= 0 ? root.dangerColor :
                                                  root.criticalThreshold >= 0 ? root.criticalColor : root._vn
    readonly property color _midGradientColor: root.dangerThreshold >= 0 ? root.dangerColor : root._vn
    readonly property color _endGradientColor: root.criticalThreshold >= 0 ? root.criticalColor :
                                               root.dangerThreshold >= 0 ? root.dangerColor : root._vn

    width: parent.width
    spacing: root.compact ? Theme.spaceXs : Theme.spaceSm

    function displayValue(): string {
      var ratio = (root.value - root.from) / (root.to - root.from)
      var display = root.displayMin + ratio * (root.displayMax - root.displayMin)
      return Math.round(display) + root.unit
    }

    function fillColor(): color {
        if (!root._hasThresholds) return root._vn
        if (root.criticalThreshold >= 0 && root._ratio >= root.criticalThreshold) return root.criticalColor
        if (root.dangerThreshold >= 0 && root._ratio >= root.dangerThreshold) return root.dangerColor
        return root._vn
    }

    function textColor(): color {
        if (!root._hasThresholds) return Theme.textPrimary
        if (root.criticalThreshold >= 0 && root._ratio >= root.criticalThreshold) return root.criticalColor
        if (root.dangerThreshold >= 0 && root._ratio >= root.dangerThreshold) return root.dangerColor
        return Theme.textPrimary
    }

    // ── Label row ──────────────────────────────────────────────────
    Row {
        visible: root.showHeader
        width: parent.width

        Row {
            width: parent.width * 0.7
            spacing: Theme.spaceXs

            Button {
                id: labelIconBtn
                shape: "icon"
                width: root.compact ? 14 : 18
                height: root.compact ? 14 : 18
                size: "xs"
                showBackground: false
                icon: root.iconName
                color: root.iconColor
                visible: root.iconName !== ""
                anchors.verticalCenter: parent.verticalCenter
                onClicked: root.iconClicked()
            }

            Text {
                text: root.label
                color: Theme.textSecondary
                font.pixelSize: root.compact ? Theme.fontSizeMicro : Theme.fontSizeCaption
                font.family: Theme.fontFamilyMono
                font.letterSpacing: 0.08
                width: parent.width - (labelIconBtn.visible ? labelIconBtn.width + parent.spacing : 0)
                elide: Text.ElideRight
                anchors.verticalCenter: parent.verticalCenter
            }
        }

        Text {
            text: root.displayValue()
            color: root.textColor()
            font.pixelSize: root.compact ? Theme.fontSizeCaption : Theme.fontSizeLabel
            font.family: Theme.fontFamilyMono
            font.weight: Font.Bold
            width: parent.width * 0.3
            horizontalAlignment: Text.AlignRight
            anchors.verticalCenter: parent.verticalCenter

            Behavior on color {
                enabled: Theme.animationsEnabled
                ColorAnimation { duration: Theme.animationFast }
            }
        }
    }

    // ── Track ──────────────────────────────────────────────────────
    Rectangle {
        width: parent.width
        height: root.compact ? 26 : 32
        radius: Theme.radiusPill
        antialiasing: true
        color: Theme.backgroundTertiary
        border.width: Theme.borderWidth
        border.color: Theme.border

        Button {
            id: minusBtn
            shape: "icon"
            anchors.left: parent.left
            width: root.compact ? 26 : 32
            height: parent.height
            iconSize: root.compact ? 10 : 12
            icon: "minus"
            onClicked: {
                root.moved(Math.max(root.from, root.value - root.stepSize))
            }
        }

        Item {
            id: trackArea
            anchors.left: minusBtn.right
            anchors.right: plusBtn.left
            height: parent.height

            Rectangle {
                id: track
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: Theme.spaceXs
                anchors.rightMargin: Theme.spaceXs
                height: root.compact ? 4 : 6
                radius: Theme.radiusPill
                antialiasing: true
                color: Theme.border
            }

            Item {
                id: fillClip
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.leftMargin: Theme.spaceXs
                height: root.compact ? 4 : 6
                width: Math.max(0, track.width * root._ratio)
                clip: true

                Rectangle {
                    id: fillGradient
                    width: root._hasThresholds ? track.width : fillClip.width
                    height: root.compact ? 4 : 6
                    radius: Theme.radiusPill
                    antialiasing: true
                    color: root.fillColor()

                    gradient: root._hasThresholds ? gradientStops : null

                    Gradient {
                        id: gradientStops
                        orientation: Gradient.Horizontal

                        GradientStop { position: 0.0; color: root._vn }

                        GradientStop { position: root._firstTransitionStart; color: root._vn }

                        GradientStop { position: root._firstThresholdPos; color: root._firstThresholdColor }

                        GradientStop { position: root._secondTransitionStart; color: root._midGradientColor }

                        GradientStop {
                            position: root.criticalThreshold >= 0 ? root.criticalThreshold : 1.0
                            color: root._endGradientColor
                        }

                        GradientStop { position: 1.0; color: root._endGradientColor }
                    }

                    Behavior on color {
                        enabled: Theme.animationsEnabled
                        ColorAnimation { duration: Theme.animationFast }
                    }
                }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onPositionChanged: (mouse) => { if (pressed) updateValue(mouse) }
                onClicked: (mouse) => updateValue(mouse)

                function updateValue(mouse): void {
                    const pos = Math.max(0, Math.min(track.width, mouse.x))
                    const ratio = pos / track.width
                    const val = root.from + (root.to - root.from) * ratio
                    const stepped = Math.round(val / root.stepSize) * root.stepSize
                    root.moved(Math.max(root.from, Math.min(root.to, stepped)))
                }
            }
        }

        Button {
            id: plusBtn
            shape: "icon"
            anchors.right: parent.right
            width: root.compact ? 26 : 32
            height: parent.height
            iconSize: root.compact ? 10 : 12
            icon: "plus"
            onClicked: {
                root.moved(Math.min(root.to, root.value + root.stepSize))
            }
        }
    }
}
