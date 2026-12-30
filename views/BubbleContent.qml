import QtQuick

// Второе живое дело рядом с островом: одна плашка со значком.
Item {
  id: view
  property var island: null
  property string kind: ""
  readonly property color ink: kind === "recording" ? island.inkOn(island.urgentColor) : island.toneOf(kind)

  AlbumArt {
    anchors.centerIn: parent
    visible: view.kind === "media"
    width: island.s(20)
    height: width
    disc: island.mediaDisc
    placeholder: island.mediaGlyph
    radius: 5
    source: visible ? island.mediaArt : ""
    back: island.surface
    tint: island.accentColor
    fontFamily: island.fontFamily
  }
  // Кто-то работает: его логотип крутится. Все ждут: сколько их.
  Mark {
    readonly property var who: island.limits.working[0] || null
    anchors.centerIn: parent
    visible: view.kind === "agents" && who !== null
    size: island.s(20)
    tint: who ? who.color : "transparent"
    flip: !!who && who.name === "codex"
    busy: visible
    source: who ? Qt.resolvedUrl("../assets/marks/" + who.name + ".svg") : ""
  }
  Rectangle {
    anchors.centerIn: parent
    visible: view.kind === "agents" && island.limits.working.length === 0
    width: island.s(20); height: island.s(18); radius: 5
    color: island.accentColor
    Label { island: view.island; anchors.centerIn: parent; text: island.limits.waiting; display: true; size: 11; color: island.voidColor }
  }
  Label {
    island: view.island
    anchors.centerIn: parent
    visible: view.kind !== "media" && view.kind !== "agents"
    text: island.glyphOf(view.kind)
    font.family: island.fontFamily
    size: 15
    color: view.ink
  }
}
