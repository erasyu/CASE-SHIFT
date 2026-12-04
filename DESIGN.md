# CASE / SHIFT — Ночные смены Halden

## Chrono-Review + CLS AI (2026-12-04)
Fantasy = service wristwatch, not swords. Flash scene: cool grade / grain vs wing jade-amber.
- Watch UI: amber bezel, one stake line, three choices max.
- CLS court: same paper/protocol chrome; AI voice = short radio + stamp card, not chat log.
- Flags drive copy; no cloud LLM in build.

## Jury pack (PDF + film) — 2026-12-04
Mode: **Persuade** for humans (not AI). Sparse copy. Hero stills. Film cut like a trailer.
- Palette lock: ink `#18212b`, paper `#e6e5ce`, amber `#f0bd80`, jade `#a8cdc4`, alarm `#be695a`.
- Type: dense grotesk (Onest/Manrope 800 titles). No Unbounded. No emoji.
- PDF: ≤6 pages, one idea each, full-bleed image ≥½ page on cover/atmosphere.
- Film: 1920×1080, ~50–60s, 3D Elliot (archive GLB) + game stills, VO sparse, active music ducked under voice.
- Deliverables: `build/submit/CASE_SHIFT_jury.pdf`, `build/submit/CASE_SHIFT_jury_film.mp4`.

## Competition presentation (first 10s) — human jury
Bar vs jam peers (Broken Repair / Dark Queen style): **hero visual + one CTA**, not text walls.
- Title: brand huge; **one** stake line; **Новая смена** is the only glowing CTA. No EN dump on title.
- HowTo: one CLS quote + one control line + button. World stays readable behind veil (α ≤ 0.75).
- Journal collapsed = **badge + verb only**. Why / route / CLS echoes only when J expanded (≤2 echo lines).
- Wing: amber ring is the teacher; radio ≤ one short line; no coaching paragraphs on desks.
- Peak (visual+SFX): «носитель изъял Э.» / DirtyChain card — then stop talking.
- Phase language: locked corridor = red/amber tape; open after CLS = radio + КОРИДОР stamp.

## Действующее художественное задание · Godot 4.3 / 2D
Ночная смена глазами младшего аналитика. Для любителей наблюдать, слушать и
проверять свидетельства. Эталон — мокрый служебный двор: окно столовой светит
янтарём, проходная — холодным светом; Оуэн оставляет кружку и уходит к лифту.
Игрок должен узнать сотрудника по походке прежде, чем появится подпись.

- Авторский пиксель-арт. Тайл 16×16, ортографический вид сверху с фасадами.
  Целочисленный масштаб, nearest, без сглаживания и субпиксельных контуров.
- Ночь: чернильные `#18212b` и `#283641`, мокрый шифер `#46585d`, холодный
  свет `#94b9b1`, бумага `#d9d8bf`. Один остров янтаря `#d8a266` на сцену.
  Красный индикатор `#be695a` обозначает запись/отказ, не украшение.
- Фигура 24×32; общая опора (12,31); четыре направления вниз/влево/вправо/вверх.
  Крупная форма волос, покрой и перенос веса важнее значка на груди. Шаги
  по четырём фазам: контакт, перенос, противоположный контакт, перенос.
- Портрет 64×64, три реакции: слушает, говорит, закрывается. Без рамки,
  текста или вшитой подложки; свет сверху слева. Ни стеклянных аниме-глаз,
  ни общих голов с заменой цвета. У Клары низкий пучок и кардиган, у Эллиота
  квадратная челюсть и рабочий ворот, у Оуэна растрёпанный пробор и светлая
  рубашка, у аналитика короткое пальто, очки и блокнот.
- Интерфейс — бланк, протокол, полоса магнитной записи. Читаемый гротеск для
  речи, моноширинные цифры для времени. Базовый шаг отступа 4 px, панели
  8/12 px, радиус 0–2 px. Различать состояния и словами, и формой, не одним
  цветом. Пауза между репликами, не пружинящие панели. Важные звуки дублировать
  видимым действием. Фон тише шагов, шаги тише сигнального зуммера.
