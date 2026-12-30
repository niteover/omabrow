import QtQuick

// Строка текста острова. Всегда PlainText: сюда попадает чужой текст.
Text {
  property var island: null
  property real size: 13
  property bool display: false   // крупные имена и цифры
  property bool ticking: !display // цифры одной ширины, чтобы не дрожали

  textFormat: Text.PlainText
  renderType: Text.NativeRendering
  elide: Text.ElideRight
  font.family: display ? island.displayFamily : island.textFamily
  font.pixelSize: island.f(size)
  font.features: ({ "tnum": ticking ? 1 : 0 })
  color: island.ink
}
