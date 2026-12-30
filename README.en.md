# Brow

The MacBook notch comes alive on [Omarchy](https://omarchy.org): music, notifications, timers, calendar, and your Claude and Codex limits. The interface is in Russian.

![The notch opening into music, a message, a timer, the clock and limits](assets/brow.webp)

```sh
omarchy plugin add https://github.com/niteover/omarchy-brow.git --enable
```

It replaces Omarchy's notifications and volume popups, and gives them back when disabled. For a MacBook with a notch, start with this entry in `~/.config/omarchy/shell.json` and adjust the size until it covers the cutout:

```json
{ "id": "omarchy-dynamic-island", "style": "notch", "background": "black",
  "notchWidth": 160, "notchHeight": 35, "notchRadius": 10,
  "idleFace": "none", "clockFormat": "H:mm", "reserveSpace": false }
```

Without a notch, set `"style": "island"`. Tested on a MacBook Air M2.

Click opens it, middle click pauses, scrolling changes the volume. All settings are listed in the [Russian README](README.md).

Based on [Dynamic Island for Omarchy](https://github.com/Arjun010011/omarchy-dynamic-island) by Arjun010011, MIT; this version is MIT too. Dela Gothic One: SIL OFL 1.1. App logos belong to their owners.

Mari's portrait was generated with ChatGPT.

[Русский](README.md)
