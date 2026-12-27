// Bundle the actual release bridge and the small browser UI for file:// use.
// Run from the project root after moon build --target js --release.
import { readFileSync, writeFileSync } from 'node:fs'
import { createHash } from 'node:crypto'
import assert from 'node:assert/strict'

const name = 'reelspan'
const read = path => readFileSync(path, 'utf8')
const bridge = readFileSync('_build/js/release/build/bridge/bridge.js')
const url = 'data:text/javascript;base64,' + bridge.toString('base64')
const api = await import(url)
const result = JSON.parse(api.scan(api.example()))
assert.ok(!('error' in result), result.error)
const html = read('demo/index.html')
const css = read('demo/style.css')
const js = read('demo/app.mjs')
assert.ok(js.includes("'../_build/js/release/build/bridge/bridge.js'"))
assert.doesNotMatch(css, /<\/style/i)
assert.doesNotMatch(js, /<\/script/i)
const code = js.replace("'../_build/js/release/build/bridge/bridge.js'", () => JSON.stringify(url))
const page = html
  .replace('<link rel="stylesheet" href="style.css">', () => '<style>\n' + css + '\n</style>')
  .replace('<script type="module" src="app.mjs"></script>', () => '<script type="module">\n' + code + '\n</script>')
assert.ok(page.includes(url) && page.includes(css))
assert.doesNotMatch(page, /<script[^>]*\ssrc=|<link[^>]*\shref=/i)
const target = '_build/' + name + '.html'
writeFileSync(target, page)
console.log(target, Buffer.byteLength(page), 'bytes', createHash('sha256').update(page).digest('hex').slice(0, 12))
