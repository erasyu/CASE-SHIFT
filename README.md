# CASE / SHIFT — «Минута 22:11»

**Dungeon GameJam SU 2026** · Windows 10 · Godot 4.3 · RU · 16+  
Тема джема: **«Магия ИИ в фэнтези мире»**

Убийство в архиве. Служебные часы **Chrono-Review** возвращают в точную минуту. Машина **CLS-7** уже назвала виновного — и, скорее всего, ошиблась.

| | |
|---|---|
| **Версия** | **1.0.2** |
| **Платформа** | ПК / Windows x64, один `.exe`, без установки |
| **Время партии** | ~15–20 минут |
| **itch.io** | **https://erasyu.itch.io/case-shift** (открытое скачивание) |
| **Репозиторий** | публичный · исходники + билд + README |

---

## Скачать билд (для жюри и игроков)

**Страница игры (основная сдача):** [erasyu.itch.io/case-shift](https://erasyu.itch.io/case-shift)

Зеркало на GitHub Releases: **[v1.0.2](https://github.com/erasyu/CASE-SHIFT/releases/tag/v1.0.2)**

| Файл | Что внутри |
|---|---|
| [`CASE_SHIFT_1.0.2_windows.zip`](https://github.com/erasyu/CASE-SHIFT/releases/download/v1.0.2/CASE_SHIFT_1.0.2_windows.zip) | `CASE_SHIFT.exe` + README + WINDOWS_JURY |
| [`CASE_SHIFT_1.0.2_jury_pack.zip`](https://github.com/erasyu/CASE-SHIFT/releases/download/v1.0.2/CASE_SHIFT_1.0.2_jury_pack.zip) | то же + **PPTX** + PDF + MP4 |

Распаковать → запустить `CASE_SHIFT.exe`.  
SmartScreen: «Подробнее» → «Выполнить в любом случае». Драйверы / .NET / интернет **не нужны**.

Презентация для формы: `build/submit/CASE_SHIFT_jury.pptx` (v1.0.2).  
Запас: `CASE_SHIFT_jury.pdf`, трейлер `CASE_SHIFT_jury_film.mp4`.

---

## Управление

| Клавиша | Действие |
|---|---|
| WASD / стрелки | Ходьба |
| E | Взаимодействие |
| T | Часы Chrono-Review |
| Tab | Дело / улики |
| R | Выйти из прошлого |
| Esc | Пауза / закрыть экран |

---

## Тема и секретные слова (механики, не лейблы)

Игра заточена под тему **магии ИИ в фэнтези**: единственная разрешённая «невозможность» — часы Chrono-Review; судья — офлайн-машина CLS-7 (без облака).

Использованы **минимум 4** из 10 секретных слов как игровая механика:

| Слово | Как работает в игре |
|---|---|
| **Жертва** | Дело открывается телом Веры Санд; акт расследования «кто и почему» |
| **Свидетель** | Допрос NPC уликой; чужие глаза в прошлом (конусы зрения / стелс) |
| **Дешифровка** | Расшифровка записки жертвы и сбор доски дедукции |
| **Алиби** | Проверка чужого алиби прыжками во времени; win/lose через CLS-суд |
| **Алгоритм** *(доп.)* | CLS-7 принимает / отклоняет версию игрока по жёстким правилам |

Одного упоминания в диалоге недостаточно — у каждого слова есть действие игрока.

---

## Стек и ассеты (правило ≤50 % готового)

Правило джема: **не больше половины** шипнутой игры может быть вашим старым заготовочным кодом/артом, привезённым на джем уже готовым. Остальное нужно сделать **на хакатоне**. Движок (Godot) в эту «половину» не входит — считают контент и код команды.

| | |
|---|---|
| Движок | Godot **4.3**, рендер **GL Compatibility** *(не считается в 50 %)* |
| Сделано на джеме | сюжет «Минута 22:11», `scripts/case/*`, часы Chrono-Review, CLS-суд, cast Vera/Mara, UI дела, PPTX/film |
| Было раньше / mixed | часть room-спрайтов из раннего пайплайна (чистили на джеме) |

**Наша оценка:** заранее готового в playable-сборке **меньше 50 %**. Таблица: `docs/JAM_DISCLOSURE.md`.

---

## Запуск из исходников

Нужен [Godot 4.3](https://godotengine.org/download/archive/4.3-stable/) (или локальный `tools/godot/…`, в git не кладём).

```powershell
# редактор
.\tools\godot\Godot_v4.3-stable_win64.exe --path .

# тесты (ожидаем 111/0)
.\tools\godot\Godot_v4.3-stable_win64_console.exe --headless --path . --script res://tests/case_test.gd
```

Главное меню: `scenes/ui/title.tscn` → игра: `scenes/case.tscn`.

Экспорт Windows: preset `WindowsDesktop` → `build/release/CASE_SHIFT_1.0.2.exe`  
(`embed_pck=true`, без Vulkan-зависимости).

---

## Структура репозитория

```text
scripts/case/     ← сюжет, мир, UI, правила («Минута 22:11»)
scripts/ui/       ← title, chrono dial
scenes/           ← case.tscn, title
tests/case_test.gd
build/submit/     ← README жюри, PDF, film, скрины (exe/zip — в Releases)
docs/             ← GDD, disclosure, blurbs
```

Старый night-shift прототип (`wing_b_2d`, `night_campaign`) остаётся в дереве, **с меню не стартует**.

---

## Сдача джема

- [x] Публичный GitHub: исходники + README
- [x] Windows `.exe` билд (Releases v1.0.2)
- [x] Презентация **PPTX** (v1.0.2) + трейлер MP4
- [x] itch.io — [erasyu.itch.io/case-shift](https://erasyu.itch.io/case-shift) · открытое скачивание v1.0.2

Лицензия кода команды: [MIT](LICENSE). Godot — своя лицензия движка.
