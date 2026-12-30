import QtQuick
import qs.Commons

// Кнопка-значок: плашка появляется под курсором.
Item {
  id: button

  property string glyph: ""
  property int glyphSize: 18
  property color color: "white"
  property color fill: "transparent"
  property string fontFamily: Style.font.family
  property bool available: true

  signal clicked()

  implicitWidth: Math.round(glyphSize * 2)
  implicitHeight: Math.round(glyphSize * 2)

  Rectangle {
    anchors.fill: parent
    radius: 8
    color: button.fill
  }
  Rectangle {
    anchors.fill: parent
    radius: 8
    visible: button.available && mouse.containsMouse
    color: Util.alpha(button.color, mouse.pressed ? 0.3 : 0.16)
  }

  Text {
    anchors.centerIn: parent
    text: button.glyph
    textFormat: Text.PlainText
    renderType: Text.NativeRendering
    font.family: button.fontFamily
    font.pixelSize: button.glyphSize
    color: button.color
    opacity: button.available ? 1 : 0.35
  }

  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: button.available ? Qt.PointingHandCursor : Qt.ArrowCursor
    onClicked: if (button.available) button.clicked()
  }
}
