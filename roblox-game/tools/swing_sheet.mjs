// node tools/swing_sheet.mjs <frames.json> <glb folder> <out.png> [view angle]: a sheet of every swing, frame by frame.
// Run from a folder where `three`, `esbuild` and `playwright` resolve.
import { createRequire } from 'node:module'
import fs from 'node:fs'
import path from 'node:path'
const require = createRequire(path.join(process.cwd(), 'x.js'))
const { chromium } = require('playwright')
const [json, glbs, out, view = '-0.7'] = process.argv.slice(2)
const app = `
import * as THREE from 'three'
import { GLTFLoader } from 'three/examples/jsm/loaders/GLTFLoader.js'
window.draw = async (rows, files, view) => {
  const W = 190, H = 210, n = rows[0].frames.length
  const r = new THREE.WebGLRenderer({ antialias: true, preserveDrawingBuffer: true }); r.setSize(W * n, H * rows.length); document.body.style.margin = 0; document.body.append(r.domElement)
  r.setScissorTest(true)
  const mat = c => { const m = new THREE.Matrix4(); m.set(c[3], c[4], c[5], c[0], c[6], c[7], c[8], c[1], c[9], c[10], c[11], c[2], 0, 0, 0, 1); return m }
  const loaded = {}
  for (const id in files) loaded[id] = (await new GLTFLoader().parseAsync(Uint8Array.from(atob(files[id]), c => c.charCodeAt(0)).buffer, '')).scene
  const color = { Head: 0xf0c08a, Hand: 0xf0c08a, Lower: 0xf0c08a, Torso: 0x3568c8, UpperArm: 0x3568c8, Leg: 0x2c3550, Foot: 0x222222 }
  rows.forEach((row, y) => {
    const tips = []
    row.frames.forEach((f, x) => {
      const s = new THREE.Scene(); s.background = new THREE.Color(f.x >= row.from && f.x <= row.to ? 0xffe2c8 : 0xe4ebf2)
      s.add(new THREE.HemisphereLight(0xffffff, 0x777788, 2)); const sun = new THREE.DirectionalLight(0xffffff, 2); sun.position.set(-3, 6, -5); s.add(sun)
      for (const p of f.parts) {
        const k = /Torso/.test(p.name) ? 'Torso' : Object.keys(color).find(k => p.name.includes(k) && !(k == 'Lower' && /Leg/.test(p.name)))
        const m = new THREE.Mesh(new THREE.BoxGeometry(...p.size.map(v => v * 0.94)), new THREE.MeshStandardMaterial({ color: color[k] })); m.applyMatrix4(mat(p.cf)); s.add(m)
        if (p.name == 'Head') for (const e of [-0.25, 0.25]) { const q = new THREE.Mesh(new THREE.BoxGeometry(0.14, 0.26, 0.06), new THREE.MeshBasicMaterial({ color: 0 })); q.position.set(e, 0.08, -0.56); m.add(q) }
      }
      const w = new THREE.Group(); w.add(loaded[row.id].clone()); w.applyMatrix4(mat(f.weapon)); s.add(w)
      const tip = new THREE.Vector3(0, 3.4, 0).applyMatrix4(mat(f.weapon)); tips.push(tip)
      for (const t of tips) { const d = new THREE.Mesh(new THREE.SphereGeometry(0.07), new THREE.MeshBasicMaterial({ color: 0xff3300 })); d.position.copy(t); s.add(d) }
      const g = new THREE.GridHelper(8, 8, 0x8899aa, 0xbbc6d2); g.position.y = -3.19; s.add(g)
      const c = new THREE.PerspectiveCamera(36, W / H, 0.1, 100); c.position.set(Math.sin(view) * 13, 3, -Math.cos(view) * 13); c.lookAt(0, 0, -0.6)
      r.setViewport(x * W, (rows.length - 1 - y) * H, W, H); r.setScissor(x * W, (rows.length - 1 - y) * H, W, H); r.render(s, c)
    })
  })
}`
const js = require('esbuild').buildSync({ stdin: { contents: app, resolveDir: process.cwd() }, bundle: true, write: false }).outputFiles[0].text
const rows = JSON.parse(fs.readFileSync(json)), files = {}
for (const r of rows) files[r.id] = fs.readFileSync(path.join(glbs, r.id + '.glb')).toString('base64')
const b = await chromium.launch({ args: ['--use-gl=swiftshader', '--enable-unsafe-swiftshader'] })
const p = await b.newPage({ viewport: { width: 190 * rows[0].frames.length, height: 210 * rows.length } })
p.on('pageerror', e => console.log(e.message))
await p.setContent('<body></body>'); await p.addScriptTag({ content: js })
await p.evaluate(([a, f, v]) => window.draw(a, f, v), [rows, files, +view])
await p.screenshot({ path: out }); await b.close()
