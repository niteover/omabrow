import QtQuick

// Вкладки раскрытой брови: музыка, время с лимитами, полка слева от камеры, колокольчик
// справа. Есть у каждого раскрытого вида и у карточки уведомления, поэтому ничто ничего не заслоняет.
Row {
  id: tabs
  property var island: null
  property var keys: ["media", "home", "shelf"]
  readonly property color ink: island.ink
  readonly property string now: ({ "media-expanded": "media", "recording-media-expanded": "media", "inbox-expanded": "inbox", "idle-expanded": "home", "shelf-expanded": "shelf" })[island.view] || ""
  spacing: island.s(2)
  Repeater {
    model: [
      { key: "media", glyph: 0xF075A, on: tabs.island.hasMedia },
      { key: "home", glyph: 0xF04C5, on: true },
      { key: "shelf", glyph: 0xF0120, on: true },
      { key: "inbox", glyph: 0xF009A, on: (tabs.island.showInbox && tabs.island.inbox.length > 0) || tabs.now === "inbox" }
    ].filter(function(t) { return tabs.keys.indexOf(t.key) !== -1 })
    Rectangle {
      id: tab
      required property var modelData
      readonly property bool current: tabs.now === modelData.key
      readonly property int count: modelData.key === "shelf" ? tabs.island.shelf.files.length : modelData.key === "inbox" ? tabs.island.inbox.length : 0
      visible: modelData.on
      width: Math.max(tabs.island.s(32), inside.implicitWidth + tabs.island.s(14)); height: tabs.island.s(24)
      radius: 8
      color: current ? Qt.alpha(tabs.ink, 0.17) : press.containsMouse ? Qt.alpha(tabs.ink, 0.1) : "transparent"
      Row {
        id: inside
        anchors.centerIn: parent
        spacing: tabs.island.s(4)
        Label { island: tabs.island; anchors.verticalCenter: parent.verticalCenter; text: String.fromCodePoint(tab.modelData.glyph); font.family: tabs.island.fontFamily; size: 15
          color: tab.count > 0 && tab.modelData.key === "shelf" && tabs.keys.length > 1 && Qt.colorEqual(tabs.ink, tabs.island.fg) ? tabs.island.amber : tab.current || press.containsMouse || tab.count > 0 ? tabs.ink : Qt.alpha(tabs.ink, 0.62) }
        Label { island: tabs.island; anchors.verticalCenter: parent.verticalCenter; visible: tab.count > 0; text: tab.count; font.bold: true; size: 12; color: tabs.ink }
      }
      MouseArea { id: press; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: tabs.island.showTab(tab.modelData.key) }
    }
  }
}
