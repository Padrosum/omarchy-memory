// Parse /proc/meminfo into memory figures, in KiB.
//
// The file is untrusted input: a line that is not "Key: <digits> kB" for a
// known key is dropped, and the result contains only numbers. Nothing read
// from the file is ever shown as text. Unit tests live in Meminfo.test.js.

var KEYS = {
  MemTotal: true,
  MemAvailable: true,
  MemFree: true,
  Buffers: true,
  Cached: true,
  SwapTotal: true,
  SwapFree: true
}

// A million terabytes. Anything larger is not a memory figure.
var MAX_KIB = 1000000000000

function reading(text) {
  var raw = String(text || "")
  if (raw.length > 20000) raw = raw.slice(0, 20000)
  var lines = raw.split("\n")
  var values = {}
  var sawTotal = false

  for (var i = 0; i < lines.length && i < 80; i++) {
    var line = lines[i]
    if (line.length === 0 || line.length > 80) continue
    var match = /^([A-Za-z]+):\s+(\d+)\s+kB$/.exec(line)
    if (!match || !KEYS[match[1]]) continue
    var kib = Number(match[2])
    if (!isFinite(kib) || kib < 0 || kib > MAX_KIB) continue
    values[match[1]] = kib
    if (match[1] === "MemTotal") sawTotal = true
  }

  if (!sawTotal || values.MemTotal <= 0) return null

  var total = values.MemTotal
  var available = values.MemAvailable
  if (available === undefined) {
    available = (values.MemFree || 0) + (values.Buffers || 0) + (values.Cached || 0)
  }
  if (available < 0) available = 0
  if (available > total) available = total

  var swapTotal = values.SwapTotal || 0
  var swapFree = values.SwapFree
  if (swapFree === undefined || swapFree > swapTotal) swapFree = swapTotal
  if (swapFree < 0) swapFree = 0

  var used = total - available
  var percent = Math.round(used * 100 / total)
  if (percent < 0) percent = 0
  if (percent > 100) percent = 100

  return {
    totalKib: total,
    usedKib: used,
    availableKib: available,
    swapTotalKib: swapTotal,
    swapUsedKib: swapTotal - swapFree,
    percent: percent
  }
}

if (typeof module !== "undefined") {
  module.exports = { reading: reading }
}
