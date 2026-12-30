import QtQuick

// Сообщение от скрипта или таймера: цветная плашка под бровью.
Item {
  id: view
  property var island: null
  readonly property var hud: island.hud || ({})

  Label {
    id: mark
    island: view.island
    anchors.left: parent.left
    anchors.leftMargin: island.s(18)
    anchors.verticalCenter: parent.verticalCenter
    text: view.hud.icon || "󰂚"
    font.family: island.fontFamily
    size: 24
    color: island.markColor(view.hud.color)
  }
  Column {
    anchors.left: mark.right
    anchors.leftMargin: island.s(14)
    anchors.right: parent.right
    anchors.rightMargin: island.s(18)
    anchors.verticalCenter: parent.verticalCenter
    spacing: island.s(1)
    Label { island: view.island; width: parent.width; text: view.hud.title || ""; display: true; size: 16 }
    Label { island: view.island; width: parent.width; visible: text !== ""; text: view.hud.body || ""; size: 13 }
  }
}
