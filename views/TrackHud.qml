import QtQuick

// Сменилась песня: одна строка под бровью.
Item {
  id: view
  property var island: null

  AlbumArt {
    id: art
    anchors.left: parent.left
    anchors.leftMargin: island.s(12)
    anchors.verticalCenter: parent.verticalCenter
    width: island.s(24)
    height: width
    disc: island.mediaDisc
    placeholder: island.mediaGlyph
    radius: 5
    source: island.mediaArt
    back: island.body
    tint: island.accentColor
    fontFamily: island.fontFamily
  }
  Label {
    id: title
    island: view.island
    anchors.left: art.right
    anchors.leftMargin: island.s(10)
    anchors.verticalCenter: parent.verticalCenter
    width: Math.min(implicitWidth, view.width - x - island.s(14) - Math.min(artist.implicitWidth, island.s(90)) - island.s(8))
    text: island.mediaTitle
    font.bold: true
    size: 13
  }
  Label {
    id: artist
    island: view.island
    anchors.left: title.right
    anchors.leftMargin: island.s(8)
    anchors.right: parent.right
    anchors.rightMargin: island.s(14)
    anchors.verticalCenter: parent.verticalCenter
    text: island.mediaArtist
    size: 13
    color: island.inkDim
  }
}
