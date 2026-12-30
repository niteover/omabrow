import QtQuick

// Общая маленькая плашка в высоту брови: значок слева от камеры, значение
// справа. Цвет несёт знак.
Item {
  id: view
  property var island: null
  property string glyph: ""
  property string image: ""        // портрет вместо знака
  property string value: ""
  property string middle: ""       // видно только там, где нет выреза камеры
  property bool paired: false      // число рядом со значком, а не за камерой
  property color ink: island.ink   // значение
  property color tone: ink         // знак

  AlbumArt {
    visible: view.image !== ""
    x: island.s(9)
    anchors.verticalCenter: parent.verticalCenter
    width: island.s(20); height: width
    radius: 5
    source: view.image
    back: island.body
    fontFamily: island.fontFamily
  }
  Label {
    id: mark
    visible: view.image === ""
    island: view.island
    anchors.left: parent.left
    anchors.leftMargin: island.s(view.paired ? 8 : 12)
    anchors.verticalCenter: parent.verticalCenter
    text: view.glyph
    font.family: island.fontFamily
    size: view.paired ? 15 : 16
    color: view.tone
  }

  Label {
    visible: !(island.notchSize.w > 0) && text !== ""
    island: view.island
    anchors.left: mark.right
    anchors.leftMargin: island.s(8)
    anchors.right: number.left
    anchors.rightMargin: island.s(8)
    anchors.verticalCenter: parent.verticalCenter
    text: view.middle
    size: 12
    color: view.ink
  }

  Label {
    id: number
    island: view.island
    x: view.paired ? mark.x + mark.width + island.s(4) : parent.width - width - island.s(12)
    anchors.verticalCenter: parent.verticalCenter
    text: view.value
    font.bold: true
    size: view.paired ? 12 : 14
    color: view.ink
  }
}
