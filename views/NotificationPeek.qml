import QtQuick

// Уведомление по умолчанию: логотип программы и имя, в высоту брови.
// Щелчок или наведение раскрывает большое, правая кнопка убирает.
Item {
  id: view
  property var island: null
  readonly property var entry: island.notification

  AlbumArt {
    id: logo
    anchors.left: parent.left
    anchors.leftMargin: island.s(10)
    anchors.verticalCenter: parent.verticalCenter
    width: island.s(20)
    height: width
    radius: 5
    source: island.notificationLogo(view.entry)
    placeholder: view.entry && view.entry.glyph ? view.entry.glyph : "󰂚"
    back: island.body
    plate: "transparent"
    tint: island.accentColor
    fontFamily: island.fontFamily
  }

  Label {
    island: view.island
    anchors.left: logo.right
    anchors.leftMargin: island.s(6)
    anchors.verticalCenter: parent.verticalCenter
    visible: island.notificationCount > 1
    text: island.notificationCount
    display: true
    size: 13
  }

  Label {
    island: view.island
    anchors.right: parent.right
    anchors.rightMargin: island.s(7)
    anchors.verticalCenter: parent.verticalCenter
    width: Math.min(implicitWidth, island.notchSize.w > 0 ? island.s(island.peekSide - 11) : view.width - island.s(66))
    text: island.peekName
    font.bold: true
    size: 11
  }

  MouseArea {
    anchors.fill: parent
    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
    cursorShape: Qt.PointingHandCursor
    onClicked: function(mouse) {
      if (!view.entry) return
      if (mouse.button === Qt.LeftButton) island.openNotice()
      else island.notificationDismiss(view.entry.key)
    }
  }
}
