import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import qs.Commons
import "../IslandModel.js" as Model
import "../words.js" as W

// Большое уведомление: косая врезка с глазами Мотоко, имя крупно, текст,
// логотип справа, действия плашками. Щелчок открывает программу, правая
// кнопка убирает.
Item {
  id: view
  property var island: null
  readonly property var entry: visible && island ? island.notification : null
  // Живой объект, пока он есть: программа может поправить текст на ходу.
  readonly property var live: entry && entry.ref ? entry.ref : null
  readonly property string summary: live ? Model.plainText(live.summary) : (entry ? entry.summary : "")
  readonly property string body: live ? Model.plainText(live.body) : (entry ? entry.body : "")
  readonly property var actions: entry ? entry.actions : []
  readonly property var older: island.notificationOlder

  MouseArea {
    anchors.fill: parent
    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
    cursorShape: Qt.PointingHandCursor
    onClicked: function(mouse) {
      if (!view.entry) return
      if (mouse.button !== Qt.LeftButton) island.notificationDismiss(view.entry.key)
      else if (island.noticeSettled()) island.notificationOpen(view.entry.key)
    }
  }

  // Слева косая врезка с фото того, кто пишет. Нет фото или вместо него кружок
  // с буквой: нарисованный портрет. Срез и скругление угла уже в
  // нём самом, для фото он служит маской.
  readonly property string photo: island.notificationPhoto(entry)
  // photo | face | "" пока не ясно: до ответа показываем фото, растр на нём с первого кадра.
  property string verdict: photo === "" ? "face" : ""
  property var letters: ({})   // у кого вместо фото буква: второй раз не проверяем
  onPhotoChanged: {
    verdict = photo === "" || letters[Model.personName(entry)] ? "face" : ""
    if (probe.loaded !== "") probe.unloadImage(probe.loaded)
    probe.loaded = ""
    probe.done = ""
    if (photo !== "") probe.requestPaint()
  }
  Timer { running: view.verdict === ""; interval: 200; onTriggered: view.verdict = person.status === Image.Ready ? "photo" : "face" }

  // Пробник: читает точки картинки, чтобы отличить фото от кружка с буквой.
  // Сам спрятан под врезкой, на растр не влияет.
  Canvas {
    id: probe
    opacity: 0.004   // при нуле не рисуется, а так не мелькает в углу, пока карточка проявляется
    width: 64 / Screen.devicePixelRatio; height: width
    renderStrategy: Canvas.Immediate
    property string loaded: ""
    property string done: ""   // это фото уже прочитано; приговор по таймеру чтению не мешает
    onImageLoaded: requestPaint()
    onPaint: {
      if (view.photo === "" || done === view.photo) return
      if (!isImageLoaded(view.photo)) {
        if (loaded !== view.photo) { loaded = view.photo; loadImage(loaded) }
        return
      }
      var ctx = getContext("2d")
      ctx.clearRect(0, 0, width, height)
      ctx.drawImage(view.photo, 0, 0, width, height)
      // getImageData считает в точках экрана, а рисование в логических
      var px = ctx.getImageData(0, 0, 64, 64).data
      done = view.photo
      var letter = Model.letterAvatar(px, 64)
      view.letters[view.who] = letter
      view.verdict = letter ? "face" : "photo"
    }
  }
  // Свои хорошие фото: список папки берём заранее, пока карточки не видно.
  readonly property string who: Model.personName(entry)
  readonly property string peopleDir: Quickshell.env("HOME") + "/.config/omarchy/omabrow/people/"
  property var people: ({})
  onVisibleChanged: if (!visible) folk.running = true
  Process {
    id: folk
    running: true
    command: ["ls", "-1", view.peopleDir]
    stdout: StdioCollector { onStreamFinished: view.people = Model.peopleMap(text) }
  }

  Image {
    id: portrait
    height: parent.height
    width: island.s(160)
    source: "../assets/eye-" + (view.actions.length > 0 ? "188" : "150") + ".png"
    smooth: true
    visible: !inset.visible
    layer.enabled: inset.visible
  }
  Item {
    id: face
    anchors.fill: portrait
    visible: false
    layer.enabled: inset.visible
    Rectangle { anchors.fill: parent; color: island.voidColor }
    // Телеграм шлёт кружок: берём его середину.
    Image {
      id: person
      // Прозрачность, а не visible: врезка сама скрыта, visible внутри неё всегда false.
      opacity: raster.opacity > 0 || view.verdict === "face" ? 0 : 1
      anchors.centerIn: parent
      anchors.horizontalCenterOffset: -island.s(8)
      height: parent.height * 1.37
      width: height
      source: view.photo
      fillMode: Image.PreserveAspectCrop
      smooth: true
      onStatusChanged: if (status === Image.Ready) probe.requestPaint()
    }
    // Мелкое фото идёт растром. Рисует видеокарта прямо из person: растр есть с первого кадра.
    ShaderEffect {
      id: raster
      opacity: view.verdict !== "face" && person.status === Image.Ready && person.implicitWidth <= 160 ? 1 : 0
      x: Math.round(person.x + (person.width - width) / 2); y: Math.round(person.y + (person.height - height) / 2)
      width: 512 / Screen.devicePixelRatio; height: width   // точка в точку, иначе растр рябит
      property var source: person
      property real side: 512
      property real cell: 6
      property real grain: Math.max(1, person.implicitWidth)
      fragmentShader: Qt.resolvedUrl("../fx/rastr.frag.qsb")
    }
    // Своё хорошее фото: ~/.config/omarchy/omabrow/people/<имя>.png или .jpg
    Image {
      id: own
      z: 1
      source: view.people[view.who] ? "file://" + (view.peopleDir + view.people[view.who]).split("/").map(encodeURIComponent).join("/") : ""
      anchors.fill: parent
      fillMode: Image.PreserveAspectCrop
      smooth: true; mipmap: true
    }
  }
  MultiEffect {
    id: inset
    anchors.fill: portrait
    visible: view.verdict !== "face" || own.status === Image.Ready
    source: face
    maskEnabled: true
    maskSource: portrait
    maskThresholdMin: 0.5
    maskSpreadAtMin: 1
  }

  Item {
    anchors.left: portrait.right
    anchors.leftMargin: island.s(6)
    anchors.right: parent.right
    anchors.rightMargin: island.s(18)
    anchors.top: parent.top
    anchors.topMargin: island.s(island.notchSize.h + 10)
    anchors.bottom: parent.bottom
    anchors.bottomMargin: island.s(14)

    Column {
      anchors.verticalCenter: parent.verticalCenter
      width: parent.width
      spacing: island.s(6)

      Item {
        width: parent.width
        height: island.s(34)

        AlbumArt {
          id: logo
          anchors.right: parent.right
          width: parent.height
          height: width
          radius: 8
          source: island.notificationLogo(view.entry)
          placeholder: view.entry && view.entry.glyph ? view.entry.glyph : "󰂚"
          back: island.body
          plate: "transparent"
          tint: island.ink
          fontFamily: island.fontFamily
        }

        // Длинное имя сначала мельче, потом с многоточием.
        FontMetrics { id: big; font.family: island.displayFamily; font.pixelSize: island.f(22) }
        Label {
          id: name
          island: view.island
          readonly property real room: Math.max(0, logo.x - island.s(10) - (count.visible ? count.width + island.s(8) : 0))
          width: Math.min(implicitWidth, room)
          height: parent.height
          verticalAlignment: Text.AlignVCenter
          text: view.summary || (view.entry ? view.entry.app : "")
          display: true
          size: big.advanceWidth(text) > room ? 17 : 22
        }

        Rectangle {
          id: count
          visible: island.notificationCount > 1
          anchors.left: name.right
          anchors.leftMargin: island.s(8)
          anchors.verticalCenter: name.verticalCenter
          height: island.s(20)
          width: Math.max(height, number.implicitWidth + island.s(12))
          radius: 8
          color: island.ink
          Label { id: number; island: view.island; anchors.centerIn: parent; text: island.notificationCount; display: true; size: 12; color: island.body }
        }
      }

      Column {
        width: parent.width
        visible: view.older !== "" || view.body !== ""

        Label {
          island: view.island
          visible: view.older !== ""
          width: parent.width
          text: view.older
          size: 16
          color: island.inkDim
        }
        Label {
          island: view.island
          visible: view.body !== ""
          width: parent.width
          text: view.body
          wrapMode: Text.Wrap
          maximumLineCount: view.older !== "" ? 1 : 2
          size: 16
          lineHeightMode: Text.FixedHeight
          lineHeight: island.s(22)
        }
      }

      // Строка ответа на месте кнопок: Enter отправить, Esc передумать.
      Rectangle {
        visible: island.replying
        width: parent.width
        height: island.s(36)
        radius: 8
        color: island.plate
        border.width: 1
        border.color: island.cobalt
        TextInput {
          id: answer
          anchors.fill: parent
          anchors.leftMargin: island.s(12)
          anchors.rightMargin: island.s(12)
          verticalAlignment: TextInput.AlignVCenter
          clip: true
          maximumLength: 4000
          font.family: island.textFamily
          font.pixelSize: island.f(16)
          color: island.fg
          selectionColor: island.cobalt
          selectedTextColor: "#ffffff"
          renderType: Text.NativeRendering
          selectByMouse: true
          onVisibleChanged: { text = ""; if (visible) forceActiveFocus() }
          onAccepted: island.replySend(text)
        }
        Label {
          island: view.island
          anchors.left: answer.left
          anchors.verticalCenter: parent.verticalCenter
          visible: answer.text === "" && answer.preeditText === ""
          text: W.t("answer")
          size: 16
          color: island.inkDim
        }
      }

      // Знакомые действия значком, название при наведении. Незнакомые словами.
      // Залитая кнопка одна: первая.
      Row {
        id: buttons
        visible: view.actions.length > 0 && !island.replying
        width: parent.width
        spacing: island.s(8)
        readonly property real buttonLimit: (width - spacing * (view.actions.length - 1)) / Math.max(1, view.actions.length)
        property string hint: ""

        Repeater {
          model: view.actions
          Rectangle {
            id: chip
            required property var modelData
            required property int index
            readonly property string title: Model.actionLabel(modelData)
            readonly property int code: Model.actionGlyph(modelData)
            readonly property bool primary: index === 0
            readonly property color face: view.entry && view.entry.critical
              ? (primary ? island.ink : island.plate) : (primary ? island.mint : island.plate)
            height: island.s(36)
            width: code ? island.s(40) : Math.min(word.implicitWidth + island.s(26), Math.floor(buttons.buttonLimit))
            radius: 8
            color: chipMouse.containsMouse ? Qt.lighter(face, 1.25) : face
            Label {
              id: word
              island: view.island
              anchors.centerIn: parent
              width: Math.min(implicitWidth, chip.width - island.s(8))
              text: chip.code ? String.fromCodePoint(chip.code) : chip.title
              font.family: chip.code ? island.fontFamily : island.textFamily
              font.bold: !chip.code
              size: chip.code ? 18 : 13
              color: chip.primary ? island.voidColor : island.bone
            }
            MouseArea {
              id: chipMouse
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onContainsMouseChanged: buttons.hint = containsMouse && chip.code ? chip.title : ""
              onClicked: if (view.entry) island.notificationAction(view.entry.key, chip.modelData.id)
            }
          }
        }
        Label {
          island: view.island
          anchors.verticalCenter: parent.verticalCenter
          visible: buttons.hint !== ""
          text: buttons.hint
          size: 13
          color: island.inkDim
        }
      }
    }
  }
}
