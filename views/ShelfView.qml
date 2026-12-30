import QtQuick
import "../IslandModel.js" as Model

// Полка раскрыта: плитки с файлами. Тащить отсюда в любое окно, крестик убирает
// с полки (файл остаётся на месте). Пока файл несут сверху, зовёт бросить.
Item {
  id: view
  property var island: null
  readonly property var shelf: island.shelf
  readonly property bool inviting: island.shelfHover

  Rectangle {
    anchors.fill: parent
    anchors.margins: island.s(12)
    radius: 14
    color: view.inviting ? island.cobalt : "transparent"
    visible: view.inviting || view.shelf.files.length === 0
    Label { island: view.island; anchors.centerIn: parent; text: String.fromCodePoint(0xF0120); font.family: island.fontFamily; size: 34; color: view.inviting ? "#ffffff" : island.inkDim }
  }

  ListView {
    id: list
    visible: !view.inviting
    x: island.s(24)
    y: island.s(12)
    width: parent.width - island.s(48)
    height: parent.height - island.s(24)
    orientation: ListView.Horizontal
    spacing: island.s(8)
    clip: true
    interactive: false
    model: view.shelf.files
    WheelHandler { acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad; onWheel: function(e) {
      var step = e.angleDelta.y !== 0 ? e.angleDelta.y : e.angleDelta.x
      list.contentX = Math.max(0, Math.min(Math.max(0, list.contentWidth - list.width), list.contentX - step)) } }

    delegate: Item {
      id: tile
      required property string modelData
      readonly property bool picture: Model.isPicture(modelData)
      width: island.s(120)
      height: list.height

      Rectangle {
        id: card
        width: parent.width; height: island.s(96)
        radius: 12
        color: grab.containsMouse || drop.containsMouse ? island.line : island.plate
        AlbumArt {
          visible: tile.picture
          anchors.fill: parent
          radius: card.radius
          source: tile.picture ? Model.fileUrl(tile.modelData) : ""
          back: island.body
          fontFamily: island.fontFamily
        }
        Label { island: view.island; visible: !tile.picture; anchors.centerIn: parent; text: String.fromCodePoint(Model.fileGlyph(tile.modelData)); font.family: island.fontFamily; size: 34; color: island.fgDim }
      }
      Label {
        island: view.island
        y: card.height + island.s(4)
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideMiddle
        text: Model.fileName(tile.modelData)
        size: 12
        color: island.fgDim
      }

      // Невидимая ручка: системе отдаётся ссылка на файл. Перенос начинает сам
      // MouseArea (drag.active), из кода позже нажатия Wayland его не берёт.
      // Ответу «взяли / не взяли» верить нельзя, поэтому файл с полки не уходит сам.
      Item {
        id: handle
        property var shot: null   // пока снимок жив, жива и его ссылка
        Drag.dragType: Drag.Automatic
        Drag.supportedActions: Qt.CopyAction
        Drag.mimeData: ({ "text/uri-list": [Model.fileUrl(tile.modelData)] })
        Drag.imageSource: shot ? shot.url : ""
        Drag.hotSpot: Qt.point(card.width / 2, card.height / 2)
        Drag.active: grab.drag.active
      }
      MouseArea {
        id: grab
        anchors.fill: card
        hoverEnabled: true
        cursorShape: Qt.OpenHandCursor
        preventStealing: true
        drag.target: handle
        drag.threshold: 6
        onPressed: card.grabToImage(function(r) { handle.shot = r })
        drag.onActiveChanged: view.shelf.dragging = drag.active
        Component.onDestruction: if (drag.active) view.shelf.dragging = false
      }
      Rectangle {
        anchors.right: card.right; anchors.top: card.top; anchors.margins: island.s(4)
        width: island.s(22); height: width; radius: 7
        visible: grab.containsMouse || drop.containsMouse
        color: drop.containsMouse ? island.urgentColor : island.body
        Label { island: view.island; anchors.centerIn: parent; text: "󰅖"; font.family: island.fontFamily; size: 13; color: "#ffffff" }
        MouseArea { id: drop; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: view.shelf.remove(tile.modelData) }
      }
    }
  }
}
