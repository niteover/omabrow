import QtQuick
import Quickshell

// Live activities pushed by scripts: a build, a download, a backup, an AI
// agent working. Anything can start, update and end one over IPC:
//
//   omarchy-shell dynamic-island activity build '{"title":"Building","progress":0.4}'
//   omarchy-shell dynamic-island endActivity build
//
// The most recently updated one is shown.
Item {
  id: activities

  property var island: null
  property var items: Object.create(null)

  readonly property var current: {
    var best = null
    for (var id in items)
      if (!best || items[id].updated > best.updated) best = items[id]
    return best
  }
  readonly property bool hasExpiry: Object.keys(items).some(function(id) { return items[id].expires > 0 })

  // Fields: title, subtitle, icon (Nerd Font glyph), progress (0..1, or
  // omit for none), value (short text like "3/10"), color (accent, green,
  // orange, red, or #hex), ttl (seconds until it ends on its own).
  function update(id, payload) {
    var key = String(id || "").trim()
    if (!key) return "missing id"
    var p = payload || {}
    var prev = items[key] || {}
    var next = Object.create(null)
    for (var k in items) next[k] = items[k]
    var progress = p.progress === null ? -1 : Number(p.progress)
    var ttl = Number(p.ttl) * 1000
    next[key] = {
      id: key,
      title: p.title !== undefined ? String(p.title) : (prev.title || key),
      subtitle: p.subtitle !== undefined ? String(p.subtitle) : (prev.subtitle || ""),
      icon: p.icon !== undefined ? String(p.icon) : (prev.icon || "󰄬"),
      image: p.image !== undefined ? String(p.image) : (prev.image || ""),
      progress: p.progress === undefined ? (prev.progress === undefined ? -1 : prev.progress)
        : isFinite(progress) && progress >= 0 ? Math.min(1, progress) : -1,
      value: p.value !== undefined ? String(p.value) : (prev.value || ""),
      color: p.color !== undefined ? String(p.color) : (prev.color || ""),
      expires: p.ttl === undefined ? (prev.expires || 0) : isFinite(ttl) && ttl > 0 ? Date.now() + ttl : 0,
      updated: Date.now()
    }
    items = next
    return "ok"
  }

  function end(id, message) {
    var key = String(id || "")
    if (!items[key]) return "none"
    var ended = items[key]
    var next = Object.create(null)
    for (var k in items) if (k !== key) next[k] = items[k]
    items = next
    if (message && island)
      island.toast({ title: ended.title, body: String(message), icon: ended.icon, color: ended.color || "green", duration: 4000 })
    return "ok"
  }

  function list() {
    var out = []
    for (var id in items) out.push(items[id])
    return out
  }

  // Drop activities whose ttl ran out, so a crashed script can't leave one
  // stuck in the island forever.
  Timer {
    interval: 5000
    repeat: true
    running: activities.hasExpiry
    onTriggered: {
      var now = Date.now()
      Object.keys(activities.items).forEach(function(id) {
        var e = activities.items[id].expires
        if (e > 0 && e <= now) activities.end(id, "")
      })
    }
  }
}
