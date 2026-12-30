import QtQuick

// Непрочитанное ждёт: тихо, без плашки, колокольчик и число.
SideCompact {
  glyph: "󰂚"
  value: String(island.inbox.length)
  tone: island.accentColor
}
