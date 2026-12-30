import QtQuick
import QtQuick.Shapes

// Обложка, аватар или логотип. Логотипы рисуются как есть; картинки
// обрезаются накладкой цвета фона (`back`), без лишних слоёв, поэтому края
// остаются резкими. `disc` делает из обложки пластинку.
Item {
  id: art

  property string source: ""
  property color back: "black"
  property color tint: "white"
  property color plate: "#1c1c22"
  property string fontFamily: ""
  property real radius: 8
  property bool disc: false
  property string placeholder: "󰝚"

  readonly property bool logo: source.indexOf("image://icon/") === 0 || /\.svg$/i.test(source)
  readonly property bool ready: image.status === Image.Ready
  readonly property real aspect: ready && image.implicitHeight > 0 ? image.implicitWidth / image.implicitHeight : 1
  property int decodeSize: Math.max(64, Math.ceil(Math.max(width, height) * 2))

  Rectangle {
    anchors.fill: parent
    visible: !art.ready
    radius: art.disc ? width / 2 : art.radius
    color: art.plate
  }

  Item {
    anchors.fill: parent
    clip: !art.logo

    Image {
      id: image
      anchors.fill: parent
      source: art.source
      fillMode: art.logo ? Image.PreserveAspectFit : Image.PreserveAspectCrop
      sourceSize.width: art.decodeSize
      sourceSize.height: art.decodeSize
      asynchronous: true
      smooth: true
      mipmap: true
      visible: art.ready
    }
  }

  Shape {
    anchors.fill: parent
    visible: art.ready && !art.logo
    preferredRendererType: Shape.CurveRenderer

    ShapePath {
      strokeWidth: 0
      strokeColor: "transparent"
      fillColor: art.back
      fillRule: ShapePath.OddEvenFill
      PathRectangle { x: -1; y: -1; width: art.width + 2; height: art.height + 2 }
      PathRectangle { x: 0; y: 0; width: art.width; height: art.height; radius: art.disc ? art.width / 2 : art.radius }
    }
  }

  // Пластинка: кольцо и отверстие.
  Rectangle {
    visible: art.disc && art.ready
    anchors.centerIn: parent
    width: Math.round(parent.width * 0.5)
    height: width
    radius: width / 2
    color: "transparent"
    border.width: Math.max(1, Math.round(parent.width * 0.03))
    border.color: Qt.rgba(0, 0, 0, 0.45)
  }
  Rectangle {
    visible: art.disc && art.ready
    anchors.centerIn: parent
    width: Math.max(4, Math.round(parent.width * 0.22))
    height: width
    radius: width / 2
    color: art.back
  }

  Text {
    anchors.centerIn: parent
    visible: !art.ready
    text: art.placeholder
    textFormat: Text.PlainText
    renderType: Text.NativeRendering
    font.family: art.fontFamily
    font.pixelSize: Math.round(art.height * 0.6)
    color: art.tint
  }
}
