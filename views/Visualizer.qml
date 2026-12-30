import QtQuick

// Эквалайзер: восемь кадров в секунду и только пока играет и виден.
Row {
  id: viz

  property bool playing: false
  property color color: "white"
  property int bars: 4
  property real barWidth: 3
  property real maxHeight: 14
  property var levels: [2, 4, 3, 1]

  spacing: Math.max(1, Math.round(barWidth * 0.75))
  height: maxHeight

  Repeater {
    model: viz.bars
    Rectangle {
      required property int index
      anchors.bottom: parent.bottom
      width: viz.barWidth
      radius: 1
      height: Math.round(viz.maxHeight * (viz.playing ? viz.levels[index % viz.levels.length] : 1) / 4)
      color: viz.color
    }
  }

  Timer {
    interval: 125
    repeat: true
    running: viz.playing && viz.visible
    onTriggered: {
      var next = []
      for (var i = 0; i < viz.bars; i++) next.push(1 + Math.floor(Math.random() * 4))
      viz.levels = next
    }
  }
}
