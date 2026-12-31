import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io
import "../IslandModel.js" as Model
import "../words.js" as W

// Дела, о которых бровь узнаёт сама: файл качается в «Загрузки».
// Показывает их Activities, здесь только источники. В покое ничего не опрашивается.
Item {
  id: chores
  property var activities: null
  property var island: null
  property string folder: Quickshell.env("HOME") + "/Downloads"

  // ---- загрузки. Браузер не говорит, сколько всего, поэтому показываем, сколько уже есть.
  // Файл узнаём по номеру на диске: при переименовании в готовый он не меняется,
  // поэтому отмену и чужие файлы за «скачано» не примем.
  FolderListModel {
    id: partial
    folder: "file://" + chores.folder
    nameFilters: ["*.crdownload", "*.part", "*.aria2"]
    showDirs: false
    onCountChanged: kick.restart()
  }
  property var known: []         // номера недокачанных с прошлого раза
  property bool loading: false   // хоть один из них ещё растёт
  Timer { id: kick; interval: 300; onTriggered: measure.look() }
  // Брошенная загрузка (две минуты без движения) бровь не занимает, проверяем её раз в минуту.
  Timer { interval: chores.loading ? 2000 : 60000; repeat: true; running: chores.known.length > 0; onTriggered: measure.look() }
  Process {
    id: measure
    function look() {
      if (running) { kick.restart(); return }
      command = ["sh", "-c", 'cd "$1" || exit 0; shift\n'
        + 'for f in *.crdownload *.part *.aria2; do [ -f "$f" ] || continue; case "$f" in *.aria2) f=${f%.aria2};; esac; stat -c "T %i %s %Y" -- "$f"; done 2>/dev/null\n'
        + 'for i in "$@"; do find . -maxdepth 1 -type f -inum "$i" ! -name "*.crdownload" ! -name "*.part" ! -name "*.aria2" -printf "F %i %f\\n"; done', "sh", chores.folder].concat(chores.known)
      running = true
    }
    stdout: StdioCollector { onStreamFinished: chores.measured(text) }
  }
  function measured(text) {
    var ids = [], fresh = 0, total = 0, done = [], finished = []
    text.split("\n").forEach(function(l) {
      var w = l.split(" ")
      if (w[0] === "T" && ids.indexOf(w[1]) === -1) {
        ids.push(w[1])
        if (Date.now() / 1000 - Number(w[3]) < 120) { fresh++; total += Number(w[2]) }
      }
      if (w[0] === "F") finished.push(w)
    })
    finished.forEach(function(w) {
      if (ids.indexOf(w[1]) === -1) done.push(w.slice(2).join(" "))
    })
    known = ids
    if (fresh > 0) activities.update("download", { title: fresh > 1 ? W.f("downloads", fresh) : W.t("download"),
      subtitle: W.f("already", Model.sizeText(total, false)), icon: "\u{F01DA}", value: Model.sizeText(total, true), color: "mint" })
    else if (loading) activities.end("download", "")
    loading = fresh > 0
    if (done.length > 0) island.toast({ title: W.t("downloaded"), body: done.join(", "), icon: "\u{F01DA}", color: "mint", duration: 4000 })
  }

}
