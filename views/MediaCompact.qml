import QtQuick
import "../IslandModel.js" as Model

// Свёрнуто: слева обложка (у музыки пластинка), справа у музыки эквалайзер,
// у ролика сколько осталось, у эфира красная точка. Без выреза камеры между
// ними помещается название.
Item {
  id: view
  property var island: null
  readonly property bool live: island.mediaKind === "live"
  readonly property bool timed: island.mediaKind === "video" && island.mediaLength > 0

  readonly property bool silent: island.radio.on && island.radio.muted

  AlbumArt {
    id: art
    anchors.left: parent.left
    anchors.leftMargin: island.s(9)
    anchors.verticalCenter: parent.verticalCenter
    width: island.s(20)
    height: width
    disc: island.mediaDisc
    placeholder: island.mediaGlyph
    radius: 5
    source: island.mediaArt
    back: island.body
    tint: island.accentColor
    fontFamily: island.fontFamily
  }

  Item {
    id: side
    anchors.right: parent.right
    anchors.rightMargin: island.s(view.timed ? 7 : 10)
    anchors.verticalCenter: parent.verticalCenter
    width: view.timed ? left.implicitWidth : view.live ? dot.width : viz.width
    height: parent.height

    Visualizer {
      id: viz
      visible: !view.live && !view.timed && !view.silent
      anchors.verticalCenter: parent.verticalCenter
      playing: visible && island.mediaPlaying && island.awake
      color: island.mediaPlaying ? island.mediaTint : island.inkDim
      barWidth: island.s(3)
      maxHeight: island.s(14)
    }
    // У радио выключен звук: полоски не пляшут.
    Label { island: view.island; visible: view.silent; anchors.centerIn: parent; text: "󰝟"; font.family: island.fontFamily; size: 15; color: island.inkDim }
    Label {
      id: left
      visible: view.timed
      island: view.island
      anchors.verticalCenter: parent.verticalCenter
      text: Model.formatLeft(island.mediaLength - island.mediaPosition)
      font.bold: true
      size: 12
      color: island.mediaPlaying ? island.ink : island.inkDim
    }
    Rectangle {
      id: dot
      visible: view.live
      anchors.verticalCenter: parent.verticalCenter
      width: island.s(8)
      height: width
      radius: width / 2
      color: island.urgentColor
      opacity: island.mediaPlaying ? 1 : 0.45
    }
  }

  Label {
    visible: !(island.notchSize.w > 0)
    island: view.island
    anchors.left: art.right
    anchors.leftMargin: island.s(8)
    anchors.right: side.left
    anchors.rightMargin: island.s(8)
    anchors.verticalCenter: parent.verticalCenter
    text: island.mediaTitle
    size: 12
  }
}
