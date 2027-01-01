// node tools/make_icons.mjs <fluent-emoji icons.json> <outdir>: one picture per icon, with a dark sticker
// edge. Art: Microsoft Fluent Emoji (MIT licence), coin, paw and jump arrow our own. Upload them with
// upload_meshes.py into tools/icon_ids.json, then run tools/pack_icons.py.
import { createRequire } from 'node:module'; import fs from 'node:fs'
const { chromium } = createRequire('/tmp/pv/x.js')('playwright')
const NAMES = 'COIN PAW crown crossed-swords handshake glowing-star red-heart dashing-away collision high-voltage fire herb cyclone new-moon four-leaf-clover dagger shield crystal-ball ghost person-climbing locked wrapped-gift thumbs-up egg crescent-moon sun trophy bullseye flexed-biceps scroll skull house sparkles gem-stone check-mark-button warning person-running running-shoe JUMP world-map camping'.split(' ')
const set = JSON.parse(fs.readFileSync(process.argv[2])), C = 256
const paw = f => `<g fill="${f}"><path d="M16 15.5c-4 0-8 4.6-8 8.300 0 2.700 2 4 4.200 3.800 1.500-.1 2.500-.7 3.800-.7s2.300.6 3.800.7c2.200.2 4.200-1.100 4.200-3.800 0-3.700-4-8.300-8-8.300z"/><ellipse cx="6.300" cy="14.500" rx="2.900" ry="3.900" transform="rotate(-24 6.300 14.500)"/><ellipse cx="25.700" cy="14.500" rx="2.900" ry="3.900" transform="rotate(24 25.700 14.500)"/><ellipse cx="12" cy="8" rx="3" ry="4.300" transform="rotate(-8 12 8)"/><ellipse cx="20" cy="8" rx="3" ry="4.300" transform="rotate(8 20 8)"/></g>`
const own = {
  JUMP: `<defs><linearGradient id="jp" x1="0" y1="0" x2="0" y2="1"><stop stop-color="#ffffff"/><stop offset=".55" stop-color="#d9f3ff"/><stop offset="1" stop-color="#7cc4ff"/></linearGradient></defs><g fill="url(#jp)"><path d="M16 2.500 28 15.500a1.600 1.600 0 0 1-1.200 2.700H21.500v3.300a1.500 1.500 0 0 1-1.500 1.500h-8a1.500 1.500 0 0 1-1.500-1.500v-3.300H5.200A1.600 1.600 0 0 1 4 15.500z"/><rect x="9.500" y="25.500" width="13" height="3.600" rx="1.800"/></g>`,
  PAW: `<defs><linearGradient id="pw" x1="0" y1="0" x2="0" y2="1" gradientUnits="objectBoundingBox"><stop stop-color="#ffe9b0"/><stop offset=".5" stop-color="#ffb648"/><stop offset="1" stop-color="#e8742a"/></linearGradient></defs>${paw('url(#pw)')}`,
  COIN: `<defs><linearGradient id="cn" x1="0" y1="0" x2="1" y2="1"><stop stop-color="#fff0a0"/><stop offset=".5" stop-color="#ffc62e"/><stop offset="1" stop-color="#f08a12"/></linearGradient></defs><circle cx="16" cy="16" r="14.500" fill="url(#cn)"/><circle cx="16" cy="16" r="11.300" fill="#f0a01c"/><circle cx="16" cy="16.700" r="10.700" fill="#ffd54a"/><g transform="translate(6.400 6.800) scale(.6)">${paw('#d57a10')}</g><path d="M6 11a11.500 11.500 0 0 1 9-6.500" stroke="#fff" stroke-width="1.700" stroke-linecap="round" fill="none" opacity=".85"/>` }
const svg = n => { if (own[n]) return `<svg viewBox="0 0 32 32" width="${C - 40}" height="${C - 40}">${own[n]}</svg>`
  let i = set.icons[n], a = set.aliases?.[n]; if (!i && a) i = set.icons[a.parent]; if (!i) throw n
  const id = 'i' + n.replace(/-/g, ''), body = i.body.replace(/id="([^"]+)"/g, `id="${id}$1"`).replace(/url\(#([^)]+)\)/g, `url(#${id}$1)`).replace(/href="#([^"]+)"/g, `href="#${id}$1"`)
  return `<svg viewBox="0 0 ${i.width || 32} ${i.height || 32}" width="${C - 40}" height="${C - 40}">${body}</svg>` }
const edge = [...Array(16)].map((_, k) => `drop-shadow(${(Math.cos(k * Math.PI / 8) * 2.2).toFixed(2)}px ${(Math.sin(k * Math.PI / 8) * 2.2).toFixed(2)}px 0 #1a1433)`)
const b = await chromium.launch(), p = await b.newPage({ viewport: { width: C, height: C } })
for (const n of NAMES) {
  await p.setContent(`<style>body{margin:0}div{width:${C}px;height:${C}px;display:grid;place-items:center;filter:${edge.filter((_, k) => k % 4 === 0).join(' ')} drop-shadow(0 4px 0 #1a1433)}</style><div>${svg(n)}</div>`)
  await p.screenshot({ path: `${process.argv[3]}/Icon_${n.toLowerCase().replace(/-/g, '_')}.png`, omitBackground: true })
}
await b.close()
