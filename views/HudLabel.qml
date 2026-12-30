import QtQuick

// Короткая строка под бровью: значок, слова, значение.
Item {
  id: view
  property var island: null
  readonly property var hud: island.hud || ({})

  Label {
    id: mark
    island: view.island
    anchors.left: parent.left
    anchors.leftMargin: island.s(14)
    anchors.verticalCenter: parent.verticalCenter
    text: view.hud.icon || ""
    font.family: island.fontFamily
    size: 17
    color: island.markColor(view.hud.color)
  }
  Label {
    island: view.island
    anchors.left: mark.right
    anchors.leftMargin: island.s(10)
    anchors.right: number.left
    anchors.rightMargin: island.s(10)
    anchors.verticalCenter: parent.verticalCenter
    text: view.hud.label || ""
    size: 13
  }
  Label {
    id: number
    island: view.island
    anchors.right: parent.right
    anchors.rightMargin: island.s(14)
    anchors.verticalCenter: parent.verticalCenter
    text: view.hud.valueText || ""
    font.bold: true
    size: 14
    color: island.ink
  }
}
