import QtQuick
import qs.Commons
import "../IslandModel.js" as Model
import "../words.js" as W

// История: всё, что не открыли. Щелчок открывает программу, крестик убирает.
Item {
  id: view
  property var island: null
  readonly property var items: island.inbox
  readonly property int pad: island.s(12)
  property double now: Date.now()

  Timer {
    interval: 30000
    repeat: true
    running: view.visible
    triggeredOnStart: true
    onTriggered: view.now = Date.now()
  }

  Label { island: view.island; visible: view.items.length === 0; anchors.centerIn: parent; text: W.t("noNew"); color: island.fgDim }

  ListView {
    visible: view.items.length > 0
    x: view.pad
    y: view.pad
    width: parent.width - view.pad * 2
    height: clearAll.y - island.s(10) - y
    clip: true
    spacing: island.s(Model.inboxRowGap)
    boundsBehavior: Flickable.StopAtBounds
    model: view.items

    delegate: Rectangle {
      id: row
      required property var modelData
      readonly property bool lit: rowMouse.containsMouse || closeMouse.containsMouse
      width: ListView.view.width
      height: island.s(Model.inboxRowHeight)
      radius: 14
      color: lit ? island.cobalt : island.plate

      MouseArea { id: rowMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
        onClicked: island.notificationOpen(row.modelData.key) }

      Rectangle {
        visible: row.modelData.critical
        width: island.s(4); height: parent.height - island.s(20); radius: 2
        x: island.s(4); anchors.verticalCenter: parent.verticalCenter
        color: island.urgentColor
      }
      AlbumArt {
        id: icon
        x: island.s(14)
        anchors.verticalCenter: parent.verticalCenter
        width: island.s(30)
        height: width
        radius: 8
        source: island.notificationLogo(row.modelData)
        placeholder: row.modelData.glyph ? row.modelData.glyph : "󰂚"
        plate: "transparent"
        back: row.color
        tint: row.modelData.critical ? island.urgentColor : island.fg
        fontFamily: island.fontFamily
      }
      Column {
        anchors.left: icon.right
        anchors.leftMargin: island.s(12)
        anchors.right: when.left
        anchors.rightMargin: island.s(8)
        anchors.verticalCenter: parent.verticalCenter
        Label { island: view.island; width: parent.width; text: row.modelData.summary || row.modelData.app; font.bold: true; size: 13; color: island.fg }
        Label { island: view.island; width: parent.width; visible: text !== ""; text: row.modelData.body; size: 12; color: row.lit ? "#ffffff" : island.fgDim }
      }
      Label { id: when; island: view.island; anchors.right: close.left; anchors.rightMargin: island.s(5); anchors.verticalCenter: parent.verticalCenter
        // Свежее и так свежее: время только у старых.
        readonly property string age: Model.ago(row.modelData.time, view.now)
        text: age === W.t("now") ? "" : age; size: 12; color: row.lit ? "#ffffff" : island.fgDim }
      Rectangle {
        id: close
        anchors.right: parent.right
        anchors.rightMargin: island.s(8)
        anchors.verticalCenter: parent.verticalCenter
        width: island.s(26)
        height: width
        radius: 8
        color: closeMouse.containsMouse ? Util.alpha("#ffffff", 0.25) : "transparent"
        Label { island: view.island; anchors.centerIn: parent; text: "󰅖"; font.family: island.fontFamily; size: 12; color: island.fg }
        MouseArea { id: closeMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
          onClicked: island.notificationDismiss(row.modelData.key) }
      }
    }
  }

  Rectangle {
    id: clearAll
    visible: view.items.length > 0
    anchors.horizontalCenter: parent.horizontalCenter
    anchors.bottom: parent.bottom
    anchors.bottomMargin: view.pad
    height: island.s(30)
    width: word.implicitWidth + island.s(30)
    radius: 8
    color: clearMouse.containsMouse ? island.cobalt : island.plate
    Label { id: word; island: view.island; anchors.centerIn: parent; text: W.t("clear"); size: 13; color: island.fg }
    MouseArea { id: clearMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
      onClicked: island.notificationClearAll() }
  }
}
