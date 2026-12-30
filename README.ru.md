# Omabrow

[English](README.md)

Бровь для MacBook с [Omarchy](https://omarchy.org). Делает вырез камеры полезным: в нём видны музыка, сообщения, таймер и календарь, а по щелчку он раскрывается.

Сделана на основе [Dynamic Island for Omarchy](https://github.com/Arjun010011/omarchy-dynamic-island), автор Arjun010011. Здесь другой вид и движение, новые уведомления, лимиты и полка.

<img src="assets/ru/brow.webp" width="760" alt="Бровь раскрывается: музыка, сообщение, таймер, часы и лимиты">

## Установка

```sh
omarchy plugin add https://github.com/niteover/omabrow.git --enable
```

Чтобы увидеть её в деле, поставь таймер: `omarchy-shell omabrow timer 1m "Проба"`.

Нужна Omarchy 4, проверялась на 4.6 и MacBook Air M2. Если выреза нет, бровь может быть плавающим островком, см. [настройку](#настройка).

Бровь заменяет уведомления Omarchy и всплывающую громкость с яркостью. Если её выключить, прежние вернутся. Не включай её вместе с Dynamic Island: обе захотят показывать уведомления.

## Что она умеет

### Музыка

Видно, что играет, не открывая плеер. Перемотка, пауза и следующая песня прямо здесь.

<img src="assets/ru/music.webp" width="620" alt="Музыка">

### Сообщения

Приходит маленькой плашкой, по щелчку раскрывается. Если программа позволяет, отвечаешь тут же.

<img src="assets/ru/message.webp" width="620" alt="Сообщения">

### Пропущенное

Уведомления, которые ты не успел прочитать, ждут списком под колокольчиком. Вкладки всегда рядом: до музыки, лимитов и полки можно дойти, ничего не очищая.

<img src="assets/ru/inbox.webp" width="620" alt="Пропущенное">

### Календарь

Месяц и дела на сегодня, рядом со встречей кнопка звонка. Берёт ссылки `.ics` из Google, iCloud и Outlook.

<img src="assets/ru/calendar.webp" width="620" alt="Календарь">

### Таймер

Остаток времени виден всегда, пауза и отмена в один щелчок. Есть и секундомер.

<img src="assets/ru/timer.webp" width="620" alt="Таймер">

### Запись экрана

Пока идёт запись, вырез красный: не забудешь выключить.

<img src="assets/ru/recording.webp" width="620" alt="Запись экрана">

### Лимиты Клода и Кодекса

Сколько уже израсходовано за 5 часов и за неделю, и сколько чатов сейчас открыто. Кто из чатов Клода ждёт ответа, видно, если стоит [Omapult с хуками](https://github.com/niteover/omapult). Тут же часы и батарея.

<img src="assets/ru/limits.webp" width="620" alt="Лимиты Клода и Кодекса">

### Полка для файлов

Перетащи файл к вырезу, перейди в другое окно и забери его оттуда.

<img src="assets/ru/shelf.webp" width="620" alt="Полка для файлов">

<details>
<summary>Ещё: видео, выбор колонок, долгие дела</summary>

### Видео

То же для ролика в браузере: обложка, пауза и прыжок на 10 секунд.

<img src="assets/ru/video.webp" width="620" alt="Видео">

### Куда играть звук

Переключает звук между динамиками и наушниками, в настройки идти не надо.

<img src="assets/ru/outputs.webp" width="620" alt="Куда играть звук">

### Долгие дела

Твой скрипт может показывать здесь, сколько уже готово.

<img src="assets/ru/progress.webp" width="620" alt="Долгие дела">

</details>

## Управление

| Действие | Что будет |
|---|---|
| Щелчок | раскрыть или свернуть |
| Средняя кнопка | пауза и дальше |
| Прокрутка | громкость |

Из терминала или по своей клавише:

```sh
omarchy-shell omabrow timer 25m "Чай"
omarchy-shell omabrow calendar
omarchy-shell omabrow shelf
omarchy-shell omabrow activity build '{"title":"Сборка","progress":0.6}'
```

## Настройка

Запись `niteover.omabrow` в файле `~/.config/omarchy/shell.json`. Для MacBook начни с этой:

```json
{ "id": "niteover.omabrow", "style": "notch", "background": "black",
  "notchWidth": 160, "notchHeight": 35, "notchRadius": 10,
  "idleFace": "none", "clockFormat": "H:mm", "reserveSpace": false }
```

Меняй ширину и высоту, пока чёрная плашка не совпадёт с вырезом. Без выреза поставь `"style": "island"`.

Чтобы в сообщениях было лицо собеседника, положи фото в `~/.config/omarchy/omabrow/people/` и назови именем, например `Аня.jpg`.

Язык берётся из Omarchy: русский, английский, немецкий, испанский, французский, португальский, китайский и японский. Для остальных английский.

<details>
<summary>Все настройки</summary>

| Ключ | Обычно | Что значит |
|---|---|---|
| `style` | `"notch"` | `"notch"` прижата к краю, `"island"` плавает |
| `background` | `"theme"` | `"black"` настоящий чёрный, как вырез |
| `idle` | `"pill"` | `"hidden"` прячет её, когда ничего не происходит |
| `idleFace` | `"ticker"` | что видно в покое: `"ticker"`, `"clock"`, `"lens"`, `"none"` |
| `scale` | `1` | размер, от 0.6 до 2 |
| `notchWidth`, `notchHeight`, `notchRadius` | `0` | размеры выреза |
| `topMargin` | `6` | отступ сверху для `"island"` |
| `reserveSpace` | `true` | не пускать окна под бровь |
| `keybind` | `"SUPER + ALT + I"` | клавиша для `reserveSpace`, `false` отключает |
| `monitor` | `"primary"` | `"focused"` или имя экрана |
| `layer` | `"top"` | `"overlay"` поверх полноэкранных окон |
| `expandOnHover` | `false` | раскрывать наведением |
| `clockFormat` | `"h:mm AP"` | `"H:mm"` для 24 часов |
| `mediaLingerSeconds` | `30` | сколько держать музыку после паузы |
| `visualizerColor` | `"accent"` | `"artwork"` берёт цвет с обложки |
| `calendars` | `[]` | ссылки или файлы `.ics` |
| `calendarLeadMinutes` | `15` | за сколько минут показать встречу |
| `holidays` | `"auto"` | праздники: `"off"` или код страны |
| `timerSound` | `true` | звук таймера |
| `notifications`, `inbox`, `osd` | `true` | уведомления, их список, всплывающая громкость |
| `volume`, `brightness`, `charging`, `trackChange`, `recording`, `mic`, `bluetooth`, `camera`, `calendar` | `true` | выключить отдельные события |

</details>

## Обновление и удаление

```sh
omarchy plugin update niteover.omabrow
omarchy plugin remove niteover.omabrow
```

После удаления остаются твои настройки: папка `~/.config/omarchy/omabrow` с фото и календарями и `~/.local/state/omarchy/omabrow` с историей уведомлений и полкой.

## Если что-то не так

- **Не появилась.** Перезапусти оболочку: `omarchy restart shell`.
- **Не совпадает с вырезом.** Подбери `notchWidth` и `notchHeight`, см. [настройку](#настройка).
- **Лимиты пустые.** Их собирает сама Omarchy. Войди в Claude Code или Codex и открой в Omarchy панель агентов.
- **Другое.** Напиши в [Issues](https://github.com/niteover/omabrow/issues), приложи версию Omarchy и снимок.

## Что уходит в интернет

Только запросы за календарями, ссылки на которые ты добавил, и за праздниками из открытого календаря Google. Ссылка на личный календарь не попадает в командную строку, где её могли бы прочитать другие программы. Уведомления и список чатов остаются на компьютере.

## Подходит к ней

- [Тема Omapult](https://github.com/niteover/omarchy-omapult-theme): те же цвета во всей системе
- [Omadesks](https://github.com/niteover/omadesks): рабочие столы логотипами программ
- [Omapult](https://github.com/niteover/omapult): часы, программы и лимиты по одной клавише
- [Omamari](https://github.com/niteover/omamari): помощница, с которой можно говорить и переписываться

## Лицензии

MIT, как и у основы. Шрифт [Dela Gothic One](https://fonts.google.com/specimen/Dela+Gothic+One): SIL OFL 1.1. Логотипы программ принадлежат их владельцам. Портрет Мари нарисован нейросетью (ChatGPT).
