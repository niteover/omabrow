import QtQuick
import "../IslandModel.js" as Model
import "../words.js" as W

// Проигрыватель. Музыка: квадратная обложка и ход песни. Ролик: кадр 16:9,
// перемотка на 10 секунд. Эфир: без шкалы и времени. Оранжевая здесь только
// шкала: всё остальное тихое, название в одну строку, площадка меткой на обложке.
Item {
  id: view
  property var island: null
  readonly property int pad: island.s(24)
  readonly property bool music: island.mediaKind === "music"
  readonly property bool live: island.mediaKind === "live"
  // 4:3 с чёрными полями тоже кадрируется в 16:9.
  readonly property bool wide: !music && art.aspect > 1.2
  readonly property int column: pad + art.width + island.s(16)
  readonly property bool seekable: !music && island.mediaCanSeek && island.mediaLength > 0
  // Ряд кнопок: у ролика ниже автора, но выше шкалы.
  readonly property int buttonsY: island.s(66)
  readonly property real progress: island.mediaLength > 0
    ? Math.max(0, Math.min(1, island.mediaPosition / island.mediaLength)) : 0

  // Сплошная шкала: тонкая, под мышкой толще.
  component Line: Rectangle {
    property real value: 0
    property bool hot: false
    property color ink: view.island.ink
    anchors.left: parent.left; anchors.right: parent.right
    anchors.verticalCenter: parent.verticalCenter
    height: view.island.s(hot ? 8 : 4); radius: height / 2
    color: view.island.line
    Rectangle { height: parent.height; radius: parent.radius; width: parent.value > 0 ? Math.max(height, parent.width * parent.value) : 0; color: parent.ink }
  }

  AlbumArt {
    id: art
    x: view.pad
    y: island.s(16)
    width: island.s(view.wide ? 142 : 80)
    height: island.s(80)
    // Не от ширины: иначе смена ширины перезагружает картинку по кругу.
    decodeSize: island.s(284)
    placeholder: island.mediaGlyph
    radius: 8
    source: island.mediaArt
    back: island.body
    tint: island.accentColor
    fontFamily: island.fontFamily
    MouseArea {
      anchors.fill: parent
      cursorShape: Qt.PointingHandCursor
      onClicked: island.mediaOpen()
    }
  }

  // Откуда играет: метка внутри обложки, в её нижнем углу.
  Image {
    visible: !view.music && status === Image.Ready
    width: island.s(20); height: width
    x: art.x + art.width - width - island.s(6)
    y: art.y + art.height - height - island.s(6)
    sourceSize.width: 80; sourceSize.height: 80
    source: view.music ? "" : island.siteLogo(island.mediaSite)
  }

  Column {
    x: view.column
    width: view.width - x - view.pad
    y: island.s(view.music ? 13 : 16)
    spacing: island.s(view.music ? 0 : 4)
    Label {
      island: view.island; width: parent.width
      text: island.mediaTitle || W.t("silence")
      display: view.music
      size: view.music ? 18 : 15
      font.bold: !view.music
      wrapMode: Text.NoWrap
      maximumLineCount: 1
    }
    // Имя канала; у эфира точка справа сверху, как степень: верх чуть выше заглавной.
    Item {
      width: parent.width
      height: author.implicitHeight
      Label {
        id: author
        island: view.island
        width: Math.min(implicitWidth, parent.width - (mark.visible ? mark.width + island.s(3) : 0))
        text: island.mediaArtist || (!view.music && island.mediaSite ? island.mediaSite.name : "")
        size: 13
        color: island.fgDim
      }
      TextMetrics { id: capital; font: author.font; text: "L" }
      Rectangle {
        id: mark
        visible: view.live
        width: island.s(6); height: width; radius: width / 2
        x: author.width + island.s(3)
        y: Math.round((author.baselineOffset + capital.tightBoundingRect.y) * 2) / 2 - island.s(1)
        color: island.urgentColor
      }
    }
  }

  // Чего сделать нельзя, того и не видно.
  Row {
    // Значок отступает внутри своей клетки: ровняем его по тексту.
    x: view.column - island.s(8)
    y: view.buttonsY
    spacing: island.s(view.music ? 6 : 4)
    IconButton { visible: view.music && island.mediaCanPrevious; glyph: "󰒮"; glyphSize: island.f(15); color: island.fg; fontFamily: island.fontFamily; onClicked: island.mediaPrevious() }
    IconButton { visible: view.seekable; glyph: String.fromCodePoint(0xF0D2A); glyphSize: island.f(16); color: island.fg; fontFamily: island.fontFamily; onClicked: island.mediaSkip(-10) }
    IconButton { glyph: island.mediaPlaying || (island.radio.on && island.radio.connecting) ? "󰏤" : "󰐊"; glyphSize: island.f(20); implicitWidth: island.s(32); implicitHeight: island.s(32); color: island.fg; fontFamily: island.fontFamily; onClicked: island.mediaToggle() }
    IconButton { visible: view.seekable; glyph: String.fromCodePoint(0xF0D71); glyphSize: island.f(16); color: island.fg; fontFamily: island.fontFamily; onClicked: island.mediaSkip(10) }
    IconButton { visible: !view.live && island.mediaCanNext; glyph: "󰒭"; glyphSize: island.f(15); color: island.fg; fontFamily: island.fontFamily; onClicked: island.mediaNext() }
    // Радио: понравилась песня, сердечко запишет название.
    IconButton {
      visible: island.radio.on && island.radio.song !== ""
      readonly property bool liked: island.radio.liked.length >= 0 && island.radio.isLiked(island.radio.song)
      glyph: String.fromCodePoint(liked ? 0xF02D1 : 0xF02D5); glyphSize: island.f(17)
      color: liked ? island.urgentColor : island.fg
      fontFamily: island.fontFamily
      onClicked: island.radio.like(island.radio.song)
    }
    // Звук у самого радио выключен: видно, почему тихо, и чем включить.
    IconButton { visible: island.radio.on && island.radio.muted; glyph: "󰝟"; glyphSize: island.f(17); color: island.urgentColor; fontFamily: island.fontFamily; onClicked: island.radio.command("mute") }
    // На паузе или при обрыве радио можно выключить совсем.
    IconButton { visible: island.radio.on && !island.radio.playing && !island.radio.connecting; glyph: String.fromCodePoint(0xF0425); glyphSize: island.f(17); color: island.fg; fontFamily: island.fontFamily; onClicked: island.radio.command("stop") }
  }
  // У эфира нет шкалы, на её месте громкость: тянуть, щёлкать, крутить.
  Item {
    id: loud
    visible: view.live && !!island.sink
    x: view.column + island.s(38)
    width: output.x - x - island.s(8)
    y: view.buttonsY
    height: output.height
    Line { hot: hold.containsMouse; value: island.muted ? 0 : Math.min(1, island.volume); ink: island.ink }
    MouseArea {
      id: hold
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onPressed: function(mouse) { island.setVolume(mouse.x / width) }
      onPositionChanged: function(mouse) { if (pressed) island.setVolume(mouse.x / width) }
      onWheel: function(wheel) { island.setVolume(island.volume + (wheel.angleDelta.y > 0 ? 0.05 : -0.05)) }
    }
  }
  IconButton {
    id: output
    anchors.right: parent.right
    anchors.rightMargin: view.pad - island.s(8)
    y: view.buttonsY
    glyph: island.outputGlyph(island.sink)
    glyphSize: island.f(15)
    color: island.fgDim
    fontFamily: island.fontFamily
    onClicked: island.openOutputs()
  }

  Item {
    x: view.pad
    y: island.s(112)
    width: parent.width - view.pad * 2
    height: island.s(18)
    visible: island.mediaLength > 0

    // Одно число: сколько осталось. Под мышкой показывает, где мы сейчас.
    Label { id: total; island: view.island; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: seek.containsMouse ? Model.formatTime(island.mediaPosition) : "−" + Model.formatTime(Math.max(0, island.mediaLength - island.mediaPosition)); size: 12; color: island.fgDim }
    Item {
      id: track
      anchors.left: parent.left
      anchors.right: total.left
      anchors.rightMargin: island.s(10)
      height: parent.height
      Line { hot: seek.containsMouse; value: view.progress; ink: island.accentColor }
      MouseArea {
        id: seek
        anchors.fill: parent
        hoverEnabled: true
        enabled: island.mediaCanSeek
        cursorShape: Qt.PointingHandCursor
        onClicked: function(mouse) { island.mediaSeek(mouse.x / width) }
      }
    }
  }

  // Радио: что играло до этой песни.
  Column {
    visible: island.radio.on && island.radio.past.length > 0
    x: view.pad
    width: view.width - view.pad * 2
    anchors.bottom: parent.bottom
    anchors.bottomMargin: island.s(12)
    Label { island: view.island; height: island.s(20); text: W.t("earlier"); size: 12; color: island.inkDim }
    Repeater {
      model: island.radio.on ? island.radio.past : []
      Item {
        id: song
        required property string modelData
        required property int index
        readonly property bool liked: island.radio.liked.length >= 0 && island.radio.isLiked(modelData)
        width: parent.width
        height: island.s(28)
        Label {
          island: view.island
          anchors.left: parent.left
          anchors.right: heart.left
          anchors.rightMargin: island.s(8)
          anchors.verticalCenter: parent.verticalCenter
          text: song.modelData
          size: 13
          color: island.fg
        }
        IconButton {
          id: heart
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          implicitHeight: island.s(26)
          glyph: String.fromCodePoint(song.liked ? 0xF02D1 : 0xF02D5)
          glyphSize: island.f(15)
          color: song.liked ? island.urgentColor : island.fgDim
          fontFamily: island.fontFamily
          onClicked: island.radio.like(song.modelData)
        }
      }
    }
  }
}
