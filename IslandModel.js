.pragma library

// Pure helpers for the island. No QML types in here so the logic can be read
// (and reasoned about) without the scene around it.

// Размер видов в точках до масштаба. Виды из `sides` лежат в высоту брови:
// число говорит, сколько плашки торчит с каждой стороны от камеры.
var sides = {
  "media": 38, "inbox": 46, "mic": 38, "recording": 62, "timer": 62, "stopwatch": 62,
  "activity": 62, "agents": 56, "shelf": 46, "calendar": 68, "hud-mini": 58, "hud-progress": 88
}
var PEEK_MAX = 420

var sizes = {
  "hud-label":     { w: 310, h: 34, r: 14 },
  "hud-track":     { w: 310, h: 38, r: 14 },
  "hud-toast":     { w: 368, h: 64, r: 20 },
  "media-expanded": { w: 424, h: 142, r: 26 },
  "media-expanded-video": { w: 440, h: 142, r: 26 },
  "media-expanded-live": { w: 440, h: 112, r: 26 },
  "recording-expanded": { w: 340, h: 72, r: 26 },
  "recording-media-expanded": { w: 404, h: 134, r: 26 },
  "idle-expanded": { w: 424, h: 160, r: 26 },
  "shelf-expanded": { w: 424, h: 144, r: 26 },
  "clock-expanded": { w: 380, h: 96, r: 26 },
  "activity-expanded": { w: 404, h: 96, r: 26 },
  "calendar-expanded": { w: 500, h: 270, r: 26 },
  // Высота вместе с бровью: врезка с глазами нарисована под неё.
  "notification":  { w: 480, h: 150, r: 26 },
  "notification-actions": { w: 480, h: 188, r: 26 }
}

// Compact activities in priority order. The first one present owns the pill;
// the second one, if any, gets the detached bubble on the right.
var activityOrder = ["recording", "timer", "activity", "media", "stopwatch", "calendar", "mic", "inbox", "shelf", "agents"]

function activities(flags) {
  var out = []
  for (var i = 0; i < activityOrder.length; i++)
    if (flags[activityOrder[i]]) out.push(activityOrder[i])
  return out
}

// Which view the island shows. Transient HUDs win over everything except an
// island the user deliberately opened, since a volume tick while reading the
// expanded player should not throw the player away.
function viewFor(state) {
  if (state.userExpanded && state.inboxOpen) return "inbox-expanded"
  if (state.userExpanded && state.outputsOpen) return "outputs-expanded"
  if (state.userExpanded && state.calendarOpen) return "calendar-expanded"
  if (state.userExpanded && state.shelfOpen) return "shelf-expanded"
  if (state.userExpanded && state.homeOpen) return "idle-expanded"
  if (state.userExpanded) {
    // Recording takes the top of an opened island so it can be stopped from
    // there; music, if any, rides along underneath.
    if (state.recording) return state.hasMedia ? "recording-media-expanded" : "recording-expanded"
    // Otherwise open whatever was clicked: the pill's activity, or the
    // bubble's when the bubble was the thing clicked.
    var focus = state.focus || state.primary
    if (focus === "timer" || focus === "stopwatch") return "clock-expanded"
    if (focus === "activity") return "activity-expanded"
    if (focus === "agents") return "idle-expanded"
    if (focus === "shelf") return "shelf-expanded"
    if (focus === "calendar") return "calendar-expanded"
    if (focus === "media" && state.hasMedia) return "media-expanded"
    return state.hasMedia && focus !== "calendar" ? "media-expanded" : "idle-expanded"
  }
  // Пока пишут ответ, поле из-под рук не забирает никто, даже громкость.
  if (state.replying) return "notification-actions"
  // Громкость и важное (батарея, таймер) показываются поверх уведомления.
  if (state.hud && (state.hud.layout === "progress" || state.hud.priority)) return "hud-" + state.hud.layout
  if (state.notification) return !state.notificationBig ? "notification-peek"
    : (state.notificationActions ? "notification-actions" : "notification")
  if (state.hud) return "hud-" + state.hud.layout
  if (state.primary) return state.primary
  if (state.idleHidden) return "hidden"
  return state.hovered ? "idle-hover" : "idle"
}

// The opened inbox grows with its contents, up to four rows (then scrolls).
var inboxRowHeight = 54
var inboxRowGap = 6

function inboxSize(count) {
  if (count <= 0) return { w: 420, h: 64, r: 26 }
  var rows = Math.min(4, count)
  return { w: 420, h: 12 + rows * inboxRowHeight + (rows - 1) * inboxRowGap + 10 + 30 + 12, r: 26 }
}

// Output picker: a header plus one row per audio output.
function outputsSize(count, apps) {
  var rows = Math.max(1, Math.min(6, count))
  // Ниже громкость программ, которые сейчас звучат. Не влезло, список листается.
  var mix = apps || 0
  return { w: 424, h: Math.min(316, 46 + rows * 40 + (rows - 1) * 4 + 12 + (mix ? 8 + mix * 40 : 0)), r: 26 }
}

// Насколько опустить содержимое раскрытых видов, чтобы первая
// строка не пряталась под вырезом камеры.
function notchTop(view, notch) {
  if (!notch || !(notch.w > 0) || !(notch.h > 0)) return 0
  if (view === "hud-label" || view === "hud-track" || view === "hud-toast") return notch.h
  if (/-expanded$/.test(view)) return Math.max(0, notch.h - 6)
  return 0
}

function browHeight(notch) { return notch && notch.h > 0 ? notch.h : 32 }

function sizeFor(view, counts, notch) {
  var nw = notch && notch.w > 0 ? notch.w : 0
  var h = browHeight(notch)
  var r = Math.min(14, h / 2, notch && notch.r > 0 ? notch.r : 14)
  if (view === "hidden") return { w: 0, h: h, r: r }
  if (view === "idle" || view === "idle-hover") return { w: nw || 126, h: h, r: r }
  if (view === "notification-peek")
    return { w: nw ? Math.min(Math.max(PEEK_MAX, nw), nw + 2 * (counts && counts.peek || 60)) : 240, h: h, r: r }
  if (sides[view] !== undefined) return { w: nw ? nw + 2 * sides[view] : Math.max(220, 2 * sides[view]), h: h, r: r }
  var base
  if (view === "inbox-expanded") base = inboxSize(counts && counts.inbox || 0)
  else if (view === "outputs-expanded") base = outputsSize(counts && counts.outputs || 0, counts && counts.apps || 0)
  else if (view === "media-expanded" && counts && counts.media) base = sizes[view + "-" + counts.media] || sizes[view]
  else base = sizes[view] || sizes["hud-label"]
  // Ряд с аккаунтами Кодекса.
  if (view === "idle-expanded" && counts && counts.accounts > 1) base = { w: base.w, h: base.h + 38, r: base.r }
  // Под радио список песен.
  if (view === "media-expanded" && counts && counts.songs > 0) base = { w: base.w, h: 112 + (counts.songs > 1 ? 20 + (counts.songs - 1) * 28 : 0), r: base.r }
  return { w: base.w, h: base.h + notchTop(view, notch), r: base.r }
}