- Shell (титул / пауза / настройки): те же чернила `#18212b`, бумага `#e6e5ce`,
  янтарь `#f0bd80`, нефрит `#a8cdc4`. Одна колонка действий, 48 px кнопки,
  янтарь только на рамке и заголовке. Спокойный classical bed на шине Music;
  SFX отдельно. Esc: станция → закрыть; иначе пауза.
- Материалы `docs/concept/CONCEPT_INDEX.md` — источник лиц, одежды, планировки
  и назначения реквизита. Не источник техники рендера.
- Системы-подпись (анти-зрелище): лента / окна времени / память файла —
  `docs/concept/SIGNATURE_SYSTEMS.md`. Критерий: соврал бумаге → видно на карте.
  Не добавлять фичу, если она не проходит через cut/scar, окно смены или residue.

---

## First Night + Home

Кратко: **глава 1** — четыре слова в крыле (жертва → свидетель → дешифровка → алиби), бумажная станция на холодном нефрите, янтарное кольцо и штампы. **Дом** — тёплая комната после «Смена закрыта» / «Уйти домой»: лампа, диван, окно с городским свечением; палитра и свет противоположны крылу.

### Контекст смены (первая ночь)
| Слово | Где | UI |
|---|---|---|
| Жертва | Сменный зал · `terminal` | Три кнопки, `word_ui` |
| Свидетель | Допросная · `interview` | One-click «Записать» (без hold) + опц. «Переспросить» |
| Дешифровка | Архив · `decrypt` | Знак→смысл; ключ на бумаге; порядок правой колонки = `wire_seed` |
| Алиби | Архив · `alibi` | Обе карточки на **22:17** (авто-проверка); слоты shuffle |
| Пауза | Тот же стол | «Алиби сходится» читается до кнопки «Прочитать ответ» |
| Ответ | ResultCard → дом | Четыре строки, затем квартира |
| Утро | Сон → `main.tscn`, глава 2 | Новая папка на столе. `pass_clean`, если жертва — Эллиот; иначе `pass_system` |

Режиссура: один следующий шаг в журнале + кольцо‑гид; radio toast после слова; онборд «Кольцо = куда. E = действие.» Replay: `clear_count` + `wire_seed` меняют порядок кнопок и дом-мысли. Сон не возвращает в меню.

- Онборд: radio «Кольцо = куда. E = действие.» (+ verb гида) один раз через `hud_briefed`; `word_toast` — штамп jade/amber, автоскрытие ~2.5s.

### Motion tokens

Общие правила: **без bounce/elastic**; ease `EASE_OUT` / `TRANS_QUAD` или `TRANS_SINE` для дыхания; `prefers-reduced-motion` → длительности ×0, альфа‑срезы вместо scale.

| Token | Значение | Где |
|---|---|---|
| `--motion-panel-in` / `MOTION_PANEL_IN` | **0.2s** | открытие `StationPanel` + shade |
| `--motion-hover` / `HOVER_SCALE` | **1.02** | кнопки станции, титул, домашние hotspots (не pixel‑спрайты) |
| `--motion-stamp-scale-in` | **1.35 → 1.0** за **0.18s** | `HitStamp` (`hud._hit`) |
| `--motion-stamp-fade` | hold **0.55s**, alpha **0.35s** | штамп + `HitFlash` |
| `--motion-journal-pulse` | period **2.4s**, scale **1.0 ↔ 1.03**, border alpha **0.85 ↔ 1** | открытый шаг в `CaseJournal` |
| `--motion-guide-ring` | sin **~170ms**, scale Y **0.42** | кольцо в `wing_b_2d` (только в крыле) |
| `--motion-lamp-breath` | period **3.2s**, modulate **0.92 ↔ 1.0** | лампа дома (`room._pulse` family) |
| `--motion-city-drift` | period **5.5s**, alpha **0.55 ↔ 0.72** | полоса свечения за окном |

#### `stamp` (протокольный удар)
Центр экрана, моноширинный гротеск **42px**, цвет = тон события:

| Слово | Цвет | Триггер |
|---|---|---|
| `ВЕРНО` / `ЗАПИСАНО` | `#a8cdc4` jade | `word_toast` |
| `ДАЛЬШЕ` / `ИТОГ` / `СДАНО` | `#f0bd80` amber | смена шага / CLS / итог |
| `КОРИДОР` | `#a8cdc4` | `corridor_open` |
| `−1` | `#be695a` | `shift_ticks` вниз |
| `НА ДОСКЕ` | `#a8cdc4` | `board_changed` |

