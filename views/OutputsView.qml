import QtQuick
import "../words.js" as W

// Куда идёт звук: колонки, наушники, HDMI. Щелчок переключает.
Item {
  id: view
  property var island: null
  readonly property int pad: island.s(12)
  readonly property int side: island.s(24)

  IconButton {
    id: back
    x: view.side
    y: view.pad
    glyph: "󰁍"
    glyphSize: island.f(13)
    color: island.fg
    fontFamily: island.fontFamily
    onClicked: island.closeOutputs()
  }
  Label { island: view.island; anchors.left: back.right; anchors.leftMargin: island.s(6); anchors.verticalCenter: back.verticalCenter; text: W.t("playOn"); font.bold: true }

  Flickable {
    x: view.side
    y: island.s(46)
    width: parent.width - view.side * 2
    height: parent.height - y - view.pad
    contentHeight: rows.implicitHeight
    interactive: contentHeight > height
    boundsBehavior: Flickable.StopAtBounds
    clip: true
  Column {
    id: rows
    width: parent.width
    spacing: island.s(4)

    Repeater {
      model: island.audioOutputs
      Rectangle {
        id: row
        required property var modelData
        readonly property bool current: !!island.sink && island.sink.id === modelData.id
        readonly property color ink: current ? "#ffffff" : island.fg
        width: parent.width
        height: island.s(40)
        radius: 14
        color: current ? island.cobalt : (rowMouse.containsMouse ? island.line : island.plate)
        Label { id: glyph; island: view.island; x: island.s(14); anchors.verticalCenter: parent.verticalCenter; text: island.outputGlyph(row.modelData); font.family: island.fontFamily; size: 17; color: row.ink }
        Label { island: view.island; anchors.left: glyph.right; anchors.leftMargin: island.s(12); anchors.right: check.left; anchors.rightMargin: island.s(8)
          anchors.verticalCenter: parent.verticalCenter; text: island.outputLabel(row.modelData); color: row.ink }
        Label { id: check; island: view.island; anchors.right: parent.right; anchors.rightMargin: island.s(14); anchors.verticalCenter: parent.verticalCenter
          opacity: row.current ? 1 : 0; text: String.fromCodePoint(0xF012C); font.family: island.fontFamily; size: 16; color: row.ink }
        MouseArea { id: rowMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: island.selectOutput(row.modelData) }
      }
    }
    Item { width: 1; height: island.s(4); visible: island.audioApps.length > 0 }
    // Громкость каждой программы отдельно: тянуть или крутить; значок выключает звук.
    Repeater {
      model: island.audioApps
      Item {
        id: app
        required property var modelData
        readonly property bool muted: modelData.audio.muted
        readonly property real level: Math.min(1, modelData.audio.volume)
        width: parent.width
        height: island.s(36)
        function set(v) { modelData.audio.muted = false; modelData.audio.volume = Math.max(0, Math.min(1, v)) }
        IconButton { id: mute; x: island.s(4); anchors.verticalCenter: parent.verticalCenter; glyph: app.muted ? "󰝟" : "󰕾"; glyphSize: island.f(16)
          color: app.muted ? island.fgDim : island.fg; fontFamily: island.fontFamily; onClicked: app.modelData.audio.muted = !app.muted }
        Label { id: title; island: view.island; anchors.left: mute.right; anchors.leftMargin: island.s(6); width: island.s(112); anchors.verticalCenter: parent.verticalCenter; text: island.appName(app.modelData); size: 13 }
        Item {
          anchors.left: title.right; anchors.leftMargin: island.s(8)
          anchors.right: percent.left; anchors.rightMargin: island.s(8)
          height: parent.height
          Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width; height: island.s(4); radius: height / 2; color: island.line
            Rectangle { width: parent.width * app.level; height: parent.height; radius: parent.radius; color: app.muted ? island.fgDim : island.fg }
            Rectangle { x: (parent.width - width) * app.level; anchors.verticalCenter: parent.verticalCenter; width: island.s(hold.containsMouse ? 14 : 12); height: width; radius: width / 2; color: app.muted ? island.fgDim : island.fg }
          }
          MouseArea {
            id: hold
            anchors.fill: parent
            hoverEnabled: true
            preventStealing: true
            cursorShape: Qt.PointingHandCursor
            onPressed: function(m) { app.set(m.x / width) }
            onPositionChanged: function(m) { if (pressed) app.set(m.x / width) }
            onWheel: function(w) { app.set(app.level + (w.angleDelta.y > 0 ? 0.05 : -0.05)) }
          }
        }
        Label { id: percent; island: view.island; anchors.right: parent.right; anchors.rightMargin: island.s(8); width: island.s(38); horizontalAlignment: Text.AlignRight; anchors.verticalCenter: parent.verticalCenter
          text: Math.round(app.level * 100) + "%"; font.bold: true; size: 12; color: app.muted ? island.fgDim : island.fg }
      }
    }
  }
  }
}
