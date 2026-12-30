import QtQuick

// Текст, который прокручивается на новое значение.
Item {
  id: flip

  property string text: ""
  property color color: "white"
  property string fontFamily: ""
  property int pixelSize: 12
  property bool bold: true
  property int turn: 0

  clip: true
  implicitWidth: label.implicitWidth
  implicitHeight: label.implicitHeight
  onTextChanged: turn++

  Stepper { id: move; target: flip.turn; duration: 200 }

  Text {
    id: label
    anchors.horizontalCenter: parent.horizontalCenter
    y: Math.round(((flip.height - implicitHeight) / 2 + (flip.turn - move.value) * flip.height * 0.6) * 2) / 2
    text: flip.text
    color: flip.color
    textFormat: Text.PlainText
    renderType: Text.NativeRendering
    font.family: flip.fontFamily
    font.pixelSize: flip.pixelSize
    font.bold: flip.bold
    font.features: { "tnum": 1 }
  }
}
