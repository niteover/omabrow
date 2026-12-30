import QtQuick
import QtTest
import "../IslandModel.js" as Model

TestCase {
  name: "IslandModel"
  readonly property var notch: ({ w: 160, h: 28, r: 10 })
  function measure(text) { return text.length * 7 }

  function test_peek_size() {
    compare(Model.sizeFor("notification-peek", { peek: 42 }, notch).w, 244)
    compare(Model.sizeFor("notification-peek", { peek: 500 }, notch).w, Model.PEEK_MAX)
    compare(Model.sizeFor("notification-peek", { peek: 500 }, notch).h, 28)
  }
  function test_brow_views_stay_at_brow_height() {
    for (var v in Model.sides) compare(Model.sizeFor(v, {}, notch).h, 28, v)
  }
  function test_peek_name() {
    compare(Model.peekName("Аня", 60, measure), "Аня")
    compare(Model.peekName("Александр Иванов", 64, measure), "Александр")
    compare(Model.peekName("сборка готова давно", 60, measure), "сборка готова давно")
  }
  function test_person() {
    verify(Model.isChat({ app: "Telegram Desktop", desktopEntry: "org.telegram.desktop" })); verify(!Model.isChat({ app: "Helium" })); verify(!Model.isChat(null));
    ["Аня \u279c me", "Аня \u2192 me", "Аня"].forEach(function(t) { compare(Model.personName({ summary: t }), "Аня") })
    compare(Model.peopleMap("Аня.jpg\nнота.txt\nА Б.png\n")["А Б"], "А Б.png")
    compare(Object.keys(Model.peopleMap("Аня.jpg\nнота.txt")).length, 1)
  }
  function test_size() {
    compare(Model.sizeText(432013312, true), "412М"); compare(Model.sizeText(1288490189, false), "1,2 ГБ")
  }
  function test_songs() {
    var l = Model.songHistory([], "Кто - Что"); compare(l.length, 1)
    compare(Model.songHistory(l, "Retro-Ko Radio").length, 1); compare(Model.songHistory(l, "").length, 1); compare(Model.songHistory(l, "Кто - Что").length, 1)
    for (var i = 0; i < 7; i++) l = Model.songHistory(l, "A - " + i)
    compare(l.length, 5); compare(l[0], "A - 6")
    compare(Model.songHistory(l, "Knob Bear FM - Ambience", "Knob Bear FM - Ambience")[0], "A - 6")
    compare(Model.songParts("Кто-то - Что - то").artist, "Кто-то"); compare(Model.songParts("Кто-то - Что - то").title, "Что - то"); compare(Model.songParts("Станция").title, "Станция")
    compare(Model.songHistory(l, "A - 4").length, 5); compare(Model.songHistory(l, "A - 4")[0], "A - 4")
  }
  function test_like() {
    var d = new Date(2026, 11, 30), a = Model.likeToggle("", "Кто - Что [Live] (1)", "Станция", d)
    compare(Model.likedSongs(a).join(), "Кто - Что (Live) (1)"); verify(a.indexOf("· Станция · 30.12.2026") > 0); verify(a.indexOf("%281%29)") > 0)
    var b = Model.likeToggle(a + "\nмоя строка\n", "A - B", "", d)
    compare(Model.likedSongs(b).join("|"), "A - B|Кто - Что (Live) (1)")
    var c = Model.likeToggle(b, "Кто - Что [Live] (1)", "", d)
    compare(Model.likedSongs(c).join(), "A - B"); verify(c.indexOf("моя строка") > 0)
  }
  function test_radio() {
    var S = "Knob Bear FM - Ambience"
    compare(Model.radioTitle(S, S), ""); compare(Model.radioTitle(S + " - Кто - Что", S), "Кто - Что"); compare(Model.radioTitle("Кто - Что", S), "Кто - Что")
    compare(Model.radioTitle("Radiohead - Creep", "Radio"), "Radiohead - Creep"); compare(Model.radioTitle("https://a/b.mp3", S), "")
    compare(Model.radioTitle("AC/DC - Highway to Hell", "AC"), "AC/DC - Highway to Hell")
    var r = { dbusName: "org.mpris.MediaPlayer2.mpv.radio_atlas.instance1", isPlaying: false }, b = { dbusName: "chromium", trackTitle: "Ролик", isPlaying: true }
    compare(Model.pickPlayer([r], "", true), r); compare(Model.pickPlayer([r], "", false), null)
    compare(Model.pickPlayer([r, b], r.dbusName, true), b); r.isPlaying = true; compare(Model.pickPlayer([r, b], r.dbusName, true), r)
  }
  function test_agents() {
    var c = Model.chatCounts("claude 2 1 1\ncodex 0 0 0\n"); compare(c.claude.wait, 1); compare(c.claude.work, 1); compare(c.codex.open, 0)
    compare(Object.keys(Model.chatCounts("мусор")).length, 0)
    compare(Model.activities({ agents: true, media: true }).join(), "media,agents")
    compare(Model.viewFor({ userExpanded: true, hasMedia: true, primary: "media", focus: "agents" }), "idle-expanded")
  }
  function test_shelf() {
    var l = Model.shelfAdd([], ["file:///home/a/%D0%BA%D0%BE%D1%82%20%D0%B8%20%D0%BC%D1%8B%D1%88%D1%8C.png", "https://example.com/x", "/tmp/b.zip"])
    compare(l.join("|"), "/home/a/кот и мышь.png|/tmp/b.zip")
    compare(Model.shelfAdd(l, ["/tmp/b.zip"]).join("|"), "/tmp/b.zip|/home/a/кот и мышь.png")
    compare(Model.fileUrl("/a/b #1?.txt"), "file:///a/b%20%231%3F.txt"); compare(Model.fileName("/a/папка/"), "папка")
    compare(Model.shelfAdd([], ["file:///%", "file:///a%0Ab"]).length, 0)
    compare(Model.viewFor({ userExpanded: true, shelfOpen: true, hasMedia: true }), "shelf-expanded")
    compare(Model.viewFor({ userExpanded: true, primary: "shelf" }), "shelf-expanded")
  }
  function test_reply_holds() {
    compare(Model.viewFor({ notification: true, notificationBig: true, notificationActions: true, replying: true, hud: { layout: "progress", priority: true } }), "notification-actions")
    verify(Model.sizeFor("outputs-expanded", { outputs: 4, apps: 6 }, { w: 185, h: 32, r: 10 }).h <= 350)
  }
  function test_home() {
    compare(Model.viewFor({ userExpanded: true, hasMedia: true, primary: "media" }), "media-expanded")
    compare(Model.viewFor({ userExpanded: true, homeOpen: true, hasMedia: true, primary: "media" }), "idle-expanded")
    compare(Model.spanText(8040000), "2 ч 14 м"); compare(Model.spanText(0), ""); compare(Model.spanText(277200000), "3 д 5 ч")
  }
  function test_usage() {
    var now = new Date(2026, 11, 30, 12), later = new Date(2026, 11, 30, 14), before = new Date(2026, 11, 30, 10)
    var u = Model.usage({ limitsFetchedAt: now.getTime(), limits: [{ percent: 0.27, resetsAt: later }, { percent: 0.62, resetsAt: later }] }, now)
    compare(u.five, 0.27); compare(u.week, 0.62); verify(u.known); verify(!u.stale)
    compare(Model.usage({ limits: [{ percent: 0.9, resetsAt: before }] }, now).five, 0)
    verify(!Model.usage({}, now).known); verify(Model.usage({}, now).stale); verify(!Model.usage(null, now).known)
  }
  function test_tabs_fit() {
    // Вкладки стоят слева от камеры: у каждого раскрытого вида там должно быть место.
    ["media", "idle", "shelf", "inbox", "clock", "activity", "recording", "recording-media", "calendar", "outputs"].forEach(function(v) {
      verify(Model.sizeFor(v + "-expanded", { inbox: 3, outputs: 2 }, { w: 160, h: 35, r: 10 }).w >= 424, v)
    })
    compare(Model.viewFor({ userExpanded: true, homeOpen: true, notification: true, notificationBig: true }), "idle-expanded")
  }
  function test_view_order() {
    var n = { notification: true }
    compare(Model.viewFor(n), "notification-peek")
    n.notificationBig = true; compare(Model.viewFor(n), "notification")
    n.hud = { layout: "label" }; compare(Model.viewFor(n), "notification")
    n.hud = { layout: "mini", priority: true }; compare(Model.viewFor(n), "hud-mini")
  }
  property var list: ["a", "b"]
  Repeater { id: rep; model: [{ x: ["a", "b"] }]; Item { required property var modelData } }
  function test_toList() {
    compare(Model.toList(rep.itemAt(0).modelData.x).join(), "a,b")
    compare(Model.toList(list).join(), "a,b")
    compare(Model.toList("abc").length, 0); compare(Model.toList(null).length, 0); compare(Model.toList({}).length, 0)
  }
  function test_source() {
    var foot = { appId: "foot", title: "x" }, web = { appId: "helium", title: "y" }, sp = { appId: "Spotify", title: "z" }
    compare(Model.playerWindow([foot, web], { desktopEntry: "net.imput.helium", identity: "Helium" }), web)
    compare(Model.playerWindow([foot, web], { desktopEntry: "chromium", identity: "Chromium" }), web)
    compare(Model.playerWindow([web, sp], { desktopEntry: "spotify" }), sp)
    compare(Model.playerWindow([web, foot], { desktopEntry: "", identity: "mpv" }), null)
    compare(Model.playerWindow([web, foot], { desktopEntry: "", identity: "" }), null)
    verify(Model.isRadio({ dbusName: "org.mpris.MediaPlayer2.mpv.radio_atlas.instance1" }))
    verify(!Model.isRadio({ dbusName: "org.mpris.MediaPlayer2.mpv", identity: "mpv" }))
  }
  function test_site() {
    var twitch = { appId: "chrome-www.twitch.tv__-Default", title: "Lasqa - Twitch" }
    var tab = { appId: "helium", title: "Гонка в гавани - Helium" }
    var tube = { appId: "helium", title: "(3) Пластинки - YouTube - Helium" }
    compare(Model.mediaWindow([tab, twitch], "ВСЯ ИНФОРМАЦИЯ", "Lasqa").window, twitch)
    compare(Model.mediaWindow([tab, twitch], "ВСЯ ИНФОРМАЦИЯ", "Lasqa").site.name, "Twitch")
    compare(Model.mediaWindow([twitch, tube], "Пластинки", "Техника").site.name, "YouTube")
    compare(Model.mediaWindow([tab], "Пластинки", "Техника"), null)
    compare(Model.mediaWindow([{ appId: "foot", title: "Пластинки" }], "Пластинки", ""), null)
    compare(Model.siteOf("chrome-example.org__x-Default", "").name, "example.org")
    compare(Model.siteOf("helium", "Гонка в гавани - Helium"), null)
  }
  function test_sender() {
    verify(Model.senderKey({ app: "Telegram Desktop", summary: "Аня" }) !== Model.senderKey({ app: "Telegram Desktop", summary: "Миша" }))
    compare(Model.senderKey({ app: "CI", summary: "1" }), Model.senderKey({ app: "CI", summary: "2" }))
  }
  function test_logo() {
    var map = { telegram: "telegram.svg", x: "x.svg", foot: "foot.svg" }
    compare(Model.pultIcon(map, { desktopEntry: "org.telegram.desktop" }), "telegram.svg")
    compare(Model.pultIcon(map, { appIcon: "/usr/share/icons/foot.png" }), "foot.svg")
    compare(Model.pultIcon(map, { app: "x" }), "x.svg")
    compare(Model.pultIcon(map, { app: "mac os x" }), "")
  }
  function test_media_kind() {
    var endless = 9223372036854775807 / 1000000
    compare(Model.mediaKind("helium", endless, ""), "live")
    compare(Model.mediaKind("helium", 1423, ""), "video")
    compare(Model.mediaKind("helium", 0, ""), "video")
    compare(Model.mediaKind("helium", 243, "Variety"), "music")
    compare(Model.mediaKind("mpv", 5400, ""), "video")
    compare(Model.mediaKind("spotify", 243, ""), "music")
    compare(Model.mediaKind("", 0, ""), "music")
  }
  function test_clean_title() {
    compare(Model.cleanTitle("Как это устроено - YouTube"), "Как это устроено")
    compare(Model.cleanTitle("ВСЯ ИНФОРМАЦИЯ ОБО ВСЁМ 👉 t.me/lasqastreams"), "ВСЯ ИНФОРМАЦИЯ ОБО ВСЁМ")
    compare(Model.cleanTitle("Стрим #irl | https://example.com/x | Twitch"), "Стрим")
    compare(Model.cleanTitle("Задача #1: C# за час"), "Задача #1: C# за час")
    compare(Model.cleanTitle("🔥🔥🔥"), "🔥🔥🔥")
    compare(Model.cleanTitle(undefined), "")
  }
  function test_format_left() {
    compare(Model.formatLeft(911), "16м")
    compare(Model.formatLeft(0), "1м")
    compare(Model.formatLeft(-5), "1м")
    compare(Model.formatLeft(NaN), "1м")
    compare(Model.formatLeft(99 * 60), "99м")
    compare(Model.formatLeft(100 * 60), "2ч")
  }
  function test_media_sizes() {
    compare(Model.sizeFor("media-expanded", { media: "music" }, notch).w, 424)
    compare(Model.sizeFor("media-expanded", { media: "video" }, notch).w, 440)
    compare(Model.sizeFor("media-expanded", { media: "video" }, notch).h, 142 + 22)
    compare(Model.sizeFor("media-expanded", { media: "live" }, notch).h, 112 + 22)
  }
  function test_action_glyph() {
    compare(Model.actionGlyph({ text: "Mark as read" }), 0xF012D)
    compare(Model.actionGlyph({ text: "Ответить" }), 0xF045A)
    compare(Model.actionGlyph({ text: "Отклонить" }), 0)
  }
  function test_words() {
    compare(Model.untilText(8 * 60000, 0), "8 мин")
    compare(Model.untilText(65 * 60000, 0), "1 ч 5 мин")
    compare(Model.ago(0, 2 * 3600000), "2 ч")
    compare(Model.clockTime(new Date(2026, 11, 30, 0, 5)), "0:05")
  }
}
