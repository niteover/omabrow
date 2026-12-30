import QtQuick

// Держит один вид острова в его собственном размере по центру. Уходящий вид
// гаснет сразу, новый мягко проявляется.
Item {
  id: slot

  property bool active: false
  readonly property real dpr: parent && parent.dpr > 0 ? parent.dpr : 1

  x: (parent ? Math.round((parent.width - width) / 2 * dpr) / dpr : 0)
  y: parent ? Math.round((parent.height - height) / 2 * dpr) / dpr : 0
  opacity: active ? show.value : 0
  visible: active
  enabled: active

  Stepper { id: show; target: slot.active ? 1 : 0; duration: 180 }
}
