pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import QtMultimedia
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import "Bubble.js" as Bubble

Item {
  id: root

  property var shell: null

  property bool shown: false
  property alias settings: saved
  readonly property var cameras: devices.videoInputs
  readonly property var camera: Bubble.pickCamera(cameras, saved.cameraId, saved.cameraName)
  readonly property bool cameraFailed: !!feed.item && feed.item.failed
  readonly property var currentScreen: Bubble.pickScreen(Quickshell.screens, saved.screenName)
  readonly property var bubble: bubbles.instances.find(function(window) { return window.current }) || null
  readonly property int detail: Bubble.detail(size * zoom * (bubble ? bubble.devicePixelRatio : 1), saved.highDefinition)
  readonly property real zoom: Bubble.clamp(saved.zoom, 1, 3)
  readonly property int size: Bubble.clampSize(saved.size)
  readonly property string shape: Bubble.shapes.indexOf(saved.shape) >= 0 ? saved.shape : "circle"
  readonly property var effect: Bubble.effects[saved.effect] || Bubble.effects.none
  readonly property real borderWidth: Bubble.clamp(saved.borderWidth, 0, Bubble.maximumBorder)
  readonly property color borderColor: saved.borderColor === "accent" ? Commons.Color.accent : saved.borderColor

  signal settingsRequested(string screenName)

  function toggle() {
    shown = !shown
  }

  function useCamera(device) {
    saved.cameraId = String(device.id)
    saved.cameraName = device.description
  }

  function useScreen(name) {
    saved.screenName = name
  }

  function resize(size) {
    saved.size = Bubble.clampSize(size)
  }

  function moveTo(x, y) {
    var screen = Bubble.screenAt(Quickshell.screens, x, y) || currentScreen
    saved.screenName = screen.name
    saved.centerX = Bubble.clamp((x - screen.x) / screen.width, 0, 1)
    saved.centerY = Bubble.clamp((y - screen.y) / screen.height, 0, 1)
  }

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  FileView {
    id: settingsFile
    path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/jonaprieto.camera-bubble.json"
    printErrors: false
    onAdapterUpdated: saveTimer.restart()

    JsonAdapter {
      id: saved
      property string cameraId: ""
      property string cameraName: ""
      property string screenName: ""
      property real centerX: 0.88
      property real centerY: 0.8
      property int size: 240
      property string shape: "circle"
      property string effect: "none"
      property real roundness: 0.3
      property real zoom: 1
      property bool mirror: true
      property bool highDefinition: false
      property real borderWidth: 4
      property string borderColor: "accent"
    }
  }

  Timer {
    id: saveTimer
    interval: 400
    onTriggered: settingsFile.writeAdapter()
  }

  IpcHandler {
    target: "jonaprieto.camera-bubble"
    function toggle(): void { root.toggle() }
  }

  MediaDevices { id: devices }

  LazyLoader {
    id: feed
    active: root.shown && !!root.camera && !(root.shell && root.shell.sessionLocked)

    CaptureSession {
      readonly property bool streaming: source.active
      readonly property bool failed: source.error !== Camera.NoError
      camera: Camera {
        id: source
        active: true
        cameraDevice: root.camera || devices.defaultVideoInput
        cameraFormat: Bubble.pickFormat(cameraDevice.videoFormats, root.detail)
      }
      videoOutput: root.bubble ? root.bubble.video : null
    }
  }

  Variants {
    id: bubbles
    model: Quickshell.screens

    PanelWindow {
      id: window
      required property var modelData
      readonly property bool current: root.currentScreen === modelData
      property alias video: video

      screen: modelData
      visible: mouse.pressed || (current && (root.shown || bubble.opacity > 0))
      anchors { top: true; left: true; bottom: true; right: true }
      color: "transparent"
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.namespace: "omarchy-camera-bubble"
      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
      mask: Region {
        item: bubble
        shape: root.shape === "circle" ? RegionShape.Ellipse : RegionShape.Rect
      }

      Item {
        id: bubble
        readonly property var fitted: Bubble.fit(root.shape, root.size, window.width, window.height)
        width: fitted.width
        height: fitted.height
        x: Bubble.place(saved.centerX, width, window.width)
        y: Bubble.place(saved.centerY, height, window.height)
        opacity: root.shown && window.current ? 1 : 0
        scale: root.shown ? 1 : 0.97

        Behavior on opacity {
          enabled: !mouse.pressed
          NumberAnimation { duration: Style.duration(root.shown ? 180 : 120); easing.type: Easing.OutCubic }
        }
        Behavior on scale {
          NumberAnimation { duration: Style.duration(root.shown ? 180 : 120); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut }
        }

        Item {
          anchors.fill: parent
          layer.enabled: true
          layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: silhouette
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1
            saturation: root.effect.saturation
            contrast: root.effect.contrast
            brightness: root.effect.brightness
            colorization: root.effect.colorization
            colorizationColor: root.effect.tint
          }

          Rectangle {
            anchors.fill: parent
            color: Commons.Color.popups.background
          }

          Text {
            anchors.centerIn: parent
            width: parent.width * 0.7
            textFormat: Text.PlainText
            text: !root.camera ? strings.t("noCamera") : root.cameraFailed ? strings.t("cameraFailed") : ""
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            color: Commons.Color.popups.text
            font.family: Style.font.family
            font.pixelSize: Style.font.bodySmall
          }

          VideoOutput {
            id: video
            visible: !!feed.item && feed.item.streaming
            anchors.centerIn: parent
            width: parent.width * root.zoom
            height: parent.height * root.zoom
            fillMode: VideoOutput.PreserveAspectCrop
            transform: Scale {
              origin.x: video.width / 2
              xScale: saved.mirror ? -1 : 1
            }
          }
        }

        Shape {
          id: silhouette
          anchors.fill: parent
          visible: false
          layer.enabled: true
          preferredRendererType: Shape.CurveRenderer
          ShapePath {
            strokeWidth: -1
            fillColor: "black"
            PathSvg { path: Bubble.outline(root.shape, bubble.width, bubble.height, saved.roundness, 0) }
          }
        }

        Shape {
          anchors.fill: parent
          visible: root.borderWidth > 0
          preferredRendererType: Shape.CurveRenderer
          ShapePath {
            strokeWidth: root.borderWidth
            strokeColor: root.borderColor
            fillColor: "transparent"
            PathSvg { path: Bubble.outline(root.shape, bubble.width, bubble.height, saved.roundness, root.borderWidth / 2) }
          }
        }
      }

      MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: resizing || (!pressed && hoversEdge) ? Qt.SizeFDiagCursor : pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor

        readonly property bool hoversEdge: Bubble.onEdge(root.shape, mouseX - bubble.x, mouseY - bubble.y, bubble.width, bubble.height, 14)
        property bool resizing: false
        property point center
        property point start
        property int startSize

        function distance(x, y) {
          return Math.max(1, Math.hypot(x - center.x, y - center.y))
        }

        onPressed: function(event) {
          if (event.button === Qt.RightButton) {
            root.settingsRequested(window.modelData.name)
            return
          }
          center = Qt.point(bubble.x + bubble.width / 2, bubble.y + bubble.height / 2)
          start = Qt.point(event.x, event.y)
          startSize = root.size
          resizing = hoversEdge
        }
        onReleased: resizing = false
        onCanceled: resizing = false
        onPositionChanged: function(event) {
          if (!(pressedButtons & Qt.LeftButton)) return
          if (resizing) root.resize(startSize * distance(event.x, event.y) / distance(start.x, start.y))
          else root.moveTo(window.modelData.x + center.x + event.x - start.x, window.modelData.y + center.y + event.y - start.y)
        }
        onWheel: function(event) {
          root.resize(root.size * Math.pow(1.05, event.angleDelta.y / 120))
        }
      }
    }
  }
}
