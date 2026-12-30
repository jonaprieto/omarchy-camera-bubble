# Omarchy Camera Bubble

[![Version](https://badgen.net/github/tag/jonaprieto/omarchy-camera-bubble?label=version)](https://github.com/jonaprieto/omarchy-camera-bubble/tags)
[![Omarchy plugin](https://badgen.net/badge/Omarchy/plugin/orange)](https://omarchy.org)
[![Built with QML](https://badgen.net/badge/built%20with/QML/green)](https://doc.qt.io/qt-6/qtqml-index.html)
[![Test](https://github.com/jonaprieto/omarchy-camera-bubble/actions/workflows/test.yml/badge.svg)](https://github.com/jonaprieto/omarchy-camera-bubble/actions/workflows/test.yml)
[![License: MIT](https://badgen.net/badge/license/MIT/blue)](LICENSE)

Your camera in a floating bubble, for screen recordings, demos and calls on [Omarchy](https://omarchy.org). It stays above every window and on every workspace, and you can put it anywhere.

<img src="preview.png" alt="The settings card under the bar, and a round camera bubble beside it. A drawing stands in for the camera picture." width="800">

## Install

```bash
omarchy plugin add https://github.com/jonaprieto/omarchy-camera-bubble.git --enable
```

It needs `qt6-multimedia`, which comes with Omarchy, and its `qt6-multimedia-ffmpeg` backend.

## Use

- **Right click** the camera icon in the bar to show or hide the bubble.
- **Left click** the icon to open the settings. A right click on the bubble opens them too.
- **Drag** the bubble to move it, also to another display.
- **Drag its edge**, or scroll over it, to resize it.

To use a shortcut, add this line to `~/.config/hypr/bindings.lua`:

```lua
o.bind("CTRL + ALT + F", "Camera bubble", "omarchy-shell jonaprieto.camera-bubble toggle")
```

## Settings

<img src="shapes.png" alt="A circle, a black and white hexagon, a sepia square and a vivid wide bubble" width="800">

- **Shape:** circle, square, wide or hexagon, with adjustable corners for square and wide.
- **Effect:** black and white, noir, sepia, warm, cool or vivid.
- **Size, zoom and mirror.**
- **HD:** 720p video for a large or zoomed bubble. It is off by default because most webcams compress 720p, and decoding it takes about half a CPU core. Without HD, the plugin prefers uncompressed video up to 480p, which takes about a tenth of a core.
- **Border:** its width, and the theme's accent or one of seven colors.

## Cameras and displays

Pick a camera and a display in the settings. If you unplug the one you picked, the bubble moves to another, and it goes back when you plug yours in again.

Most cameras work with one app at a time. If a call is already using yours, the bubble says so. Close the other app, then hide and show the bubble.

## Privacy

The camera is on only while the bubble is showing, and turns off when the screen locks. The bubble starts hidden every time the shell starts. The plugin records nothing and makes no network connections. Your settings are in `~/.local/state/jonaprieto.camera-bubble.json`.

## Update

```bash
omarchy plugin update jonaprieto.camera-bubble
omarchy restart shell
```

## Remove

Delete the shortcut if you added one, then run:

```bash
omarchy plugin remove jonaprieto.camera-bubble
rm ~/.local/state/jonaprieto.camera-bubble.json
```

## Languages

English and Spanish. To add another, copy `i18n/en.json` to a file named after its language code and translate the values.

## Test

```bash
node test_bubble.mjs
omarchy plugin validate "$PWD"
```

## License

[MIT](LICENSE), the same as Omarchy.
