import QtQuick
import qs.Commons

// Число, которое плавно едет к цели: быстрый старт, мягкая остановка, каждый
// кадр.
// Пока цель стоит на месте, ничего не считает и не рисует.
Item {
  id: step
  visible: false

  property real target: 0
  property int duration: 240
  property real value: 0
  property bool started: false

  onTargetChanged: {
    if (!started) return
    run.stop()
    // Анимации выключены: сразу на место.
    if (Style.duration(duration) <= 0) { value = target; return }
    run.from = value
    run.to = target
    run.start()
  }
  Component.onCompleted: { value = target; started = true }

  NumberAnimation {
    id: run
    target: step
    property: "value"
    duration: Style.duration(step.duration)
    easing.type: Easing.OutQuint
  }
}