// Имя для маленькой плашки: целиком, а если не влезает, у людей хватит
// первого слова («Александр Иванов» -> «Александр»).
function peekName(name, room, widthOf) {
  var text = String(name || "").trim()
  if (widthOf(text) <= room) return text
  var words = text.split(" ")
  if (words.length <= 3 && words.length > 1 && words.every(function(w) { return /^[A-ZА-ЯЁ]/.test(w) }) && widthOf(words[0]) <= room) return words[0]
  return text
}

// ---------------------------------------------------------------- уведомления
// Кто прислал. В мессенджерах это собеседник, в остальных программах сама
// программа: по этому ключу серия складывается в одну плашку.
var chatApps = /telegram|whatsapp|signal|discord|slack|element|viber|messages|vesktop/i

function senderKey(entry) {
  if (!entry) return ""
  var app = String(entry.desktopEntry || entry.app || "").toLowerCase()
  return chatApps.test(app + " " + entry.app) ? app + "\n" + entry.summary : app
}

// Имя без хвоста « ➜ аккаунт», который Телеграм дописывает, когда аккаунтов два.
// Стрелку он уже менял (→ стала ➜), поэтому годится любая.
var accountTail = /\s*[\u2190-\u21ff\u2794-\u27be].*$/
function personName(entry) { return entry ? String(entry.summary || "").replace(accountTail, "").replace(/[\/\0]/g, "").trim() : "" }

// Список файлов папки people -> имя: файл.
function peopleMap(text) {
  var map = {}
  String(text || "").split("\n").forEach(function(f) { var m = f.match(/^(.+)\.(png|jpe?g|webp)$/i); if (m && !map[m[1]]) map[m[1]] = f })
  return map
}

function isChat(entry) { return !!entry && chatApps.test(String(entry.desktopEntry || "") + " " + String(entry.app || "")) }

// Кружок с буквой вместо фото (так Телеграм рисует тех, у кого фото нет):
// в каждой строке только её ровный цвет и белое поверх него. px: RGBA n на n.
function letterAvatar(px, n) {
  var inside = 0, odd = 0, white = 0
  for (var y = Math.round(n * 0.15); y < n * 0.85; y++) {
    var half = Math.sqrt(Math.max(0, n * n / 4 - Math.pow(y + 0.5 - n / 2, 2))) - 4   // край кружка размыт
    var x0 = Math.ceil(n / 2 - half), x1 = Math.floor(n / 2 + half) - 1
    var b = (y * n + x0) * 4, c = [px[b], px[b + 1], px[b + 2]]
    var k = c.indexOf(Math.min(c[0], c[1], c[2]))
    if (c[k] > 215) return false
    for (var x = x0; x <= x1; x++) {
      var i = (y * n + x) * 4, t = (px[i + k] - c[k]) / (255 - c[k])
      inside++
      if (t > 0.55) white++   // Canvas мылит точки: тонкая буква чисто белой не бывает
      for (var j = 0; j < 3; j++) if (t < -0.06 || Math.abs(px[i + j] - (c[j] + (255 - c[j]) * t)) > 16) { odd++; break }
    }
  }
  return inside > 0 && odd / inside < 0.03 && white / inside > 0.01
}

// Телеграм подписывает кнопки по-английски, если сам на английском.
function actionLabel(a) {
  return ({ "mark as read": "Прочитано", "reply": "Ответить", "open": "Открыть" })[String(a.text).trim().toLowerCase()] || a.text
}

// Знак для привычного действия или 0, тогда кнопка со словом.
function actionGlyph(a) {
  return ({ "Прочитано": 0xF012D, "Ответить": 0xF045A, "Открыть": 0xF03CC })[actionLabel(a)] || 0
}

