import QtQuick
import Quickshell
import Quickshell.Io
import "../IslandModel.js" as Model

// Всё про Клода и Кодекса: расход лимитов (файлы пишет Omarchy), сколько чатов открыто,
// ждёт и работает (chats.sh), переход в ждущий чат (jump.sh), смена аккаунта Кодекса.
Item {
  id: root
  readonly property string home: Quickshell.env("HOME")
  readonly property string dir: home + "/.local/state/omarchy/agents/usage/"
  property var claude: ({})
  property var codex: ({})
  property date now: new Date()
  readonly property var rows: [
    { name: "claude", color: "#ff7a3d", use: Model.usage(claude, now), chat: chats.claude || none },
    { name: "codex", color: "#a9d8c2", use: Model.usage(codexNow, now), chat: chats.codex || none }
  ]
  readonly property var none: ({ open: 0, wait: 0, work: 0 })
  property var chats: ({})
  readonly property var working: rows.filter(function(r) { return r.chat.work > 0 })
  readonly property int waiting: rows.reduce(function(n, r) { return n + r.chat.wait }, 0)
  readonly property bool lively: working.length > 0 || waiting > 0
  function script(name) { return Qt.resolvedUrl(name).toString().replace("file://", "") }
  function jump(name) { Quickshell.execDetached(["bash", script("jump.sh"), name]) }
  // Хук Клода трогает файл changed при каждой смене, Кодекса видно только опросом.
  Timer { interval: 5000; repeat: true; running: true; triggeredOnStart: true; onTriggered: if (!count.running) count.running = true }
  FileView { path: root.home + "/.local/state/omapult/agents/changed"; watchChanges: true; printErrors: false; onFileChanged: { reload(); if (!count.running) count.running = true } }
  Process {
    id: count
    command: ["bash", root.script("chats.sh")]
    stdout: StdioCollector { onStreamFinished: { var next = Model.chatCounts(text); if (JSON.stringify(next) !== JSON.stringify(root.chats)) root.chats = next } }
  }

  // Выбранный аккаунт помним сами, пока Omarchy не переписала файл.
  property string picked: ""
  readonly property var accounts: { var a = Model.toList(codex.accounts); return a.length > 1 ? a : [] }
  function isActive(a) { return picked !== "" ? a.id === picked : a.active === true }
  readonly property var codexNow: {
    var a = accounts.filter(function(x) { return x.id === root.picked })[0]
    return a ? { limits: a.limits, limitsStale: a.stale, limitsFetchedAt: a.fetchedAt } : codex
  }
  function use(a) {
    if (isActive(a) || change.running) return
    picked = a.id
    change.command = ["omarchy-agent-account-use", "codex", String(a.id)]
    change.running = true
  }
  Process { id: change; onExited: function(code) { if (code !== 0) root.picked = ""; else forget.restart() } }
  Timer { id: forget; interval: 20000; onTriggered: root.picked = "" }

  Timer { interval: 60000; repeat: true; running: true; onTriggered: root.refresh() }
  function refresh() { now = new Date() }
  function parse(text) { try { return JSON.parse(text) || {} } catch (e) { return {} } }
  FileView { path: root.dir + "claude.json"; watchChanges: true; printErrors: false; onFileChanged: reload(); onLoaded: { root.claude = root.parse(text()); root.refresh() } }
  FileView { path: root.dir + "codex.json"; watchChanges: true; printErrors: false; onFileChanged: reload(); onLoaded: { root.codex = root.parse(text()); root.refresh() } }
}
