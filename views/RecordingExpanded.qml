import QtQuick
import "../IslandModel.js" as Model
import "../words.js" as W

// Идёт запись экрана: время и «стоп». Если играет музыка, она на чёрной
// плашке ниже.
Item {
  id: view
  property var island: null
  readonly property int pad: island.s(16)

  Item {
    id: row
    x: view.pad
    y: view.pad
    width: parent.width - view.pad * 2
    height: island.s(40)

    Label { id: dot; island: view.island; anchors.left: parent.left; anchors.leftMargin: island.s(6); anchors.verticalCenter: parent.verticalCenter
      text: "󰑊"; font.family: island.fontFamily; size: 24 }
    Label { island: view.island; anchors.left: dot.right; anchors.leftMargin: island.s(12); anchors.verticalCenter: parent.verticalCenter
      text: Model.formatTime(island.recordingElapsed); display: true; ticking: true; size: 26 }

    Rectangle {
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      height: island.s(34)
      width: word.implicitWidth + island.s(28)
      radius: 8
      color: stop.containsMouse ? island.bone : island.ink
      Label { id: word; island: view.island; anchors.centerIn: parent; text: W.t("stopRec"); font.bold: true; size: 13
        color: stop.containsMouse ? island.voidColor : island.body }
      MouseArea {
        id: stop
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: island.stopRecording()
      }
    }
  }

  Rectangle {
    visible: island.hasMedia
    x: island.s(10)
    y: row.y + row.height + island.s(12)
    width: parent.width - island.s(20)
    height: parent.height - y - island.s(10)
    radius: 14
    color: island.voidColor

    AlbumArt {
      id: art
      x: island.s(10)
      anchors.verticalCenter: parent.verticalCenter
      width: island.s(36)
      height: width
      disc: island.mediaKind === "music"
      source: island.mediaArt
      back: parent.color
      tint: island.accentColor
      fontFamily: island.fontFamily
    }
    Column {
      anchors.left: art.right
      anchors.leftMargin: island.s(10)
      anchors.right: controls.left
      anchors.rightMargin: island.s(8)
      anchors.verticalCenter: parent.verticalCenter
      Label { island: view.island; width: parent.width; text: island.mediaTitle; font.bold: true; size: 13; color: island.bone }
      Label { island: view.island; width: parent.width; visible: text !== ""; text: island.mediaArtist; size: 11; color: island.fgDim }
    }
    Row {
      id: controls
      anchors.right: parent.right
      anchors.rightMargin: island.s(8)
      anchors.verticalCenter: parent.verticalCenter
      IconButton { glyph: "󰒮"; glyphSize: island.f(16); color: island.bone; fontFamily: island.fontFamily; visible: island.mediaCanPrevious; onClicked: island.mediaPrevious() }
      IconButton { glyph: island.mediaPlaying ? "󰏤" : "󰐊"; glyphSize: island.f(16); color: island.accentColor; fontFamily: island.fontFamily; onClicked: island.mediaToggle() }
      IconButton { glyph: "󰒭"; glyphSize: island.f(16); color: island.bone; fontFamily: island.fontFamily; visible: island.mediaCanNext; onClicked: island.mediaNext() }
    }
  }
}
