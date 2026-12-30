import QtQuick
import Quickshell
import Quickshell.Io
import "../IslandModel.js" as Model
import "../words.js" as W

// Радио целиком: что за станция, играет ли, подключается или упала. Всё берём из
// файла состояния Radio Atlas: при обрыве плеер системе о себе ничего не говорит,
// и бровь теряла радио вместе с кнопками. Оборвалось само, само и переподключаем.
// Сердечко записывает песню в ~/Documents/Radio favorites.md.
Item {
  id: radio
  property bool on: false        // в брови сейчас радио
  property var player: null      // его пульт (MPRIS)
  property var snap: ({})
  readonly property bool active: snap.running === true && snap.stopped !== true
  readonly property string error: active ? String(snap.error || "") : ""
  readonly property bool connecting: active && error === "" && snap.loaded !== true && snap.paused !== true
  readonly property bool playing: active && error === "" && snap.loaded === true && snap.paused !== true
  readonly property bool muted: active && snap.muted === true
  readonly property bool many: active && Number(snap.playlistCount) > 1
  readonly property string station: String((snap.station || {}).name || "")
  readonly property string track: active && error === "" && snap.loaded === true ? Model.radioTitle(snap.title, station) : ""
  readonly property var parts: Model.songParts(track)
  readonly property string note: error !== "" ? (again.running ? W.t("radioLost") : W.t("radioDead")) : connecting ? W.t("radioWait") : ""
  property string art: ""        // логотип станции, при обрыве остаётся

  FileView {
    path: Quickshell.env("XDG_RUNTIME_DIR") + "/omarchy-radio-atlas/status.json"
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: { try { radio.take(JSON.parse(text()) || {}) } catch (e) {} }
    onLoadFailed: radio.take({})
  }
  function take(next) {
    var moved = String((next.station || {}).uuid || "") !== String((snap.station || {}).uuid || "")
    if (moved) tries = 0
    if (moved || next.artwork) art = String(next.artwork || "")
    snap = next
    if (!active) wanted = false
    else if (error === "") wanted = playing || connecting
  }

  // ---- переподключение: три попытки. Только если радио играло при нас и его не ставили на паузу.
  property bool wanted: false
  property int tries: 0
  Timer {
    id: again
    interval: [2000, 8000, 20000][Math.min(2, radio.tries)]
    repeat: true
    running: radio.error !== "" && radio.wanted && radio.tries < 3 && radio.player !== null
    onTriggered: { radio.tries++; radio.player.play() }
  }
  Timer { interval: 20000; running: radio.playing; onTriggered: radio.tries = 0 }

  // ---- кнопки
  property double pausedAt: 0
  readonly property bool paused: active && error === "" && snap.paused === true
  onPausedChanged: pausedAt = paused ? Date.now() : 0
  function toggle() {
    if (!player) return
    if (error !== "") { tries = 0; wanted = true; player.play(); return }
    // После долгой паузы в запасе старый звук: подключаемся к эфиру заново.
    if (paused && Date.now() - pausedAt > 30000) { player.stop(); player.play(); return }
    player.togglePlaying()
  }
  function command(action) {
    if (action === "stop") wanted = false   // выключают: больше не переподключаемся
    Quickshell.execDetached([Quickshell.env("HOME") + "/.config/omarchy/plugins/akshar.radio-atlas/radio-player", action])
  }

  // ---- песни: последние пять, переживают перезапуск оболочки (до выключения ноутбука)
  property var songs: []
  property var where: ({})       // на какой станции играла
  readonly property string song: parts.artist !== "" ? track : ""
  readonly property var past: songs.filter(function(s) { return s !== radio.song })
  onSongChanged: settle.restart()
  onPlayingChanged: if (playing) settle.restart()
  Timer { id: settle; interval: 1200; onTriggered: {
    if (!radio.playing || radio.song === "") return
    var next = Model.songHistory(radio.songs, radio.song, radio.station)
    if (next === radio.songs) return
    var place = {}
    next.forEach(function(s) { place[s] = s === radio.song ? radio.station : radio.where[s] || "" })
    radio.where = place
    radio.songs = next
    memory.setText(JSON.stringify({ songs: next, where: place }))
  } }
  FileView {
    id: memory
    path: Quickshell.env("XDG_RUNTIME_DIR") + "/pult-radio-pesni.json"
    printErrors: false
    onLoaded: { try {
      var old = JSON.parse(text())
      if (radio.songs.length > 0) return
      radio.where = old.where || {}
      radio.songs = Model.toList(old.songs || old).map(String).slice(0, 5)
    } catch (e) {} }
  }

  // ---- любимое: обычная заметка, правки из неё бровь видит сразу
  property string page: ""
  readonly property var liked: Model.likedSongs(page)
  function isLiked(song) { return liked.indexOf(Model.likeName(song)) !== -1 }
  function like(song) {
    page = Model.likeToggle(page, song, where[song] || (song === radio.song ? station : ""), new Date())
    file.setText(page)
  }
  FileView {
    id: file
    path: Quickshell.env("HOME") + "/Documents/Radio favorites.md"
    watchChanges: true
    printErrors: false
    atomicWrites: true
    onFileChanged: reload()
    onLoaded: radio.page = text()
    onLoadFailed: radio.page = ""
    onSaveFailed: reload()   // не записалось, значит, и сердечко гаснет
  }
}
