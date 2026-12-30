var shapes = ["circle", "square", "wide", "hexagon"]
var effects = {
  none: { saturation: 0, contrast: 0, brightness: 0, colorization: 0, tint: "#000000" },
  mono: { saturation: -1, contrast: 0, brightness: 0, colorization: 0, tint: "#000000" },
  noir: { saturation: -1, contrast: 0.5, brightness: -0.05, colorization: 0, tint: "#000000" },
  sepia: { saturation: 0, contrast: 0.05, brightness: 0.05, colorization: 0.85, tint: "#e8c79a" },
  warm: { saturation: 0.1, contrast: 0, brightness: 0, colorization: 0.2, tint: "#ff9040" },
  cool: { saturation: 0, contrast: 0, brightness: 0, colorization: 0.2, tint: "#4090ff" },
  vivid: { saturation: 0.45, contrast: 0.15, brightness: 0, colorization: 0, tint: "#000000" }
}
var minimumSize = 100
var maximumSize = 600
var maximumBorder = 12
var jpegFormat = 29
var hexagonRatio = Math.sqrt(3) / 2

function clamp(value, low, high) {
  return Math.max(low, Math.min(high, value))
}

function clampSize(size) {
  return clamp(Math.round(size) || minimumSize, minimumSize, maximumSize)
}

function ratio(shape) {
  if (shape === "wide") return 16 / 9
  return shape === "hexagon" ? hexagonRatio : 1
}

function fit(shape, size, screenWidth, screenHeight) {
  var height = Math.min(size, screenHeight, screenWidth / ratio(shape))
  return { width: height * ratio(shape), height: height }
}

function place(fraction, length, screenLength) {
  return clamp(fraction * screenLength - length / 2, 0, Math.max(0, screenLength - length))
}

function roundedPolygon(points, radius) {
  var path = ""
  for (var i = 0; i < points.length; i++) {
    var corner = points[i]
    var before = points[(i + points.length - 1) % points.length]
    var after = points[(i + 1) % points.length]
    var inLength = Math.hypot(before[0] - corner[0], before[1] - corner[1])
    var outLength = Math.hypot(after[0] - corner[0], after[1] - corner[1])
    var inX = (before[0] - corner[0]) / inLength, inY = (before[1] - corner[1]) / inLength
    var outX = (after[0] - corner[0]) / outLength, outY = (after[1] - corner[1]) / outLength
    var halfAngle = Math.acos(inX * outX + inY * outY) / 2
    var cut = Math.min(radius / Math.tan(halfAngle), inLength / 2, outLength / 2)
    var arc = cut * Math.tan(halfAngle)
    path += (i ? " L " : "M ") + (corner[0] + inX * cut) + " " + (corner[1] + inY * cut)
      + " A " + arc + " " + arc + " 0 0 1 " + (corner[0] + outX * cut) + " " + (corner[1] + outY * cut)
  }
  return path + " Z"
}

function outline(shape, width, height, roundness, inset) {
  var left = inset, right = width - inset
  var middleX = width / 2, middleY = height / 2
  if (shape === "hexagon") {
    var halfHeight = middleY * (middleX - inset) / middleX
    return roundedPolygon([
      [middleX, middleY - halfHeight], [right, middleY - halfHeight / 2], [right, middleY + halfHeight / 2],
      [middleX, middleY + halfHeight], [left, middleY + halfHeight / 2], [left, middleY - halfHeight / 2]
    ], height * 0.06)
  }
  var radius = shape === "circle" ? middleY : clamp(roundness, 0, 1) * middleY
  return roundedPolygon([[left, inset], [right, inset], [right, height - inset], [left, height - inset]], Math.max(0, radius - inset))
}

function onEdge(shape, x, y, width, height, margin) {
  var dx = Math.abs(x - width / 2), dy = Math.abs(y - height / 2)
  if (shape === "circle") return Math.hypot(dx, dy) > height / 2 - margin
  if (dx > width / 2 - margin) return true
  if (shape === "hexagon") return dx / 2 + dy * hexagonRatio > width / 2 - margin
  return dy > height / 2 - margin
}

function screenAt(screens, x, y) {
  for (var i = 0; i < screens.length; i++) {
    var screen = screens[i]
    if (x >= screen.x && x < screen.x + screen.width && y >= screen.y && y < screen.y + screen.height) return screen
  }
  return null
}

function pickScreen(screens, name) {
  for (var i = 0; i < screens.length; i++) if (screens[i].name === name) return screens[i]
  return screens.length ? screens[0] : null
}

function pickCamera(cameras, id, name) {
  var sameName = null, first = null
  for (var i = 0; i < cameras.length; i++) {
    var camera = cameras[i]
    if (camera.description === name) {
      if (String(camera.id) === id) return camera
      if (!sameName) sameName = camera
    }
    if (!first || camera.isDefault) first = camera
  }
  return sameName || first
}

function detail(pixels, highDefinition) {
  if (pixels <= 360) return 360
  return highDefinition ? 720 : 480
}

function pickFormat(formats, height) {
  function cost(format) {
    var size = format.resolution
    return [
      format.maxFrameRate < 20 ? 1 : 0,
      size.height < height ? 1 : 0,
      Math.abs(size.height - height),
      Math.abs(size.width / size.height - 16 / 9),
      format.pixelFormat === jpegFormat ? 1 : 0
    ]
  }
  return Array.from(formats).sort(function(a, b) {
    var left = cost(a), right = cost(b)
    for (var i = 0; i < left.length; i++) if (left[i] !== right[i]) return left[i] - right[i]
    return 0
  })[0]
}
