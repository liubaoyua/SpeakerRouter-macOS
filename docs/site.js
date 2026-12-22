const $ = selector => document.querySelector(selector)
const theme = $('#theme')
const menu = $('#menu')

function setTheme(dark) {
  document.documentElement.classList.toggle('dark', dark)
  theme.setAttribute('aria-label', dark ? '切换浅色外观' : '切换深色外观')
}
const appearance = matchMedia('(prefers-color-scheme: dark)')
setTheme(appearance.matches)
appearance.onchange = event => setTheme(event.matches)
theme.onclick = () => setTheme(!document.documentElement.classList.contains('dark'))

function setMenu(open) {
  menu.setAttribute('aria-expanded', open)
  $('#nav').classList.toggle('open', open)
}
menu.onclick = event => {
  const open = menu.getAttribute('aria-expanded') !== 'true'
  setMenu(open)
  if (open && event.detail === 0) $('#nav a').focus()
}
document.addEventListener('click', event => {
  if (!menu.contains(event.target)) setMenu(false)
})
document.addEventListener('keydown', event => {
  if (event.key === 'Escape' && $('#nav').classList.contains('open')) {
    setMenu(false)
    menu.focus()
  }
})

// Interpolate between Bézier curves to give the page and the meter the
// same fine strands as the native panel. Only the meter moves on input.
function strands(count, path) {
  return Array.from({ length: count }, (_, i) =>
    `<path d="${path(i / (count - 1))}"/>`
  ).join('')
}
$('.wave').innerHTML = strands(48, t =>
  `M-20 ${375 + 100*t} C225 ${430 + 285*t} 350 ${650 - 320*t} 674 ${392 + 85*t}
   S1060 ${-120 + 570*t} 1460 ${210 + 115*t}`
) + strands(34, t =>
  `M-20 ${500 - 50*t} C290 ${350 + 300*t} 470 ${630 - 120*t} 774 ${415 - 45*t}
   S1150 ${545 - 380*t} 1460 ${150 + 320*t}`
)
const ribbon = strands(18, t => {
  const y = 36 + 11 * Math.sin(4 * t)
  const slope = 17 - 45 * t
  return `M0 38 C44 ${3 + t*40} 64 ${y - slope} 96 ${y} S149 ${5 - t*8} 184 ${12 + t*35}`
})
document.querySelectorAll('.ribbon').forEach(svg => { svg.innerHTML = ribbon })

// All controls operate on sample data only. Keep each device's level
// independent from the per-app gains, including while muted.
const devices = [
  { name: 'HDMI 显示器', icon: 'monitor', type: 'HDMI', level: 64 },
  { name: 'AirPods Pro', icon: 'buds', type: '蓝牙', level: 42 },
  { name: 'MacBook Pro 扬声器', icon: 'laptop', type: '内建', level: 52 }
]
const apps = [
  { name: '音乐', icon: 'music', level: 125 },
  { name: 'Safari', icon: 'safari', level: 65 },
  { name: 'IINA', icon: 'iina', level: 100, muted: true }
]
const master = $('.master')
const keys = document.querySelectorAll('.keys button')
const meter = $('.current .ribbon')
let current
let meterPulse

function paintVolume(row, item) {
  const input = row.querySelector('input')
  input.value = item.volume
  input.style.setProperty('--fill', item.volume / input.max * 100 + '%')
  const label = item.volume + '%'
  input.setAttribute('aria-valuetext', item.silent ? '已静音，' + label : label)
  row.querySelector('output').textContent = label
  row.classList.toggle('silent', item.silent)
  row.querySelector('button').setAttribute('aria-pressed', item.silent)
  row.querySelector('button use').setAttribute('href', item.silent ? '#muted' : '#sound')
  if (row === master) {
    keys[0].setAttribute('aria-pressed', item.silent)
    const scale = item.silent ? 0.04 : 0.04 + item.volume * 0.015
    meter.style.transform = `scaleY(${scale})`
    if (!matchMedia('(prefers-reduced-motion: reduce)').matches) {
      meterPulse?.cancel()
      meterPulse = meter.animate([
        { transform: `scaleY(${scale * 1.35})` },
        { transform: `scaleY(${scale})` }
      ], { duration: 330, easing: 'ease-out' })
    }
  }
}

function connectVolume(row, item) {
  row.querySelector('input').oninput = event => {
    item.volume = event.target.valueAsNumber
    if (row === master) item.silent = false
    paintVolume(row, item)
  }
  row.querySelector('button').onclick = () => {
    item.silent = !item.silent
    paintVolume(row, item)
  }
  paintVolume(row, item)
}

