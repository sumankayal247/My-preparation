// node tools/preview.mjs <scene.json> <outdir>: renders tools/dump output with three.js.
// Run from a folder where `three`, `esbuild` and `playwright` resolve.
import { createRequire } from 'node:module'
import fs from 'node:fs'
import path from 'node:path'
const require = createRequire(path.join(process.cwd(), 'x.js'))
const { chromium } = require('playwright')
const [scenePath, out] = process.argv.slice(2)
const app = `
import * as THREE from 'three'
import { GLTFLoader } from 'three/examples/jsm/loaders/GLTFLoader.js'
const renderer = new THREE.WebGLRenderer({ antialias: true, preserveDrawingBuffer: true })
renderer.shadowMap.enabled = true; renderer.shadowMap.type = THREE.PCFSoftShadowMap
renderer.toneMapping = THREE.ACESFilmicToneMapping; renderer.toneMappingExposure = 1.15
document.body.style.margin = 0; document.body.append(renderer.domElement)
const geo = {
  Block: new THREE.BoxGeometry(1, 1, 1), Ball: new THREE.SphereGeometry(0.5, 24, 16), Egg: new THREE.SphereGeometry(0.5, 24, 16),
  Cylinder: new THREE.CylinderGeometry(0.5, 0.5, 1, 32).rotateZ(Math.PI / 2),
}
{ // Roblox wedge: slope rises from -Z to a full-height face at +Z
  const s = new THREE.Shape([[-0.5, -0.5], [0.5, -0.5], [0.5, 0.5]].map(p => new THREE.Vector2(...p)))
  geo.Wedge = new THREE.ExtrudeGeometry(s, { depth: 1, bevelEnabled: false }).translate(0, 0, -0.5).rotateY(-Math.PI / 2)
}
window.build = parts => {
  const scene = new THREE.Scene()
  scene.background = new THREE.Color(0x9fd0ff); scene.fog = new THREE.Fog(0xb8dcff, 350, 2600)
  scene.add(new THREE.HemisphereLight(0xcfe4ff, 0x8a8f70, 1.7))
  const sun = new THREE.DirectionalLight(0xfff0d8, 3); sun.castShadow = true
  sun.shadow.mapSize.set(4096, 4096); scene.add(sun, sun.target)
  const groups = {}
  for (const p of parts) (groups[[p.shape, p.material === 'Neon', p.alpha < 1 ? p.alpha : 1]] ??= []).push(p)
  for (const list of Object.values(groups)) {
    const a = list[0]
    if (a.alpha <= 0.01) continue
    const mat = a.material === 'Neon' ? new THREE.MeshBasicMaterial() : new THREE.MeshStandardMaterial({ roughness: 0.75 })
    if (a.alpha < 1) { mat.transparent = true; mat.opacity = a.alpha }
    const mesh = new THREE.InstancedMesh(geo[a.shape], mat, list.length)
    list.forEach((p, i) => {
      const c = p.cf
      let s = p.size
      if (a.shape === 'Ball') s = Array(3).fill(Math.min(...s))
      const m = new THREE.Matrix4().set(c[3], c[4], c[5], c[0], c[6], c[7], c[8], c[1], c[9], c[10], c[11], c[2], 0, 0, 0, 1)
      mesh.setMatrixAt(i, m.scale(new THREE.Vector3(...s)))
      mesh.setColorAt(i, new THREE.Color().setRGB(...p.color, THREE.SRGBColorSpace))
    })
    mesh.castShadow = mesh.receiveShadow = true; mesh.frustumCulled = false; scene.add(mesh)
  }
  window.scene = scene; window.sun = sun
}
window.addGlb = async (b64, x, y, z, k, r) => {
  const buf = Uint8Array.from(atob(b64), c => c.charCodeAt(0)).buffer
  const g = await new GLTFLoader().parseAsync(buf, '')
  g.scene.position.set(x, y, z); g.scene.scale.setScalar(k); g.scene.rotation.y = r; g.scene.traverse(o => { o.castShadow = o.receiveShadow = true })
  window.scene.add(g.scene)
}
const cache = {}
window.addMeshes = async (files, list) => {
  for (const [n, b] of Object.entries(files)) {
    cache[n] ??= (await new GLTFLoader().parseAsync(Uint8Array.from(atob(b), c => c.charCodeAt(0)).buffer, '')).scene
    cache[n].updateMatrixWorld(true)
    const at = list.filter(m => m.name === n)
    cache[n].traverse(o => {
      if (!o.isMesh) return
      const neon = o.name === 'Glow' || o.parent?.name === 'Glow'
      const mesh = new THREE.InstancedMesh(o.geometry, neon ? new THREE.MeshBasicMaterial() : o.material, at.length)
      if (neon) at.forEach((m, i) => mesh.setColorAt(i, new THREE.Color().setRGB(...(m.glow ?? [1, 0.9, 0.6]), THREE.SRGBColorSpace)))
      at.forEach(({ cf: c, scale }, i) => mesh.setMatrixAt(i, new THREE.Matrix4().set(c[3], c[4], c[5], c[0], c[6], c[7], c[8], c[1], c[9], c[10], c[11], c[2], 0, 0, 0, 1).scale(new THREE.Vector3(...scale)).multiply(o.matrixWorld)))
      mesh.castShadow = mesh.receiveShadow = true; mesh.frustumCulled = false; window.scene.add(mesh)
    })
  }
}
window.shoot = (w, h, from, to, fov, span) => {
  renderer.setSize(w, h)
  const cam = new THREE.PerspectiveCamera(fov, w / h, 0.5, 6000); cam.position.set(...from); cam.lookAt(...to)
  const t = new THREE.Vector3(...to); sun.target.position.copy(t); sun.position.copy(t).add(new THREE.Vector3(120, 220, 110))
  Object.assign(sun.shadow.camera, { left: -span, right: span, top: span, bottom: -span, near: 1, far: 800 }); sun.shadow.camera.updateProjectionMatrix()
  sun.shadow.bias = -0.0006; sun.shadow.normalBias = 0.05
  renderer.render(window.scene, cam)
}`
const built = require('esbuild').buildSync({ stdin: { contents: app, resolveDir: process.cwd() }, bundle: true, write: false, format: 'iife' }).outputFiles[0].text
const data = JSON.parse(fs.readFileSync(scenePath))
const VIEWS = {
  map: { horizon: [[0, 9, 40], [40, 22, -300], 70, 200], sea: [[-150, 14, 20], [-600, 40, 60], 70, 200], overview: [[0, 330, 330], [0, 0, -90], 50, 330], town: [[45, 32, 62], [0, 4, -5], 60, 110], plot: [[-30, 16, 48], [-30, 4, 85], 70, 60], wild: [[18, 12, -62], [0, 8, -170], 65, 150], cave: [[95, 13, -145], [95, 8, -195], 60, 80], tower: [[5, 16, -235], [-70, 24, -310], 60, 110] },
  lineup: { beastsA: [[27, 5, -17], [27, 3, 0], 60, 40], beastsB: [[0, 5, -17], [0, 3, 0], 60, 40], beastsC: [[-27, 5, -17], [-27, 3, 0], 60, 40] },
}
const browser = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] })
const page = await browser.newPage({ viewport: { width: 1280, height: 720 } })
page.on('pageerror', e => console.log('ERR', e.message))
await page.setContent('<body></body>'); await page.addScriptTag({ content: built })
for (const set in VIEWS) {
  if (!data[set]) continue
  await page.evaluate(p => window.build(p), data[set])
  const placed = data[set + 'Meshes'] ?? []
  if (process.argv[4] && placed.length) {
    const files = Object.fromEntries([...new Set(placed.map(m => m.name))].map(n => [n, fs.readFileSync(`${process.argv[4]}/${n}.glb`).toString('base64')]))
    await page.evaluate(([f, l]) => window.addMeshes(f, l), [files, placed])
  }
  for (const [name, v] of Object.entries(VIEWS[set])) {
    await page.evaluate(v => window.shoot(1280, 720, ...v), v)
    await page.screenshot({ path: `${out}/${name}.png` })
  }
}
// optional: node tools/preview.mjs scene.json out glbdir  also renders the sculpted meshes
const glb = process.argv[4]
if (glb) {
  const show = async (file, items, view) => {
    await page.evaluate(() => window.build([{ shape: 'Block', size: [900, 1, 900], cf: [0, -0.5, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1], color: [0.56, 0.78, 0.45], material: 'Grass', alpha: 1 }]))
    for (const [n, x, y, z, k, r] of items) await page.evaluate(a => window.addGlb(...a), [fs.readFileSync(`${glb}/${n}.glb`).toString('base64'), x, y, z, k ?? 1, r ?? 0])
    await page.evaluate(v => window.shoot(1280, 720, ...v), view)
    await page.screenshot({ path: `${out}/${file}.png` })
  }
  const beasts = ['Voltfang', 'Razorclaw', 'Infernyx', 'Shade', 'Wraithcoil', 'Dreadlich', 'Spineback', 'Venomire', 'Magmaw']
  for (let r = 0; r < 3; r++) await show('beasts' + r, beasts.slice(r * 3, r * 3 + 3).map((n, i) => [n, (1 - i) * 9, 1.6, 0, 1, 0.45]), [[0, 5, -17], [0, 3, 0], 42, 25])
  await show('guardian', [['Guardian', 9, 0, 0, 1, 0.3], ['MeadowEgg', -3, 2, -8], ['CaveEgg', -7, 2, -8], ['TowerEgg', -11, 2, -8], ['DeadTree', -9, 0, 8], ['Spire', -22, 0, 10]], [[0, 11, -36], [0, 9.5, 0], 46, 50])
}
await browser.close()
