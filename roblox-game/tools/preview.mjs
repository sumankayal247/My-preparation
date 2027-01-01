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
import { EffectComposer } from 'three/examples/jsm/postprocessing/EffectComposer.js'
import { RenderPass } from 'three/examples/jsm/postprocessing/RenderPass.js'
import { UnrealBloomPass } from 'three/examples/jsm/postprocessing/UnrealBloomPass.js'
import { OutputPass } from 'three/examples/jsm/postprocessing/OutputPass.js'
// world-space noise over flat colours: stands in for Roblox's own ground, wood and stone textures
const GRAIN = \`
float h3(vec3 p){ return fract(sin(dot(p, vec3(127.1,311.7,74.7)))*43758.5453); }
float n3(vec3 p){ vec3 i=floor(p),f=fract(p); f=f*f*(3.-2.*f); return mix(mix(mix(h3(i),h3(i+vec3(1,0,0)),f.x),mix(h3(i+vec3(0,1,0)),h3(i+vec3(1,1,0)),f.x),f.y),mix(mix(h3(i+vec3(0,0,1)),h3(i+vec3(1,0,1)),f.x),mix(h3(i+vec3(0,1,1)),h3(i+vec3(1,1,1)),f.x),f.y),f.z); }\`
const grain = (mat, k) => { mat.onBeforeCompile = s => {
  s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\\nvarying vec3 wp;').replace('#include <project_vertex>', '#include <project_vertex>\\nvec4 q = vec4(transformed, 1.);\\n#ifdef USE_INSTANCING\\nq = instanceMatrix * q;\\n#endif\\nwp = (modelMatrix * q).xyz;')
  s.fragmentShader = s.fragmentShader.replace('#include <common>', '#include <common>\\nvarying vec3 wp;' + GRAIN).replace('#include <color_fragment>', '#include <color_fragment>\\nfloat g = n3(wp*.25)*.4 + n3(wp*1.7)*.3 + n3(wp*vec3(9.,3.,9.))*.3; diffuseColor.rgb *= 1. + (g - .5) * ' + k.toFixed(2) + ';')
}; return mat }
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
  window.hemi = new THREE.HemisphereLight(0xcfe4ff, 0x8a8f70, 1.0); scene.add(window.hemi)
  const sun = new THREE.DirectionalLight(0xfff0d8, 3); sun.castShadow = true
  sun.shadow.mapSize.set(4096, 4096); scene.add(sun, sun.target)
  const groups = {}
  for (const p of parts) (groups[[p.shape, p.material === 'Neon', p.alpha < 1 ? p.alpha : 1]] ??= []).push(p)
  for (const list of Object.values(groups)) {
    const a = list[0]
    if (a.alpha <= 0.01) continue
    const mat = a.material === 'Neon' ? new THREE.MeshBasicMaterial() : grain(new THREE.MeshStandardMaterial({ roughness: 0.75 }), 0.7)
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
window.addGround = g => {
  const pos = [], col = [], idx = [], c = new THREE.Color()
  g.points.forEach(([h, r, gg, b], n) => { pos.push(g.x0 + (n % g.nx) * g.step, h, g.z0 + Math.floor(n / g.nx) * g.step); c.setRGB(r, gg, b, THREE.SRGBColorSpace); col.push(c.r, c.g, c.b) })
  for (let k = 0; k < g.nz - 1; k++) for (let i = 0; i < g.nx - 1; i++) { const a = k * g.nx + i; idx.push(a, a + g.nx, a + 1, a + 1, a + g.nx, a + g.nx + 1) }
  const geo = new THREE.BufferGeometry(); geo.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); geo.setAttribute('color', new THREE.Float32BufferAttribute(col, 3)); geo.setIndex(idx); geo.computeVertexNormals()
  const m = new THREE.Mesh(geo, grain(new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 0.95 }), 1.1)); m.receiveShadow = true; window.scene.add(m)
  const water = new THREE.MeshStandardMaterial({ color: 0x287c9e, roughness: 0.15, transparent: true, opacity: 0.8 })
  const sea = new THREE.Mesh(new THREE.PlaneGeometry(6000, 6000).rotateX(-Math.PI / 2), water); sea.position.set(0, -2.4, -576); window.scene.add(sea)
  for (const p of g.ponds) if (!p.frozen) { const d = new THREE.Mesh(new THREE.CircleGeometry(p.r + 3, 32).rotateX(-Math.PI / 2), water); d.position.set(p.x, -0.7, p.z); window.scene.add(d) }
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
      const neon = /Glow$/.test(o.name) || /Glow$/.test(o.parent?.name)
      const mesh = new THREE.InstancedMesh(o.geometry, neon ? new THREE.MeshBasicMaterial() : o.material, at.length)
      if (neon) at.forEach((m, i) => mesh.setColorAt(i, new THREE.Color().setRGB(...(m.glow ?? [1, 0.9, 0.6]), THREE.SRGBColorSpace)))
      at.forEach(({ cf: c, scale }, i) => mesh.setMatrixAt(i, new THREE.Matrix4().set(c[3], c[4], c[5], c[0], c[6], c[7], c[8], c[1], c[9], c[10], c[11], c[2], 0, 0, 0, 1).scale(new THREE.Vector3(...scale)).multiply(o.matrixWorld)))
      mesh.castShadow = mesh.receiveShadow = true; mesh.frustumCulled = false; window.scene.add(mesh)
    })
  }
}
const dot = () => { const c = document.createElement('canvas'); c.width = c.height = 32; const x = c.getContext('2d'), g = x.createRadialGradient(16, 16, 0, 16, 16, 16); g.addColorStop(0, '#fff'); g.addColorStop(.35, '#fffc'); g.addColorStop(1, '#fff0'); x.fillStyle = g; x.fillRect(0, 0, 32, 32); return new THREE.CanvasTexture(c) }
let dust
// mood: air colour, haze distance, sun colour, strength and height, sky strength, particles [colour, count, size, glow]
window.shoot = (w, h, from, to, fov, span, mood = {}) => {
  const m = { air: 0xbcd8f8, far: 900, sun: 0xffe9c4, power: 4, angle: [120, 170, 110], sky: 1, ...mood }
  renderer.setSize(w, h)
  const cam = new THREE.PerspectiveCamera(fov, w / h, 0.5, 6000); cam.position.set(...from); cam.lookAt(...to)
  const t = new THREE.Vector3(...to); sun.target.position.copy(t); sun.position.copy(t).add(new THREE.Vector3(...m.angle)); sun.color.set(m.sun); sun.intensity = m.power
  window.hemi.intensity = m.sky
  window.scene.background = new THREE.Color(m.air); window.scene.fog = new THREE.FogExp2(m.air, 1.1 / m.far)
  Object.assign(sun.shadow.camera, { left: -span, right: span, top: span, bottom: -span, near: 1, far: 1600 }); sun.shadow.camera.updateProjectionMatrix()
  sun.shadow.bias = -0.0006; sun.shadow.normalBias = 0.05
  if (dust) window.scene.remove(dust)
  if (m.dust) {
    const p = []; const f = new THREE.Vector3(...to).sub(cam.position).setY(0).normalize()
    for (let i = 0; i < m.dust[1]; i++) { const d = 6 + Math.random() * 60, s = (Math.random() - .5) * d * 1.6; p.push(from[0] + f.x * d - f.z * s, Math.random() * 26, from[2] + f.z * d + f.x * s) }
    const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(p, 3))
    dust = new THREE.Points(g, new THREE.PointsMaterial({ color: new THREE.Color(m.dust[0]).multiplyScalar(m.dust[3] ?? 1), size: m.dust[2], map: dot(), transparent: true, depthWrite: false })); window.scene.add(dust)
  }
  const c = new EffectComposer(renderer); c.addPass(new RenderPass(window.scene, cam)); c.addPass(new UnrealBloomPass(new THREE.Vector2(w, h), 0.35, 0.6, 1)); c.addPass(new OutputPass()); c.render()
}`
const built = require('esbuild').buildSync({ stdin: { contents: app, resolveDir: process.cwd() }, bundle: true, write: false, format: 'iife' }).outputFiles[0].text
const data = JSON.parse(fs.readFileSync(scenePath))
const VIEWS = {
  map: { dusk: [[4, 15, 66], [4, 7, 8], 62, 90, { air: 0x3d5596, far: 420, power: 0.7, sun: 0x9fb4ff, sky: .55, dust: [0xd8ff70, 90, 0.35, 3] }], shops: [[-8, 11, 62], [-31, 4, 37], 60, 60], rook: [[14, 9, 58], [31, 4, 37], 60, 60], fen: [[14, 9, -4], [26, 4, -27], 60, 60], thornback: [[52, 10, -100], [36, 4, -125], 62, 80], cinderwing: [[-108, 13, -293], [-132, 5, -321], 62, 80, { air: 0x96523f, far: 230, power: 2.6, sun: 0xffa070, angle: [120, 70, 90], sky: .7, dust: [0xff7a20, 320, 0.4, 3] }], king: [[42, 9, -308], [28, 6, -335], 62, 80, { air: 0x5c4a86, far: 210, power: 1.6, sun: 0xc0b0ff, sky: .8, dust: [0x70ffe0, 110, 0.7, 2] }], podium: [[4, 15, 66], [4, 7, 8], 62, 90, { dust: [0xfff0b0, 60, 0.3, 1.5] }], overview: [[0, 330, 330], [0, 0, -90], 50, 330], plot: [[-30, 16, 48], [-30, 4, 85], 70, 60, { air: 0xf0b890, far: 700, power: 4, sun: 0xffb870, angle: [150, 60, 60], sky: .7 }], blossom: [[-92, 14, -58], [-125, 5, -115], 65, 110, { air: 0xf2cfe0, far: 420, dust: [0xff9ec8, 300, 0.7] }], marsh: [[122, 13, -56], [168, 0, -110], 65, 110, { air: 0x8fa39f, far: 230, power: 1.4, sky: 1.1, dust: [0xc8dce8, 700, 0.22] }], frost: [[-72, 16, -160], [-150, 4, -225], 65, 110, { air: 0xcfdff2, far: 260, power: 3, dust: [0xffffff, 600, 0.5] }], canyon: [[95, 22, -150], [130, 5, -225], 65, 110, { air: 0xd9b0d8, far: 420, dust: [0x9ee8ff, 160, 0.5, 2] }], ember: [[-20, 16, -288], [-110, 5, -335], 65, 110, { air: 0x96523f, far: 230, power: 2.6, sun: 0xffa070, angle: [120, 70, 90], sky: .7, dust: [0xff7a20, 320, 0.4, 3] }], moor: [[22, 14, -292], [110, 5, -330], 65, 110, { air: 0x5c4a86, far: 210, power: 1.6, sun: 0xc0b0ff, sky: .8, dust: [0x70ffe0, 110, 0.7, 2] }], hollow: [[0, 12, -118], [0, 8, -185], 65, 110, { air: 0x6d7f76, far: 220, power: 2.2, sky: .7, dust: [0xd8ff70, 60, 0.4, 2] }], horizon: [[0, 9, 40], [40, 22, -300], 70, 200] },
  lineup: { beastsA: [[27, 5, -17], [27, 3, 0], 60, 40], beastsB: [[0, 5, -17], [0, 3, 0], 60, 40], beastsC: [[-27, 5, -17], [-27, 3, 0], 60, 40] },
}
const browser = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] })
const page = await browser.newPage({ viewport: { width: 1280, height: 720 } })
page.on('pageerror', e => console.log('ERR', e.message))
await page.setContent('<body></body>'); await page.addScriptTag({ content: built })
for (const set in VIEWS) {
  if (!data[set]) continue
  await page.evaluate(p => window.build(p), data[set])
  if (set === 'map' && data.ground) await page.evaluate(g => window.addGround(g), data.ground)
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
await browser.close()