Фоновая вспышка: `tone @ 0.28` alpha → 0 за **0.35s** параллельно scale штампа.

#### `journal_pulse`
Когда в главе 1 есть **открытая** цель (`objectives.state == open`):
- рамка журнала (`AMBER`) — лёгкий синус альфы;
- заголовок шага (`badge` + `verb`) — необязательный scale **1.0 ↔ 1.02**;
- в `compact` (узкий viewport) — **без** pulse, только статичная янтарная кромка.

Когда станция открыта (`station_busy`) — журнал скрыт; pulse не нужен.

### Wing UI vs Home palette

**Wing (крыло B, смена)** — холодный институт, один янтарный остров на комнату, UI как бланк/протокол.

| Token | Hex | Роль |
|---|---|---|
| `--wing-ink` | `#18212b` | тень shade, журнал bg |
| `--wing-paper` | `#e6e5ce` | тело текста станции |
| `--wing-jade` | `#a8cdc4` | кромка панели, hover кнопок, холодный spill |
| `--wing-jade-dim` | `#45595d` | idle border кнопки |
| `--wing-jade-fill` | `#263640` / `#344a50` | fill кнопки |
| `--wing-amber` | `#f0bd80` | актив, фокус, журнал, кольцо‑гид |
| `--wing-red` | `#be695a` | отказ, фазовая лента, CLS standby |
| `--wing-shade` | `rgba(9,15,20,0.69)` | `Root/Shade` |
| `--wing-card` | `#18212b` @ 0.94 + border jade | `StationPanel` |
| `--world-cool` | `#94b9b1` | дверной spill, мониторы (`room`) |
| `--world-amber-pocket` | `#d8a266` | **один** тёплый акцент в комнате (столовая, двор) |

**Home (квартира аналитика)** — тёплый контрраст после смены; тот же гротеск, но свет «настольный», не «люминесцентный».

| Token | Hex | Роль |
|---|---|---|
| `--home-plaster` | `#2a2520` | стены, ночь в комнате |
| `--home-shadow` | `#1a1612` | углы, под диваном |
| `--home-sofa` | `#4a4038` | обивка, приглушённый коричневый |
| `--home-lamp-core` | `#e8c49a` | конус лампы, блик абажура |
| `--home-lamp-edge` | `#c49a62` | переход к тени |
| `--home-paper-warm` | `#e8e0c8` | блокнот на столике (если есть) |
| `--home-ui-ink` | `#241f1a` | панели «обдумать» / титул дома |
| `--home-ui-copper` | `#c9885a` | **единственный** UI‑акцент дома (кнопка «Уйти спать» / «Завтра») |
| `--home-city-glow` | `#6a8fa8` @ 0.6 | холодная полоса за окном (город ≠ уют) |
| `--home-city-deep` | `#3d5566` | силуэты за стеклом |

Правило перехода: при загрузке `home` **не** переносить `--wing-jade` на интерактивы; jade остаётся в воспоминании смены (вспышка штампа, flashback‑строка), не в декоре комнаты.

### Home room atmosphere

**Нарратив** (`docs/story_first_night.md`): ночь кончилась, бумага молчит; три мысли на столе; завтра снова крыло — сегодня сон.

**Состав кадра (640×368, тот же тайл 16×16, nearest на спрайтах):**
1. **Лампа** — единственный сильный тёплый источник; конус Polygon2D / лёгкий gradient; `_lamp_breath` на core только (не на всей комнате). Свет падает на край дивана и подоконник, не заливает всю комнату.
2. **Диван** — низкий силуэт, тёмная обивка `--home-sofa`; место «сесть» опционально без коллайдера на всю комнату — одна зона отдыха у лампы.
3. **Окно** — узкая вертикальная полоса или угловое стекло; **за** ним не детализировать город — 2–3 слоя: `city_deep` силуэт + `city_glow` пульс (холодный), дождь опционально **слабее**, чем во `courtyard` (комната приют).
4. **Звук:** bed тише крыла; шаги мягче; нет зуммера CLS; одна далёкая сирена или вентиляция раз в 30–40s максимум.
5. **UI дома:** одна колонка текста «обдумать», 16px+ body, медь на primary; без кольца‑гида и без `shift_ticks`.

