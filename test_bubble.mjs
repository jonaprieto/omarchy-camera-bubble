import assert from "node:assert/strict"
import { readFileSync } from "node:fs"
import vm from "node:vm"

const read = name => readFileSync(new URL(name, import.meta.url), "utf8")
const bubble = vm.createContext({})
vm.runInContext(read("Bubble.js"), bubble)

assert.equal(bubble.clampSize(20), 100)
assert.equal(bubble.clampSize(9000), 600)
assert.equal(bubble.clampSize(NaN), 100)

const wide = bubble.fit("wide", 600, 800, 600)
assert.ok(wide.width <= 800 && Math.abs(wide.width / wide.height - 16 / 9) < 1e-9)
assert.equal(bubble.place(0, 200, 1280), 0)
assert.equal(bubble.place(1, 200, 1280), 1080)
assert.equal(bubble.place(0.5, 200, 1280), 540)

for (const shape of bubble.shapes)
  for (const roundness of [0, 0.5, 1])
    for (const inset of [0, 6]) {
      const { width, height } = bubble.fit(shape, 100, 1280, 720)
      const path = bubble.outline(shape, width, height, roundness, inset)
      assert.doesNotMatch(path, /NaN|Infinity/, shape)
      assert.equal(path.match(/A/g).length, shape === "hexagon" ? 6 : 4)
    }

assert.equal(bubble.onEdge("circle", 100, 100, 200, 200, 14), false)
assert.equal(bubble.onEdge("circle", 195, 100, 200, 200, 14), true)
assert.equal(bubble.onEdge("square", 20, 20, 200, 200, 14), false)
assert.equal(bubble.onEdge("square", 100, 195, 200, 200, 14), true)
assert.equal(bubble.onEdge("hexagon", 130, 25, 173.2, 200, 14), true)
assert.equal(bubble.onEdge("hexagon", 86.6, 100, 173.2, 200, 14), false)

const laptop = { name: "eDP-1", x: 640, y: 1080, width: 1280, height: 720 }
const external = { name: "DP-1", x: 0, y: 0, width: 2560, height: 1080 }
const screens = [laptop, external]
assert.equal(bubble.screenAt(screens, 700, 1090), laptop)
assert.equal(bubble.screenAt(screens, 700, 1079), external)
assert.equal(bubble.screenAt(screens, 10, 1500), null)
assert.equal(bubble.pickScreen(screens, "DP-1"), external)
assert.equal(bubble.pickScreen([laptop], "DP-1"), laptop)
assert.equal(bubble.pickScreen([], "DP-1"), null)

const builtIn = { id: "/dev/video0", description: "HD Webcam", isDefault: true }
const desk = { id: "/dev/video2", description: "Desk Cam", isDefault: false }
const twin = { id: "/dev/video4", description: "Desk Cam", isDefault: false }
assert.equal(bubble.pickCamera([], "", ""), null)
assert.equal(bubble.pickCamera([desk, builtIn], "", ""), builtIn)
assert.equal(bubble.pickCamera([builtIn, desk, twin], "/dev/video4", "Desk Cam"), twin)
assert.equal(bubble.pickCamera([builtIn, desk], "/dev/video9", "Desk Cam"), desk)
assert.equal(bubble.pickCamera([builtIn], "/dev/video2", "Desk Cam"), builtIn)
assert.equal(bubble.pickCamera([builtIn, desk], "/dev/video0", "Desk Cam"), desk)

const format = (width, height, maxFrameRate, pixelFormat) => ({ resolution: { width, height }, maxFrameRate, pixelFormat })
const raw = 17, jpeg = bubble.jpegFormat
const small = format(640, 360, 30, raw), hd = format(1280, 720, 30, jpeg)
const medium = format(848, 480, 20, raw)
const formats = [hd, format(848, 480, 30, jpeg), medium, format(1280, 720, 10, raw), format(640, 360, 30, jpeg), small, format(640, 480, 30, raw), format(3840, 2160, 30, jpeg)]
assert.equal(bubble.pickFormat(formats, bubble.detail(360)), small)
assert.equal(bubble.pickFormat(formats, bubble.detail(360, true)), small)
assert.equal(bubble.pickFormat(formats, bubble.detail(361, false)), medium)
assert.equal(bubble.pickFormat(formats, bubble.detail(361, true)), hd)
assert.equal(bubble.pickFormat([small], 720), small)

const en = Object.keys(JSON.parse(read("i18n/en.json"))).sort()
assert.deepEqual(Object.keys(JSON.parse(read("i18n/es.json"))).sort(), en)
for (const file of ["Service.qml", "BarWidget.qml"])
  for (const [, key] of read(file).matchAll(/strings\.t\("([^"]+)"\)/g)) assert.ok(en.includes(key), key)
for (const shape of bubble.shapes) assert.ok(en.includes("shape." + shape), shape)
for (const effect of Object.keys(bubble.effects)) assert.ok(en.includes("effect." + effect), effect)
console.log("ok")
