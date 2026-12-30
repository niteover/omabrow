import QtQuick

// Дело, о котором сообщает скрипт, раскрытое: значок, название, ход сегментами.
Item {
  id: view
  property var island: null
  readonly property var item: island.activity
  readonly property bool measured: !!item && item.progress >= 0

  AlbumArt {
    visible: !!view.item && view.item.image !== ""
    anchors.centerIn: mark
    width: island.s(44); height: width
    radius: 10
    source: view.item ? view.item.image : ""
    back: island.body
    fontFamily: island.fontFamily
  }
  Label {
    id: mark
    opacity: view.item && view.item.image !== "" ? 0 : 1
    island: view.island
    x: island.s(20)
    anchors.verticalCenter: parent.verticalCenter
    text: view.item ? view.item.icon : ""
    font.family: island.fontFamily
    size: 30
    color: island.toneOf("activity")
  }
  IconButton {
    id: close
    anchors.right: parent.right
    anchors.rightMargin: island.s(14)
    anchors.verticalCenter: parent.verticalCenter
    glyph: "󰅖"
    glyphSize: island.f(15)
    color: island.ink
    fontFamily: island.fontFamily
    onClicked: {
      if (view.item) island.endActivity(view.item.id)
      island.collapse()
    }
  }
  Column {
    anchors.left: mark.right
    anchors.leftMargin: island.s(16)
    anchors.right: close.left
    anchors.rightMargin: island.s(12)
    anchors.verticalCenter: parent.verticalCenter
    spacing: island.s(3)

    Item {
      width: parent.width
      height: title.implicitHeight
      Label { id: title; island: view.island; anchors.left: parent.left; anchors.right: number.left; anchors.rightMargin: island.s(8)
        text: view.item ? view.item.title : ""; font.bold: true; size: 15 }
      Label { id: number; island: view.island; anchors.right: parent.right; text: island.activityValue; display: true; size: 14 }
    }
    Label { island: view.island; width: parent.width; visible: text !== ""; text: view.item ? view.item.subtitle : ""; size: 12; color: island.inkDim }
    Segments {
      visible: view.measured
      height: island.s(10)
      spacing: island.s(3)
      count: 24
      cell: Math.floor((parent.width - spacing * 23) / 24)
      value: view.measured ? view.item.progress : 0
      on: island.toneOf("activity")
      off: island.line
    }
  }
}
