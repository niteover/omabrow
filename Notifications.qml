import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import "IslandModel.js" as Model
import "words.js" as W

// The island's notification daemon.
//
// Only one process can own org.freedesktop.Notifications, so this runs only
// while Omarchy's own `omarchy.notifications` service is disabled (Island.qml
// arranges that). It answers the same `notifications` IPC target, so
// Omarchy's keybinds and scripts (dismiss, invoke, history, silencing) keep
// working, and it shares Omarchy's do-not-disturb state file.
//
// Life of a notification, iOS style:
//   banner  - it drops out of the island for a few seconds;
//   inbox   - if it was not clicked or closed, it waits in the inbox (a bell
//             with a count in the island) until opened or cleared;
//   gone    - clicking it jumps to the app, × clears it.
Item {
  id: service

  property var island: null
  // Held off until Omarchy's server has let go of the bus name.
  property bool active: false

  readonly property string home: Quickshell.env("HOME")
  readonly property string stateDir: home + "/.local/state/omarchy/omabrow"
  readonly property string settingsPath: home + "/.local/state/omarchy/notifications.json"
  readonly property string inboxPath: stateDir + "/inbox.json"
  readonly property int inboxLimit: 50

  // Newest first. Each entry is a plain snapshot plus `ref`, the live
  // Notification while its sender still holds it (for actions and updates).
  property var banners: []
  property var inbox: []
  readonly property var current: banners.length > 0 ? banners[0] : null
  readonly property int pending: Math.max(0, banners.length - 1)
  // Серия: всё, что прислал тот же отправитель, лежит под одной плашкой.
  readonly property var series: {
    if (!current) return []
    var who = Model.senderKey(current)
    return banners.filter(function(e) { return Model.senderKey(e) === who })
  }
  property bool doNotDisturb: false
  property int serial: 0
  property bool tearingDown: false

  Component.onDestruction: tearingDown = true

  // ---------------------------------------------------------------- server
  LazyLoader {
    active: service.active

    NotificationServer {
      keepOnReload: false
      imageSupported: true
      actionsSupported: true
      inlineReplySupported: true
      bodyMarkupSupported: true
      bodyHyperlinksSupported: false
      persistenceSupported: true

      onNotification: function(notification) { service.receive(notification) }
    }
  }

  function receive(n) {
    n.tracked = true
    var entry = snapshot(n)
    // A replacement uses the same live object. Connect once and find the
    // current snapshot on close, without retaining every previous body.
    var hadBanner = banners.some(function(e) { return e.ref === n })
    var hadInbox = inbox.some(function(e) { return e.ref === n })
    if (!hadBanner && !hadInbox) {
      n.closed.connect(function(reason) {
        if (service.tearingDown || reason !== NotificationCloseReason.CloseRequested) return
        var current = service.banners.concat(service.inbox).find(function(e) { return e.ref === n })
        if (current) service.remove(current.key, "")
      })
    }
    // Тому же человеку пришло ещё, пока ему пишут ответ: меняем текст на месте,
    // карточка и черновик остаются. Сменился отправитель, значит, ответ отменяется.
    var held = island && island.replying ? current : null
    if (held && held.ref === n && held.app === entry.app && held.summary === entry.summary && entry.actions.some(function(a) { return a.id === "inline-reply" })) {
      entry.key = held.key
      banners = banners.map(function(e) { return e.ref === n ? entry : e })
      return
    }
    if (hadBanner) banners = banners.filter(function(e) { return e.ref !== n })
    if (hadInbox) {
      inbox = inbox.filter(function(e) { return e.ref !== n })
      saveInbox()
    }

    if (doNotDisturb && !bypassesDnd(entry)) {
      // Silenced: no banner, straight to the inbox so nothing is missed.
      if (Model.isEphemeralApp(entry.app)) n.tracked = false
      else addToInbox(entry)
      return
    }
    if (island && island.fullscreen && !entry.critical) {
      // Кино или игра на весь экран: тихо в историю. Критические проходят.
      if (entry.app === "notify-send") n.tracked = false
      else addToInbox(entry)
      return
    }
    if (island && island.replying && !entry.critical) {
      // Человек пишет ответ: карточку из-под рук не выдёргиваем.
      if (entry.app !== "notify-send") addToInbox(entry)
      else n.tracked = false
      return
    }
    // Важное дождётся, пока допишут: встаёт сразу за карточкой с ответом.
    if (island && island.replying && banners.length > 0) banners = [banners[0], entry].concat(banners.slice(1))
    else banners = [entry].concat(banners)
    if (banners.length > inboxLimit) retireOne(banners[banners.length - 1].key)
  }

  function snapshot(n) {
    serial += 1
    var actions = []
    try {
      for (var i = 0; i < n.actions.length; i++) {
        var a = n.actions[i]
        if (a && a.identifier !== "default" && a.identifier !== "inline-reply" && a.text) actions.push({ id: a.identifier, text: a.text })
      }
      if (n.hasInlineReply) actions.push({ id: "inline-reply", text: W.t("reply") })
    } catch (e) {}
    return {
      key: serial,
      ref: n,
      app: String(n.appName || ""),
      appIcon: String(n.appIcon || ""),
      desktopEntry: String(n.desktopEntry || ""),
      summary: Model.plainText(n.summary),
      body: Model.plainText(n.body),
      image: String(n.image || ""),
      // Omarchy toasts can supply a glyph for the icon slot.
      glyph: Model.stringHint(n.hints, "omarchy-glyph"),
      critical: n.urgency === NotificationUrgency.Critical,
      low: n.urgency === NotificationUrgency.Low,
      timeout: Number(n.expireTimeout || 0),
      actions: actions.slice(0, 3),
      time: Date.now()
    }
  }

  // Demo / testing: a notification with no live sender.
  function inject(fields) {
    serial += 1
    banners = [{
      key: serial, ref: null, app: fields.app || "", appIcon: fields.appIcon || "", desktopEntry: fields.desktopEntry || "",
      summary: fields.summary || "", body: fields.body || "", image: fields.image || "",
      glyph: fields.glyph || "", critical: fields.critical === true, low: false,
      timeout: 0, actions: fields.actions || [], time: Date.now(), demo: true
    }].concat(banners)
  }

  // Убрать всё показанное для примера.
  function dropDemo() {
    var real = function(e) { return !e.demo }
    banners = banners.filter(real)
    inbox = inbox.filter(real)
  }

  // Последнее из истории снова на экран (IPC peek). Файл не трогаем: если
  // не откроют, запись вернётся на своё место.
  function replayLast() {
    if (inbox.length === 0) return false
    var entry = inbox[0]
    inbox = inbox.slice(1)
    entry.replay = true
    banners = [entry].concat(banners)
    return true
  }

  // Omarchy's rule: its own action toasts, and bare `notify-send` criticals.
  function bypassesDnd(entry) {
    return entry.app === "omarchy-action" || (entry.app === "notify-send" && entry.critical)
  }

  // How long a banner holds, iOS short. Critical ones stay until handled; a
  // sender's own longer timeout is honoured.
  function durationFor(entry) {
    if (!entry) return 0
    if (entry.replay) return 8000
    if (entry.critical) return 0
    var base = entry.low ? 4000 : 6000
    return Math.min(30000, Math.max(base, entry.timeout > 0 ? entry.timeout : 0))
  }

  function find(key) {
    for (var i = 0; i < banners.length; i++) if (banners[i].key === key) return banners[i]
    for (var j = 0; j < inbox.length; j++) if (inbox[j].key === key) return inbox[j]
    return null
  }

  // Take an entry out of the banners and the inbox. `close` is how the
  // sender is told: "dismiss" (user cleared it), "expire", or "" (silent).
  function remove(key, close) {
    var entry = find(key)
    if (!entry) return null
    banners = banners.filter(function(e) { return e.key !== key })
    var before = inbox.length
    inbox = inbox.filter(function(e) { return e.key !== key })
    if (inbox.length !== before || entry.replay) saveInbox()
    var ref = entry.ref
    entry.ref = null
    if (ref && close) {
      try {
        if (close === "dismiss") ref.dismiss()
        else ref.expire()
      } catch (e) {}
    }
    return entry
  }

  // A banner's time ran out without a click: into the inbox, unless it was
  // only feedback noise (Omarchy's "Theme changed" and friends).
  function retire(key) {
    seriesOf(key).forEach(retireOne)
  }

  // Плашка одна на серию, поэтому открыть, убрать или дождаться конца
  // показа значит сделать это со всей серией.
  function seriesOf(key) {
    if (!current || current.key !== key) return [key]
    return series.map(function(e) { return e.key })
  }

  function retireOne(key) {
    var entry = find(key)
    if (!entry) return
    entry.replay = false
    if (Model.isEphemeralApp(entry.app)) {
      remove(key, "expire")
      return
    }
    banners = banners.filter(function(e) { return e.key !== key })
    addToInbox(entry)
  }

  function addToInbox(entry) {
    // Newest arrival first, however long each banner happened to stay up.
    inbox = [entry].concat(inbox.filter(function(e) { return e.key !== entry.key }))
      .sort(function(a, b) { return b.time - a.time })
    var retired = inbox.slice(inboxLimit)
    inbox = inbox.slice(0, inboxLimit)
    retired.forEach(function(e) { if (e.ref) e.ref.expire() })
    saveInbox()
  }

  // A notification can request its sender's default action. Its D-Bus
  // hints contain display data and have no authority to launch a process.
  function open(key) {
    var entry = find(key)
    if (!entry) return
    try {
      if (entry.ref && entry.ref.actions) {
        for (var i = 0; i < entry.ref.actions.length; i++) {
          var a = entry.ref.actions[i]
          if (a && a.identifier === "default") { a.invoke(); break }
        }
      }
    } catch (e) {}
    focusApp(entry)
    dismiss(key)
  }

  // Omarchy's helper matches a window class; try the sender's desktop entry
  // (usually the class) and fall back to its app name.
  function focusApp(entry) {
    var app = Model.isEphemeralApp(entry.app) ? "" : String(entry.app || "")
    var desktop = String(entry.desktopEntry || "")
    if (!app && !desktop) return
    Quickshell.execDetached(["sh", "-c",
      'f="$OMARCHY_PATH/bin/omarchy-hyprland-focus-app"; { [ -n "$1" ] && "$f" "$1"; } || { [ -n "$2" ] && "$f" "$2"; }',
      "sh", desktop, app])
  }

  function invokeAction(key, id) {
    var entry = find(key)
    if (!entry) return
    try {
      if (entry.ref) {
        for (var i = 0; i < entry.ref.actions.length; i++) {
          var a = entry.ref.actions[i]
          if (a && a.identifier === id) { a.invoke(); break }
        }
      }
    } catch (e) {}
    dismiss(key)
  }

  function reply(key, text) {
    var entry = find(key)
    if (!entry || !entry.ref) return
    try { entry.ref.sendInlineReply(text) } catch (e) { console.warn("reply failed: " + e); return }
    dismiss(key)
  }

  function dismiss(key) {
    seriesOf(key).forEach(function(k) { remove(k, "dismiss") })
  }

  function clearAll() {
    var keys = banners.concat(inbox).map(function(e) { return e.key })
    for (var i = 0; i < keys.length; i++) remove(keys[i], "dismiss")
    saveInbox()
  }

  // The newest thing on screen, else the newest in the inbox (keybinds).
  function newestKey() {
    if (current) return current.key
    return inbox.length > 0 ? inbox[0].key : -1
  }

  // Banner timeout, paused while the pointer is on the island.
  Timer {
    id: expiry
    interval: Math.max(1000, service.durationFor(service.current))
    running: service.current !== null && service.durationFor(service.current) > 0
      && !(service.island && (service.island.hovered || service.island.replying))
    onTriggered: if (service.current) service.retire(service.current.key)
  }

  onCurrentChanged: if (expiry.running) expiry.restart()

  // ------------------------------------------------------------- inbox file
  // Snapshots only: after a restart the senders are gone, so restored rows
  // open by focusing their app.
  function saveInbox() {
    // До чтения файла писать нельзя: затрём историю. Показ для примера на
    // диск не попадает никогда.
    if (tearingDown || !inboxRestored) return
    var rows = inbox.filter(function(e) { return !e.demo }).map(function(e) {
      var image = e.image && e.image.indexOf("/tmp/") === -1 && e.image.indexOf("image://") !== 0 ? e.image : ""
      return {
        app: e.app, appIcon: e.appIcon, desktopEntry: e.desktopEntry, summary: e.summary,
        body: e.body, image: image, glyph: e.glyph, critical: e.critical, time: e.time
      }
    })
    inboxFile.setText(JSON.stringify(rows) + "\n")
  }

  function restoreInbox(raw) {
    var rows = []
    try { rows = JSON.parse(raw || "[]") } catch (e) { rows = [] }
    if (!Array.isArray(rows)) return
    var restored = []
    for (var i = 0; i < rows.length && i < inboxLimit; i++) {
      var r = rows[i] || {}
      serial += 1
      restored.push({
        key: serial, ref: null, app: r.app || "", appIcon: r.appIcon || "", desktopEntry: r.desktopEntry || "",
        summary: r.summary || "", body: r.body || "", image: r.image || "", glyph: r.glyph || "",
        critical: r.critical === true, low: false, timeout: 0,
        actions: [], time: r.time || Date.now()
      })
    }
    inbox = inbox.concat(restored).slice(0, inboxLimit)
  }

  property bool inboxRestored: false

  Process {
    running: true
    command: ["mkdir", "-p", service.stateDir]
    onExited: inboxFile.reload()
  }

  FileView {
    id: inboxFile
    path: service.inboxPath
    printErrors: false
    atomicWrites: true
    onLoaded: {
      if (service.inboxRestored) return
      service.inboxRestored = true
      var early = service.inbox.length > 0
      service.restoreInbox(text())
      if (early) service.saveInbox()
    }
    // No inbox yet: nothing to restore, and the first save must not be
    // read back in as if it were old rows.
    onLoadFailed: function(error) {
      if (service.inboxRestored || error !== FileViewError.FileNotFound) return
      service.inboxRestored = true
      if (service.inbox.length > 0) service.saveInbox()
    }
  }

  // ----------------------------------------------------------------- DND
  function setDoNotDisturb(value) {
    doNotDisturb = !!value
    settingsFile.setText(JSON.stringify({ version: 3, dnd: doNotDisturb }, null, 2) + "\n")
    if (island) island.showHud({
      key: "dnd",
      layout: "mini",
      icon: doNotDisturb ? "󰂛" : "󰂚",
      valueText: doNotDisturb ? W.t("quiet") : W.t("on"),
      color: "",
      duration: 1800
    })
  }

  FileView {
    id: settingsFile
    path: service.settingsPath
    atomicWrites: true
    onLoaded: {
      try { service.doNotDisturb = JSON.parse(text() || "{}").dnd === true } catch (e) {}
    }
  }

  // ----------------------------------------------------------------- IPC
  // Same target and methods as Omarchy's service, so SUPER+, and friends,
  // omarchy-toggle-notification-silencing and omarchy-notification-* work.
  IpcHandler {
    target: "notifications"
    enabled: service.active

    function dndState(): string { return service.doNotDisturb ? "on" : "off" }
    function toggleDnd(): string { service.setDoNotDisturb(!service.doNotDisturb); return dndState() }
    function setDnd(value: string): string {
      var v = String(value || "").toLowerCase()
      service.setDoNotDisturb(v === "true" || v === "1" || v === "on" || v === "yes")
      return dndState()
    }
    function isDnd(): string { return dndState() }
    // Omarchy's "notification history" keybind opens the inbox list.
    function showHistory(): string {
      if (service.island) service.island.openInbox()
      return service.inbox.length > 0 ? "ok" : "none"
    }
    function clear(): string { service.clearAll(); return "ok" }
    function dismissAll(): string { service.clearAll(); return "ok" }
    function dismissOne(): string {
      var key = service.newestKey()
      if (key < 0) return "none"
      service.dismiss(key)
      return "ok"
    }
    function invokeLast(): string {
      var key = service.newestKey()
      if (key < 0) return "none"
      service.open(key)
      return "ok"
    }
    function dismiss(summary: string): string {
      var needle = String(summary || "")
      if (!needle) return "none"
      var keys = service.banners.concat(service.inbox)
        .filter(function(e) { return String(e.summary || "").indexOf(needle) !== -1 })
        .map(function(e) { return e.key })
      for (var i = 0; i < keys.length; i++) service.dismiss(keys[i])
      return keys.length > 0 ? "ok" : "none"
    }
    // Раскрыть последнее уведомление (второй вызов убирает его в историю).
    function peek(): string { return service.island ? service.island.peek() : "none" }
    function ping(): string { return "ok" }
  }
}
