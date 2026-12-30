# Omabrow

[Русский](README.ru.md)

Puts the MacBook camera notch to use: it shows music, messages, timers and your calendar, and opens when you click it. A plugin for [Omarchy](https://omarchy.org).

Built on [Dynamic Island for Omarchy](https://github.com/Arjun010011/omarchy-dynamic-island) by Arjun010011. This version has its own look and motion, new notifications, limits and a file shelf.

<img src="assets/en/brow.webp" width="760" alt="Omabrow opening: music, a message, a timer, the clock and limits">

## Install

```sh
omarchy plugin add https://github.com/niteover/omabrow.git --enable
```

To see it work, start a timer: `omarchy-shell omabrow timer 1m "Test"`.

It needs Omarchy 4 and was tested on 4.6 with a MacBook Air M2. Without a notch it can be a floating island, see [settings](#settings).

Omabrow replaces Omarchy's notifications and its volume and brightness popup. Disable it and they come back. Don't run it together with Dynamic Island: both would want to show your notifications.

## What it does

### Music

See what's playing without opening the player. Seek, pause and skip right here.

<img src="assets/en/music.webp" width="620" alt="Music">

### Messages

They arrive as a small pill and open on click. If the app allows it, you reply right there.

<img src="assets/en/message.webp" width="620" alt="Messages">

### Missed notifications

Anything you didn't get to read waits in a list behind the bell. The tabs stay at hand, so you can get to the music, limits and shelf without clearing it.

<img src="assets/en/inbox.webp" width="620" alt="Missed notifications">

### Calendar

The month and today's events, with a button to join a call. Reads `.ics` links from Google, iCloud and Outlook.

<img src="assets/en/calendar.webp" width="620" alt="Calendar">

### Timer

The time left is always visible, pause and cancel take one click. There is a stopwatch too.

<img src="assets/en/timer.webp" width="620" alt="Timer">

### Screen recording

The notch stays red while you record, so you won't forget to stop.

<img src="assets/en/recording.webp" width="620" alt="Screen recording">

### Claude and Codex limits

How much of the 5-hour and weekly limits you've used, and how many chats are open. To see which Claude chats are waiting for you, install [Omapult with its hooks](https://github.com/niteover/omapult). The clock and battery are here too.

<img src="assets/en/limits.webp" width="620" alt="Claude and Codex limits">

### File shelf

Drag a file to the notch, switch to another window and take it from there.

<img src="assets/en/shelf.webp" width="620" alt="File shelf">

<details>
<summary>More: video, sound output, long jobs</summary>

### Video

The same for a video in the browser: cover, pause and 10-second jumps.

<img src="assets/en/video.webp" width="620" alt="Video">

### Sound output

Switch between speakers and headphones without opening settings.

<img src="assets/en/outputs.webp" width="620" alt="Sound output">

### Long jobs

Your own script can show its progress here.

<img src="assets/en/progress.webp" width="620" alt="Long jobs">

</details>

## Controls

| Action | Result |
|---|---|
| Click | open or close |
| Middle click | pause or play |
| Scroll | volume |

From a terminal, or bound to a key:

```sh
omarchy-shell omabrow timer 25m "Tea"
omarchy-shell omabrow calendar
omarchy-shell omabrow shelf
omarchy-shell omabrow activity build '{"title":"Build","progress":0.6}'
```

## Settings

They live in the `niteover.omabrow` entry of `~/.config/omarchy/shell.json`. On a MacBook, start with this:

```json
{ "id": "niteover.omabrow", "style": "notch", "background": "black",
  "notchWidth": 160, "notchHeight": 35, "notchRadius": 10,
  "idleFace": "none", "clockFormat": "H:mm", "reserveSpace": false }
```

Change the width and height until the black shape matches your notch. Without a notch, set `"style": "island"`.

To see a person's face in messages, put a photo in `~/.config/omarchy/omabrow/people/` and name it after them, for example `Anna.jpg`.

The language follows Omarchy: English, Russian, German, Spanish, French, Portuguese, Chinese and Japanese. Any other language gets English.

<details>
<summary>All settings</summary>

| Key | Default | Meaning |
|---|---|---|
| `style` | `"notch"` | `"notch"` sits against the edge, `"island"` floats |
| `background` | `"theme"` | `"black"` true black, like the notch |
| `idle` | `"pill"` | `"hidden"` hides it when nothing is going on |
| `idleFace` | `"ticker"` | what shows when idle: `"ticker"`, `"clock"`, `"lens"`, `"none"` |
| `scale` | `1` | size, 0.6 to 2 |
| `notchWidth`, `notchHeight`, `notchRadius` | `0` | notch size |
| `topMargin` | `6` | top gap for `"island"` |
| `reserveSpace` | `true` | keep windows out from under it |
| `keybind` | `"SUPER + ALT + I"` | key for `reserveSpace`, `false` turns it off |
| `monitor` | `"primary"` | `"focused"` or a monitor name |
| `layer` | `"top"` | `"overlay"` above fullscreen windows |
| `expandOnHover` | `false` | open on hover |
| `clockFormat` | `"h:mm AP"` | `"H:mm"` for 24-hour time |
| `mediaLingerSeconds` | `30` | how long music stays after pausing |
| `visualizerColor` | `"accent"` | `"artwork"` takes its color from the cover |
| `calendars` | `[]` | `.ics` links or files |
| `calendarLeadMinutes` | `15` | minutes before an event to show it |
| `holidays` | `"auto"` | holidays: `"off"` or a country code |
| `timerSound` | `true` | timer sound |
| `notifications`, `inbox`, `osd` | `true` | notifications, their list, the volume popup |
| `volume`, `brightness`, `charging`, `trackChange`, `recording`, `mic`, `bluetooth`, `camera`, `calendar` | `true` | turn off single events |

</details>

## Update and remove

```sh
omarchy plugin update niteover.omabrow
omarchy plugin remove niteover.omabrow
```

Removing it leaves your own data: `~/.config/omarchy/omabrow` with photos and calendars, and `~/.local/state/omarchy/omabrow` with notification history and the shelf.

## If something is wrong

- **It didn't appear.** Restart the shell: `omarchy restart shell`.
- **It doesn't match the notch.** Adjust `notchWidth` and `notchHeight`, see [settings](#settings).
- **Limits are empty.** Omarchy itself collects them. Sign in to Claude Code or Codex and open the agents panel in Omarchy.
- **Anything else.** Open an [issue](https://github.com/niteover/omabrow/issues) with your Omarchy version and a screenshot.

## What leaves your computer

Only requests for the calendars you add and for public holidays from Google's open calendar. A private calendar's link is never put on a command line, where other programs could read it. Notifications and the list of chats stay on your computer.

## Goes well with

- [Omapult theme](https://github.com/niteover/omarchy-omapult-theme): the same colors across the system
- [Omadesks](https://github.com/niteover/omadesks): workspaces shown as app logos
- [Omapult](https://github.com/niteover/omapult): clock, apps and limits on one key
- [Omamari](https://github.com/niteover/omamari): an assistant you can talk to or text

## Licenses

MIT, same as the original. [Dela Gothic One](https://fonts.google.com/specimen/Dela+Gothic+One): SIL OFL 1.1. App logos belong to their owners. Mari's portrait was generated with ChatGPT.