**Слои z (сверху вниз):** UI → ламповый конус (add-ish via modulate) → персонаж → диван/стол → пол → окно glow (за мебелью у стены).

### Station panel animation recipe

Цель: панель садится как **лист на стол**, не модальное «выпрыгивание». Реализация в `hud.gd` на `station_opened` / `station_closed`; константа `MOTION_PANEL_IN = 0.2`.

**Open (`GameBus.open_station`):**
1. `shade`: `visible = true`, `modulate.a = 0` → tween **0.2s** → `0.69` (целевой alpha из сцены).
2. `StationPanel` (`panel`):
   - start: `modulate.a = 0`, `scale = Vector2(0.98, 0.98)`, `pivot_offset = size * 0.5` (center).
   - parallel **0.2s** `EASE_OUT`: `modulate.a = 1`, `scale = Vector2.ONE`.
3. `scroll.scroll_vertical = 0`; `ShiftLabel` + `RadioLabel` + `CaseJournal` hide **до** tween (как сейчас).
4. SFX: `recorder.wav` на группе `station_audio` — **на 0.05s** после начала tween, не раньше.
5. Focus: первая enabled кнопка в `station_choice` после `page.setup` (deferred).

**Close (Esc / «Встать»):**
1. reverse **0.16s** (чуть быстрее входа): panel `modulate.a → 0`, `scale → 0.99`.
2. shade alpha → 0 за **0.16s**, then `hide` + `_clear_page`.
3. Восстановить `ShiftLabel`, radio, journal; **без** stamp.

**Кнопки внутри панели (`station_page.button`):**
- hover/focus: не scale весь `ScrollContainer` — только `Button` scale **1.02** на `mouse_entered` / `focus` (0.12s), reset on exit.
- pressed: fill `--wing-jade-fill` → pressed style с `--wing-amber` border (уже в коде); без дополнительного bounce.

**ResultCard / HowTo:** те же ink/amber рамки, но вход **0.25s** и без recorder — это не «станция за столом», а полноэкранная ведомость.

### Имена для кода (GDScript / Theme)

```gdscript
const MOTION_PANEL_IN := 0.2
const HOVER_SCALE := 1.02
const COL_WING_JADE := Color("#a8cdc4")
const COL_WING_AMBER := Color("#f0bd80")
const COL_HOME_LAMP := Color("#e8c49a")
const COL_HOME_CITY := Color("#6a8fa8", 0.6)
```

### Приёмка First Night + Home
- [ ] Открытие `terminal` в главе 1: shade + panel за **0.2s**, recorder слышен один раз.
- [x] Штамп `ВЕРНО` на узком окне (`root.size.x < 720`) — 28px, иначе 42; flash гаснет.
- [x] Журнал: pulse кромки только когда не `compact` и глава 1 ещё открыта.
- [x] Дом: лампа `#e8c49a` дышит, окно `#6a8fa8` холоднее, кадр держит комнату.
- [x] Primary «Лечь спать» — медь `#c9885a`, без jade.
- [x] Алиби: пауза на столе, карточка только после «Прочитать ответ».
- [x] Сон вызывает `wake_morning()` → глава 2, не титул.

---

## Архив · прежнее 3D-направление (не применять к текущей игре)
Ниже — исторический бриф для существующих GLB. Он не задаёт производство,
камеру, палитру или критерии приёмки действующей 2D-версии.

## Brief
- Product: narrative systems thriller game (Godot 4)
- Audience: players who like Easy Delivery Co body + Black Border human pressure + DBH branches
- Mode: Experience (concept lock for 3D / spaces)
- Personality: tired · procedural · human
- 3D role: full playable scenes (after concept lock)

## Art thesis (one line)
Everyday institutional office seen like a PS1 delivery game, faces like border-control dossier plates — never cyberpunk, never fantasy, never “AI office glow”.

