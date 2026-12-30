import QtQuick
import Quickshell
import Quickshell.Io
import "../IslandModel.js" as Model

// Полка: файлы, которые притащили к брови и пока не забрали. Держим только пути,
// сами файлы лежат на своих местах; убрать с полки не значит удалить.
Item {
  id: shelf
  property var files: []
  property bool dragging: false   // файл сейчас вытаскивают отсюда
  function add(urls) { files = Model.shelfAdd(files, Model.toList(urls)); save() }
  function remove(path) { files = files.filter(function(f) { return f !== path }); save() }
  function clear() { files = []; save() }
  function save() { store.setText(JSON.stringify(files)) }
  FileView {
    id: store
    path: Quickshell.env("HOME") + "/.local/state/omarchy/dynamic-island/shelf.json"
    printErrors: false
    atomicWrites: true
    onLoaded: { try { shelf.files = Model.shelfAdd([], JSON.parse(text())) } catch (e) {} }
  }
}
