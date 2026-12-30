pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Bubble.js" as Bubble

BarWidget {
  id: root
  moduleName: "jonaprieto.camera-bubble"
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  readonly property var service: bar && bar.shell ? bar.shell.serviceFor("jonaprieto.camera-bubble") : null
  readonly property string screenName: QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : ""
  property bool popupOpen: false

  function close() {
    popupOpen = false
  }

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  Connections {
    target: root.service
    function onSettingsRequested(screenName) {
      if (screenName === root.screenName) root.popupOpen = true
    }
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: "󰖠"
    active: !!root.service && root.service.shown
    tooltipText: strings.t("title")
    onPressed: function(mouseButton) {
      if (mouseButton !== Qt.RightButton) root.popupOpen = !root.popupOpen
      else if (root.service) root.service.toggle()
    }
  }

  component Heading: PanelSectionHeader {
    foreground: Commons.Color.popups.text
  }

  component Choices: Column {
    id: choices
    property string label
    property var options
    property string prefix
    property string value
    signal chosen(string value)
    width: parent.width
    spacing: Style.space(6)

    Heading { text: choices.label }
    Flow {
      width: parent.width
      spacing: Style.space(6)
      Repeater {
        model: choices.options
        Button {
          required property string modelData
          bordered: true
          foreground: Commons.Color.popups.text
          fontSize: Style.font.bodySmall
          selected: choices.value === modelData
          text: strings.t(choices.prefix + modelData)
          onClicked: choices.chosen(modelData)
        }
      }
    }
  }

  component SliderRow: Column {
    id: sliderRow
    property string label
    property string valueText
    property alias minimum: slider.minimum
    property alias maximum: slider.maximum
    property alias step: slider.step
    property alias value: slider.value
    signal moved(real value)
    width: parent.width

    Item {
      width: parent.width
      height: heading.implicitHeight
      Heading { id: heading; anchors.left: parent.left; text: sliderRow.label }
      Heading { anchors.right: parent.right; text: sliderRow.valueText }
    }

    PanelSlider {
      id: slider
      width: parent.width
      bar: root.bar
      onMoved: function(value) { sliderRow.moved(value) }
    }
  }

  LazyLoader {
    active: !!root.service

    PopupCard {
      id: popup
      readonly property var service: root.service
      readonly property var settings: service.settings
      anchorItem: root
      bar: root.bar
      owner: root
      open: root.popupOpen
      contentWidth: popup.fittedContentWidth(Style.space(380))
      contentHeight: popup.fittedContentHeight(column.implicitHeight)

      Flickable {
        anchors.fill: parent
        contentHeight: column.implicitHeight
        interactive: contentHeight > height
        flickableDirection: Flickable.VerticalFlick
        boundsBehavior: Flickable.StopAtBounds
        clip: true

        Column {
          id: column
          width: parent.width
          spacing: Style.space(12)

          Toggle {
            width: parent.width
            foreground: Commons.Color.popups.text
            label: strings.t("title")
            checked: popup.service.shown
            onClicked: popup.service.toggle()
          }

          Column {
            width: parent.width
            Heading { text: strings.t(popup.service.camera ? "camera" : "noCamera") }
            Repeater {
              model: popup.service.cameras
              PopupMenuRow {
                required property var modelData
                text: modelData.description
                checked: !!popup.service.camera && String(popup.service.camera.id) === String(modelData.id)
                onTriggered: popup.service.useCamera(modelData)
              }
            }
          }

          Column {
            width: parent.width
            visible: Quickshell.screens.length > 1
            Heading { text: strings.t("display") }
            Repeater {
              model: Quickshell.screens
              PopupMenuRow {
                required property var modelData
                text: modelData.name + "  " + modelData.model
                checked: popup.service.currentScreen === modelData
                onTriggered: popup.service.useScreen(modelData.name)
              }
            }
          }

          Choices {
            label: strings.t("shape")
            options: Bubble.shapes
            prefix: "shape."
            value: popup.service.shape
            onChosen: function(value) { popup.settings.shape = value }
          }

          Choices {
            label: strings.t("effect")
            options: Object.keys(Bubble.effects)
            prefix: "effect."
            value: popup.settings.effect
            onChosen: function(value) { popup.settings.effect = value }
          }

          Grid {
            id: sliders
            readonly property real columnWidth: (width - columnSpacing) / 2
            width: parent.width
            columns: 2
            columnSpacing: Style.space(20)
            rowSpacing: Style.space(8)

            SliderRow {
              width: sliders.columnWidth
              label: strings.t("size")
              valueText: strings.t("pixels").arg(Commons.I18n.formatNumber(popup.service.size))
              minimum: Bubble.minimumSize
              maximum: Bubble.maximumSize
              step: 20
              value: popup.service.size
              onMoved: function(value) { popup.service.resize(value) }
            }

            SliderRow {
              width: sliders.columnWidth
              label: strings.t("zoom")
              valueText: strings.t("times").arg(Commons.I18n.formatNumber(popup.settings.zoom, 1))
              minimum: 1
              maximum: 3
              step: 0.1
              value: popup.settings.zoom
              onMoved: function(value) { popup.settings.zoom = value }
            }

            SliderRow {
              width: sliders.columnWidth
              enabled: popup.service.shape === "square" || popup.service.shape === "wide"
              opacity: enabled ? 1 : 0.4
              label: strings.t("corners")
              valueText: strings.t("percent").arg(Commons.I18n.formatNumber(Math.round(popup.settings.roundness * 100)))
              value: popup.settings.roundness
              onMoved: function(value) { popup.settings.roundness = value }
            }

            SliderRow {
              width: sliders.columnWidth
              label: strings.t("border")
              valueText: strings.t("pixels").arg(Commons.I18n.formatNumber(popup.service.borderWidth))
              minimum: 0
              maximum: Bubble.maximumBorder
              step: 1
              value: popup.service.borderWidth
              onMoved: function(value) { popup.settings.borderWidth = Math.round(value) }
            }
          }

          Row {
            spacing: Style.space(10)
            Repeater {
              model: ["accent", "#ffffff", "#000000", "#ff7f50", "#f5c542", "#4caf7d", "#4a90e2", "#a06cd5"]
              Rectangle {
                id: swatch
                required property string modelData
                readonly property bool chosen: popup.settings.borderColor === modelData
                width: Style.space(26)
                height: width
                radius: width / 2
                color: modelData === "accent" ? Commons.Color.accent : modelData
                border.width: chosen ? Style.space(3) : 1
                border.color: chosen ? Commons.Color.popups.text : Util.alpha(Commons.Color.popups.text, 0.3)
                MouseArea {
                  anchors.fill: parent
                  cursorShape: Qt.PointingHandCursor
                  onClicked: popup.settings.borderColor = swatch.modelData
                }
              }
            }
          }

          Row {
            id: switches
            width: parent.width
            spacing: Style.space(8)

            Toggle {
              width: (switches.width - switches.spacing) * 0.42
              foreground: Commons.Color.popups.text
              label: strings.t("mirror")
              checked: popup.settings.mirror
              onClicked: popup.settings.mirror = !popup.settings.mirror
            }

            Toggle {
              width: (switches.width - switches.spacing) * 0.58
              foreground: Commons.Color.popups.text
              label: strings.t("highDefinition")
              checked: popup.settings.highDefinition
              onClicked: popup.settings.highDefinition = !popup.settings.highDefinition
            }
          }

          Text {
            width: parent.width
            textFormat: Text.PlainText
            text: strings.t("hint")
            color: Commons.Color.popups.text
            opacity: 0.7
            wrapMode: Text.WordWrap
            font.family: Style.font.family
            font.pixelSize: Style.font.caption
          }
        }
      }
    }
  }
}