## Reference mix
| Borrow | From | Do not borrow |
|---|---|---|
| Camera ~45°, low-poly read, handmade props, radio/terminal vibe | Easy Delivery Co | trucks, snow town, cat protagonist |
| Face plates, stiff human dossier presence, moral fatigue | Black Border (Bitzooma) | checkpoint booth UI as main game |
| Nothing | The Peak | — |

## Colour (world)
| Token | Hex | Use |
|---|---|---|
| --halden-wall | `#C4C8C2` | painted institutional walls |
| --floor-lino | `#6E736C` | worn linoleum |
| --fluorescent | `#E8EFE6` | sick cool overhead |
| --monitor-cyan | `#7AA6A0` | dull LCD spill (not neon) |
| --badge-blue | `#2F4D6E` | lanyards, UI primary |
| --cls-standby | `#8B2E2E` | CLS-7 idle / reject |
| --cls-pass | `#3F6B4E` | rare pass lamp |
| --heater-amber | `#B57A3A` | smoke balcony only |
| --shadow | `#1C1F1C` | soft occlusion, not pure black void |

Accent rule: **one** warm pocket per scene max (heater / desk lamp). Rest stays cool-grey.

## Forbidden (neuroslop)
- Purple / magenta tech glow, holographic UI rain
- Unreal cinematic raytrace faces
- Cream + terracotta “editorial AI” look
- Symmetrical hero trio poses with dramatic wind
- Floating particles, lens flares, chrome robots
- Generic “cyber office” glass towers
- Cute chibi / anime eyes
- Inter UI mock floating in 3D space as the art

## Character plate rules (Black Border language)
- Framing: bust or 3/4, plain wall or soft office blur behind
- Light: fluorescent top + weak fill; slight underexposure under eyes
- Costume: real garments (polyester, fleece, cardigan), visible badge/lanyard
- Expression: held, tired, specific — not stock smile
- Label strip allowed under plate: `NAME · ROLE · CLEARANCE` like a dossier
- Same lens / same grade across all three plates

### Locked cast briefs
1. **Elliot Vane** — 34, contractor tech; faded navy work jacket over grey polo; visitor badge; short dark hair; stubble; guarded jaw; hands not in pockets if shown.
2. **Clara Orth** — archive duty; muted mauve cardigan over white blouse; staff badge; hair tied low; pale under fluorescents; mouth tight; eyes avoid camera slightly.
3. **Owen Pike** — shift analyst; rumpled light shirt, sleeves rolled; navy lanyard; coffee cup optional; dry half-lidded look; stubble light; posture leaning.

## Space rules (EDC body)
- Read as **game blockout that already has soul**: clear silhouettes, chunky props, readable pathways
- Camera: elevated 3/4 like Easy Delivery Co on foot
- Density: ~detailed prop kit, not empty CSG hell, not clutter mush
- Signage: PNG art still has English enamel (generate_wing.py); runtime Russian door overlays in `wing_b_2d` (двор / столовая / ворота). Brand codes CLS-7 / B-xx stay.
- Materials: matte plastic, worn metal edges, paper stacks, cable ties

### Locked space briefs
1. **Shift Floor** — two desks, dead plant, broken cooler, wall clock, printer, radio on desk.
2. **Interview 2** — small room, hard warm desk lamp cone, two chairs, recorder LED, closed door with access light.
3. **Review Archive + Validation** — alibi wall board, decryption CRT desk, shelf with CAM carriers, CLS-7 bezel with red standby at far end.

## UI (in-game later)
- Terminal / Norton-adjacent practical panels
- Type: condensed grotesque for headers, readable mono for logs
- Radius: small (2–4px), institutional
- Motion: 150–250ms beeps and panel slides; no bounce

## Pipeline
For the six production GLBs, use the turnaround sheets for garment proportions
and profiles, and the room orthos for circulation and prop placement. Keep faces
legible from three quarters. Floors sit at zero; model in metres. Keep signage,
badges and playable props distinct from architectural surfaces.

1. Concept plates (this pass) → approve
2. Ortho / turnaround notes
3. Blockbench / Blender low-poly from plates
4. Godot import + Wing B greybox dressed from space plates

## Concept pack IDs
- `CA_char_elliot`
- `CA_char_clara`
- `CA_char_owen`
- `CA_space_shiftfloor`
- `CA_space_interview2`
- `CA_space_archive_cls`
