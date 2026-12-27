import assert from 'node:assert/strict'
import { readFileSync } from 'node:fs'

const text = file => readFileSync(file,'utf8').replaceAll('\r\n','\n')
const doc = text('README.md')
const sample = text('quickstart_test.mbt').replace(/^\/\/\/\|\n/, '').trim()
assert.ok(doc.includes(sample), 'README example differs from the compiled test')
assert.ok(readFileSync('docs/preview.png').length > 0)
