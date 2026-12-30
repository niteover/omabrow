import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import qs.Commons
// В Qt 6.12 появился свой QtQuick.Color и перекрыл цвета темы: брать их
// только через Commons.Color.
import qs.Commons as Commons
import "views"
import "sources"
import "IslandModel.js" as Model
import "words.js" as W

// Dynamic Island for Omarchy.
//
// A keep-loaded panel plugin: the shell mounts it at startup and it draws its
// own layer-shell strip across the top of one monitor. Only the island (and
// the split bubble) take input; everything else in the strip is click-through.
//
// Data flows one way: live sources (MPRIS, PipeWire, UPower, backlight,
// gpu-screen-recorder) feed plain properties on this root, those resolve to a
// single `view` name, and the shape springs to that view's size while the
// matching content fades in.
Item {
  id: root

  property var shell: null
  property var manifest: null
  readonly property string pluginId: manifest && manifest.id ? manifest.id : "niteover.omabrow"

  // ------------------------------------------------------------------
  // Settings: this plugin's entry in ~/.config/omarchy/shell.json plugins[]
  // ------------------------------------------------------------------
  property var settings: ({})

  function setting(key, fallback) {
    var v = settings ? settings[key] : undefined
    return v === undefined || v === null ? fallback : v
  }

  readonly property bool notch: setting("style", "notch") !== "island"
  readonly property bool blackBackground: setting("background", "theme") === "black"
  readonly property bool idleHidden: setting("idle", "pill") === "hidden"
  readonly property real scaleFactor: Math.max(0.6, Math.min(2, Number(setting("scale", 1)) || 1))
  readonly property int topMargin: notch ? 0 : s(Number(setting("topMargin", 6)))
  readonly property bool reserveSpace: setting("reserveSpace", true) !== false
  readonly property string monitorSetting: String(setting("monitor", "primary"))
  readonly property bool expandOnHover: setting("expandOnHover", false) === true
  readonly property string clockFormat: String(setting("clockFormat", "h:mm AP"))
  readonly property bool showVolume: setting("volume", true) !== false
  readonly property bool showBrightness: setting("brightness", true) !== false
  readonly property bool showCharging: setting("charging", true) !== false
  readonly property bool showTrackChange: setting("trackChange", true) !== false
  readonly property bool showRecording: setting("recording", true) !== false
  readonly property bool showMic: setting("mic", true) !== false
  // Match a real display cutout (MacBook notch): its size in pixels.
  readonly property var notchSize: ({
    w: Math.max(0, Number(setting("notchWidth", 0)) || 0),
    h: Math.max(0, Number(setting("notchHeight", 0)) || 0),
    r: Math.max(0, Number(setting("notchRadius", 0)) || 0)
  })
  readonly property string idleFace: {
    var f = String(setting("idleFace", "ticker"))
    return ["ticker", "clock", "lens", "none"].indexOf(f) !== -1 ? f : "ticker"
  }
  readonly property bool artworkTint: setting("visualizerColor", "accent") === "artwork"
  readonly property int mediaLingerMs: Math.max(0, Number(setting("mediaLingerSeconds", 30))) * 1000

  property var disabledPlugins: []
  property bool configLoaded: false

  FileView {
    path: Quickshell.env("HOME") + "/.config/omarchy/shell.json"
    watchChanges: true
    onFileChanged: reload()
    onLoaded: {
      var cfg = Model.parseConfig(text())
      root.settings = Model.entryFor(cfg, root.pluginId)
      root.disabledPlugins = Array.isArray(cfg.disabledPlugins) ? cfg.disabledPlugins : []
      root.configLoaded = true
    }
    onLoadFailed: {
      root.settings = ({})
      root.configLoaded = true
    }
  }

  // ------------------------------------------------------------------
  // Theme: Omarchy's shell tokens, plus the theme's green/yellow for the
  // charging and privacy tones the shell palette does not name.
  // ------------------------------------------------------------------
  property var themeColors: ({})

  FileView {
    id: themeColorsFile
    path: Commons.Color.currentThemePath + "/colors.toml"
    onLoaded: root.themeColors = Model.parseColors(text())
  }

  Connections {
    target: Commons.Color
    function onBackgroundChanged() { themeColorsFile.reload() }
    function onAccentChanged() { themeColorsFile.reload() }
  }

  // Палитра «Пульта» (docs/CONTRACT.md).
  readonly property color voidColor: "#0d0d10"
  readonly property color plate: "#1c1c22"
  readonly property color line: "#2b2b34"
  readonly property color bone: "#f1ece0"
  readonly property color cobalt: "#4a64f5"
  readonly property color cobaltText: "#7d92ff"
  readonly property color amber: "#f7b74f"
  readonly property color mint: "#a9d8c2"
  readonly property color lilac: "#b79bea"
  readonly property color faint: "#7b7a86"

  readonly property color surface: blackBackground ? "#0a0a0c" : Commons.Color.background
  readonly property color fg: blackBackground ? bone : Commons.Color.foreground
  readonly property color fgDim: Util.alpha(fg, 0.62)
  readonly property color accentColor: Commons.Color.accent
  readonly property color urgentColor: Commons.Color.urgent
  readonly property color greenColor: themeColors.green || themeColors.color2 || "#7fcf9f"
  readonly property color orangeColor: accentColor

  // Таймер идёт оранжевым, как всё живое; янтарь только в последнюю минуту.
  readonly property color timerTone: clockSource.timerLeft <= 60000 ? amber : accentColor

  // Плашка у всех тёмная, цвет достаётся только знаку. Красным целиком
  // заливаются запись, низкий заряд и критическое уведомление.
  function toneOf(kind) {
    if (kind === "timer") return timerTone
    if (kind === "stopwatch" || kind === "mic" || kind === "inbox") return accentColor
    if (kind === "calendar") return calendarSource.next && calendarSource.next.start <= calendarSource.now ? accentColor : lilac
    if (kind === "activity") return activity ? toneFor(activity.color) : accentColor
    return fg
  }

  function inkOn(tone) { return tone.hslLightness > 0.42 ? voidColor : bone }

  readonly property color body: {
    var v = view
    if (v.indexOf("notification") === 0)
      return notification && notification.critical ? urgentColor : v === "notification-peek" ? surface : voidColor
    if (v.indexOf("recording") === 0) return urgentColor
    if (v === "hud-mini" && hud && hud.color && Qt.colorEqual(hud.color, urgentColor)) return urgentColor
    return surface
  }
  readonly property color ink: inkOn(body)
  // Цвет знака; на красной плашке он сливался бы, там знак светлый или тёмный.
  function markColor(tone) { return !tone || Qt.colorEqual(body, urgentColor) ? ink : tone }
  readonly property color inkDim: Util.alpha(ink, body === surface ? 0.5 : 0.7)
  readonly property bool resting: view === "idle" || view === "idle-hover"

  function glyphOf(kind) {
    return ({ recording: "󰑊", timer: clockSource.timerPaused ? "󰏤" : "󰔛", stopwatch: "󱎫", shelf: String.fromCodePoint(0xF0120), calendar: "󰃭", inbox: "󰂚",
              mic: cameraActive ? "󰄀" : "󰍬", activity: activity ? activity.icon : "" })[kind] || ""
  }
  readonly property string activityValue: !activity ? "" : (activity.value !== "" ? activity.value
    : (activity.progress >= 0 ? Math.round(activity.progress * 100) + "%" : ""))

  // Весь текст шрифтом темы, крупные имена и цифры Dela Gothic One. Прежний
  // шрифт плагина по умолчанию записан у всех в настройках, поэтому он тоже
  // значит «как в теме».
  readonly property string fontFamily: Style.font.family
  readonly property string displayFamily: "Dela Gothic One"
  FontLoader { source: Qt.resolvedUrl("assets/fonts/DelaGothicOne-Regular.ttf") }
  readonly property string textFamily: {
    var t = String(setting("textFont", "theme"))
    return t === "theme" || t === "iA Writer Quattro V" ? Style.font.family : t
  }

  // Размеры не растут вместе со шрифтом темы: они привязаны к вырезу камеры.
  function s(px) { return Math.round(px * scaleFactor) }

  // Device pixel grid (1.25 on a 125% display).
  readonly property real dpr: win.devicePixelRatio > 0 ? win.devicePixelRatio : 1
  function snap(v) { return Math.round(v * dpr) / dpr }

  // Content appears only once the shape has (nearly) reached the new size,
  // so a view is never drawn cut off by a shape still growing towards it.
  readonly property bool shapeSettled: Math.abs(stage.w - s(viewSize.w)) < s(18)
    && Math.abs(stage.h - s(viewSize.h)) < s(12)
  function showing(name) { return view === name && shapeSettled }
  function f(px) { return Math.max(6, Math.round(px * Style.fontScale * scaleFactor)) }

  // Nothing announces itself for the first moments after (re)load, so the
  // initial volume/brightness/battery reads do not pop HUDs.
  property bool ready: false
  Timer { interval: 2500; running: true; onTriggered: root.ready = true }

  // ------------------------------------------------------------------
  // Media (MPRIS)
  // ------------------------------------------------------------------
  readonly property var players: Mpris.players ? Mpris.players.values : []
  property string currentPlayerKey: ""
  property int playerTick: 0
  readonly property var player: { playerTick; return Model.pickPlayer(players, currentPlayerKey, radioSource.active) }

  // Remember what is on screen so the choice survives a pause. Deferred so
  // the write does not land inside the evaluation of `player` itself.
  onPlayerChanged: Qt.callLater(function() {
    if (root.player) root.currentPlayerKey = Model.playerKey(root.player)
  })

  Instantiator {
    model: root.players
    delegate: Connections {
      required property var modelData
      target: modelData
      function onIsPlayingChanged() {
        // A player that starts playing takes over the island, unless it is
        // only a poorer copy of a song another player already shows.
        if (modelData.isPlaying && Model.candidates(root.players, radioSource.active).indexOf(modelData) !== -1)
          root.currentPlayerKey = Model.playerKey(modelData)
        root.playerTick++
      }
      function onTrackTitleChanged() { root.playerTick++ }
      function onTrackArtistChanged() { root.playerTick++ }
    }
  }

  // Demo data (IPC `demo`) stands in for live sources so every state can be
  // previewed without a player running.
  property var demo: null
  readonly property var demoMedia: demo && demo.media ? demo.media : null
  readonly property bool demoOwnsMedia: !!demo && demo.media !== undefined

  readonly property bool hasMedia: demoOwnsMedia ? demoMedia !== null : player !== null
  readonly property bool mediaPlaying: demoMedia ? demoMedia.playing === true : radioSource.on ? radioSource.playing : (player ? player.isPlaying : false)
  readonly property string mediaRawTitle: demoMedia ? demoMedia.title : (player ? (player.trackTitle || "") : "")
  readonly property string mediaTitle: radioSource.on ? (radioSource.parts.title || radioSource.station) : mediaKind === "music" ? mediaRawTitle : Model.cleanTitle(mediaRawTitle)
  readonly property string mediaArtist: radioSource.on ? (radioSource.note || [radioSource.parts.artist, radioSource.parts.title ? radioSource.station : ""].filter(Boolean).join(" · ")) : demoMedia ? demoMedia.artist : (player ? (player.trackArtist || "") : "")
  readonly property string mediaArt: demoMedia ? (demoMedia.art || "") : radioSource.on ? radioSource.art : (player ? (player.trackArtUrl || "") : "")
  readonly property real mediaRawLength: demoMedia ? demoMedia.length
    : (player && player.lengthSupported ? player.length : 0)
  // "music", "video" или "live": у ролика и эфира свой вид.
  readonly property string mediaKind: demoMedia ? (demoMedia.kind || "music")
    : (player ? Model.mediaKind(player.desktopEntry || player.identity, mediaRawLength, player.trackAlbum) : "music")
  readonly property real mediaLength: mediaKind === "live" ? 0 : mediaRawLength
  readonly property bool mediaCanSeek: demoMedia ? mediaLength > 0 : (!!player && player.canSeek && player.positionSupported)
  readonly property bool mediaCanNext: demoMedia ? mediaKind !== "live" : radioSource.on ? radioSource.many : (!!player && player.canGoNext)
  readonly property bool mediaCanPrevious: demoMedia ? mediaKind !== "live" : radioSource.on ? radioSource.many : (!!player && player.canGoPrevious)
  // Пластинка только у музыки: у радио не обложка, а логотип станции, дырка ему ни к чему.
  readonly property bool mediaDisc: mediaKind === "music" && !radioSource.on
  readonly property string mediaGlyph: radioSource.on ? String.fromCodePoint(0xF0439) : "󰝚"
  property real mediaPosition: 0

  // Keep the activity up for a while after pausing, like iOS does, so a
  // quick pause does not make the island collapse and re-open.
  property bool mediaLinger: false
  onMediaPlayingChanged: {
    if (!mediaPlaying && hasMedia && mediaLingerMs > 0) {
      mediaLinger = true
      lingerTimer.restart()
    }
  }
  Timer { id: lingerTimer; interval: root.mediaLingerMs; onTriggered: root.mediaLinger = false }

  // MPRIS position is not pushed; poll it while something shows it.
  Timer {
    // В свёрнутом виде у ролика только «сколько осталось» в минутах.
    interval: root.view === "media-expanded" ? 1000 : 15000
    repeat: true
    running: root.hasMedia && (root.view === "media-expanded"
      || (root.view === "media" && root.mediaKind === "video" && root.mediaPlaying && root.awake))
    triggeredOnStart: true
    onTriggered: {
      if (root.demoMedia) {
        if (root.demoMedia.playing) root.mediaPosition = (root.mediaPosition + interval / 1000) % Math.max(1, root.mediaLength)
      } else root.refreshPosition()
    }
  }
  function refreshPosition() {
    if (demoMedia || !player || !player.positionSupported) return
    player.positionChanged()
    mediaPosition = player.position
  }
  // Между редкими опросами «осталось» не должно врать после паузы и смены ролика.
  Connections {
    target: root.player
    ignoreUnknownSignals: true
    function onIsPlayingChanged() { root.refreshPosition() }
    function onTrackTitleChanged() { Qt.callLater(root.refreshPosition) }
  }

  function updateDemo(mutator) {
    var next = JSON.parse(JSON.stringify(root.demo || {}))
    mutator(next)
    root.demo = next
  }

  function mediaToggle() {
    if (demoMedia) updateDemo(function(d) { d.media.playing = !d.media.playing })
    else if (radioSource.on) radioSource.toggle()
    else if (player && player.canTogglePlaying) player.togglePlaying()
  }

  function mediaNext() {
    if (demoMedia) root.mediaPosition = 0
    else if (player && player.canGoNext) player.next()
  }

  function mediaPrevious() {
    if (demoMedia) root.mediaPosition = 0
    else if (player && player.canGoPrevious) player.previous()
  }

  function mediaSeek(fraction) {
    if (!mediaCanSeek || mediaLength <= 0) return
    // Не в самый конец: иначе браузер сразу включает следующий ролик.
    var target = Math.max(0, Math.min(mediaLength - 1, fraction * mediaLength))
    if (!demoMedia) player.position = target
    mediaPosition = target
  }
  function mediaSkip(seconds) {
    if (mediaLength > 0) mediaSeek((mediaPosition + seconds) / mediaLength)
  }

  // Туда, где это играет: окошко «Радио», окно с этим названием, иначе окно
  // программы. false, если идти некуда.
  function mediaOpen() {
    if (demoMedia || !player) return false
    if (Model.isRadio(player)) {
      Quickshell.execDetached(["omarchy-shell", "-q", "shell", "summon", "akshar.radio-atlas", "{}"])
      collapse()
      return true
    }
    var list = ToplevelManager.toplevels ? ToplevelManager.toplevels.values : []
    var found = Model.mediaWindow(list, mediaRawTitle, mediaArtist)
    var window = found ? found.window : Model.playerWindow(list, player)
    if (window) window.activate()
    else if (player.canRaise) player.raise()
    else return false
    collapse()
    return true
  }

  readonly property var mediaPlace: demoMedia || !player || mediaKind === "music" ? null
    : Model.mediaWindow(ToplevelManager.toplevels ? ToplevelManager.toplevels.values : [], mediaRawTitle, mediaArtist)
  // Вкладку переключили, заголовок окна уже чужой: помним сайт до смены ролика.
  property var knownSite: null
  property string knownSiteFor: ""
  onMediaPlaceChanged: if (mediaPlace && mediaPlace.site) { knownSite = mediaPlace.site; knownSiteFor = trackSignature }
  readonly property var mediaSite: demoMedia ? (demoMedia.site || null)
    : mediaPlace && mediaPlace.site ? mediaPlace.site : (knownSiteFor === trackSignature ? knownSite : null)
  function siteLogo(site) { return site && site.logo ? Qt.resolvedUrl("assets/logos/" + site.logo + ".svg") : "" }

  function setVolume(level) {
    if (!sink || !sink.audio) return
    sink.audio.muted = false
    sink.audio.volume = Model.clamp01(level)
  }

  // Track change → brief now-playing card. Debounced because players send
  // title and artist as separate updates.
  readonly property string trackSignature: mediaTitle + "\u0001" + (radioSource.on ? radioSource.station + "\u0001" + radioSource.track : mediaArtist)
  property string shownTrack: ""
  onTrackSignatureChanged: trackDebounce.restart()

  Timer {
    id: trackDebounce
    // Радио сперва пишет имя станции, песню через миг: ждём, чтобы не мигать дважды.
    interval: radioSource.on ? 1500 : 450
    onTriggered: {
      var sig = root.trackSignature
      if (sig === root.shownTrack) return
      root.shownTrack = sig
      if (root.ready && root.showTrackChange && root.mediaPlaying && root.mediaTitle !== "" && !root.userExpanded)
        root.showHud({ layout: "track", duration: 3200 })
    }
  }

  // ------------------------------------------------------------------
  // Audio (PipeWire): output volume HUD and microphone privacy activity
  // ------------------------------------------------------------------
  readonly property var sink: Pipewire.defaultAudioSink
  PwObjectTracker { objects: root.sink ? [root.sink] : [] }

  readonly property real volume: sink && sink.audio ? sink.audio.volume : 0
  readonly property bool muted: sink && sink.audio ? sink.audio.muted : false
  onVolumeChanged: volumeHud()
  onMutedChanged: volumeHud()

  function volumeHud() {
    if (!ready || !showVolume || !sink) return
    showHud({
      key: "volume",
      layout: "progress",
      icon: Model.volumeIcon(volume, muted),
      value: muted ? 0 : volume,
      valueText: Math.round(volume * 100) + "%",
      dim: muted,
      duration: 1500
    })
  }

  function adjustVolume(delta) {
    if (!sink || !sink.audio || delta === 0) return
    sink.audio.muted = false
    sink.audio.volume = Math.max(0, Math.min(1, sink.audio.volume + (delta > 0 ? 0.05 : -0.05)))
  }

  readonly property var pwNodes: Pipewire.nodes ? Pipewire.nodes.values : []
  readonly property bool micActive: {
    for (var i = 0; i < pwNodes.length; i++)
      if (Model.isMicStream(pwNodes[i])) return true
    return false
  }

  // ------------------------------------------------------------------
  // Power (UPower): charging and low-battery HUDs
  // ------------------------------------------------------------------
  readonly property var battery: UPower.displayDevice
  readonly property bool hasBattery: !!(battery && battery.isPresent)
  readonly property real batteryLevel: hasBattery ? Model.clamp01(battery.percentage) : 0
  readonly property bool charging: hasBattery && battery.state !== UPowerDeviceState.Discharging
    && battery.state !== UPowerDeviceState.Empty && battery.state !== UPowerDeviceState.Unknown

  onChargingChanged: {
    if (!ready || !showCharging || !charging) return
    showHud({
      key: "power",
      layout: "mini",
      icon: Model.batteryIcon(batteryLevel, true),
      valueText: Model.percentText(batteryLevel),
      color: mint,
      priority: true,
      duration: 2600
    })
  }

  property real lastBatteryLevel: -1
  onBatteryLevelChanged: {
    var previous = lastBatteryLevel
    lastBatteryLevel = batteryLevel
    if (!ready || !showCharging || charging || previous < 0) return
    var crossed = (previous > 0.2 && batteryLevel <= 0.2) || (previous > 0.1 && batteryLevel <= 0.1)
    if (!crossed) return
    showHud({
      key: "power",
      layout: "mini",
      icon: Model.batteryIcon(batteryLevel, false),
      valueText: Model.percentText(batteryLevel),
      color: urgentColor,
      priority: true,
      duration: 6000
    })
  }

  // ------------------------------------------------------------------
  // Backlight: клавиши приходят через `omarchy osd`, остальное ловим по записи
  // в файл яркости, без опроса.
  // ------------------------------------------------------------------
  property string backlightDir: ""
  property int brightnessMax: 0
  property real brightness: -1

  Process {
    id: backlightProbe
    running: true
    command: ["sh", "-c", "for d in /sys/class/backlight/*; do [ -r \"$d/brightness\" ] && echo \"$d\" && cat \"$d/max_brightness\" && break; done"]
    stdout: StdioCollector {
      onStreamFinished: {
        var lines = String(text || "").trim().split("\n")
        if (lines.length < 2) return
        root.brightnessMax = parseInt(lines[1], 10) || 0
        root.backlightDir = lines[0]
      }
    }
  }

  FileView {
    id: brightnessFile
    path: root.backlightDir && root.brightnessMax > 0 && root.showBrightness ? root.backlightDir + "/brightness" : ""
    watchChanges: true
    onFileChanged: reload()
    onLoaded: root.brightnessRead(parseInt(text(), 10))
  }

  function brightnessRead(raw) {
    if (isNaN(raw)) return
    var level = Model.clamp01(raw / brightnessMax)
    var previous = brightness
    brightness = level
    if (previous < 0 || Math.abs(level - previous) < 0.001 || !ready) return
    showHud({
      key: "brightness",
      layout: "progress",
      icon: Model.brightnessIcon(level),
      value: level,
      valueText: Math.round(level * 100) + "%",
      duration: 1500
    })
  }

  // ------------------------------------------------------------------
  // Screen recording (gpu-screen-recorder, which Omarchy's capture uses)
  // ------------------------------------------------------------------
  property bool recording: false
  property int recordingElapsed: 0

  Process {
    id: recordingProbe
    command: ["sh", "-c", "p=$(pgrep -of '^gpu-screen-recorder') && ps -o etimes= -p \"$p\""]
    stdout: StdioCollector {
      onStreamFinished: {
        if (root.demo && root.demo.recording !== undefined) return
        var elapsed = parseInt(String(text || "").trim(), 10)
        root.recording = !isNaN(elapsed)
        if (!isNaN(elapsed)) root.recordingElapsed = elapsed
      }
    }
  }

  // Omarchy кладёт номер процесса записи в этот файл: по нему видно начало
  // и конец сразу. Редкая проверка ловит запись, начатую мимо Omarchy.
  FileView {
    path: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/omarchy-screenrecord-pid"
    watchChanges: true
    printErrors: false
    onFileChanged: { reload(); recordingRecheck.restart() }
  }

  Timer {
    interval: 5000
    repeat: true
    running: root.showRecording
    triggeredOnStart: true
    onTriggered: if (!recordingProbe.running) recordingProbe.running = true
  }

  Timer {
    interval: 1000
    repeat: true
    running: root.recordingActivity
    onTriggered: root.recordingElapsed++
  }

  // Same command the bar's recording indicator runs.
  function stopRecording() {
    if (demo && demo.recording !== undefined) {
      updateDemo(function(d) { d.recording = false })
      collapse()
      return
    }
    Quickshell.execDetached(["omarchy-capture-screenrecording", "--stop-recording"])
    collapse()
    recordingRecheck.restart()
  }

  Timer {
    id: recordingRecheck
    interval: 900
    onTriggered: if (!recordingProbe.running) recordingProbe.running = true
  }

  // ------------------------------------------------------------------
  // Takeovers: the island replaces Omarchy's notification service and its
  // on-screen display (the volume, brightness, microphone, keyboard light,
  // power and download popups at the bottom of the screen).
  //
  // Only one program can own each, so on first run the island disables the
  // Omarchy plugin (leaving a marker so it knows it did), and does the job
  // itself once that plugin has let go. Setting "notifications": false or
  // "osd": false, or disabling/removing this plugin, gives the job back.
  // ------------------------------------------------------------------
  readonly property string stateDir: Quickshell.env("HOME") + "/.local/state/omarchy/omabrow"
  readonly property bool wantsNotifications: setting("notifications", true) !== false
  readonly property bool wantsOsd: setting("osd", true) !== false
  readonly property bool omarchyNotificationsOff: disabledPlugins.indexOf("omarchy.notifications") !== -1
  readonly property bool omarchyOsdOff: disabledPlugins.indexOf("omarchy.osd") !== -1
  property bool notificationsReady: false
  property bool osdReady: false
  property var takeoverRequested: ({})

  onWantsNotificationsChanged: syncTakeovers()
  onOmarchyNotificationsOffChanged: syncTakeovers()
  onWantsOsdChanged: syncTakeovers()
  onOmarchyOsdOffChanged: syncTakeovers()
  onConfigLoadedChanged: {
    syncTakeovers()
    fillDefaultSettings()
    syncKeybind()
  }

  function syncTakeovers() {
    if (!configLoaded) return
    syncTakeover("notifications", wantsNotifications, omarchyNotificationsOff)
    syncTakeover("osd", wantsOsd, omarchyOsdOff)
    if (!(wantsNotifications && omarchyNotificationsOff)) notificationsReady = false
    if (!(wantsOsd && omarchyOsdOff)) osdReady = false
    takeoverReadyTimer.restart()
  }

  // `name` is both the Omarchy plugin (omarchy.<name>) and the marker file.
  function syncTakeover(name, wants, off) {
    var request = takeoverRequested[name]
    if (request && (request.wants === off || Date.now() - request.at >= 5000)) {
      delete takeoverRequested[name]
      request = null
    }
    if (wants === off || request) return
    takeoverRequested[name] = { wants: wants, at: Date.now() }
    var args = ["sh", stateDir + "/" + name + "-takeover", "omarchy." + name]
    if (wants)
      Quickshell.execDetached(["sh", "-c",
        "mkdir -p \"$(dirname \"$1\")\" && touch \"$1\" && \"$OMARCHY_PATH/bin/omarchy-plugin-disable\" \"$2\""].concat(args))
    else
      // Only hand back what this plugin took.
      Quickshell.execDetached(["sh", "-c",
        "[ -f \"$1\" ] && \"$OMARCHY_PATH/bin/omarchy-plugin-enable\" \"$2\" && rm -f \"$1\""].concat(args))
  }

  // Give Omarchy's plugins a moment to let go after a reload.
  Timer {
    id: takeoverReadyTimer
    interval: 1500
    onTriggered: {
      root.notificationsReady = root.wantsNotifications && root.omarchyNotificationsOff
      root.osdReady = root.wantsOsd && root.omarchyOsdOff
    }
  }

  // ------------------------------------------------------------------
  // Settings in place: every setting the island's entry in shell.json lacks
  // is written there with its default, so people change values instead of
  // looking keys up. Values already there are never touched.
  // ------------------------------------------------------------------
  // shell.json is only ever written by Omarchy's shell (in-process, atomic):
  // this merges `changes` into the plugin's current entry and hands the whole
  // entry to shell.updateEntryInline, which replaces it.
  function saveSettings(changes) {
    if (!shell || typeof shell.updateEntryInline !== "function") return false
    var next = {}
    for (var k in settings) if (k !== "id") next[k] = settings[k]
    for (var c in changes) next[c] = changes[c]
    return shell.updateEntryInline(pluginId, next)
  }

  onShellChanged: fillDefaultSettings()

  function fillDefaultSettings() {
    if (!configLoaded) return
    var missing = Model.missingSettings(settings)
    if (missing.length === 0) return
    var changes = {}
    for (var i = 0; i < missing.length; i++) changes[missing[i]] = Model.defaultSettings[missing[i]]
    saveSettings(changes)
  }

  // ------------------------------------------------------------------
  // Keybinding: the "keybind" setting (SUPER + ALT + I) toggles
  // reserveSpace. It lives in a marked block in ~/.config/hypr/bindings.lua.
  // A key something else already uses is left alone, "keybind": false
  // drops it, and disabling/removing the plugin removes the block.
  // ------------------------------------------------------------------
  readonly property string bindingsFile: Quickshell.env("HOME") + "/.config/hypr/bindings.lua"
  readonly property string keybind: {
    var k = setting("keybind", Model.defaultSettings.keybind)
    return k === false ? "" : String(k).trim()
  }
  // Shell snippets for the file in $1 and plugin id $2. Edits are written to
  // a new file beside it and renamed over it, and a bindings.lua that is a
  // symlink or not a regular file is left alone.
  readonly property string bindingsGuard: "[ -f \"$1\" ] && [ ! -L \"$1\" ] || exit 0; " +
    "if grep -qxF -e \"-- BEGIN $2\" \"$1\" && ! grep -qxF -e \"-- END $2\" \"$1\"; then exit 0; fi; "
  // Replace the file with stdin, atomically.
  readonly property string bindingsReplace:
    "t=$(mktemp \"$1.island.XXXXXX\") || exit 1; cat > \"$t\" && chmod --reference=\"$1\" \"$t\" " +
    "&& mv -f \"$t\" \"$1\" || rm -f \"$t\"; "
  readonly property string removeBindingsBlock:
    bindingsGuard +
    "grep -qxF -e \"-- BEGIN $2\" \"$1\" || exit 0; " +
    "sed \"/^-- BEGIN $2\\$/,/^-- END $2\\$/d\" \"$1\" | { " + bindingsReplace + "}; true"

  onKeybindChanged: syncKeybind()

  function syncKeybind() {
    if (!configLoaded) return
    var parsed = Model.parseKeybind(keybind)
    if (!parsed) {
      Quickshell.execDetached(["sh", "-c", removeBindingsBlock, "sh", bindingsFile, pluginId])
      return
    }
    var bind = "o.bind(\"" + keybind + "\", \"Toggle island reserved space\", " +
               "\"omarchy-shell omabrow reserveSpace toggle\")"
    var block = [
      "-- BEGIN " + pluginId,
      "-- Added by the " + pluginId + " plugin and removed with it. Change the key",
      "-- with \"keybind\" in its entry in ~/.config/omarchy/shell.json.",
      bind,
      "-- END " + pluginId
    ].join("\n")
    // $1 file, $2 id, $3 block, $4 bind line, $5 mask, $6 key. Only check for
    // a clash when our block doesn't already hold this key, since Hyprland
    // lists our own binding too.
    Quickshell.execDetached(["sh", "-c",
      bindingsGuard +
      "[ \"$(sed -n \"/^-- BEGIN $2\\$/,/^-- END $2\\$/p\" \"$1\")\" = \"$3\" ] && exit 0; " +
      "if ! grep -qxF -e \"$4\" \"$1\" && hyprctl binds -j 2>/dev/null | jq -e --argjson m \"$5\" --arg k \"$6\" " +
      "'any(.[]; .modmask == $m and (.key | ascii_downcase) == ($k | ascii_downcase))' >/dev/null; then " +
      "  (" + removeBindingsBlock + "); exit 0; fi; " +
      "{ sed \"/^-- BEGIN $2\\$/,/^-- END $2\\$/d\" \"$1\" | sed -e :a -e '/^\\n*$/{$d;N;ba' -e '}'; " +
      "echo; printf '%s\\n' \"$3\"; } | { " + bindingsReplace + "}",
      "sh", bindingsFile, pluginId, block, bind, String(parsed.mask), parsed.key])
  }

  // The shell destroys this object on reloads and restarts too, so only act
  // if, a few seconds later, the plugin is really gone from shell.json. Then
  // hand back everything the island took over and remove its keybinding.
  // The shell can be mid-reload right then, so re-enabling is retried, and a
  // marker goes once its plugin is no longer listed as disabled.
  Component.onDestruction: Quickshell.execDetached(["sh", "-c",
    "sleep 4; c=\"$HOME/.config/omarchy/shell.json\"; " +
    "active=$(jq -r --arg id \"$1\" 'any(.plugins[]?; .id == $id) and ((.disabledPlugins // []) | index($id) == null)' \"$c\") || exit 0; " +
    "[ \"$active\" = false ] || exit 0; " +
    "for t in notifications osd; do " +
    "  [ -f \"$2/$t-takeover\" ] || continue; " +
    "  for try in 1 2 3; do \"$OMARCHY_PATH/bin/omarchy-plugin-enable\" \"omarchy.$t\" >/dev/null 2>&1 && break; sleep 2; done; " +
    "  sleep 1; jq -e --arg p \"omarchy.$t\" '(.disabledPlugins // []) | index($p)' \"$c\" >/dev/null 2>&1 " +
    "    || rm -f \"$2/$t-takeover\"; " +
    "done; " +
    "set -- \"$3\" \"$1\"; " + removeBindingsBlock,
    "sh", pluginId, stateDir, bindingsFile])

  // Omarchy's `omarchy osd` and every script that calls it land here while
  // the island owns the OSD. Volume comes from PipeWire already, so its
  // popups are dropped; the rest show as island HUDs.
  function showOsd(payloadJson) {
    var payload
    try { payload = JSON.parse(payloadJson || "{}") } catch (e) { return }
    var next = Model.osdHud(payload, { volume: showVolume && !sink, brightness: showBrightness })
    if (!next) return
    next.color = next.layout === "progress" ? "" : (next.dim ? faint : accentColor)
    showHud(next)
  }

  IpcHandler {
    target: "osd"
    enabled: root.osdReady
    function show(payloadJson: string): string { root.showOsd(payloadJson); return "ok" }
    function close(): string {
      if (root.hud && ["osd", "volume", "brightness"].indexOf(root.hud.key) !== -1) root.hud = null
      return "ok"
    }
    function state(): string { return root.hud ? "open" : "closed" }
    function ping(): string { return "ok" }
  }

  Notifications {
    id: notifications
    island: root
    active: root.notificationsReady
  }

  readonly property var notification: notifications.current
  readonly property int notificationsPending: notifications.pending
  readonly property int notificationCount: notifications.series.length
  // Предыдущее сообщение серии: в большом виде стоит строкой выше.
  readonly property string notificationOlder: notificationCount > 1 ? notifications.series[1].body : ""

  // Маленькое уведомление раскрывается щелчком, наведением или IPC peek;
  // критическое большое сразу.
  property bool noticeOpen: false
  readonly property bool noticeBig: notification !== null && (notification.critical || noticeOpen)
  property double noticeShownAt: 0
  onNoticeBigChanged: if (noticeBig) noticeShownAt = Date.now()
  onNotificationChanged: if (!hovered) noticeOpen = false

  function openNotice() {
    noticeOpen = true
    if (!hovered) return
    noticeCloseTimer.stop()
  }
  // Карточка только что выросла под курсором: первый щелчок ещё не «открыть».
  function noticeSettled() { return Date.now() - noticeShownAt > 350 }

  function peek() {
    if (notification) {
      if (noticeOpen && !notification.critical && !userExpanded) { notifications.retire(notification.key); return "closed" }
      if (userExpanded) collapse()
      openNotice()
      return "ok"
    }
    if (!notifications.replayLast()) return "none"
    if (userExpanded) collapse()
    openNotice()
    return "ok"
  }

  Timer {
    id: noticeHoverTimer
    interval: 160
    onTriggered: if (root.hovered && root.view === "notification-peek") root.openNotice()
  }
  Timer {
    id: noticeCloseTimer
    interval: 400
    onTriggered: {
      if (root.hovered || root.replying || !root.noticeOpen) return
      if (root.notification && root.notification.replay) notifications.retire(root.notification.key)
      root.noticeOpen = false
    }
  }

  FontMetrics {
    id: peekMetrics
    font.family: root.textFamily
    font.pixelSize: root.f(11)
    font.bold: true
  }
  readonly property string peekName: {
    if (!notification) return ""
    return Model.peekName(notification.summary || notification.app, (Model.PEEK_MAX - notchSize.w) / 2 - 11,
                          function(text) { return peekMetrics.advanceWidth(text) / scaleFactor })
  }
  // Сколько плашки торчит с каждой стороны от камеры.
  readonly property int peekSide: Math.max(notificationCount > 1 ? 54 : 42,
    Math.min(Math.floor((Model.PEEK_MAX - notchSize.w) / 2), Math.ceil(peekMetrics.advanceWidth(peekName) / scaleFactor) + 14))

  // Кино или игра на весь экран: обычное молчит, а важное поднимается над
  // окном (слой top под полноэкранным окном не виден).
  readonly property bool fullscreen: {
    var list = ToplevelManager.toplevels ? ToplevelManager.toplevels.values : []
    for (var i = 0; i < list.length; i++) if (list[i] && list[i].fullscreen && list[i].activated) return true
    return false
  }
  readonly property bool important: (hud !== null && hud.priority === true)
    || (notification !== null && (notification.critical || notification.replay === true))
  readonly property bool awake: !fullscreen
  readonly property var inbox: notifications.inbox
  readonly property bool showInbox: setting("inbox", true) !== false

  function notificationOpen(key) {
    notifications.open(key)
    if (inboxOpen && inbox.length === 0) collapse()
  }

  function notificationDismiss(key) {
    notifications.dismiss(key)
    if (inboxOpen && inbox.length === 0) collapse()
  }

  function notificationAction(key, id) {
    if (id === "inline-reply") replyKey = key
    else notifications.invokeAction(key, id)
  }
  // Ответ прямо в карточке. Пока пишут, карточка держится и клавиатура у неё.
  property int replyKey: -1
  readonly property bool replying: replyKey !== -1 && notification !== null && notification.key === replyKey && !userExpanded
  onReplyingChanged: if (!replying) replyKey = -1
  function replySend(text) {
    var key = replyKey
    replyKey = -1
    if (String(text).trim() !== "") notifications.reply(key, String(text).trim())
  }

  function notificationClearAll() {
    notifications.clearAll()
    collapse()
  }

  // Opens the list of waiting notifications (bell click, or Omarchy's
  // notification-history keybind).
  function openInbox() {
    hud = null
    inboxOpen = true
    userExpanded = true
    if (!hovered) {
      collapseTimer.interval = 8000
      collapseTimer.restart()
    }
  }

  // An icon URL that will actually load, or "" for the glyph fallback.
  // Quickshell hands appIcon over as image://icon/<name> even when the theme
  // has no such icon (which renders as a magenta checkerboard), so theme
  // names are checked before use.
  function themedIcon(name) {
    var n = String(name || "")
    if (!n) return ""
    if (n.charAt(0) === "/") return "file://" + n
    return Quickshell.iconPath(n, true) || ""
  }

  // Логотипы «Пульта»: словарь имя -> файл svg.
  readonly property string pultIconDir: decodeURIComponent(String(Qt.resolvedUrl("assets/logos")).replace(/^file:\/\//, ""))
  property var pultIcons: ({})
  FileView {
    path: root.pultIconDir + "/icons.json"
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: { try { root.pultIcons = JSON.parse(text()) || ({}) } catch (e) { root.pultIcons = ({}) } }
  }

  // Свой логотип программы, иначе обычный значок. Пусто значит «рисуй глиф».
  function notificationLogo(entry) {
    if (!entry) return ""
    var file = Model.pultIcon(pultIcons, entry)
    if (!file) return notificationIcon(entry)
    if (file.indexOf("file://") === 0) return file
    return "file://" + (file.charAt(0) === "/" ? file : pultIconDir + "/" + file)
  }

  function pluginFile(name) {
    return decodeURIComponent(String(Qt.resolvedUrl(name)).replace(/^file:\/\//, ""))
  }

  // Фото собеседника, если программа его прислала (Телеграм шлёт всегда).
  function notificationPhoto(entry) {
    var image = entry && !entry.glyph ? String(entry.image || "") : ""
    if (!image || image.indexOf("image://icon/") === 0) return ""
    return image.charAt(0) === "/" ? "file://" + image : image
  }

  function notificationIcon(entry) {
    if (!entry || entry.glyph) return ""
    var image = String(entry.image || "")
    if (image) {
      if (image.charAt(0) === "/") return "file://" + image
      if (image.indexOf("image://icon/") === 0) return themedIcon(image.substring(13))
      return image
    }
    var icon = String(entry.appIcon || "")
    if (icon.indexOf("image://icon/") === 0) icon = icon.substring(13)
    if (icon.indexOf("file://") === 0 || (icon.indexOf("://") !== -1 && icon.indexOf("image://icon/") !== 0)) return icon
    var themed = themedIcon(icon)
    if (themed) return themed
    var desktop = entry.desktopEntry ? DesktopEntries.byId(entry.desktopEntry) : null
    if (!desktop && entry.app) desktop = DesktopEntries.heuristicLookup(entry.app)
    return desktop && desktop.icon ? themedIcon(desktop.icon) : ""
  }

  // ------------------------------------------------------------------
  // Timer, stopwatch, Bluetooth devices, calendar, script activities
  // ------------------------------------------------------------------
  Clocks { id: clockSource; island: root }
  Devices { island: root }
  Calendar { id: calendarSource; island: root }
  Limits { id: limitsSource }
  Shelf { id: shelfSource }
  readonly property var shelf: shelfSource
  readonly property bool shelfHover: shelfDrop.containsDrag
  property bool shelfOpen: false
  // Вкладка раскрытой брови: media | home | shelf | inbox.
  function showTab(key) {
    outputsOpen = calendarOpen = calendarAdding = false
    inboxOpen = key === "inbox"
    homeOpen = key === "home"
    shelfOpen = key === "shelf"
    openFocus = key === "media" ? "media" : ""
    limitsSource.refresh()
    userExpanded = true
  }
  function openShelf() { collapse(); shelfOpen = true; expand() }
  // Файл принесли и унесли, не бросив: полка закрывается сама.
  onShelfHoverChanged: {
    if (shelfHover) { openShelf(); collapseTimer.stop() }
    else if (!shelfSource.dragging) { collapseTimer.interval = 1200; collapseTimer.restart() }
  }
  // Файл вынесли: если мышь уже не над бровью, она закрывается.
  Connections {
    target: shelfSource
    function onDraggingChanged() { if (!shelfSource.dragging && root.shelfOpen) { collapseTimer.interval = 1200; collapseTimer.restart() } }
  }
  Radio { id: radioSource; on: !root.demoMedia && !!root.player && Model.isRadio(root.player)
    player: root.players.find(function(p) { return Model.isRadio(p) }) || null }
  readonly property var radio: radioSource
  Chores { id: choresSource; island: root; activities: activitySource }
  Activities { id: activitySource; island: root }

  readonly property var clocks: clockSource
  readonly property var calendar: calendarSource
  readonly property var limits: limitsSource
  readonly property var activity: activitySource.current

  function endActivity(id) { activitySource.end(id, "") }

  // ---- calendar view
  property bool calendarOpen: false
  // Время, батарея и лимиты поверх музыки.
  property bool homeOpen: false
  function openHome() {
    var again = view === "idle-expanded"
    collapse()
    if (again) return
    homeOpen = true
    expand()
  }
  // The "add calendar" field. Kept here (not in the view) so the keyboard
  // grab below is derived from it and can never get out of step with it.
  property bool calendarAdding: false
  readonly property bool calendarTyping: calendarAdding && view === "calendar-expanded"

  function openCalendar() {
    hud = null
    inboxOpen = false
    outputsOpen = false
    calendarOpen = true
    userExpanded = true
    calendarAdding = false
    if (!hovered) {
      collapseTimer.interval = 10000
      collapseTimer.restart()
    }
  }

  // Calendar links can also live in this plugin's shell.json entry
  // ("calendars"); the settings watcher picks the change up.
  function editCalendars(op, link) {
    var url = String(link)
    var list = Model.toList(settings.calendars).filter(function(x) { return x !== url })
    if (op === "add") list.push(url)
    saveSettings({ calendars: list })
  }

  function addCalendar(link) {
    var l = String(link || "").trim()
    if (!l) return
    // Saved in the island's own file; the result (event count, or what went
    // wrong) is reported once the new link has actually been fetched.
    calendarSource.add(l)
  }

  function removeCalendar(link) { calendarSource.remove(link) }

  // "Paste" button: add whatever link is on the clipboard.
  Process {
    id: clipboardRead
    // Only the first 4 KiB: a link, not whatever else is on the clipboard.
    command: ["sh", "-c", "wl-paste --no-newline --type text 2>/dev/null | head -c 4096"]
    stdout: StdioCollector {
      onStreamFinished: {
        var link = String(text || "").trim().split(/\s+/)[0] || ""
        if (/^(https?|webcal):\/\//i.test(link) || /\.ics$/i.test(link)) {
          root.addCalendar(link)
          root.calendarAdding = false
        } else {
          root.showHud({ key: "calendar", layout: "label", label: W.t("linkNone"), icon: "󰃭",
                         valueText: "", color: root.amber, duration: 2200 })
        }
      }
    }
  }

  function addCalendarFromClipboard() {
    if (!clipboardRead.running) clipboardRead.running = true
  }

  function openLink(url) {
    if (!Model.isWebLink(url)) return
    Quickshell.execDetached(["xdg-open", String(url)])
    collapse()
  }

  // ------------------------------------------------------------------
  // Camera in use: any process holding a /dev/video* device open.
  // ------------------------------------------------------------------
  property bool cameraActive: false

  Process {
    id: cameraProbe
    command: ["sh", "-c", "find /proc/[0-9]*/fd -maxdepth 1 -lname '/dev/video*' -print -quit 2>/dev/null"]
    stdout: StdioCollector {
      onStreamFinished: {
        if (root.demo && root.demo.camera !== undefined) return
        root.cameraActive = String(text || "").trim() !== ""
      }
    }
  }

  Timer {
    interval: 5000
    repeat: true
    running: root.setting("camera", true) !== false
    triggeredOnStart: true
    onTriggered: if (!cameraProbe.running) cameraProbe.running = true
  }

  // ------------------------------------------------------------------
  // Media tint: the theme accent, or (visualizerColor: "artwork") the most
  // vivid color of the cover, like iOS. It colors the equalizer and glow.
  // ------------------------------------------------------------------
  ColorQuantizer {
    id: quantizer
    source: root.artworkTint && root.mediaArt ? root.mediaArt : ""
    depth: 3
    rescaleSize: 64
  }

  readonly property color mediaTint: {
    if (!artworkTint) return accentColor
    var best = null
    var bestScore = 0
    var colors = quantizer.colors || []
    for (var i = 0; i < colors.length; i++) {
      var c = colors[i]
      if (c.hsvValue < 0.35) continue
      var score = c.hsvSaturation * c.hsvValue
      if (score > bestScore) { best = c; bestScore = score }
    }
    return best && bestScore > 0.12 ? Qt.hsva(best.hsvHue, Math.max(0.45, best.hsvSaturation), Math.max(0.75, best.hsvValue), 1) : accentColor
  }

  // ------------------------------------------------------------------
  // Audio outputs ("Play on")
  // ------------------------------------------------------------------
  readonly property var audioOutputs: pwNodes.filter(function(n) { return n && n.isSink && !n.isStream && n.audio })
  // Программы, которые сейчас звучат: у каждой своя громкость.
  readonly property var audioStreams: pwNodes.filter(function(n) { return n && n.isStream && n.isSink && n.audio })
  PwObjectTracker { objects: root.audioStreams }
  function appName(n) { return n && n.properties ? String(n.properties["application.name"] || "") : "" }
  readonly property var audioApps: audioStreams.filter(function(n) { return root.appName(n) !== "" })
  property bool outputsOpen: false

  function openOutputs() { outputsOpen = true; userExpanded = true }
  function closeOutputs() { outputsOpen = false }

  function outputGlyph(node) {
    if (!node) return "󰓃"
    var id = (String(node.name || "") + " " + String(node.description || "")).toLowerCase()
    if (id.indexOf("bluez") !== -1 || id.indexOf("headphone") !== -1 || id.indexOf("headset") !== -1) return "󰋋"
    if (id.indexOf("hdmi") !== -1 || id.indexOf("displayport") !== -1) return "󰡁"
    return "󰓃"
  }

  // Output names usually share a long card prefix ("Raptor Lake-P/U/H cAVS
  // Speaker", "... HDMI / DisplayPort 1 Output"); drop the shared words.
  function outputLabel(node) {
    var name = String(node && (node.description || node.nickname || node.name) || "")
    var first = name.split(" ")[0]
    // Compare only against outputs from the same card (same first word), so
    // a Bluetooth headset in the list doesn't stop the trimming.
    var group = audioOutputs.map(function(n) { return String(n.description || n.nickname || n.name || "") })
      .filter(function(a) { return a.split(" ")[0] === first })
    if (group.length < 2) return name
    var words = name.split(" ")
    var common = 0
    while (common < words.length - 1 && group.every(function(a) {
      var w = a.split(" ")
      return w.length > common + 1 && w[common] === words[common]
    })) common++
    return words.slice(common).join(" ") || name
  }

  function selectOutput(node) {
    if (!node) return
    Pipewire.preferredDefaultAudioSink = node
    closeOutputs()
    showHud({
      key: "output", layout: "label",
      label: outputLabel(node),
      icon: outputGlyph(node), valueText: "", color: accentColor, duration: 1800
    })
  }

  // ------------------------------------------------------------------
  // Idle face: the glance ticker on the resting island.
  // ------------------------------------------------------------------
  readonly property date minuteDate: idleClock.date
  Timer {
    id: idleClock
    property date date: new Date()
    function arm() {
      date = new Date()
      interval = Model.minuteDelay(date.getTime())
      restart()
    }
    onTriggered: arm()
    Component.onCompleted: arm()
  }

  readonly property var idleItems: {
    var items = []
    var here = Model.localDate(idleClock.date)
    items.push({ key: "time", text: Model.clockTime(idleClock.date) })
    if (idleFace === "clock") return items
    items.push({ key: "date", text: W.weekday(here.getDay()) + " " + here.getDate() })
    if (hasBattery)
      items.push({ key: "battery", text: Model.batteryIcon(batteryLevel, charging) + " " + Model.percentText(batteryLevel),
                   color: charging ? mint : (batteryLevel <= 0.2 ? urgentColor : "") })
    var next = calendar.next
    if (next && next.start - idleClock.date.getTime() < 12 * 3600000 && next.start > idleClock.date.getTime())
      items.push({ key: "event", text: "󰃭 " + Model.untilText(next.start, idleClock.date.getTime()), color: accentColor })
    var festivals = calendar.todayAllDay
    if (festivals.length > 0) items.push({ key: "festival", text: festivals[0], color: amber })
    if (notifications.doNotDisturb) items.push({ key: "dnd", text: "󰂛 " + W.t("quiet"), color: amber })
    return items
  }

  property int idleIndex: 0
  readonly property var idleItem: idleItems.length > 0 ? idleItems[idleIndex % idleItems.length] : null

  // Flip to the next glance every few seconds, but only while the island
  // is actually resting (no point animating under a live activity).
  Timer {
    interval: 5000
    repeat: true
    running: root.idleFace === "ticker" && (root.view === "idle" || root.view === "idle-hover") && root.idleItems.length > 1
    onTriggered: root.idleIndex = (root.idleIndex + 1) % root.idleItems.length
  }

  TextMetrics {
    id: idleMetrics
    font.family: root.fontFamily
    font.pixelSize: root.f(12)
    font.bold: true
    text: root.idleItem ? root.idleItem.text : ""
  }

  // ------------------------------------------------------------------
  // State
  // ------------------------------------------------------------------
  readonly property bool recordingActivity: showRecording
    && (demo && demo.recording !== undefined ? demo.recording === true : recording)
  readonly property bool mediaActivity: hasMedia && (mediaPlaying || mediaLinger || (radioSource.on && radioSource.note !== "" && radioSource.wanted) || (demoMedia !== null))
  readonly property bool micActivity: showMic && (demo && demo.mic !== undefined ? demo.mic === true : micActive)
  readonly property bool inboxActivity: showInbox && inbox.length > 0
  readonly property bool timerActivity: clockSource.timerActive
  readonly property bool stopwatchActivity: clockSource.stopwatchActive
  readonly property bool scriptActivity: activitySource.current !== null
  readonly property bool calendarActivity: setting("calendar", true) !== false && calendarSource.soon

  readonly property var activityList: Model.activities({
    recording: recordingActivity,
    media: mediaActivity,
    agents: !demo && limitsSource.lively,
    shelf: shelfSource.files.length > 0,
    mic: micActivity || (setting("camera", true) !== false && cameraActive),
    inbox: inboxActivity,
    timer: timerActivity,
    stopwatch: stopwatchActivity,
    activity: scriptActivity,
    calendar: calendarActivity
  })
  readonly property string primary: activityList.length > 0 ? activityList[0] : ""
  readonly property string secondary: activityList.length > 1 ? activityList[1] : ""

  property bool userExpanded: false
  property bool inboxOpen: false
  // Which activity an opened island is about (the bubble's, when the
  // bubble was clicked).
  property string openFocus: ""
  property var hud: null
  readonly property bool hovered: islandHover.hovered

  readonly property string view: Model.viewFor({
    userExpanded: userExpanded,
    inboxOpen: inboxOpen,
    outputsOpen: outputsOpen,
    calendarOpen: calendarOpen,
    homeOpen: homeOpen,
    shelfOpen: shelfOpen,
    focus: openFocus,
    hasMedia: hasMedia,
    recording: recordingActivity,
    hud: hud,
    notification: notification !== null,
    notificationBig: noticeBig,
    replying: replying,
    notificationActions: notification !== null && notification.actions.length > 0,
    primary: primary,
    idleHidden: idleHidden,
    hovered: hovered
  })
  readonly property var viewCounts: ({ inbox: inbox.length, outputs: audioOutputs.length, apps: audioApps.length, peek: peekSide, accounts: limitsSource.accounts.length, songs: radioSource.on ? radioSource.past.length + 1 : 0, media: mediaKind === "video" && mediaLength <= 0 ? "live" : mediaKind })
  readonly property var viewSize: {
    var v = Model.sizeFor(view, viewCounts, notchSize)
    // The resting pill grows to fit what the ticker is showing, so the
    // island breathes a little as the glances change.
    if ((view === "idle" || view === "idle-hover") && (idleFace === "ticker" || idleFace === "clock")) {
      var unit = scaleFactor
      var needed = Math.ceil(idleMetrics.advanceWidth / unit) + 44 + (view === "idle-hover" ? 12 : 0)
      return { w: Math.min(260, Math.max(v.w, needed)), h: v.h, r: v.r }
    }
    return v
  }
  function slotSize(name) { return Model.sizeFor(name, viewCounts, notchSize) }
  readonly property bool showBubble: secondary !== "" && !userExpanded && hud === null && notification === null

  // The bar's widgets beside the notch make way.
  // The bar splits its center around Style.bar.notchWidth; keep that at what
  // the island (ears and bubble included) covers right now, so the widgets
  // slide out as it grows and return to the camera's edge when it rests.
  readonly property real barSpanTarget: {
    if (!notch || !(notchSize.w > 0)) return 0
    if (view === "idle" || view === "idle-hover") return notchSize.w
    var side = showBubble ? s(6) + bubble.width + s(6) : s(6)
    return Math.max(notchSize.w, s(viewSize.w) + side * 2)
  }
  // Один раз, когда остров доехал: каждая такая правка перекладывает всю
  // панель, и на каждом кадре это и рвало движение. Рядом с бровью пусто.
  readonly property real barSpan: barSpanTarget
  Timer { id: spanLater; interval: 280; onTriggered: root.applyBarSpan() }
  onBarSpanChanged: spanLater.restart()

  function applyBarSpan() {
    var want = Math.round(barSpan)
    var current = Style.barOverrides || {}
    if (!(want > 0) || Number(current["notch-width"]) === want) return
    var next = {}
    for (var k in current) next[k] = current[k]
    next["notch-width"] = want
    Style.barOverrides = next
  }

  // A theme switch rebuilds the overrides; put the span back afterwards.
  Connections {
    target: Style
    function onBarOverridesChanged() { Qt.callLater(root.applyBarSpan) }
  }

  function showHud(next) {
    hud = next
    hudTimer.interval = Math.max(600, Number(next.duration) || 1600)
    hudTimer.restart()
  }

  Timer { id: hudTimer; onTriggered: root.hud = null }

  function expand() {
    hud = null
    limitsSource.refresh()
    userExpanded = true
    // Opened without the pointer on it (IPC, keybind): close on its own.
    if (!hovered) {
      collapseTimer.interval = 6000
      collapseTimer.restart()
    }
  }

  function collapse() {
    userExpanded = false
    inboxOpen = false
    outputsOpen = false
    calendarOpen = false
    homeOpen = false
    shelfOpen = false
    calendarAdding = false
    openFocus = ""
    collapseTimer.stop()
  }

  function toggleExpanded() {
    if (userExpanded) collapse()
    else expand()
  }

  // Leaving an opened island closes it, the way a notch shelf does.
  Timer {
    id: collapseTimer
    interval: 500
    onTriggered: if (!root.hovered && !root.calendarTyping && !root.shelfHover && !root.shelf.dragging) root.collapse()
  }

  Timer {
    id: hoverExpandTimer
    interval: 380
    onTriggered: if (root.hovered && !root.userExpanded && root.notification === null) root.expand()
  }

  onHoveredChanged: {
    if (hovered) {
      collapseTimer.stop()
      noticeCloseTimer.stop()
      if (view === "notification-peek") noticeHoverTimer.restart()
      if (expandOnHover) hoverExpandTimer.restart()
    } else {
      hoverExpandTimer.stop()
      noticeHoverTimer.stop()
      if (noticeOpen) noticeCloseTimer.restart()
      if (userExpanded) {
        collapseTimer.interval = 500
        collapseTimer.restart()
      }
    }
  }

  function islandClicked(button) {
    if (button === Qt.MiddleButton) {
      if (hasMedia) mediaToggle()
      return
    }
    // The bell owns the pill when nothing else is live: open the inbox.
    if (!userExpanded && primary === "inbox") {
      openInbox()
      return
    }
    if (!userExpanded && primary === "shelf") {
      openShelf()
      return
    }
    toggleExpanded()
  }

  // ------------------------------------------------------------------
  // Shell contract + IPC
  // ------------------------------------------------------------------
  readonly property bool opened: userExpanded

  function open(payloadJson) {
    var payload = {}
    try { payload = JSON.parse(payloadJson || "{}") } catch (e) {}
    if (payload && payload.title) toast(payload)
    else expand()
  }

  function close() { collapse() }
  function toggle() { toggleExpanded() }

  function toneFor(name) {
    var n = String(name || "")
    if (n === "" || n === "accent") return accentColor
    if (n === "green" || n === "success") return greenColor
    if (n === "mint") return mint
    if (n === "orange") return orangeColor
    if (n === "amber" || n === "yellow" || n === "warning") return amber
    if (n === "red" || n === "urgent" || n === "error") return urgentColor
    if (n === "foreground") return fg
    return n
  }

  function toast(payload) {
    showHud({
      key: "toast",
      layout: "toast",
      title: String(payload.title || ""),
      body: String(payload.body || ""),
      icon: String(payload.icon || ""),
      color: toneFor(payload.color),
      priority: payload.priority === true,
      duration: Number(payload.duration) || 4000
    })
  }

  readonly property string demoCoverPath: Quickshell.env("HOME") + "/.local/state/omarchy/omabrow/demo-cover.png"
  property bool demoCoverReady: false
  Process {
    running: true
    command: ["test", "-f", root.demoCoverPath]
    onExited: function(code) { root.demoCoverReady = code === 0 }
  }

  // Кадр 16:9 для примеров видео и эфира, если его положили рядом.
  readonly property string demoWidePath: Quickshell.env("HOME") + "/.local/state/omarchy/omabrow/demo-wide.png"
  property bool demoWideReady: false
  Process {
    running: true
    command: ["test", "-f", root.demoWidePath]
    onExited: function(code) { root.demoWideReady = code === 0 }
  }

  function runDemo(kind) {
    // Switching demo data swaps the "current track"; that is not a real track
    // change, so mark it as already shown before the debounce looks at it.
    Qt.callLater(function() { root.shownTrack = root.trackSignature })
    // A demo cover if one has been made (the showcase does), else the
    // current wallpaper stands in for album art.
    var art = demoCoverReady ? demoCoverPath : "" // обои бывают видео, картинкой не откроются
    var media = { playing: true, title: "Plastic Love", artist: "Mariya Takeuchi", art: "file://" + art, length: 243 }
    if ((kind === "timer" || kind === "stopwatch") && !clocks.demo) {
      if (clocks.timerActive || clocks.stopwatchActive) return "busy: a real timer is running"
      clocks.demo = true
    }
    if (kind === "off") {
      demo = null; hud = null; collapse(); recordingProbe.running = true; cameraProbe.running = true
      notifications.dropDemo()
      if (clocks.demo) { clocks.cancelTimer(); clocks.resetStopwatch(); clocks.demo = false }
      activitySource.end("demo", ""); calendarSource.refresh()
    } else if (kind === "media") {
      demo = { media: media }; mediaPosition = 71
    } else if (kind === "video" || kind === "video-expanded" || kind === "live" || kind === "live-expanded") {
      var live = kind.indexOf("live") === 0
      media.kind = live ? "live" : "video"
      media.title = live ? "Late night vinyl" : W.t("demoVideo")
      media.artist = live ? "Studio" : W.t("demoChannel")
      media.length = live ? 9223372036854 : 1423
      media.site = live ? { name: "Twitch", logo: "twitch" } : { name: "YouTube", logo: "youtube" }
      if (demoWideReady) media.art = "file://" + demoWidePath
      demo = { media: media }; mediaPosition = 512
      if (kind.indexOf("expanded") > 0) expand()
    } else if (kind === "paused") {
      media.playing = false; demo = { media: media }; mediaPosition = 71
    } else if (kind === "recording") {
      demo = { recording: true }; recordingElapsed = 42
    } else if (kind === "mic") {
      demo = { mic: true }
    } else if (kind === "split") {
      demo = { media: media, recording: true }; recordingElapsed = 42; mediaPosition = 71
    } else if (kind === "expanded") {
      demo = { media: media }; mediaPosition = 71; expand()
    } else if (kind === "recording-expanded") {
      demo = { media: media, recording: true }; recordingElapsed = 42; mediaPosition = 71; expand()
    } else if (kind === "idle-expanded") {
      demo = { media: null, recording: false, mic: false }; expand()
    } else if (kind === "volume" || kind.indexOf("volume:") === 0) {
      var vol = kind.indexOf(":") > 0 ? Math.max(0, Math.min(100, parseInt(kind.split(":")[1], 10) || 0)) / 100 : 0.62
      showHud({ layout: "progress", icon: Model.volumeIcon(vol, false), value: vol, valueText: Math.round(vol * 100) + "%", duration: 1600 })
    } else if (kind === "brightness") {
      showHud({ layout: "progress", icon: Model.brightnessIcon(0.8), value: 0.8, valueText: "80%", duration: 2500 })
    } else if (kind === "charging") {
      showHud({ layout: "mini", icon: Model.batteryIcon(0.8, true), valueText: "80%", color: mint, duration: 3000 })
    } else if (kind === "lowbattery") {
      showHud({ layout: "mini", icon: Model.batteryIcon(0.1, false), valueText: "10%", color: urgentColor, duration: 3000 })
    } else if (kind === "track") {
      demo = { media: media }; mediaPosition = 0; showHud({ layout: "track", duration: 3200 })
    } else if (kind.indexOf("notification") === 0) {
      // notification | -actions | -series | -critical | -open
      var chat = { app: "Telegram Desktop", desktopEntry: "org.telegram.desktop", summary: W.t("demoName"),
                   body: W.t("demoMessage") }
      if (kind === "notification-actions") chat.actions = [{ id: "reply", text: W.t("reply") }, { id: "read", text: W.t("read") }]
      if (kind === "notification-critical") chat = { app: "notify-send", glyph: "󰀦", critical: true, summary: W.t("demoDisk"), body: W.t("demoDiskBody") }
      if (kind === "notification-series") {
        notifications.inject({ app: chat.app, desktopEntry: chat.desktopEntry, summary: W.t("demoName"), body: W.t("demoHello") })
        notifications.inject({ app: chat.app, desktopEntry: chat.desktopEntry, summary: W.t("demoName"), body: W.t("demoMessage1") })
        chat.body = W.t("demoMessage2")
      }
      notifications.inject(chat)
      if (kind === "notification-open" || kind === "notification-actions") openNotice()
    } else if (kind === "inbox") {
      var samples = [
        { app: "Telegram Desktop", desktopEntry: "org.telegram.desktop", summary: W.t("demoName"), body: W.t("demoMessage2") },
        { app: "Claude", summary: W.t("demoDone"), body: W.t("demoDoneBody") },
        { app: "omarchy-update", glyph: "󰚰", summary: W.t("demoUpdate"), body: W.t("demoUpdateBody") }
      ]
      for (var i = 0; i < samples.length; i++) {
        notifications.inject(samples[i])
        notifications.retire(notifications.current.key)
      }
      openInbox()
    } else if (kind === "timer") {
      clocks.startTimer(272, W.t("demoTea"))
    } else if (kind === "stopwatch") {
      clocks.resetStopwatch(); clocks.toggleStopwatch()
    } else if (kind === "activity") {
      activitySource.update("demo", { title: W.t("demoBuild"), subtitle: W.t("demoBuildBody"), icon: "󰏗", progress: 0.64, color: "green", ttl: 60 })
    } else if (kind === "calendar") {
      calendarSource.demo()
    } else if (kind === "calendar-view") {
      calendarSource.demo(); openCalendar()
    } else if (kind === "camera") {
      demo = { camera: true }; cameraActive = true
    } else if (kind === "device") {
      showHud({ key: "device", layout: "label", label: "WH-1000XM5", icon: Model.deviceGlyph("audio-headset"), valueText: "82%", color: mint, duration: 3000 })
    } else if (kind === "outputs") {
      demo = { media: media }; mediaPosition = 71; openOutputs()
    } else if (kind === "toast") {
      toast({ title: W.t("demoBuilt"), body: W.t("demoNoErrors"), icon: "󰄬", color: "green" })
    } else {
      return "unknown demo: " + kind
    }
    return "ok"
  }

  // Save "reserveSpace" in this plugin's shell.json entry; the settings
  // watcher above applies it.
  function setReserveSpace(next) {
    saveSettings({ reserveSpace: next })
    showHud({
      key: "reserveSpace", layout: "label",
      label: next ? W.t("spaceOn") : W.t("spaceOff"),
      icon: next ? "󰊔" : "󰊓", valueText: "", color: accentColor, duration: 1600
    })
  }

  IpcHandler {
    target: "omabrow"

    function expand(): string { root.expand(); return "ok" }
    // on | off | toggle: keep a strip free for the island, or let windows
    // fill the top of the screen under it.
    function reserveSpace(mode: string): string {
      if (["on", "off", "toggle"].indexOf(mode) === -1) return "usage: reserveSpace on|off|toggle"
      var next = mode === "toggle" ? !root.reserveSpace : mode === "on"
      root.setReserveSpace(next)
      return next ? "on" : "off"
    }
    function collapse(): string { root.collapse(); return "ok" }
    // Перейти туда, где играет.
    function source(): string { return root.mediaOpen() ? "ok" : "none" }
    // Раскрыть последнее уведомление (второй вызов убирает его в историю).
    function peek(): string { return root.peek() }
    // Время, батарея и лимиты; второй вызов закрывает.
    function home(): string { root.openHome(); return "ok" }
    // Полка: открыть, положить файл по полному пути, очистить.
    function shelf(): string { root.openShelf(); return "ok" }
    function shelfAdd(path: string): string { shelfSource.add([path]); return String(shelfSource.files.length) }
    function shelfClear(): string { shelfSource.clear(); return "ok" }
    // Сердечко песне, которая сейчас на радио; второй вызов снимает.
    function like(): string {
      if (radioSource.song === "") return "none"
      radioSource.like(radioSource.song)
      return radioSource.isLiked(radioSource.song) ? "liked" : "removed"
    }
    function sound(): string { root.collapse(); root.openOutputs(); root.expand(); return "ok" }
    // Сразу писать ответ на уведомление, которое на экране.
    function reply(): string {
      if (!root.notification || !root.notification.actions.some(function(x) { return x.id === "inline-reply" })) return "none"
      if (root.userExpanded) root.collapse()
      root.openNotice()
      root.replyKey = root.notification.key
      if (!root.replying) root.replyKey = -1
      return root.replying ? "ok" : "no"
    }
    function toggle(): string { root.toggleExpanded(); return "ok" }
    function toast(title: string, body: string, icon: string, color: string): string {
      root.toast({ title: title, body: body, icon: icon, color: color })
      return "ok"
    }
    function show(payloadJson: string): string { root.open(payloadJson); return "ok" }
    function demo(kind: string): string { return root.runDemo(kind) }

    // Timer: "25m", "90s", "1h30m", "10:00", or plain minutes.
    function timer(duration: string, label: string): string {
      var seconds = Model.parseDuration(duration)
      if (seconds <= 0) return "bad duration: " + duration
      root.clocks.startTimer(seconds, label)
      return "ok"
    }
    function timerToggle(): string { root.clocks.toggleTimer(); return "ok" }
    function timerCancel(): string { root.clocks.cancelTimer(); return "ok" }
    // Stopwatch: start | pause | toggle | reset
    function stopwatch(action: string): string {
      var a = String(action || "toggle")
      if (a === "reset") root.clocks.resetStopwatch()
      else if (a === "start" && !root.clocks.stopwatchRunning) root.clocks.toggleStopwatch()
      else if (a === "pause" && root.clocks.stopwatchRunning) root.clocks.toggleStopwatch()
      else if (a === "toggle") root.clocks.toggleStopwatch()
      return "ok"
    }
    // Live activity for scripts; payload is JSON (see Activities.qml).
    function activity(id: string, payloadJson: string): string {
      var payload = {}
      try { payload = JSON.parse(payloadJson || "{}") } catch (e) { return "bad json" }
      return activitySource.update(id, payload)
    }
    function endActivity(id: string, message: string): string { return activitySource.end(id, message) }
    function activities(): string { return JSON.stringify(activitySource.list()) }
    function refreshCalendar(): string { calendarSource.refresh(); return "ok" }
    function calendar(): string { root.openCalendar(); return "ok" }
    function addCalendar(link: string): string { root.addCalendar(link); return "ok" }
    function removeCalendar(link: string): string { root.removeCalendar(link); return "ok" }
    function addCalendarFromClipboard(): string { root.addCalendarFromClipboard(); return "ok" }
    function state(): string {
      return JSON.stringify({
        view: root.view,
        primary: root.primary,
        secondary: root.secondary,
        expanded: root.userExpanded,
        hud: root.hud ? root.hud.layout : null,
        media: { has: root.hasMedia, playing: root.mediaPlaying, title: root.mediaTitle },
        recording: root.recordingActivity,
        mic: root.micActivity,
        battery: root.hasBattery ? Math.round(root.batteryLevel * 100) : null,
        brightness: root.brightness,
        timer: root.clocks.timerActive ? Math.ceil(root.clocks.timerLeft / 1000) : null,
        stopwatch: root.clocks.stopwatchActive ? Math.round(root.clocks.stopwatchElapsed / 100) / 10 : null,
        activity: root.activity ? root.activity.id : null,
        nextEvent: root.calendar.next ? root.calendar.next.title : null,
        camera: root.cameraActive,
        outputs: root.audioOutputs.length,
        calendarTyping: root.calendarTyping,
        calendar: {
          sources: root.calendar.sources.length,
          status: root.calendar.sources.map(function(l) { return root.calendar.statusOf(l) || "pending" }),
          upcoming: root.calendar.events.length,
          justAdded: root.calendar.justAdded !== ""
        },
        notifications: {
          serving: root.notificationsReady,
          omarchyDisabled: root.omarchyNotificationsOff,
          showing: root.notification ? root.notification.summary : null,
          pending: root.notificationsPending,
          series: root.notificationCount,
          big: root.noticeBig,
          inbox: root.inbox.length,
          dnd: notifications.doNotDisturb
        },
        fullscreen: root.fullscreen,
        screen: win.screen ? win.screen.name : null
      })
    }
    function ping(): string { return "ok" }
  }

  // ------------------------------------------------------------------
  // Window
  // ------------------------------------------------------------------
  readonly property var targetScreen: {
    // Qt supplies an unnamed placeholder when the last output disappears;
    // Hyprland can also briefly expose its FALLBACK output during reconnect.
    var screens = Quickshell.screens.filter(function(screen) {
      return screen.name !== "" && screen.name !== "FALLBACK"
    })
    if (screens.length === 0) return null
    var wanted = monitorSetting
    if (wanted === "focused" && Hyprland.focusedMonitor) wanted = Hyprland.focusedMonitor.name
    for (var i = 0; i < screens.length; i++)
      if (screens[i].name === wanted) return screens[i]
    return screens[0]
  }

  PanelWindow {
    id: win

    screen: root.targetScreen
    visible: screenRecovery.ready

    ScreenRecovery {
      id: screenRecovery
      window: win
      targetScreen: root.targetScreen
    }
    anchors { top: true; left: true; right: true }
    // Tall enough for the biggest view (a full inbox or output list); only
    // the island itself takes input, the rest of the strip is click-through.
    implicitHeight: root.s(360) + root.topMargin
    color: "transparent"

    WlrLayershell.namespace: "omabrow"
    WlrLayershell.layer: root.setting("layer", "top") === "overlay" || (root.fullscreen && root.important) ? WlrLayer.Overlay : WlrLayer.Top
    // Keyboard only while the calendar's link field is up (typing and
    // Ctrl+V go straight in; Esc hands it back). Otherwise the island never
    // takes focus from the app you're in.
    WlrLayershell.keyboardFocus: root.calendarTyping || root.replying ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: root.reserveSpace ? ExclusionMode.Normal : ExclusionMode.Ignore
    exclusiveZone: root.reserveSpace ? root.s(Model.browHeight(root.notchSize)) + root.topMargin : -1

    // Esc always hands the keyboard back, wherever focus is inside.
    Shortcut {
      sequence: "Escape"
      enabled: root.calendarTyping || root.replying
      onActivated: { root.calendarAdding = false; root.replyKey = -1 }
    }

    mask: Region {
      item: island
      Region { item: bubble; intersection: Intersection.Combine }
    }

    Item {
      id: stage
      anchors.fill: parent

      // Размер меняется рывками, 4 кадра за 140 мс: ни пружины, ни отскока.
      readonly property alias w: stepW.value
      readonly property alias h: stepH.value
      Stepper { id: stepW; target: root.s(root.viewSize.w) }
      Stepper { id: stepH; target: root.s(root.viewSize.h) }

      // Тонкая чёрная кромка отделяет раскрытую плашку от обоев и окон.
      Rectangle {
        readonly property real gap: root.s(2)
        visible: island.visible && island.height > root.s(Model.browHeight(root.notchSize)) + 1
        x: island.x - gap; y: root.notch ? island.y : island.y - gap
        width: island.width + gap * 2; height: island.height + (root.notch ? gap : gap * 2)
        bottomLeftRadius: island.corner + gap; bottomRightRadius: island.corner + gap
        topLeftRadius: root.notch ? 0 : island.corner + gap; topRightRadius: topLeftRadius
        color: "#0a0a0c"
      }

      // A plain Rectangle with scissor clipping on purpose: clipping through
      // an offscreen layer blurs everything inside at fractional scaling.
      Rectangle {
        id: island

        // Snapped to device pixels: at fractional scaling an edge between
        // pixels is drawn as a soft, lighter line.
        x: root.snap((stage.width - width) / 2)
        y: root.snap(root.topMargin)
        width: root.snap(Math.max(0, stage.w))
        height: root.snap(Math.max(0, stage.h))
        // Плоская плашка цвета состояния. Под бровью верхние углы прямые. В
        // покое на чёрном не видна совсем, но щелчок ловит.
        readonly property real corner: Math.max(0, Math.min(root.s(root.viewSize.r), height / 2, width / 2))
        topLeftRadius: root.notch ? 0 : corner
        topRightRadius: root.notch ? 0 : corner
        bottomLeftRadius: corner
        bottomRightRadius: corner
        color: root.blackBackground && root.resting ? "transparent" : root.body
        Behavior on color { ColorAnimation { duration: Style.duration(160); easing.type: Easing.OutCubic } }
        clip: true
        visible: width >= 4

        HoverHandler { id: islandHover }
        DropArea {
          id: shelfDrop
          anchors.fill: parent
          enabled: !shelfSource.dragging
          onEntered: function(drag) { drag.accepted = drag.hasUrls && Model.shelfAdd([], Model.toList(drag.urls)).length > 0 }
          onDropped: function(drop) { if (drop.hasUrls) { shelfSource.add(drop.urls); drop.accept(Qt.CopyAction) } }
        }

        Item {
          id: content
          // ViewSlots read this to put themselves on the pixel grid.
          readonly property real dpr: root.dpr
          width: island.width
          height: island.height

          MouseArea {
            id: islandPress
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
            cursorShape: Qt.PointingHandCursor
            onClicked: function(mouse) { root.islandClicked(mouse.button) }
            onWheel: function(wheel) { root.adjustVolume(wheel.angleDelta.y) }
          }

          // The resting face follows the island's own size (it never waits
          // for the shape to settle, since the shape resizes to fit it).
          ViewSlot {
            active: root.resting
            width: island.width; height: island.height
            IdleFace { anchors.fill: parent; island: root }
          }

          ViewSlot {
            active: root.showing("media")
            width: root.s(root.slotSize("media").w); height: root.s(root.slotSize("media").h)
            MediaCompact { anchors.fill: parent; island: root }
          }

          ViewSlot {
            active: root.showing("recording")
            width: root.s(root.slotSize("recording").w); height: root.s(root.slotSize("recording").h)
            SideCompact { anchors.fill: parent; island: root; glyph: root.glyphOf("recording"); value: Model.formatTime(root.recordingElapsed) }
          }

          Tabs {
            island: root
            z: 5
            visible: /-expanded$/.test(root.view)
            x: root.s(16)
            y: root.s(Math.max(2, (Model.browHeight(root.notchSize) - 24) / 2))
          }
          // Справа от камеры: колокольчик, а у карточки уведомления все вкладки, слева у неё портрет.
          Tabs {
            readonly property bool card: (root.view === "notification" || root.view === "notification-actions") && !root.replying
            island: root
            z: 5
            keys: card ? ["media", "home", "shelf"] : ["inbox"]
            visible: card || /-expanded$/.test(root.view)
            x: content.width - width - root.s(16)
            y: root.s(Math.max(2, (Model.browHeight(root.notchSize) - 24) / 2))
          }
          ViewSlot {
            active: root.showing("shelf")
            width: root.s(root.slotSize("shelf").w); height: root.s(root.slotSize("shelf").h)
            SideCompact { anchors.fill: parent; island: root; glyph: root.glyphOf("shelf"); paired: true; tone: root.amber; value: String(root.shelf.files.length) }
          }
          ViewSlot {
            active: root.showing("shelf-expanded")
            width: root.s(root.slotSize("shelf-expanded").w); height: root.s(root.slotSize("shelf-expanded").h)
            ShelfView { anchors.fill: parent; anchors.topMargin: root.s(Model.notchTop("shelf-expanded", root.notchSize)); island: root }
          }
          ViewSlot {
            active: root.showing("agents")
            width: root.s(root.slotSize("agents").w); height: root.s(root.slotSize("agents").h)
            AgentsCompact { anchors.fill: parent; island: root }
          }
          ViewSlot {
            active: root.showing("mic")
            width: root.s(root.slotSize("mic").w); height: root.s(root.slotSize("mic").h)
            SideCompact { anchors.fill: parent; island: root; glyph: root.glyphOf("mic"); tone: root.toneOf("mic") }
          }

          ViewSlot {
            active: root.showing("hud-progress")
            width: root.s(root.slotSize("hud-progress").w); height: root.s(root.slotSize("hud-progress").h)
            HudProgress { anchors.fill: parent; island: root }
          }

          ViewSlot {
            active: root.showing("hud-label")
            width: root.s(root.slotSize("hud-label").w); height: root.s(root.slotSize("hud-label").h)
            HudLabel { anchors.fill: parent; anchors.topMargin: root.s(Model.notchTop("hud-label", root.notchSize)); island: root }
          }

          ViewSlot {
            active: root.showing("hud-track")
            width: root.s(root.slotSize("hud-track").w); height: root.s(root.slotSize("hud-track").h)
            TrackHud { anchors.fill: parent; anchors.topMargin: root.s(Model.notchTop("hud-track", root.notchSize)); island: root }
          }

          ViewSlot {
            active: root.showing("hud-toast")
            width: root.s(root.slotSize("hud-toast").w); height: root.s(root.slotSize("hud-toast").h)
            ToastHud { anchors.fill: parent; anchors.topMargin: root.s(Model.notchTop("hud-toast", root.notchSize)); island: root }
          }

          ViewSlot {
            active: root.showing("media-expanded")
            width: root.s(root.slotSize("media-expanded").w); height: root.s(root.slotSize("media-expanded").h)
            MediaExpanded { anchors.fill: parent; anchors.topMargin: root.s(Model.notchTop("media-expanded", root.notchSize)); island: root }
          }

          ViewSlot {
            active: root.showing("recording-expanded")
            width: root.s(root.slotSize("recording-expanded").w); height: root.s(root.slotSize("recording-expanded").h)
            RecordingExpanded { anchors.fill: parent; anchors.topMargin: root.s(Model.notchTop("recording-expanded", root.notchSize)); island: root }
          }

          ViewSlot {
            active: root.showing("recording-media-expanded")
            width: root.s(root.slotSize("recording-media-expanded").w); height: root.s(root.slotSize("recording-media-expanded").h)
            RecordingExpanded { anchors.fill: parent; anchors.topMargin: root.s(Model.notchTop("recording-media-expanded", root.notchSize)); island: root }
          }

          ViewSlot {
            active: root.showing("hud-mini")
            width: root.s(root.slotSize("hud-mini").w); height: root.s(root.slotSize("hud-mini").h)
            SideCompact { anchors.fill: parent; island: root; glyph: root.hud ? root.hud.icon || "" : ""; value: root.hud ? root.hud.valueText || "" : ""; tone: root.markColor(root.hud ? root.hud.color : "") }
          }

          ViewSlot {
            active: root.showing("notification-peek")
            width: root.s(root.slotSize("notification-peek").w); height: root.s(root.slotSize("notification-peek").h)
            NotificationPeek { anchors.fill: parent; island: root }
          }

          ViewSlot {
            readonly property string noticeKind: root.view === "notification-actions" ? "notification-actions" : "notification"
            active: root.showing(noticeKind)
            width: root.s(root.slotSize(noticeKind).w); height: root.s(root.slotSize(noticeKind).h)
            NotificationView { anchors.fill: parent; island: root }
          }

          ViewSlot {
            active: root.showing("inbox")
            width: root.s(root.slotSize("inbox").w); height: root.s(root.slotSize("inbox").h)
            InboxCompact { anchors.fill: parent; island: root }
          }

          ViewSlot {
            active: root.showing("inbox-expanded")
            width: root.s(root.slotSize("inbox-expanded").w); height: root.s(root.slotSize("inbox-expanded").h)
            InboxView { anchors.fill: parent; anchors.topMargin: root.s(Model.notchTop("inbox-expanded", root.notchSize)); island: root }
          }

          ViewSlot {
            active: root.showing("timer")
            width: root.s(root.slotSize("timer").w); height: root.s(root.slotSize("timer").h)
            SideCompact {
              anchors.fill: parent; island: root; glyph: root.glyphOf("timer"); middle: root.clocks.timerLabel
              value: Model.formatClock(Math.ceil(root.clocks.timerLeft / 1000)); tone: root.timerTone
              ink: Qt.colorEqual(root.timerTone, root.amber) ? root.amber : root.ink
            }
          }

          ViewSlot {
            active: root.showing("stopwatch")
            width: root.s(root.slotSize("stopwatch").w); height: root.s(root.slotSize("stopwatch").h)
            SideCompact { anchors.fill: parent; island: root; glyph: root.glyphOf("stopwatch"); tone: root.toneOf("stopwatch"); value: Model.formatClock(root.clocks.stopwatchElapsed / 1000) }
          }

          ViewSlot {
            active: root.showing("activity")
            width: root.s(root.slotSize("activity").w); height: root.s(root.slotSize("activity").h)
            SideCompact {
              anchors.fill: parent; island: root; glyph: root.glyphOf("activity"); value: root.activityValue; image: root.activity ? root.activity.image : ""
              tone: root.toneOf("activity"); middle: root.activity ? root.activity.title : ""
            }
          }

          ViewSlot {
            active: root.showing("calendar")
            width: root.s(root.slotSize("calendar").w); height: root.s(root.slotSize("calendar").h)
            SideCompact {
              anchors.fill: parent; island: root; glyph: root.glyphOf("calendar"); value: root.calendar.countdown; tone: root.toneOf("calendar")
              middle: root.calendar.next ? root.calendar.next.title : ""
            }
          }

          ViewSlot {
            active: root.showing("clock-expanded")
            width: root.s(root.slotSize("clock-expanded").w); height: root.s(root.slotSize("clock-expanded").h)
            ClockExpanded { anchors.fill: parent; anchors.topMargin: root.s(Model.notchTop("clock-expanded", root.notchSize)); island: root }
          }

          ViewSlot {
            active: root.showing("activity-expanded")
            width: root.s(root.slotSize("activity-expanded").w); height: root.s(root.slotSize("activity-expanded").h)
            ActivityExpanded { anchors.fill: parent; anchors.topMargin: root.s(Model.notchTop("activity-expanded", root.notchSize)); island: root }
          }

          ViewSlot {
            active: root.showing("outputs-expanded")
            width: root.s(root.slotSize("outputs-expanded").w); height: root.s(root.slotSize("outputs-expanded").h)
            OutputsView { anchors.fill: parent; anchors.topMargin: root.s(Model.notchTop("outputs-expanded", root.notchSize)); island: root }
          }

          ViewSlot {
            active: root.showing("calendar-expanded")
            width: root.s(root.slotSize("calendar-expanded").w); height: root.s(root.slotSize("calendar-expanded").h)
            CalendarView { anchors.fill: parent; anchors.topMargin: root.s(Model.notchTop("calendar-expanded", root.notchSize)); island: root }
          }

          ViewSlot {
            active: root.showing("idle-expanded")
            width: root.s(root.slotSize("idle-expanded").w); height: root.s(root.slotSize("idle-expanded").h)
            IdleExpanded { anchors.fill: parent; anchors.topMargin: root.s(Model.notchTop("idle-expanded", root.notchSize)); island: root }
          }
        }
      }

      // Split island: the second live activity in its own circle.
      Rectangle {
        id: bubble

        readonly property real restX: island.x + island.width + root.s(6)

        width: root.s(32)
        height: root.s(Model.browHeight(root.notchSize))
        y: root.topMargin
        x: root.snap(restX - (1 - bubbleStep.value) * width)
        z: -1
        color: root.secondary === "recording" ? root.urgentColor : root.surface
        readonly property real corner: root.s(root.slotSize("media").r)
        topLeftRadius: root.notch ? 0 : corner
        topRightRadius: root.notch ? 0 : corner
        bottomLeftRadius: corner
        bottomRightRadius: corner
        visible: root.showBubble

        Stepper { id: bubbleStep; target: root.showBubble ? 1 : 0 }

        BubbleContent {
          anchors.fill: parent
          island: root
          kind: root.secondary
        }

        MouseArea {
          anchors.fill: parent
          cursorShape: Qt.PointingHandCursor
          onClicked: {
            if (root.secondary === "inbox") { root.openInbox(); return }
            if (root.secondary === "shelf") { root.openShelf(); return }
            root.openFocus = root.secondary
            root.expand()
          }
        }
      }
    }
  }
}
