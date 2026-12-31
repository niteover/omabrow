import QtQuick
import qs.Commons
import "../IslandModel.js" as Model
import "../words.js" as W

// Month on the left and the selected day's agenda on the right.
// The + button opens calendar settings.
Item {
  id: view

  property var island: null
  readonly property var cal: island.calendar
  readonly property int pad: island.s(18)

  readonly property date today: Model.localDate(island.minuteDate)
  readonly property string todayKey: Model.dayKey(today.getTime())
  property string previousDay: todayKey
  onTodayKeyChanged: {
    if (visible && Model.dayKey(selected) === previousDay) selectToday()
    previousDay = todayKey
  }
  property int year: today.getFullYear()
  property int monthIndex: today.getMonth()
  property double selected: new Date(today.getFullYear(), today.getMonth(), today.getDate()).getTime()
  readonly property bool adding: island.calendarAdding

  readonly property var days: visible ? cal.month(year, monthIndex) : ({})
  readonly property var dayEvents: days[Model.dayKey(selected)] || []
  readonly property bool showingToday: Model.dayKey(selected) === todayKey
  readonly property var agenda: showingToday ? Model.calendarAgenda(dayEvents, cal.next, cal.now)
    : ({ highlighted: null, rows: dayEvents })
  readonly property bool hasCalendars: cal.sources.length > 0
  property bool pickingHolidays: false

  readonly property int firstWeekday: 1
  readonly property int leadingBlanks: (new Date(year, monthIndex, 1).getDay() - firstWeekday + 7) % 7

  function selectToday() {
    year = today.getFullYear()
    monthIndex = today.getMonth()
    selected = new Date(year, monthIndex, today.getDate()).getTime()
  }
  // Back to today whenever it is opened.
  onVisibleChanged: {
    if (!visible) return
    selectToday()
    if (adding) Qt.callLater(function() { input.forceActiveFocus() })
  }
  onAddingChanged: {
    pickingHolidays = false
    if (adding && visible) Qt.callLater(function() { input.forceActiveFocus() })
  }

  function shiftMonth(delta) {
    var d = new Date(year, monthIndex + delta, 1)
    year = d.getFullYear()
    monthIndex = d.getMonth()
  }

  function timeText(t) {
    var text = Model.clockTime(t)
    return text.length < 5 ? "0" + text : text
  }

  function eventTime(event, highlighted) {
    if (event.allDay) return W.t("allDay")
    var time = timeText(event.start) + " – " + timeText(event.end)
    if (!highlighted) return time
    if (event.start <= cal.now) return W.f("going", time)
    var date = Model.localDate(event.start)
    return Model.dayKey(date.getTime()) === Model.dayKey(selected) ? W.f("nextUp", time)
      : W.date(date, "day") + " · " + time
  }

  // ------------------------------------------------------------ month grid
  Item {
    id: monthPane
    x: view.pad
    y: view.pad
    width: island.s(7 * 32)
    height: parent.height - view.pad * 2

    Item {
      id: header
      width: parent.width
      height: island.s(32)

      Text {
        anchors.left: parent.left
        anchors.leftMargin: island.s(4)
        anchors.verticalCenter: parent.verticalCenter
        text: W.date(new Date(view.year, view.monthIndex, 1), "title")
        textFormat: Text.PlainText
        renderType: Text.NativeRendering
        font.family: island.displayFamily
        width: parent.width - island.s(74)
        fontSizeMode: Text.HorizontalFit
        minimumPixelSize: island.f(11)
        font.pixelSize: island.f(16)
        color: island.fg
      }

      Row {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter

        IconButton {
          glyph: "󰅁"
          glyphSize: island.f(16)
          implicitWidth: island.s(32)
          implicitHeight: island.s(32)
          color: island.fg
          fontFamily: island.fontFamily
          onClicked: view.shiftMonth(-1)
        }

        IconButton {
          glyph: "󰅂"
          glyphSize: island.f(16)
          implicitWidth: island.s(32)
          implicitHeight: island.s(32)
          color: island.fg
          fontFamily: island.fontFamily
          onClicked: view.shiftMonth(1)
        }
      }
    }

    Row {
      id: weekdays
      y: header.height + island.s(2)

      Repeater {
        model: 7

        Text {
          required property int index
          width: island.s(32)
          horizontalAlignment: Text.AlignHCenter
          text: W.weekday((view.firstWeekday + index) % 7)
          textFormat: Text.PlainText
          renderType: Text.NativeRendering
          font.family: island.textFamily
          font.pixelSize: island.f(13)
          color: island.fgDim
        }
      }
    }

    Grid {
      y: weekdays.y + weekdays.height + island.s(4)
      columns: 7

      Repeater {
        model: 42

        Item {
          id: cell
          required property int index
          readonly property date date: new Date(view.year, view.monthIndex, 1 - view.leadingBlanks + index)
          readonly property double time: date.getTime()
          readonly property bool inMonth: date.getMonth() === view.monthIndex
          readonly property bool isToday: Model.dayKey(time) === view.todayKey
          readonly property bool isSelected: time === view.selected
          readonly property bool busy: !!view.days[Model.dayKey(time)]

          width: island.s(32)
          height: island.s(30)

          Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            y: island.s(1)
            width: island.s(24)
            height: island.s(22)
            radius: 8
            color: cell.isToday ? island.bone : cell.isSelected ? island.cobalt
              : (dayMouse.containsMouse ? Util.alpha(island.fg, 0.1) : "transparent")
            border.width: cell.isToday && cell.isSelected ? island.s(2) : 0
            border.color: island.cobalt
          }

          Text {
            anchors.horizontalCenter: parent.horizontalCenter
            y: island.s(12) - height / 2
            text: cell.date.getDate()
            textFormat: Text.PlainText
            renderType: Text.NativeRendering
            font.family: island.fontFamily
            font.pixelSize: island.f(11)
            font.bold: cell.isToday || cell.isSelected
            font.features: { "tnum": 1 }
            color: cell.isToday ? island.voidColor : cell.isSelected ? "#ffffff" : island.fg
            opacity: cell.inMonth || cell.isToday || cell.isSelected ? 1 : 0.55
          }

          Rectangle {
            visible: cell.busy
            anchors.horizontalCenter: parent.horizontalCenter
            y: island.s(25)
            width: island.s(4)
            height: width
            radius: width / 2
            color: island.lilac
            opacity: cell.inMonth ? 1 : 0.4
          }

          MouseArea {
            id: dayMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
              view.selected = cell.time
              island.calendarAdding = false
              if (!cell.inMonth) view.shiftMonth(cell.date < new Date(view.year, view.monthIndex, 1) ? -1 : 1)
            }
          }
        }
      }
    }
  }

  // ----------------------------------------------------------- right column
  Item {
    id: side
    anchors.left: monthPane.right
    anchors.leftMargin: island.s(16)
    anchors.right: parent.right
    anchors.rightMargin: view.pad
    y: view.pad
    height: parent.height - view.pad * 2

    Item {
      id: sideHeader
      width: parent.width
      height: island.s(26)

      Text {
        anchors.left: parent.left
        anchors.right: addButton.left
        anchors.verticalCenter: parent.verticalCenter
        text: view.adding ? W.t("calendars") : view.showingToday ? W.t("today") : Model.dateText(new Date(view.selected))
        elide: Text.ElideRight
        textFormat: Text.PlainText
        renderType: Text.NativeRendering
        font.family: island.textFamily
        font.pixelSize: island.f(13)
        font.weight: Font.DemiBold
        color: island.fg
      }

      IconButton {
        id: addButton
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        glyph: view.adding ? "󰅖" : "󰐕"
        glyphSize: island.f(13)
        color: island.fg
        fontFamily: island.fontFamily
        onClicked: island.calendarAdding = !island.calendarAdding
      }
    }

    // --- the day's events
    ListView {
      id: agendaList
      visible: !view.adding
      y: sideHeader.height + island.s(6)
      width: parent.width
      height: parent.height - y - (addResult.visible ? addResult.height + island.s(6) : 0)
      clip: true
      spacing: island.s(4)
      boundsBehavior: Flickable.StopAtBounds
      model: view.agenda.rows

      delegate: Rectangle {
        id: eventRow
        required property int index
        required property var modelData
        readonly property bool highlighted: index === 0 && !!view.agenda.highlighted
        readonly property bool live: highlighted && modelData.start <= view.cal.now
        readonly property bool past: !modelData.allDay && modelData.end <= view.cal.now
        readonly property bool hovered: eventMouse.containsMouse && !!modelData.url
        width: ListView.view.width
        height: island.s(highlighted ? 48 : 40)
        radius: 14
        color: hovered ? island.cobalt : highlighted ? island.line : island.plate

        Column {
          x: island.s(12)
          anchors.verticalCenter: parent.verticalCenter
          width: (linkMark.visible ? linkMark.x - island.s(6) : parent.width - island.s(12)) - x
          spacing: island.s(1)

          Text {
            width: parent.width
            text: eventRow.modelData.title || W.t("busy")
            elide: Text.ElideRight
            textFormat: Text.PlainText
            renderType: Text.NativeRendering
            font.family: island.textFamily
            font.pixelSize: island.f(eventRow.highlighted ? 14 : 12)
            font.weight: Font.DemiBold
            color: eventRow.hovered ? "#ffffff" : eventRow.past ? island.fgDim : island.fg
          }

          Text {
            width: parent.width
            elide: Text.ElideRight
            text: view.eventTime(eventRow.modelData, eventRow.highlighted)
            textFormat: Text.PlainText
            renderType: Text.NativeRendering
            font.family: island.textFamily
            font.pixelSize: island.f(11)
            color: eventRow.hovered ? "#ffffff" : eventRow.live ? island.accentColor : island.fgDim
          }
        }

        Text {
          id: linkMark
          visible: !!eventRow.modelData.url
          anchors.right: parent.right
          anchors.rightMargin: island.s(10)
          anchors.verticalCenter: parent.verticalCenter
          text: "󰏌"
          textFormat: Text.PlainText
          renderType: Text.NativeRendering
          font.family: island.fontFamily
          font.pixelSize: island.f(12)
          color: eventRow.hovered ? "#ffffff" : island.fg
        }

        MouseArea {
          id: eventMouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: eventRow.modelData.url ? Qt.PointingHandCursor : Qt.ArrowCursor
          onClicked: if (eventRow.modelData.url) island.openLink(eventRow.modelData.url)
        }
      }

      footer: Item {
        width: agendaList.width
        height: view.dayEvents.length === 0 ? island.s(34) : 0
        visible: height > 0

        Text {
          anchors.left: parent.left
          anchors.leftMargin: island.s(12)
          anchors.verticalCenter: parent.verticalCenter
          text: view.agenda.highlighted ? W.t("noneToday") : view.hasCalendars ? W.t("noneDay") : W.t("noCalendars")
          textFormat: Text.PlainText
          renderType: Text.NativeRendering
          font.family: island.textFamily
          font.pixelSize: island.f(12)
          color: island.fgDim
        }
      }
    }

    // Result of the last add: green when it worked, red with the reason.
    Text {
      id: addResult
      visible: !!view.cal.lastResult
      anchors.bottom: parent.bottom
      width: parent.width
      wrapMode: Text.WordWrap
      maximumLineCount: 2
      elide: Text.ElideRight
      text: view.cal.lastResult ? view.cal.lastResult.text : ""
      textFormat: Text.PlainText
      renderType: Text.NativeRendering
      font.family: island.textFamily
      font.pixelSize: island.f(11)
      font.weight: Font.DemiBold
      color: view.cal.lastResult && view.cal.lastResult.ok ? island.greenColor : island.urgentColor
    }

    // --- holiday country picker
    ListView {
      id: countries
      visible: view.adding && view.pickingHolidays
      y: sideHeader.height + island.s(6)
      width: parent.width
      height: parent.height - y
      clip: true
      spacing: island.s(2)
      boundsBehavior: Flickable.StopAtBounds
      model: [{ code: "off" }].concat(Model.holidayCalendars)

      delegate: Rectangle {
        id: country
        required property var modelData
        readonly property bool chosen: (modelData.code === "off" && view.cal.holidayCountry === "")
          || modelData.code === view.cal.holidayCountry
        width: ListView.view.width
        height: island.s(24)
        radius: 8
        color: chosen ? island.cobalt : Util.alpha(island.fg, countryMouse.containsMouse ? 0.1 : 0.03)

        Text {
          anchors.left: parent.left
          anchors.leftMargin: island.s(12)
          anchors.verticalCenter: parent.verticalCenter
          text: (country.modelData.code === "off" ? W.t("noHolidays") : Model.holidayName(country.modelData.code)) + (country.modelData.code === view.cal.detectedCountry ? "  " + W.t("here") : "")
          textFormat: Text.PlainText
          renderType: Text.NativeRendering
          font.family: island.textFamily
          font.pixelSize: island.f(11)
          font.bold: country.chosen
          color: country.chosen ? "#ffffff" : island.fg
        }

        MouseArea {
          id: countryMouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: {
            view.cal.setHolidays(country.modelData.code === view.cal.detectedCountry ? "auto" : country.modelData.code)
            view.pickingHolidays = false
          }
        }
      }
    }

    // --- add / remove calendars
    Column {
      visible: view.adding && !view.pickingHolidays
      y: sideHeader.height + island.s(6)
      width: parent.width
      spacing: island.s(6)

      Item {
        width: parent.width
        height: island.s(30)

      Rectangle {
        id: pasteButton
        anchors.right: parent.right
        width: pasteLabel.implicitWidth + island.s(22)
        height: parent.height
        radius: 8
        color: pasteMouse.containsMouse ? island.cobalt : island.plate

        Text {
          id: pasteLabel
          anchors.centerIn: parent
          text: W.t("paste")
          textFormat: Text.PlainText
          renderType: Text.NativeRendering
          font.family: island.textFamily
          font.pixelSize: island.f(11)
          font.weight: Font.DemiBold
          color: pasteMouse.containsMouse ? "#ffffff" : island.fg
        }

        MouseArea {
          id: pasteMouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          // Adds the copied link directly, keyboard or not.
          onClicked: island.addCalendarFromClipboard()
        }
      }

      Rectangle {
        anchors.left: parent.left
        anchors.right: pasteButton.left
        anchors.rightMargin: island.s(6)
        height: parent.height
        radius: 8
        color: Util.alpha(island.fg, 0.08)
        border.width: input.activeFocus ? 1 : 0
        border.color: island.cobalt

        TextInput {
          id: input
          anchors.left: parent.left
          anchors.leftMargin: island.s(12)
          anchors.right: parent.right
          anchors.rightMargin: island.s(12)
          anchors.verticalCenter: parent.verticalCenter
          clip: true
          font.family: island.fontFamily
          font.pixelSize: island.f(13)
          color: island.fg
          selectionColor: island.cobalt
          selectedTextColor: "#ffffff"
          renderType: Text.NativeRendering
          selectByMouse: true

          function commit() {
            var link = text.trim()
            if (!link) return
            island.addCalendar(link)
            text = ""
            island.calendarAdding = false
          }

          Keys.onReturnPressed: commit()
          Keys.onEnterPressed: commit()
          Keys.onEscapePressed: island.calendarAdding = false

          Text {
            anchors.fill: parent
            visible: input.text === ""
            text: W.t("icalLink")
            elide: Text.ElideRight
            textFormat: Text.PlainText
            renderType: Text.NativeRendering
            font: input.font
            color: island.fgDim
          }
        }

        MouseArea {
          anchors.fill: parent
          cursorShape: Qt.IBeamCursor
          onClicked: input.forceActiveFocus()
          // Let the TextInput handle drags/selection once focused.
          enabled: !input.activeFocus
        }
      }
      }

      // Holidays: one tap to change country or turn off.
      Rectangle {
        width: parent.width
        height: island.s(26)
        radius: 8
        color: holidaysMouse.containsMouse ? island.cobalt : island.plate

        Text {
          anchors.left: parent.left
          anchors.leftMargin: island.s(12)
          anchors.right: parent.right
          anchors.rightMargin: island.s(12)
          anchors.verticalCenter: parent.verticalCenter
          text: W.f("holidays", view.cal.holidayName || W.t("holidaysOff"))
          elide: Text.ElideRight
          textFormat: Text.PlainText
          renderType: Text.NativeRendering
          font.family: island.textFamily
          font.pixelSize: island.f(11)
          font.weight: Font.DemiBold
          color: holidaysMouse.containsMouse ? "#ffffff" : island.fg
        }

        MouseArea {
          id: holidaysMouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: view.pickingHolidays = true
        }
      }

      // Calendars already added, each with its own ×.
      Repeater {
        model: view.cal.sources.filter(function(l) { return l !== view.cal.holidayLink })

        Rectangle {
          id: source
          required property var modelData
          width: parent.width
          height: island.s(26)
          radius: 8
          color: Util.alpha(island.fg, 0.05)

          Text {
            anchors.left: parent.left
            anchors.leftMargin: island.s(12)
            anchors.right: problem.visible ? problem.left : remove.left
            anchors.rightMargin: island.s(6)
            anchors.verticalCenter: parent.verticalCenter
            text: String(source.modelData).replace(/^[a-z]+:\/\//, "").replace(/\?.*$/, "")
            elide: Text.ElideMiddle
            textFormat: Text.PlainText
            renderType: Text.NativeRendering
            font.family: island.textFamily
            font.pixelSize: island.f(11)
            color: island.fg
          }

          // What went wrong with this link on the last fetch, if anything.
          Text {
            id: problem
            readonly property string st: view.cal.statusOf(source.modelData)
            visible: st !== "" && st !== "ok"
            anchors.right: remove.left
            anchors.rightMargin: island.s(4)
            anchors.verticalCenter: parent.verticalCenter
            text: Model.statusText(st)
            textFormat: Text.PlainText
            renderType: Text.NativeRendering
            font.family: island.textFamily
            font.pixelSize: island.f(11)
            font.weight: Font.DemiBold
            color: island.urgentColor
          }

          IconButton {
            id: remove
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            glyph: "󰅖"
            glyphSize: island.f(10)
            color: island.fg
            fontFamily: island.fontFamily
            onClicked: island.removeCalendar(source.modelData)
          }
        }
      }

    }
  }
}