// Файл логотипа из словаря icons.json (имя -> svg) или "".
function pultIcon(map, entry) {
  if (!map || !entry) return ""
  var names = [entry.desktopEntry, entry.appIcon, entry.app]
  var i, name
  for (i = 0; i < names.length; i++) {
    name = String(names[i] || "").toLowerCase().replace(/^.*\//, "").replace(/\.(desktop|svg|png)$/, "")
    if (name && Object.prototype.hasOwnProperty.call(map, name)) return String(map[name])
  }
  // «org.telegram.desktop», «Telegram Desktop», «chrome-web.telegram.org__-Default»
  for (i = 0; i < names.length; i++) {
    var words = String(names[i] || "").toLowerCase().replace(/^.*\//, "").split(/[^a-z0-9]+/)
    for (var j = 0; j < words.length; j++)
      if (words[j].length > 2 && Object.prototype.hasOwnProperty.call(map, words[j])) return String(map[words[j]])
  }
  return ""
}

// ---------------------------------------------------------------- время и слова
function localDate(when) { return new Date(when) }


function clockTime(when) {
  var d = new Date(when), minutes = d.getMinutes()
  return d.getHours() + ":" + (minutes < 10 ? "0" : "") + minutes
}

function minuteDelay(now) { return 60000 - now % 60000 }

var monthsOf = ["января", "февраля", "марта", "апреля", "мая", "июня", "июля", "августа", "сентября", "октября", "ноября", "декабря"]
var monthNames = ["Январь", "Февраль", "Март", "Апрель", "Май", "Июнь", "Июль", "Август", "Сентябрь", "Октябрь", "Ноябрь", "Декабрь"]
var dayNames = ["воскресенье", "понедельник", "вторник", "среда", "четверг", "пятница", "суббота"]
var dayShort = ["вс", "пн", "вт", "ср", "чт", "пт", "сб"]

function dateText(date) { return dayNames[date.getDay()] + ", " + date.getDate() + " " + monthsOf[date.getMonth()] }

function plural(n, one, few, many) {
  var a = Math.abs(n) % 100, b = a % 10
  if (a > 10 && a < 20) return many
  return b === 1 ? one : (b > 1 && b < 5 ? few : many)
}

// Ответ проверки ссылки на календарь по-русски.
function statusText(st) {
  var known = { "unreachable": "нет связи", "file not found": "файла нет", "too large": "слишком большой", "not a calendar": "это не календарь" }
  return known[st] || String(st || "").replace(/^HTTP (\d+)$/, "ошибка $1")
}

// "25", "25m", "90s", "1h30m", "1:30" (m:s) or "1:30:00" (h:m:s) -> seconds.
function parseDuration(text) {
  var t = String(text || "").trim().toLowerCase()
  var total = 0
  if (/^\d+$/.test(t)) total = Number(t) * 60
  else if (/^\d+(:\d{1,2}){1,2}$/.test(t)) {
    t.split(":").forEach(function(part) { total = total * 60 + Number(part) })
  } else {
    var re = /\s*(\d+(?:\.\d+)?)\s*(hours?|hrs?|h|minutes?|mins?|m|seconds?|secs?|s)/g
    var m, end = 0
    while ((m = re.exec(t)) !== null) {
      if (m.index !== end) return 0
      end = re.lastIndex
      var unit = m[2].charAt(0)
      total += Number(m[1]) * (unit === "h" ? 3600 : unit === "m" ? 60 : 1)
    }
    if (end !== t.length) return 0
  }
  return isFinite(total * 1000) ? Math.round(total) : 0
}

// 272.4s -> "4:32"; with tenths -> "4:32.4". Hours when needed.
function formatClock(seconds, tenths) {
  var s = Math.max(0, Number(seconds) || 0)
  var whole = Math.floor(s)
  var text = formatTime(whole)
  if (tenths) text += "." + Math.floor((s - whole) * 10)
  return text
}

// Bluetooth device icon names (freedesktop) -> Nerd Font glyph.
function deviceGlyph(icon) {
  var i = String(icon || "").toLowerCase()
  if (i.indexOf("headset") !== -1 || i.indexOf("headphone") !== -1) return "󰋋"
  if (i.indexOf("speaker") !== -1 || i.indexOf("audio") !== -1) return "󰓃"
  if (i.indexOf("keyboard") !== -1) return "󰌌"
  if (i.indexOf("mouse") !== -1 || i.indexOf("tablet") !== -1) return "󰍽"
  if (i.indexOf("gaming") !== -1 || i.indexOf("joystick") !== -1) return "󰊴"
  if (i.indexOf("phone") !== -1) return "󰄜"
  if (i.indexOf("watch") !== -1) return "󰖉"
  if (i.indexOf("computer") !== -1) return "󰌢"
  return "󰂱"
}

// ---------------------------------------------------------------- calendar
// A small iCalendar reader: enough for "what is my next meeting". Handles
// folded lines, UTC / floating / TZID times (TZID times are read as local
// time), all-day events, and DAILY/WEEKLY recurrence with INTERVAL, BYDAY,
// COUNT, UNTIL and EXDATE. Other recurrences show their first occurrence.

function icsDate(value) {
  var v = String(value || "").trim()
  var m = /^(\d{4})(\d{2})(\d{2})(?:T(\d{2})(\d{2})(\d{2})(Z)?)?$/.exec(v)
  if (!m) return null
  var y = +m[1], mo = +m[2] - 1, d = +m[3]
  if (m[4] === undefined) return { time: new Date(y, mo, d).getTime(), allDay: true }
  var h = +m[4], mi = +m[5], se = +m[6]
  var time = m[7] ? Date.UTC(y, mo, d, h, mi, se) : new Date(y, mo, d, h, mi, se).getTime()
  return { time: time, allDay: false }
}

function icsUnescape(v) {
  return String(v || "").replace(/\\n/gi, " ").replace(/\\([,;\\])/g, "$1").trim()
}

var weekdayCodes = ["SU", "MO", "TU", "WE", "TH", "FR", "SA"]

function occurrence(ev, start, duration) {
  return { title: ev.title, start: start, end: start + duration, allDay: ev.allDay, url: ev.url, location: ev.location }
}

// The link worth opening for an event: its URL, else the first meeting link
// in its location or description (Meet, Zoom, Teams all put one there).
function isWebLink(text) { return /^https?:\/\/[^\s<>"'\\]+$/i.test(String(text || "")) }

function sameCalendarSources(a, b) {
  return a.length === b.length && a.every(function(link, i) { return link === b[i] })
}

function firstLink(text) {
  var m = /https?:\/\/[^\s<>"'\\]+/i.exec(String(text || ""))
  return m ? m[0] : ""
}

function expandEvent(ev, from, to) {
  var out = []
  if (!ev.rrule) {
    if (ev.end > from && ev.start < to) out.push(ev)
    return out
  }
  var rule = {}
  ev.rrule.split(";").forEach(function(part) {
    var kv = part.split("=")
    if (kv.length === 2) rule[kv[0].toUpperCase()] = kv[1]
  })
  var freq = rule.FREQ
  var interval = Math.max(1, parseInt(rule.INTERVAL || "1", 10))
  var until = rule.UNTIL ? (icsDate(rule.UNTIL) || {}).time : Infinity
  var count = rule.COUNT ? parseInt(rule.COUNT, 10) : Infinity
  var duration = ev.end - ev.start
  var first = new Date(ev.start)
  if (freq === "MONTHLY" || freq === "YEARLY") {
    // Same date every month / year (the common cases: rent, birthdays).
    var step = freq === "MONTHLY" ? interval : interval * 12
    for (var k = 0, made = 0; k < 2400 && made < count; k++) {
      var occ = new Date(first.getFullYear(), first.getMonth() + k * step, first.getDate(),
                         first.getHours(), first.getMinutes(), first.getSeconds())
      if (occ.getDate() !== first.getDate()) continue
      var ot = occ.getTime()
      if (ot > until || ot > to) break
      made += 1
      if (ev.exdates.indexOf(ot) !== -1) continue
      if (ot + duration > from) out.push(occurrence(ev, ot, duration))
    }
    return out
  }
  if (freq !== "DAILY" && freq !== "WEEKLY") {
    if (ev.end > from && ev.start < to) out.push(ev)
    return out
  }
  var days = freq === "WEEKLY" && rule.BYDAY
    ? rule.BYDAY.split(",").map(function(d) { return weekdayCodes.indexOf(d.replace(/^[+-]?\d+/, "")) })
        .filter(function(d) { return d >= 0 })
    : [first.getDay()]
  var n = 0
  // Walk day by day (bounded): cheap for a week-ahead window.
  for (var i = 0; i < 3700 && n < count; i++) {
    var day = new Date(first.getFullYear(), first.getMonth(), first.getDate() + i,
                       first.getHours(), first.getMinutes(), first.getSeconds())
    var t = day.getTime()
    if (t > until || t > to) break
    var weeks = Math.floor(i / 7)
    var ok = freq === "DAILY" ? i % interval === 0
      : (weeks % interval === 0 && days.indexOf(day.getDay()) !== -1)
    if (!ok) continue
    n += 1
    if (ev.exdates.indexOf(t) !== -1) continue
    if (t + duration > from) out.push(occurrence(ev, t, duration))
  }
  return out
}

// Events overlapping [from, to), soonest first. All-day ones only when
// asked for (the month view wants them, "next meeting" does not).
function parseIcs(text, from, to, includeAllDay) {
  var lines = String(text || "").replace(/\r\n[ \t]/g, "").replace(/\n[ \t]/g, "").split(/\r?\n/)
  var events = []
  var ev = null
  for (var i = 0; i < lines.length; i++) {
    var line = lines[i]
    if (line === "BEGIN:VEVENT") { ev = { title: "", start: 0, end: 0, allDay: false, rrule: "", exdates: [], cancelled: false, url: "", location: "", description: "" }; continue }
    if (line === "END:VEVENT") {
      if (ev && ev.start && !ev.cancelled) {
        if (!ev.end) ev.end = ev.start + (ev.allDay ? 86400000 : 3600000)
        if (!isWebLink(ev.url)) ev.url = firstLink(ev.location) || firstLink(ev.description)
        events = events.concat(expandEvent(ev, from, to))
      }
      ev = null
      continue
    }
    if (!ev) continue
    var colon = line.indexOf(":")
    if (colon < 0) continue
    var name = line.substring(0, colon).split(";")[0].toUpperCase()
    var value = line.substring(colon + 1)
    if (name === "SUMMARY") ev.title = icsUnescape(value)
    else if (name === "DTSTART") { var ds = icsDate(value); if (ds) { ev.start = ds.time; ev.allDay = ds.allDay } }
    else if (name === "DTEND") { var de = icsDate(value); if (de) ev.end = de.time }
    else if (name === "RRULE") ev.rrule = value
    else if (name === "URL") ev.url = value.trim()
    else if (name === "LOCATION") ev.location = icsUnescape(value)
    else if (name === "DESCRIPTION") ev.description = icsUnescape(value)
    else if (name === "X-GOOGLE-CONFERENCE") ev.url = ev.url || value.trim()
    else if (name === "EXDATE") value.split(",").forEach(function(v) { var x = icsDate(v); if (x) ev.exdates.push(x.time) })
    else if (name === "STATUS" && value.toUpperCase() === "CANCELLED") ev.cancelled = true
  }
  return events.filter(function(e) { return includeAllDay || !e.allDay })
    .sort(function(a, b) { return a.start - b.start })
}

function dayKey(time) {
  var d = new Date(time)
  return d.getFullYear() + "-" + d.getMonth() + "-" + d.getDate()
}

// Map of dayKey -> events for every day an event touches.
function eventsByDay(events) {
  var map = {}
  for (var i = 0; i < events.length; i++) {
    var e = events[i]
    var d = e.allDay ? new Date(e.start) : localDate(e.start)
    var day = new Date(d.getFullYear(), d.getMonth(), d.getDate())
    var last = (e.allDay ? e.end : localDate(e.end).getTime()) - 1
    for (var n = 0; n < 62 && day.getTime() <= last; n++) {
      var key = dayKey(day.getTime())
      if (!map[key]) map[key] = []
      map[key].push(e)
      day = new Date(day.getFullYear(), day.getMonth(), day.getDate() + 1)
    }
  }
  return map
}

// On today's agenda, bring the first meeting still ahead or in progress to
// the top. Use the calendar's next meeting when only past/all-day rows remain.
function calendarAgenda(dayEvents, next, now) {
  var highlighted = dayEvents.find(function(e) { return !e.allDay && e.end > now }) || null
  if (!highlighted && next && next.start > now) highlighted = next
  // одна встреча из двух подписок показывается один раз
  var seen = {}
  return {
    highlighted: highlighted,
    rows: (highlighted ? [highlighted] : []).concat(dayEvents).filter(function(e) {
      var key = [e.title, e.start, e.end].join("\n")
      if (seen[key]) return false
      return seen[key] = true
    })
  }
}

// Google's public holiday calendars, by ISO country code (each one checked
// to answer). Name is what the picker shows.
var holidayCalendars = [
  { code: "IN", name: "Индия", id: "indian" },
  { code: "US", name: "США", id: "usa" },
  { code: "GB", name: "Великобритания", id: "uk" },
  { code: "CA", name: "Канада", id: "canadian" },
  { code: "AU", name: "Австралия", id: "australian" },
  { code: "NZ", name: "Новая Зеландия", id: "new_zealand" },
  { code: "IE", name: "Ирландия", id: "irish" },
  { code: "DE", name: "Германия", id: "german" },
  { code: "FR", name: "Франция", id: "french" },
  { code: "ES", name: "Испания", id: "spain" },
  { code: "IT", name: "Италия", id: "italian" },
  { code: "NL", name: "Нидерланды", id: "dutch" },
  { code: "JP", name: "Япония", id: "japanese" },
  { code: "KR", name: "Южная Корея", id: "south_korea" },
  { code: "SG", name: "Сингапур", id: "singapore" },
  { code: "MY", name: "Малайзия", id: "malaysia" },
  { code: "ID", name: "Индонезия", id: "indonesian" },
  { code: "PH", name: "Филиппины", id: "philippines" },
  { code: "AE", name: "ОАЭ", id: "ae" },
  { code: "PK", name: "Пакистан", id: "pk" },
  { code: "BD", name: "Бангладеш", id: "bd" },
  { code: "LK", name: "Шри-Ланка", id: "lk" },
  { code: "BR", name: "Бразилия", id: "brazilian" },
  { code: "MX", name: "Мексика", id: "mexican" }
]

function holidayCalendar(code) {
  var c = String(code || "").toUpperCase()
  for (var i = 0; i < holidayCalendars.length; i++)
    if (holidayCalendars[i].code === c) return holidayCalendars[i]
  return null
}

function holidayUrl(code) {
  var h = holidayCalendar(code)
  return h ? "https://calendar.google.com/calendar/ical/en." + h.id + "%23holiday%40group.v.calendar.google.com/public/basic.ics" : ""
}

// «12 мин», «1 ч 5 мин», «сейчас»: сколько осталось до встречи.
function untilText(start, now) {
  var s = Math.round((start - now) / 1000)
  if (s <= 30) return "сейчас"
  var m = Math.ceil(s / 60)
  if (m < 60) return m + " мин"
  return Math.floor(m / 60) + " ч" + (m % 60 ? " " + (m % 60) + " мин" : "")
}

// «сейчас», «5 мин», «2 ч», «3 д»: как давно пришло уведомление.
function ago(time, now) {
  var s = Math.max(0, Math.floor((Number(now) - Number(time)) / 1000))
  if (s < 60) return "сейчас"
  if (s < 3600) return Math.floor(s / 60) + " мин"
  if (s < 86400) return Math.floor(s / 3600) + " ч"
  return Math.floor(s / 86400) + " д"
}

function pad2(n) {
  return n < 10 ? "0" + n : String(n)
}

function formatTime(seconds) {
  var s = Math.max(0, Math.floor(Number(seconds) || 0))
  var h = Math.floor(s / 3600)
  var m = Math.floor((s % 3600) / 60)
  var sec = s % 60
  return h > 0 ? h + ":" + pad2(m) + ":" + pad2(sec) : m + ":" + pad2(sec)
}

// Что играет: "music", "video" или "live". Браузер не говорит прямо, но у
// эфира длина бесконечная (приходит как 292 тысячи лет), а у музыки на
// страницах вроде YouTube Music заполнен альбом.
var ENDLESS = 30 * 86400
var browsers = /helium|chrom|firefox|brave|edge|vivaldi|opera|zen|librewolf/i
var videoApps = /^(mpv|vlc|celluloid|totem|haruna|omaview)$/i
function mediaKind(entry, length, album) {
  if (length > ENDLESS) return "live"
  if (videoApps.test(entry || "")) return "video"
  return browsers.test(entry || "") && !album ? "video" : "music"
}

// Название ролика без ссылок, хештегов, смайлов и хвоста « - YouTube».
function cleanTitle(title) {
  var full = String(title || "").trim()
  var text = full.replace(/\s+[-–—|]\s+(YouTube|Twitch|VK Видео|RUTUBE)$/i, "")
    .replace(/(https?:\/\/|www\.|t\.me\/)\S+/gi, " ")
    .replace(/(^|\s)#(?=[^\s#]*[A-Za-zА-Яа-яЁё_])[^\s#]+/g, " ")
    .replace(/[\u{1F000}-\u{1FAFF}\u{2600}-\u{27BF}\u{2B00}-\u{2BFF}\u{FE0F}\u{200D}\u{E0020}-\u{E007F}]/gu, " ")
    .replace(/\s+/g, " ").replace(/^[\s|•·,:-]+|[\s|•·,:-]+$/g, "")
  return text || full
}

// Сайт, где играет. Плеер браузера его не сообщает, но окно выдаёт: у
// веб-приложения адрес лежит в имени программы (chrome-www.twitch.tv__-Default),
// у обычной вкладки имя сайта стоит в конце заголовка.
var sites = {
  "twitch": { name: "Twitch", logo: "twitch" }, "youtube": { name: "YouTube", logo: "youtube" },
  "kick": { name: "Kick" }, "vk видео": { name: "VK Видео" }, "vkvideo": { name: "VK Видео" }, "rutube": { name: "RUTUBE" },
  "boosty": { name: "Boosty" }, "vimeo": { name: "Vimeo" }, "netflix": { name: "Netflix" }, "кинопоиск": { name: "Кинопоиск" }, "kinopoisk": { name: "Кинопоиск" }
}
function webHost(appId) {
  var m = /^chrome-(?:www\.)?([a-z0-9.-]+?)_/i.exec(String(appId || ""))
  return m ? m[1].toLowerCase() : ""
}
function siteOf(appId, title) {
  var host = webHost(appId), key
  if (host) {
    var words = host.split(".")
    for (key in sites) if (words.indexOf(key) !== -1) return sites[key]
    return { name: host }
  }
  var parts = String(title || "").replace(/\s+[-–—]\s+[^-–—]*(Helium|Chrom\w*|Firefox|Brave|Edge|Vivaldi|Opera|Zen Browser)$/i, "").split(/\s+[-–—|]\s+/)
  return parts.length > 1 && sites[parts[parts.length - 1].trim().toLowerCase()] || null
}

// Окно, где играет: { window, site } или null. Заголовок ролика надёжнее имени
// автора: на Twitch во вкладке только автор, на YouTube только ролик.
function mediaWindow(windows, title, artist) {
  var best = null, score = 0
  for (var i = 0; i < windows.length; i++) {
    var w = windows[i], text = String(w && w.title || ""), id = String(w && w.appId || "")
    if (!w || !(browsers.test(id) || webHost(id))) continue
    var s = title && text.indexOf(title) !== -1 ? 4 : artist && text.split(/\s+[-–—|]\s+/).indexOf(artist) !== -1 ? 2 : 0
    if (s && siteOf(id, text)) s++
    if (s > score) { score = s; best = w }
  }
  return best ? { window: best, site: siteOf(best.appId, best.title) } : null
}

// Окно программы плеера, когда по названию ролика ничего не нашлось.
function playerWindow(windows, player) {
  var names = [player && player.desktopEntry, player && player.identity].map(function(n) { return String(n || "").toLowerCase() })
    .filter(function(n) { return n !== "" })
  var web = browsers.test(names.join(" ")), i, id
  for (i = 0; i < windows.length; i++) {
    id = String(windows[i] && windows[i].appId || "").toLowerCase()
    if (id && names.some(function(n) { return id.indexOf(n) !== -1 || n.indexOf(id) !== -1 })) return windows[i]
  }
  for (i = 0; web && i < windows.length; i++)
    if (browsers.test(String(windows[i] && windows[i].appId || ""))) return windows[i]
  return null
}

// «Радио» играет без окна: у него своё окошко в оболочке.
function isRadio(player) { return /radio[_ ]atlas/i.test(String(player && player.dbusName || "") + " " + String(player && player.identity || "")) }

// Расход лимитов: доли за 5 часов и за неделю. Срок прошёл, значит, уже ноль.
function usage(data, now) {
  var l = data && data.limits && typeof data.limits !== "string" && data.limits.length > 0 ? data.limits : []
  function part(x) { return !x || (x.resetsAt && new Date(x.resetsAt) < now) ? 0 : Math.max(0, Math.min(1, Number(x.percent) || 0)) }
  function left(x) { var ms = x && x.resetsAt ? new Date(x.resetsAt) - now : 0; return ms > 0 ? ms : 0 }
  return { known: l.length > 0, five: part(l[0]), week: part(l[1]), fiveLeft: left(l[0]), weekLeft: left(l[1]),
    stale: !data || data.limitsStale === true || now - new Date(data.limitsFetchedAt || 0) > 1800000 }
}

// ---------------------------------------------------------------- полка
function fileUrl(path) { return "file://" + String(path).split("/").map(encodeURIComponent).join("/") }
function fileName(path) { return String(path).replace(/\/+$/, "").split("/").pop() }
function isPicture(path) { return /\.(png|jpe?g|webp|gif|bmp|svg)$/i.test(path) }
function fileGlyph(path) {
  if (/\.(mp4|mkv|webm|mov|avi)$/i.test(path)) return 0xF022B
  if (/\.(mp3|flac|ogg|opus|wav|m4a)$/i.test(path)) return 0xF0223
  if (/\.(zip|rar|7z|tar|gz|xz|zst)$/i.test(path)) return 0xF05C4
  if (/\.pdf$/i.test(path)) return 0xF0226
  return /\.[a-z0-9]{1,8}$/i.test(path) ? 0xF0214 : 0xF024B
}
// Принимаем только файлы с этого компьютера; новые впереди, без повторов, до 20.
function shelfAdd(list, urls) {
  var fresh = []
  for (var i = 0; i < (urls && typeof urls !== "string" ? urls.length : 0); i++) {
    var u = String(urls[i]), path = ""
    if (u.indexOf("file:///") === 0) { try { path = decodeURIComponent(u.slice(7)) } catch (e) {} } else if (u.charAt(0) === "/") path = u
    if (path.length > 1 && !/[\0\n\r]/.test(path) && fresh.indexOf(path) === -1) fresh.push(path)
  }
  return fresh.concat(list.filter(function(f) { return fresh.indexOf(f) === -1 })).slice(0, 20)
}

// «claude 2 1 1» построчно: открыто, ждут, работают.
function chatCounts(text) {
  var out = {}
  String(text || "").trim().split("\n").forEach(function(l) {
    var w = l.split(" ")
    if (w.length === 4) out[w[0]] = { open: parseInt(w[1]) || 0, wait: parseInt(w[2]) || 0, work: parseInt(w[3]) || 0 }
  })
  return out
}

// Время до сброса лимита: «2 ч 14 м», «3 д 5 ч».
function spanText(ms) {
  var m = Math.ceil(ms / 60000), h = Math.floor(m / 60), d = Math.floor(h / 24)
  return !(m > 0) ? "" : d > 0 ? d + " д " + h % 24 + " ч" : h > 0 ? h + " ч " + m % 60 + " м" : m + " м"
}

// История песен: новая сверху, без повторов, не больше пяти. Песня это «Кто - Что»;
// название станции и пустые строки не считаем.
function songParts(title) {
  var t = String(title || "").replace(/\s+/g, " ").trim(), m = t.match(/^(.*?\S) [-\u2013\u2014] (\S.*)$/)
  return m ? { artist: m[1], title: m[2] } : { artist: "", title: t }
}
// Название без имени станции: её пишут вместо песни, пока песни нет, или перед ней.
function radioTitle(raw, station) {
  var t = String(raw || "").replace(/\s+/g, " ").trim(), s = String(station || "").replace(/\s+/g, " ").trim()
  if (!s || t.toLowerCase().indexOf(s.toLowerCase()) !== 0) return /^https?:\/\//i.test(t) ? "" : t
  var rest = t.slice(s.length), m = rest.match(/^(?:\s+[-\u2013\u2014\/]\s+|\s*[|\u00b7:]\s*)(.*)$/)
  return rest === "" ? "" : m ? m[1] : t
}
function songHistory(list, title, station) {
  var t = String(title || "").replace(/\s+/g, " ").trim().slice(0, 512)
  if (!/\S [-\u2013\u2014] \S/.test(t) || list[0] === t || t === String(station || "").replace(/\s+/g, " ").trim()) return list
  return [t].concat(list.filter(function(s) { return s !== t })).slice(0, 5)
}

// Любимое с радио: заметка Obsidian, строка на песню, новые сверху. Название служит
// ссылкой на поиск в YouTube. Чужие строки заметки не трогаем.
var likeHead = "---\ntags: [музыка, радио]\n---\n\n# Любимое с радио\n\nПопадает сюда по сердечку в брови.\n\n"
function likeName(song) { return String(song).replace(/[\r\n]+/g, " ").replace(/\[/g, "(").replace(/\]/g, ")").trim() }
function likedSongs(text) {
  var out = []
  String(text || "").split("\n").forEach(function(l) { var m = l.match(/^- \[([^\]]+)\]\(https:\/\/www\.youtube\.com\/results/); if (m) out.push(m[1]) })
  return out
}
function likeToggle(text, song, station, date) {
  var name = likeName(song), old = String(text || ""), lines = old.trim() === "" ? likeHead.split("\n") : old.split("\n")
  if (likedSongs(old).indexOf(name) !== -1) return lines.filter(function(l) { return likedSongs(l)[0] !== name }).join("\n")
  var day = ("0" + date.getDate()).slice(-2) + "." + ("0" + (date.getMonth() + 1)).slice(-2) + "." + date.getFullYear()
  var query = encodeURIComponent(name).replace(/[()']/g, function(c) { return "%" + c.charCodeAt(0).toString(16) })
  var line = "- [" + name + "](https://www.youtube.com/results?search_query=" + query + ")" + (station ? " · " + likeName(station) : "") + " · " + day
  var at = lines.findIndex(function(l) { return likedSongs(l).length > 0 })
  if (at === -1) { while (lines.length && lines[lines.length - 1] === "") lines.pop(); lines.push("", line, "") }
  else lines.splice(at, 0, line)
  return lines.join("\n")
}

// Размер файла: коротко для брови («412М») или словами.
function sizeText(bytes, brief) {
  var mb = Math.max(0, Number(bytes) || 0) / 1048576
  if (mb >= 1000) return (mb / 1024).toFixed(1).replace(".", ",") + (brief ? "Г" : " ГБ")
  return Math.round(mb) + (brief ? "М" : " МБ")
}

// Сколько осталось, коротко: место рядом с камерой на три знака.
function formatLeft(seconds) {
  var m = Math.max(1, Math.ceil(Number(seconds) / 60 || 0))
  return m < 100 ? m + "м" : Math.round(m / 60) + "ч"
}

// Список из настроек или свойства QML: он бывает не массивом JS, и
// Array.isArray на нём врёт.
function toList(v) {
  if (v === null || v === undefined || typeof v === "string" || !(v.length >= 0)) return []
  var out = []
  for (var i = 0; i < v.length; i++) out.push(v[i])
  return out
}

function clamp01(v) {
  var n = Number(v)
  if (!isFinite(n)) return 0
  return Math.max(0, Math.min(1, n))
}

function volumeIcon(volume, muted) {
  if (muted || volume <= 0.001) return "󰝟"
  if (volume < 0.34) return "󰕿"
  if (volume < 0.67) return "󰖀"
  return "󰕾"
}

function brightnessIcon(level) {
  if (level < 0.34) return "󰃞"
  if (level < 0.67) return "󰃟"
  return "󰃠"
}

var batteryDischarging = ["󰂎", "󰁺", "󰁻", "󰁼", "󰁽", "󰁾", "󰁿", "󰂀", "󰂁", "󰂂", "󰁹"]
var batteryCharging = ["󰢟", "󰢜", "󰂆", "󰂇", "󰂈", "󰢝", "󰂉", "󰢞", "󰂊", "󰂋", "󰂅"]

function batteryIcon(fraction, charging) {
  var i = Math.max(0, Math.min(10, Math.round(clamp01(fraction) * 10)))
  return charging ? batteryCharging[i] : batteryDischarging[i]
}

function percentText(fraction) {
  return Math.round(clamp01(fraction) * 100) + "%"
}

// MPRIS proxies (playerctld) mirror another player; showing them would put
// every track in the island twice.
function isProxyPlayer(player) {
  var dbusName = String(player && player.dbusName || "").toLowerCase()
  var entry = String(player && player.desktopEntry || "").toLowerCase()
  return dbusName.indexOf("playerctld") !== -1 || entry === "playerctld"
}

function playerKey(player) {
  return player ? String(player.dbusName || player.identity || "") : ""
}

function hasTrack(player) {
  return !!(player && (player.trackTitle || player.trackArtist))
}

// How complete a player's track info is. When two players both claim to be
// playing (a music app plus a browser tab mirroring it), the one with cover
// art and a separate artist is the one worth showing.
function richness(player) {
  return (hasRealArt(player) ? 2 : 0) + (player.trackArtist ? 1 : 0)
}

// Chromium-based browsers hand MPRIS a temp file for artwork, and when the
// page gives none it is just the browser's own logo. It never outranks a
// player with a real cover.
function hasRealArt(player) {
  var url = String(player && player.trackArtUrl || "")
  if (!url) return false
  return url.indexOf("/.org.chromium.") === -1 && url.indexOf("/.com.google.Chrome.") === -1
    && url.indexOf("/.com.brave.") === -1 && url.indexOf("/.com.microsoft.Edge.") === -1
}

function normalizedTitle(player) {
  return String(player && player.trackTitle || "").toLowerCase().replace(/\s+/g, " ").trim()
}

// Two players showing one song: typically the Spotify app plus Chromium's
// mirror of it ("Boyfriend" vs "Boyfriend • Karan Aujla, Ikky", same length).
function sameTrack(a, b) {
  if (isRadio(a) !== isRadio(b)) return false
  var ta = normalizedTitle(a)
  var tb = normalizedTitle(b)
  if (!ta || !tb) return false
  if (!(ta === tb || ta.indexOf(tb) === 0 || tb.indexOf(ta) === 0)) return false
  if (a.lengthSupported && b.lengthSupported && a.length > 0 && b.length > 0)
    return Math.abs(a.length - b.length) < 2
  return true
}

// Players worth considering: no proxies, something loaded, and of any pair
// playing the same song only the one with the better metadata.
// Радио при обрыве остаётся без названия, но из списка не выпадает (radioActive).
function candidates(players, radioActive) {
  var list = []
  for (var i = 0; i < players.length; i++) {
    var p = players[i]
    if (!p || isProxyPlayer(p) || !(hasTrack(p) || (radioActive && isRadio(p)))) continue
    var duplicateOf = -1
    for (var j = 0; j < list.length; j++)
      if (sameTrack(p, list[j])) { duplicateOf = j; break }
    if (duplicateOf === -1) list.push(p)
    else if (richness(p) > richness(list[duplicateOf])) list[duplicateOf] = p
  }
  return list
}

// The island sticks with the player it is already showing (`currentKey`), so
// pausing keeps that player on screen even while a browser tab keeps claiming
// "Playing". It moves on only when another player starts playing (handled by
// the caller) or the current one goes away. Without a current player: the
// richest playing one, then the richest one at all.
function pickPlayer(players, currentKey, radioActive) {
  var list = candidates(players, radioActive)
  var current = null
  var playing = null
  var fallback = null
  for (var i = 0; i < list.length; i++) {
    var p = list[i]
    if (currentKey && playerKey(p) === currentKey) current = p
    if (p.isPlaying && (!playing || richness(p) > richness(playing))) playing = p
    if (!fallback || richness(p) > richness(fallback)) fallback = p
  }
  // Радио и ролик друг другу не копии: замолчало одно, показываем то, что звучит.
  if (current && !current.isPlaying && playing && isRadio(current) !== isRadio(playing)) return playing
  return current || playing || fallback
}

// Capture streams (something is recording from a microphone). Peak meters and
// monitor taps are capture streams too, but they are not a privacy signal.
function isMicStream(node) {
  if (!node || !node.isStream || node.isSink !== false) return false
  var name = String(node.name || "").toLowerCase()
  return name.indexOf("peak") === -1 && name.indexOf("monitor") === -1 && name.indexOf("cava") === -1
}

// Pull `colorN = "#rrggbb"` pairs out of a theme's colors.toml.
function parseColors(text) {
  var out = {}
  var re = /^\s*([A-Za-z0-9_]+)\s*=\s*"(#[0-9A-Fa-f]{6,8})"/gm
  var m
  while ((m = re.exec(String(text || ""))) !== null) out[m[1]] = m[2]
  return out
}

function parseConfig(configText) {
  try {
    var cfg = JSON.parse(String(configText || "{}"))
    return cfg && typeof cfg === "object" ? cfg : {}
  } catch (e) {
    return {}
  }
}

// This plugin's own entry in shell.json's plugins[] array doubles as its
// settings block, e.g. { "id": "...", "style": "notch" }.
function entryFor(cfg, pluginId) {
  var list = cfg && Array.isArray(cfg.plugins) ? cfg.plugins : []
  for (var i = 0; i < list.length; i++)
    if (list[i] && list[i].id === pluginId) return list[i]
  return {}
}

// Senders that are feedback noise rather than messages (Omarchy's rule).
function isEphemeralApp(appName) {
  var name = String(appName || "")
  return name === "notify-send" || name === "omarchy-action"
}

function stringHint(hints, name) {
  try {
    if (hints) {
      var value = hints[name]
      if (value !== undefined && value !== null) return String(value)
    }
  } catch (e) {}
  return ""
}

// Notification bodies may carry a little markup; the island shows text.
function plainText(value) {
  return String(value || "")
    .replace(/<br\s*\/?>/gi, " ")
    .replace(/<[^>]*>/g, "")
    .replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, "\"")
    .replace(/&#39;|&apos;/g, "'").replace(/&amp;/g, "&")
    .replace(/\s+/g, " ")
    .trim()
}

// Omarchy's OSD payloads ({ icon, message, value, max, duration }, as sent by
// `omarchy osd` and its callers), mapped onto island HUDs. `show` says
// whether volume and brightness levels should appear ({ volume, brightness });
// returns null for a payload the island should drop.
function osdGlyph(name) {
  var n = String(name || "").toLowerCase()
  if (n.indexOf("microphone-muted") === 0 || n === "microphone-off" || n === "mic-muted" || n === "mic-off") return "󰍭"
  if (n === "microphone" || n === "mic") return "󰍬"
  if (n === "keyboard") return "󰌌"
  if (n === "brightness" || n === "display") return "󰃠"
  if (n === "touchpad") return "󰟸"
  if (n === "touch" || n === "touchscreen") return "󰝁"
  if (n === "reboot" || n === "restart") return "󰜉"
  if (n === "shutdown" || n === "power" || n === "poweroff") return "󰐥"
  if (n === "logout" || n === "sign-out" || n === "leave") return "󰍃"
  if (n.indexOf("media") === 0 || n.indexOf("player") === 0) return "󰝚"
  if (n === "volume-muted" || n === "volume-mute" || n === "muted" || n === "mute") return "󰝟"
  if (n.indexOf("volume") === 0) return "󰕾"
  return String(name || "")
}

function osdHud(payload, show) {
  var p = payload || {}
  var key = String(p.icon || "").toLowerCase()
  var message = String(p.message || "")
  var max = Math.max(1, parseInt(p.max || "100", 10) || 100)
  var raw = parseInt(p.value, 10)
  var hasProgress = p.value !== undefined && p.value !== "" && !isNaN(raw) && message === ""
  var parsedDuration = parseInt(p.duration, 10)
  var duration = isNaN(parsedDuration) ? 1500 : Math.max(1500, parsedDuration)
  var volume = key.indexOf("volume") === 0 || key === "muted" || key === "mute"
  var off = /muted|-off$|^mute$/.test(key) || / disabled$/i.test(message)

  if (hasProgress) {
    var level = clamp01(raw / max)
    if (volume && !show.volume) return null
    if (key === "brightness" && !show.brightness) return null
    return {
      key: volume ? "volume" : (key === "brightness" ? "brightness" : "osd"),
      layout: "progress",
      icon: volume ? volumeIcon(level, off) : (key === "brightness" ? brightnessIcon(level) : osdGlyph(p.icon)),
      value: level,
      valueText: Math.round(level * 100) + "%",
      dim: off,
      duration: duration
    }
  }
  if (!message && !p.icon) return null
  return {
    key: "osd",
    layout: "label",
    // Switching outputs sends the device name with a volume icon.
    label: message,
    valueText: "",
    icon: osdGlyph(p.icon),
    dim: off,
    duration: duration
  }
}

// Every setting and its default, in the README's order. The island writes
// the missing ones into its shell.json entry so they can be edited in place.
var defaultSettings = {
  style: "notch",
  background: "theme",
  idle: "pill",
  idleFace: "ticker",
  scale: 1,
  topMargin: 6,
  reserveSpace: true,
  keybind: "SUPER + ALT + I",
  monitor: "primary",
  layer: "top",
  expandOnHover: false,
  clockFormat: "h:mm AP",
  mediaLingerSeconds: 30,
  notchWidth: 0,
  notchHeight: 0,
  notchRadius: 0,
  visualizerColor: "accent",
  textFont: "theme",
  calendars: [],
  calendarLeadMinutes: 15,
  holidays: "auto",
  timerSound: true,
  bluetooth: true,
  camera: true,
  calendar: true,
  notifications: true,
  inbox: true,
  osd: true,
  volume: true,
  brightness: true,
  charging: true,
  trackChange: true,
  recording: true,
  mic: true
}

function missingSettings(settings) {
  var s = settings || {}
  return Object.keys(defaultSettings).filter(function(k) { return !(k in s) })
}

// Hyprland's modifier mask for a key like "SUPER + ALT + I", and the key.
function parseKeybind(text) {
  var raw = String(text || "")
  if (!/^[\w+: .\t-]+$/.test(raw)) return null
  var parts = raw.split("+").map(function(p) { return p.trim() })
  var key = parts[parts.length - 1]
  if (!/^(?:[\w.-]+|code:[0-9]+)$/i.test(key)) return null
  var bits = { SHIFT: 1, CAPS: 2, CTRL: 4, CONTROL: 4, ALT: 8, MOD1: 8, MOD2: 16, MOD3: 32,
               SUPER: 64, WIN: 64, LOGO: 64, MOD4: 64, MOD5: 128 }
  var mask = 0
  for (var i = 0; i < parts.length - 1; i++) {
    var bit = bits[parts[i].toUpperCase()]
    if (bit === undefined) return null
    mask |= bit
  }
  return { mask: mask, key: key }
}
