import QtQuick

// Уровень сегментами: сколько закрашено, столько и есть.
Row {
  id: bar
  property int count: 10
  property real value: 0
  property color on: "white"
  property color off: "gray"
  property real cell: 4

  Repeater {
    model: bar.count
    Rectangle {
      required property int index
      width: bar.cell
      height: bar.height
      radius: Math.min(2, width / 2)
      color: index < Math.round(bar.value * bar.count) || (index === 0 && bar.value > 0.005) ? bar.on : bar.off
    }
  }
}
