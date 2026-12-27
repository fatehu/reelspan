import { scan } from '../_build/js/release/build/bridge/bridge.js'

const $ = id => document.getElementById(id)
const kinds = { good: '合格', missing: '缺失', small: '过小', held: '待核对' }
const labels = {
  InvalidField: '帧编号无效', Padding: '补零不符', Outside: '范围之外', OffStep: '步长不符',
  DuplicateOf: '重复项，首次出现于第', UnknownSize: '大小未知', TooSmall: '文件过小'
}
const fmt = r => r.first === r.last ? String(r.first) :
  r.first + '..' + r.last + (r.step === 1 ? '' : 'x' + r.step)
const node = (name, text) => {
  const e = document.createElement(name)
  if (text !== undefined) e.textContent = text
  return e
}
const decimal = n => Number(n).toLocaleString('en-US')
const pageLimit = 5
let last
function preset(large) {
  const files = []
  if (large) {
    $('pattern').value = 'orbit.%d.exr'
    $('frames').value = '-2147483648..2147483647'
    $('size').value = 256
    $('min').value = 0
    files.push({ path: 'orbit.-3.exr' }, { path: 'orbit.0.exr' })
  } else {
    $('pattern').value = 'shot.####.exr'
    $('frames').value = '1001..1048'
    $('size').value = 4
    $('min').value = 1024
    for (let i = 1001; i <= 1048; i++) {
      if ([1006, 1007, 1008, 1018, 1032, 1033, 1034, 1035, 1036].includes(i)) continue
      const file = { path: 'shot.' + i + '.exr' }
      if (i !== 1026) file.bytes = [1019, 1043].includes(i) ? '340' : '582014'
      files.push(file)
      if (i === 1041) files.push(file)
    }
    files.push({ path: 'shot.0059.exr', bytes: '42000' }, { path: 'notes.txt', bytes: '192' })
  }
  $('manifest').value = JSON.stringify(files, null, 2)
  $('input').querySelector('details').open = false
  run(0)
}
function accept(list) {
  const files = Array.from(list, file => ({ path: file.name, bytes: String(file.size) }))
  if (!files.length) return
  $('manifest').value = JSON.stringify(files, null, 2)
  run(0)
}
function dirty() {
  last = null
  $('output').hidden = true
  $('error').hidden = true
  $('fileCount').textContent = '设置已变更，请重新检查'
}
function run(offset) {
  dirty()
  const fields = {
    pattern: $('pattern').value, frames: $('frames').value,
    min_bytes: $('min').value, job_size: Number($('size').value),
    offset: String(offset), limit: pageLimit
  }
  const text = JSON.stringify(fields).slice(0, -1) + ',"files":' + $('manifest').value + '}'
  const result = JSON.parse(scan(text))
  if (result.error) {
    $('error').textContent = '未生成结果 · ' + result.error
    $('error').hidden = false
    $('fileCount').textContent = '请检查范围、模板和清单'
    return
  }
  $('fileCount').textContent = decimal(JSON.parse(text).files.length) + ' 条记录 · 选择后替换当前清单'
  last = { ...fields, ...result }
  render()
  $('output').hidden = false
}
function render() {
  const { audit: a, ready, work } = last
  const grid = a.expected
  const total = (grid.last - grid.first) / grid.step + 1
  $('state').textContent = ready ? '已全部合格' : '需补 ' + decimal(a.retry.count) + ' 帧'
  if (+a.held.count) $('state').textContent += ' · 另核对 ' + decimal(a.held.count) + ' 帧'
  $('state').className = ready ? 'ready' : ''
  $('stats').replaceChildren()
  $('stats').classList.toggle('long', total >= 1000000)
  $('runs').replaceChildren()
  const parts = []
  for (const [key, title] of Object.entries(kinds)) {
    const stat = node('div')
    stat.className = 'stat'
    const chip = node('i')
    chip.style.background = 'var(--' + key + ')'
    stat.append(chip, title, node('strong', decimal(a[key].count)))
    $('stats').append(stat)
    for (const r of a[key].runs) parts.push({ ...r, key })
    if (key !== 'good' && +a[key].count) {
      const row = node('div')
      row.className = 'run'
      row.append(node('span', title), node('code', a[key].runs.map(fmt).join(', ')))
      $('runs').append(row)
    }
  }
  $('runs').hidden = ready
  $('track').replaceChildren()
  $('track').classList.toggle('continuous', total > 90)
  parts.sort((x, y) => x.first - y.first)
  for (const part of parts) {
    const span = (part.last - part.first) / grid.step + 1
    const n = total > 90 ? 1 : span
    for (let i = 0; i < n; i++) {
      const mark = node('div')
      mark.style.flex = String(span / n) + ' 1 0px'
      mark.style.background = 'var(--' + part.key + ')'
      mark.title = kinds[part.key] + ' · ' + (total > 90 ? fmt(part) : part.first + i * grid.step)
      $('track').append(mark)
    }
  }
  $('first').textContent = grid.first
  $('last').textContent = grid.last
  $('total').textContent = decimal(total) + ' 帧 · 步长 ' + grid.step
  $('jobsTitle').textContent = '补帧计划 · ' + decimal(work.total) + ' 批'
  $('reason').textContent = '仅包含缺失和过小的帧。待核对项不会进入补帧清单。'
  $('jobs').replaceChildren()
  work.jobs.forEach((job, i) => {
    const row = node('tr')
    const size = (job.last - job.first) / job.step + 1
    for (const v of ['#' + (+work.offset + i + 1), fmt(job), job.step, size]) row.append(node('td', v))
    $('jobs').append(row)
  })
  $('page').textContent = +work.total ? '第 ' + decimal(+work.offset + 1) + ' – ' +
    decimal(+work.offset + work.jobs.length) + ' 批' : '无需补帧'
  $('prev').disabled = +work.offset === 0
  $('next').disabled = work.next === undefined
  $('issueTitle').textContent = '文件诊断 · ' + a.issues.length + ' 条记录，另忽略 ' + a.ignored + ' 个无关文件'
  $('issues').replaceChildren()
  for (const issue of a.issues) {
    const [kind, val] = Array.isArray(issue.problem) ? issue.problem : [issue.problem]
    const ref = val === undefined ? '' : kind === 'DuplicateOf' ? ' ' + (val + 1) + ' 行' : ' ' + val
    $('issues').append(node('div', '第 ' + (issue.row + 1) + ' 行　' + issue.path + '　' + labels[kind] + ref))
  }
}
$('input').onsubmit = e => { e.preventDefault(); run(0) }
$('input').oninput = e => { if (e.target !== $('files')) dirty() }
$('files').onchange = e => { accept(e.target.files); e.target.value = '' }
$('drop').onclick = () => $('files').click()
for (const type of ['dragover', 'drop']) document.addEventListener(type, e => e.preventDefault())
$('drop').ondragover = () => $('drop').classList.add('over')
$('drop').ondragleave = () => $('drop').classList.remove('over')
$('drop').ondrop = e => {
  $('drop').classList.remove('over')
  accept(e.dataTransfer.files)
}
$('example').onclick = () => preset(false)
$('large').onclick = () => preset(true)
$('prev').onclick = () => run(+last.work.offset - pageLimit)
$('next').onclick = () => run(+last.work.next)
$('save').onclick = () => {
  const { pattern, frames, min_bytes, job_size, work } = last
  const data = JSON.stringify({ pattern, frames, min_bytes, job_size, work }, null, 2)
  const a = document.createElement('a')
  a.href = URL.createObjectURL(new Blob([data], { type: 'application/json' }))
  a.download = 'reelspan-jobs-' + work.offset + '.json'
  a.click()
  setTimeout(() => URL.revokeObjectURL(a.href), 1000)
}
preset(false)
