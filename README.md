# Бровь

Вырез камеры на MacBook оживает: показывает музыку, уведомления, таймер, календарь и лимиты Клода с Кодексом. Для [Omarchy](https://omarchy.org).

![Бровь раскрывается: музыка, сообщение, таймер, часы и лимиты](assets/brow.webp)

## Установка

```sh
omarchy plugin add https://github.com/niteover/omarchy-brow.git --enable
```

Бровь заменяет уведомления Omarchy и всплывающую громкость с яркостью. Если её выключить, прежние вернутся сами.

Настройки лежат в `~/.config/omarchy/shell.json`, в записи `omarchy-dynamic-island`. Для MacBook с вырезом начни с этих:

```json
{ "id": "omarchy-dynamic-island", "style": "notch", "background": "black",
  "notchWidth": 160, "notchHeight": 35, "notchRadius": 10,
  "idleFace": "none", "clockFormat": "H:mm", "reserveSpace": false }
```

Подгони ширину и высоту, пока чёрная плашка не совпадёт с вырезом. Без выреза поставь `"style": "island"`: бровь станет плавающим островком. Проверялась на MacBook Air M2.

## Что умеет

- **Музыка**: обложка, перемотка, выбор колонок
- **Уведомления**: сначала маленькая плашка, по щелчку большая с кнопками; пропущенные ждут в списке
- **Таймер, секундомер, запись экрана, зарядка, громкость**
- **Календарь**: ссылки `.ics` из Google, iCloud, Outlook
- **Лимиты**: сколько израсходовано у Клода и Кодекса
- **Полка**: перетащи к брови файл, забери в другом окне

![Список уведомлений и календарь](assets/states.webp)

## Управление

| Действие | Что будет |
|---|---|
| Щелчок | раскрыть или свернуть |
| Средняя кнопка | пауза и дальше |
| Прокрутка | громкость |

Командами тоже можно:

```sh
omarchy-shell dynamic-island timer 25m "Чай"
omarchy-shell dynamic-island calendar
omarchy-shell dynamic-island toast "Сборка" "Готово" "󰄬" green
```

## Свои фото в уведомлениях

Положи картинку в `~/.config/omarchy/dynamic-island/people/` и назови именем собеседника, например `Аня.jpg`.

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

## Подходит к ней

- [Тема «Пульт»](https://github.com/niteover/omarchy-pult-theme): те же цвета во всей системе
- [Пульт](https://github.com/niteover/omarchy-pult): панель по клавише
- [Омари](https://github.com/niteover/omarchy-omari): голосовая помощница

[English](README.en.md)

## Авторы и лицензии

Основа: [Dynamic Island for Omarchy](https://github.com/Arjun010011/omarchy-dynamic-island), автор Arjun010011, MIT. Здесь другой вид и движение, новые уведомления, лимиты, полка и радио. Эта версия тоже MIT.

Шрифт [Dela Gothic One](https://fonts.google.com/specimen/Dela+Gothic+One): SIL OFL 1.1. Логотипы программ принадлежат их владельцам.

Портрет Мари нарисован нейросетью (ChatGPT).
