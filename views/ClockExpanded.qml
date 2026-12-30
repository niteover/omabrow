import QtQuick
import "../IslandModel.js" as Model

// Раскрытый таймер или секундомер: крупное время и три кнопки.
Item {
  id: view
  property var island: null
  readonly property var clocks: island.clocks
  readonly property bool timer: clocks.timerActive
  readonly property bool paused: timer ? clocks.timerPaused : !clocks.stopwatchRunning

  Column {
    x: island.s(24)
    anchors.verticalCenter: parent.verticalCenter
    Label { island: view.island; visible: text !== ""; text: view.timer ? view.clocks.timerLabel : ""; size: 13; width: island.s(190) }
    Label {
      island: view.island
      text: view.timer ? Model.formatClock(Math.ceil(view.clocks.timerLeft / 1000))
        : Model.formatClock(view.clocks.stopwatchElapsed / 1000, true)
      display: true
      ticking: true
      size: 36
      opacity: view.paused ? 0.6 : 1
      color: view.timer && view.clocks.timerLeft <= 60000 ? island.amber : island.ink
    }
  }

  Row {
    anchors.right: parent.right
    anchors.rightMargin: island.s(20)
    anchors.verticalCenter: parent.verticalCenter
    spacing: island.s(6)

    IconButton {
      anchors.verticalCenter: parent.verticalCenter
      glyph: view.timer ? "󰐕" : "󰑓"
      glyphSize: island.f(18)
      color: island.ink
      fontFamily: island.fontFamily
      onClicked: view.timer ? view.clocks.addToTimer(60) : view.clocks.resetStopwatch()
    }
    IconButton {
      glyph: view.paused ? "󰐊" : "󰏤"
      glyphSize: island.f(22)
      color: island.body
      fill: island.ink
      fontFamily: island.fontFamily
      onClicked: view.timer ? view.clocks.toggleTimer() : view.clocks.toggleStopwatch()
    }
    IconButton {
      anchors.verticalCenter: parent.verticalCenter
      glyph: "󰅖"
      glyphSize: island.f(18)
      color: island.ink
      fontFamily: island.fontFamily
      onClicked: {
        if (view.timer) view.clocks.cancelTimer()
        else view.clocks.resetStopwatch()
        island.collapse()
      }
    }
  }
}
