// node Meminfo.test.js
var reading = require("./Meminfo.js").reading

var failed = 0
function assert(cond, message) {
  if (cond) return
  failed++
  console.error("FAIL " + message)
}

function numbersOnly(value) {
  if (!value || typeof value !== "object") return false
  var keys = Object.keys(value)
  for (var i = 0; i < keys.length; i++) {
    if (typeof value[keys[i]] !== "number" || !isFinite(value[keys[i]])) return false
  }
  return keys.length > 0
}

var sample = [
  "MemTotal:       16384000 kB",
  "MemFree:         2000000 kB",
  "MemAvailable:    8000000 kB",
  "Buffers:          200000 kB",
  "Cached:          4000000 kB",
  "SwapTotal:       8000000 kB",
  "SwapFree:        7500000 kB",
  "Bogus: <img src=\"https://example.invalid/tracker\">",
  "MemTotal: <img src=\"https://example.invalid/tracker\"> kB",
  "MemAvailable:    8000000 kB <img src=\"https://example.invalid/tracker\">"
].join("\n")

var parsed = reading(sample)
assert(parsed !== null, "sample parses")
assert(numbersOnly(parsed), "sample is numbers only")
assert(parsed.totalKib === 16384000, "total")
assert(parsed.availableKib === 8000000, "available ignores the markup line")
assert(parsed.usedKib === 8384000, "used is total minus available")
assert(parsed.percent === 51, "percent rounds")
assert(parsed.swapTotalKib === 8000000, "swap total")
assert(parsed.swapUsedKib === 500000, "swap used")

var fallback = reading([
  "MemTotal:       1000000 kB",
  "MemFree:         100000 kB",
  "Buffers:          50000 kB",
  "Cached:          250000 kB"
].join("\n"))
assert(fallback.usedKib === 600000, "without MemAvailable, used is total minus free, buffers and cache")
assert(fallback.percent === 60, "fallback percent")
assert(fallback.swapUsedKib === 0, "missing swap is zero")

assert(reading("") === null, "empty")
assert(reading("<img src=\"https://example.invalid/tracker\">") === null, "markup alone")
assert(reading("MemTotal: 0 kB\nMemAvailable: 0 kB") === null, "zero total")
assert(reading("MemTotal: 1000000000001 kB") === null, "absurd total is rejected")

var clamped = reading("MemTotal: 1000 kB\nMemAvailable: 5000 kB\nSwapTotal: 100 kB\nSwapFree: 999 kB")
assert(clamped.usedKib === 0 && clamped.percent === 0, "available above total clamps used to zero")
assert(clamped.swapUsedKib === 0, "swap free above total clamps")

var poisoned = reading("MemTotal: 2000 kB\nMemAvailable: 500 kB\nName: <b>bold</b>")
assert(poisoned.percent === 75, "markup on another line does not change the percent")
assert(JSON.stringify(poisoned).indexOf("<") === -1, "no markup survives in the result")

if (failed === 0) console.log("ok")
else {
  console.error(failed + " failed")
  process.exit(1)
}
