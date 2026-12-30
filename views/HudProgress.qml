import QtQuick

// Громкость и яркость: значок и число слева от камеры, сегменты справа.
Item {
  id: view
  property var island: null
  readonly property var hud: island.hud || ({})
  readonly property real value: Math.max(0, Math.min(1, Number(hud.value) || 0))

  Label {
    id: mark
    island: view.island
    anchors.left: parent.left
    anchors.leftMargin: island.s(12)
    anchors.verticalCenter: parent.verticalCenter
    text: view.hud.icon || ""
    font.family: island.fontFamily
    size: 16
    color: view.hud.dim ? island.inkDim : island.ink
  }
  Label {
    island: view.island
    anchors.left: mark.right
    anchors.leftMargin: island.s(8)
    anchors.verticalCenter: parent.verticalCenter
    visible: !view.hud.dim
    text: String(view.hud.valueText || "").replace("%", "")
    font.bold: true
    size: 14
  }
  Segments {
    anchors.right: parent.right
    anchors.rightMargin: island.s(12)
    anchors.verticalCenter: parent.verticalCenter
    height: island.s(14)
    spacing: island.s(3)
    cell: island.s(4)
    value: view.value
    on: island.accentColor
    off: island.line
  }
}
