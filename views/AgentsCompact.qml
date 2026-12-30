import QtQuick

// Свёрнуто: слева крутятся логотипы тех, кто работает, справа сколько чатов ждёт ответа.
Item {
  id: view
  property var island: null
  readonly property var limits: island.limits
  // Никто не работает, но ждут: логотип того, кто ждёт, стоит на месте.
  readonly property var shown: limits.working.length > 0 ? limits.working : limits.rows.filter(function(r) { return r.chat.wait > 0 })

  Row {
    x: island.s(9)
    anchors.verticalCenter: parent.verticalCenter
    spacing: island.s(4)
    Repeater {
      model: view.shown
      Mark {
        required property var modelData
        size: island.s(20)
        tint: modelData.color
        flip: modelData.name === "codex"
        busy: view.visible && modelData.chat.work > 0
        source: Qt.resolvedUrl("../assets/marks/" + modelData.name + ".svg")
      }
    }
  }
  Rectangle {
    visible: view.limits.waiting > 0
    anchors.right: parent.right
    anchors.rightMargin: island.s(10)
    anchors.verticalCenter: parent.verticalCenter
    width: Math.max(island.s(20), number.implicitWidth + island.s(10)); height: island.s(18)
    radius: 5
    color: island.accentColor
    Label { id: number; island: view.island; anchors.centerIn: parent; text: view.limits.waiting; display: true; size: 11; color: island.voidColor }
  }
}
