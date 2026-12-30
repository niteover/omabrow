import QtQuick

// Вкладки раскрытой брови: музыка, время с лимитами, полка. Стоят в пустой полосе
// слева от камеры, поэтому музыка больше ничего не заслоняет.
Row {
  id: tabs
  property var island: null
  readonly property string now: ({ "media-expanded": "media", "idle-expanded": "home", "shelf-expanded": "shelf" })[island.view] || ""
  spacing: island.s(2)
  Repeater {
    model: [
      { key: "media", glyph: 0xF075A, on: tabs.island.hasMedia },
      { key: "home", glyph: 0xF04C5, on: true },
      { key: "shelf", glyph: 0xF0120, on: true }
    ]
    Rectangle {
      id: tab
      required property var modelData
      readonly property bool current: tabs.now === modelData.key
      readonly property int count: modelData.key === "shelf" ? tabs.island.shelf.files.length : 0
      visible: modelData.on
      width: Math.max(tabs.island.s(32), inside.implicitWidth + tabs.island.s(14)); height: tabs.island.s(24)
      radius: 8
      color: current ? tabs.island.line : press.containsMouse ? tabs.island.plate : "transparent"
      Row {
        id: inside
        anchors.centerIn: parent
        spacing: tabs.island.s(4)
        Label { island: tabs.island; anchors.verticalCenter: parent.verticalCenter; text: String.fromCodePoint(tab.modelData.glyph); font.family: tabs.island.fontFamily; size: 15
          color: tab.count > 0 ? tabs.island.amber : tab.current || press.containsMouse ? tabs.island.fg : tabs.island.fgDim }
        Label { island: tabs.island; anchors.verticalCenter: parent.verticalCenter; visible: tab.count > 0; text: tab.count; font.bold: true; size: 12; color: tabs.island.fg }
      }
      MouseArea { id: press; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: tabs.island.showTab(tab.modelData.key) }
    }
  }
}