function selectDevice(device, automatic = false) {
  current = device
  const direct = device.icon !== 'monitor'
  $('#route').textContent = direct ? '原生直通 · 48 kHz' : '中转 · 48 kHz'
  $('#apps').hidden = direct
  $('#direct-note').hidden = !direct
  $('.current .ribbon').style.visibility = direct ? 'hidden' : 'visible'
  $('#mode').textContent = automatic ? '自动路由' : '手动锁定'
  $('#auto').hidden = automatic
  $('#output').textContent = device.name
  $('.disc use').setAttribute('href', '#' + device.icon)
  devices.forEach(item => {
    item.row.setAttribute('aria-pressed', item === device)
    item.row.querySelector('svg:last-child use').setAttribute('href', automatic ? '#check' : '#lock')
  })
  connectVolume(master, device)
}

for (const device of devices) {
  const row = document.createElement('button')
  row.innerHTML = `<svg><use href="#${device.icon}"/></svg>${device.name}<span>${device.type}</span><svg><use href="#check"/></svg>`
  row.onclick = () => selectDevice(device)
  $('#devices').append(row)
  device.row = row
}
for (const app of apps) {
  const row = document.createElement('div')
  row.className = 'app'
  row.innerHTML = `
    <i class="app-icon ${app.icon}"></i>${app.name}
    <input type="range" aria-label="${app.name} 音量" max="200">
    <output></output>
    <button aria-label="${app.name} 静音"><svg><use href="#sound"/></svg></button>
    <button aria-label="${app.name} 恢复默认音量" title="恢复默认音量"><svg><use href="#reset"/></svg></button>`
  row.lastElementChild.onclick = () => {
    app.volume = 100
    app.silent = false
    paintVolume(row, app)
  }
  $('#apps').append(row)
  app.row = row
}

$('#auto').onclick = () => selectDevice(devices[0], true)
keys[0].onclick = () => master.querySelector('button').click()
function stepVolume(delta) {
  current.volume = Math.max(0, Math.min(100, current.volume + delta))
  current.silent = false
  paintVolume(master, current)
}
keys[1].onclick = () => stepVolume(-6)
keys[2].onclick = () => stepVolume(6)

function resetDemo() {
  for (const item of [...devices, ...apps]) {
    item.volume = item.level
    item.silent = Boolean(item.muted)
  }
  apps.forEach(app => connectVolume(app.row, app))
  selectDevice(devices[0], true)
}
$('#restart').onclick = resetDemo
resetDemo()

for (const button of document.querySelectorAll('.copy-command')) {
  let copyTimer
  button.onclick = async () => {
    const label = button.querySelector('span')
    const code = button.closest('.terminal').querySelector('code')
    try {
      await navigator.clipboard.writeText(code.textContent)
      label.textContent = '已复制'
    } catch {
      const range = document.createRange()
      range.selectNodeContents(code)
      getSelection().removeAllRanges()
      getSelection().addRange(range)
      label.textContent = '已选中，请手动复制'
    }
    clearTimeout(copyTimer)
    copyTimer = setTimeout(() => { label.textContent = '复制命令' }, 2400)
  }
}

// Keep the static links usable without JavaScript or when GitHub rate-limits
// anonymous requests. Switch all download and verification links together.
async function latestRelease() {
  const repository = 'liubaoyua/SpeakerRouter-macOS'
  const response = await fetch(`https://api.github.com/repos/${repository}/releases/latest`, {
    credentials: 'omit', referrerPolicy: 'no-referrer'
  })
  if (!response.ok) return
  const { tag_name: tag, assets } = await response.json()
  if (!/^v\d+\.\d+\.\d+$/.test(tag)) return
  const name = `SpeakerRouter-${tag.slice(1)}.dmg`
  const ready = file => assets.some(a => a.name === file && a.state === 'uploaded' && a.size > 0)
  if (!ready(name) || !ready(name + '.sha256')) return
  const releases = `https://github.com/${repository}/releases`
  const url = `${releases}/download/${tag}/${name}`
  document.querySelectorAll('[data-dmg]').forEach(a => { a.href = url })
  document.querySelectorAll('[data-release]').forEach(a => { a.href = `${releases}/tag/${tag}` })
  $('small [data-release]').textContent = tag
  $('#sha').href = url + '.sha256'
  $('#verify-command').textContent = `cd ~/Downloads && shasum -a 256 -c ${name}.sha256`
}

if (location.protocol === 'https:') latestRelease().catch(() => {})
