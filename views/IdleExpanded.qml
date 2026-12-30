import QtQuick
import "../IslandModel.js" as Model
import "../words.js" as W

// Щелчок по пустой брови: время, дата или встреча, батарея и
// расход лимитов у Клода и Кодекса.
Item {
  id: view
  property var island: null
  readonly property var nextEvent: island.calendar.next

  Column {
    id: when
    x: island.s(24)
    y: island.s(16)
    Label { id: clock; island: view.island; text: Model.clockTime(island.minuteDate); display: true; size: 32 }
    Label {
      id: dateLine
      island: view.island
      width: island.s(280)
      text: view.nextEvent
        ? Model.clockTime(view.nextEvent.start) + "  " + view.nextEvent.title
        : Model.dateText(Model.localDate(island.minuteDate))
          + (island.calendar.todayAllDay.length > 0 ? ", " + island.calendar.todayAllDay.join(", ") : "")
      size: 13
      color: dateMouse.containsMouse ? island.cobaltText : (view.nextEvent ? island.lilac : island.fgDim)
      MouseArea {
        id: dateMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: island.openCalendar()
      }
    }
  }

  Row {
    anchors.right: parent.right
    anchors.rightMargin: island.s(24)
    y: when.y + clock.y + (clock.height - height) / 2
    spacing: island.s(8)
    visible: island.hasBattery
    readonly property color tone: island.charging ? island.mint : (island.batteryLevel <= 0.2 ? island.urgentColor : island.fg)
    Label { island: view.island; anchors.verticalCenter: parent.verticalCenter; text: Model.batteryIcon(island.batteryLevel, island.charging); font.family: island.fontFamily; size: 22; color: parent.tone }
    Label { island: view.island; anchors.verticalCenter: parent.verticalCenter; text: Model.percentText(island.batteryLevel); display: true; size: 18; color: island.batteryLevel <= 0.2 && !island.charging ? island.urgentColor : island.fg }
  }

  Row {
    id: tiles
    x: island.s(24)
    y: island.s(96)
    spacing: island.s(8)

    Repeater {
      model: island.limits.rows
      Rectangle {
        id: tile
        required property var modelData
        readonly property var use: modelData.use
        function ink(x) { return x >= 0.9 ? island.urgentColor : x >= 0.7 ? island.amber : island.fg }
        width: island.s(184)
        height: island.s(48)
        radius: 10
        color: island.plate
        MouseArea { id: over; anchors.fill: parent; hoverEnabled: true }
        Mark {
          id: mark
          x: island.s(10)
          anchors.verticalCenter: parent.verticalCenter
          size: island.s(28)
          tint: tile.modelData.color
          flip: tile.modelData.name === "codex"
          busy: view.visible && tile.modelData.chat.work > 0
          source: Qt.resolvedUrl("../assets/marks/" + tile.modelData.name + ".svg")
        }
        // Сколько чатов открыто; рыжее, если кто-то ждёт. Нажатие переносит в ждущий чат.
        Rectangle {
          id: badge
          visible: tile.modelData.chat.open > 0
          z: 2
          x: mark.x + mark.width - island.s(9)
          y: mark.y - island.s(6)
          width: Math.max(height, chats.implicitWidth + island.s(9)); height: island.s(18)
          radius: 6
          border.width: 2
          border.color: tile.color
          color: go.containsMouse ? island.fg : tile.modelData.chat.wait > 0 ? island.accentColor : island.line
          Label { id: chats; island: view.island; anchors.centerIn: parent; text: tile.modelData.chat.open; display: true; size: 10
            color: go.containsMouse || tile.modelData.chat.wait > 0 ? island.voidColor : island.fg }
        }
        MouseArea {
          id: go
          z: 3
          enabled: badge.visible
          width: mark.x + mark.width + island.s(8); height: parent.height
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: { island.collapse(); island.limits.jump(tile.modelData.name) }
        }
        // Строка на срок: 5 часов и неделя, у каждой своя шкала и свой процент.
        // Под мышкой вместо шкалы время до сброса.
        Column {
          anchors.left: mark.right
          anchors.leftMargin: island.s(14)
          anchors.right: parent.right
          anchors.rightMargin: island.s(10)
          anchors.verticalCenter: parent.verticalCenter
          opacity: tile.use.known && !tile.use.stale ? 1 : 0.4
          Repeater {
            model: [{ name: W.t("h5"), part: tile.use.five, left: tile.use.fiveLeft }, { name: W.t("week"), part: tile.use.week, left: tile.use.weekLeft }]
            Item {
              id: term
              required property var modelData
              readonly property string rest: over.containsMouse || go.containsMouse ? Model.spanText(modelData.left) : ""
              width: parent.width
              height: island.s(18)
              Label { island: view.island; anchors.verticalCenter: parent.verticalCenter; text: term.modelData.name; size: 12; color: island.fgDim }
              Segments { visible: term.rest === ""; x: island.s(28); anchors.verticalCenter: parent.verticalCenter; height: island.s(7); spacing: island.s(2); count: 10; cell: island.s(4); value: term.modelData.part; on: tile.ink(term.modelData.part); off: island.line }
              Label { island: view.island; visible: term.rest !== ""; x: island.s(28); anchors.verticalCenter: parent.verticalCenter; text: term.rest; size: 12; color: island.fg }
              Label { island: view.island; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: tile.use.known ? Math.round(term.modelData.part * 100) + "%" : "?"; font.bold: true; size: 13; color: tile.ink(term.modelData.part) }
            }
          }
        }
      }
    }
  }

  // Аккаунты Кодекса ровно под его карточкой. У выбранного галочка (расход уже
  // в карточке), у остальных сколько потрачено за 5 часов.
  Row {
    id: accounts
    readonly property int many: island.limits.accounts.length
    visible: many > 1
    anchors.right: tiles.right
    anchors.top: tiles.bottom
    anchors.topMargin: island.s(8)
    spacing: island.s(4)
    Repeater {
      model: island.limits.accounts
      Rectangle {
        id: pick
        required property var modelData
        readonly property bool on: island.limits.isActive(modelData)
        readonly property real used: Model.usage(modelData, island.limits.now).five
        width: (island.s(184) - accounts.spacing * (accounts.many - 1)) / accounts.many; height: island.s(28)
        radius: 8
        color: choose.containsMouse ? island.line : island.plate
        Label { island: view.island; anchors.left: parent.left; anchors.leftMargin: island.s(10); anchors.right: side.left; anchors.rightMargin: island.s(4); anchors.verticalCenter: parent.verticalCenter
          text: String(pick.modelData.label || pick.modelData.id); size: 12; color: pick.on ? island.fg : island.fgDim }
        Label { id: side; island: view.island; anchors.right: parent.right; anchors.rightMargin: island.s(10); anchors.verticalCenter: parent.verticalCenter
          text: pick.on ? String.fromCodePoint(0xF012C) : Math.round(pick.used * 100) + "%"
          font.family: pick.on ? island.fontFamily : island.textFamily; font.bold: !pick.on; size: pick.on ? 14 : 12
          color: pick.on ? island.fg : pick.used >= 0.9 ? island.urgentColor : pick.used >= 0.7 ? island.amber : island.fgDim }
        MouseArea { id: choose; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: island.limits.use(pick.modelData) }
      }
    }
  }
}
