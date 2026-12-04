# CASE / SHIFT — производство «Ночных смен Halden»

**Действующая цель:** авторское пиксельное расследование на Godot 4.3 2D
для Windows. Это цели и условия приёмки, а не утверждение, что игра готова.

1. Эталонный эпизод: двор после дождя, окно столовой, кружка Оуэна, зуммер,
   уход к лифту; разговор до и после ухода различается.
2. Wing B: проходная и двор, сменный зал, столовая/лифт, допросная, архив,
   пост CLS. Проверить переходы туда и обратно, окклюзию, коллизии и работу
   станций ногами от стартовой точки. Художественный контракт — `DESIGN.md`.
3. Люди: аналитик, Клара, Эллиот, Оуэн. Четыре направления ходьбы, остановка,
   рабочий жест и три реакции на портрет. Расписание зависит от фазы смены;
   отсутствие свидетеля не должно закрывать обязательный путь.
4. Дело «Окно 22:14»: разговор, проверка источников, разрез/сшивка, доска
   алиби, правила CLS H1–H5, разные последствия чистого/грязного отчёта,
   обвинения и провала. Проверить сохранение и отсутствие повторной оплаты.
5. Бета: закончить первое дело и сыграть начало второй смены, где меняются
   доступ и разговоры. Проверять экспортированный EXE вне дерева проекта;
   приложить реальные кадры двора, разговора и доски и протокол ветвей.
6. Кампания: от происхождения правки до внутреннего разбора. Измерять
   длительность прохождениями; целевые 3–6 часов — не результат теста.

Отмечать завершение этапа только по подтверждённому прохождению/артефакту.
Наличие исходника, PNG, GLB или экспортного пресета не подтверждает релиз.

---

## Архив · Production Plan v0.1
Ниже — исторические заметки о прежней 3D-версии; отметки и зачёркивания
не обозначают прогресс действующей 2D-кампании. Для текущей версии применять
только задачи и критерии выше.

Goal: полноценная игра, которую интересно играть.  
Feel target: тело Easy Delivery Co + лица Black Border + ветки Detroit + ядро Алиби/Свидетель/Дешифровка/CLS-7.

---

## 0. Engine answer (LOCKED)

### Можно ли «на движке Easy Delivery Co»?
**Нет.** Easy Delivery Co — чужая игра на Unity. Их код/ассеты не SDK.

### Наш движок: **Godot 4** (есть локально)
Делаем свою игру. Feel EDC копируем пайплайном и детализацией, не чужим бинарником.

| EDC practice | Наш аналог на Godot 4 |
|---|---|
| Unity project | Godot 4.x project (Forward+ or Mobile renderer as needed) |
| Blockbench models | Blockbench → GLB; Blender для сложных пропов |
| Aseprite UI + textures | Aseprite → import as CanvasItem / AtlasTexture |
| Low-res present vibe | SubViewport fixed res → upscale (nearest/pixel) |
| Hands-on verbs | `Interactable3D` + AnimationPlayer / tweens |
| Radio / phone / terminals | UI layers + AudioStreamPlayer buses |
| Flag / branch memory | Resource/`FlagStore` + save JSON |

**Детализация на Godot — да, если не экономим на слоях feel:**
- плотный props-кит Wing B (не пустые коробки)
- читаемые лица (Black Border plates) + idle/talk poses
- SFX на каждый verb (дверь, носитель, stitch, CLS reject)
- UI дешифровки/алиби с состояниями, не «одна серая панель»
- свет/амбиент комплекса (лампы, мониторный glow, курилка)
- реакция мира в ту же смену (Owen/radio/access)

> Моды EDC — нет. Чужой IP + не тот жанр.

---

## 1. What makes the game *feel* (non-negotiable)

Игра «чувствуется», только если эти 7 слоёв живы одновременно:

1. **Руки** — подойти, взять носитель, вставить, вырезать кусок, submit  
2. **Пространство** — маленький читаемый комплекс, не коридор-лабиринт  
3. **Звук** — рация, гул CLS-7 reject, клики дешифровки, бытовой амбиент  
4. **Люди** — лица Black Border-класса; тон плывёт от памяти действий  
5. **Давление смены** — ходы/время кончаются; всегда выбор «кого трогать»  
6. **Валидатор** — CLS-7 как противник-правила, видимый и честный  
7. **Последствие** — после каждого крупного действия мир отвечает в ту же смену

Если слой выпал — feel ломается (остаётся либо новелла, либо пустой симулятор офиса).

---

## 2. Pillars → systems map

| Pillar | System | Vertical slice must prove |
|---|---|---|
| Свидетель | Access + interview + source types | Clara / CAM-B14 / Gate Log B |
| Дешифровка | Visual puzzle station | Cut / stitch / anchor / mark dirty |
| Алиби | Timeline board | Place events, see conflicts |
| Алгоритм | CLS-7 validator | Submit pass/fail + flags |
| EDC body | Locomotion + props + radio/phone | Wing B walkable loop |
| Black Border faces | Portrait + short talk nodes | Clara + Owen react |
| DBH density | Flag memory + branch seeds | 3 seeds from GDD |

---

## 3. Full roadmap (feel-first)

### Phase A — Lock (сейчас)
- [x] Core fantasy + slice cast + verbs (`GDD_v0.1_core.md`)
- [x] Engine decision: **Unity clone-of-feel, not EDC binary**
- [ ] Player identity: custom name vs fixed Analyst codename
- [ ] Tone bible 1 page (UI words, radio voice, forbidden jokes)
- [ ] One-sheet (логline, 3 screenshots-to-be, audience)

**Exit:** никто в команде не спорит «что за игра».

### Phase B — Paper feel (до кода карты)
- [ ] Decryption screen grammar (layout, verbs, fail states)
- [ ] Alibi board grammar (conflict rules visual)
- [ ] CLS-7 rule card (exact checks for Case 0)
- [ ] Dialogue matrix Case 0 (Clara / Owen / Elliot / Radio) with flags in / flags out
- [ ] Wing B paper map (top-down, 1 screen readable)

**Exit:** можно «сыграть» slice на бумаге/в FigJam за 25 минут.

### Phase C — Greybox vertical slice (главный gate)
Godot 4 empty project → Wing B blockout → player move → 3 stations interactable → fake decryption → fake alibi → fake submit → 3 branch seeds stubbed.

**Target length:** 20–30 min.  
**Art:** примитивы + placeholder faces.  
**Audio:** 10 temp SFX (radio click, reject beep, stitch, door, ambience loop).

**Exit criteria (feel checklist):**
- [ ] Игрок ни разу не читает стену текста >20 сек без объекта
- [ ] Хотя бы 1 раз боится жмякнуть SUBMIT
- [ ] Хотя бы 1 соцпоследствие видно в той же сессии
- [ ] Хочется «ещё одно дело» после титров slice

**Если fail** — не наращиваем лор/модели. Чиним луп.

### Phase D — Art pass on slice (EDC pipeline)
- [ ] Blockbench kit: walls, desks, doors, carriers, CLS terminal
- [ ] 3 character bodies + Black Border-style face plates (Elliot, Clara, Owen)
- [ ] Internal low-res present pipeline
- [ ] Aseprite UI: dossier, radio, decryption, alibi, CLS
- [ ] Replace temp SFX; add 2–3 VO beeps / filtered radio lines

**Exit:** slice выглядит как «EDC, но офис Halden».

### Phase E — Narrative spine (full game)
Не писать 40 концовок сразу. Сначала:

1. **Truth document** — что реально случилось с Elliot (spoiler bible, private)
2. **Act map** I–III + key irrevocable nodes
3. **Ending families** (не 200 уникальных файлов):  
   - Save clean / Save dirty / Condemn / Expose CLS / Become CLS / Burn / Flee  
   Внутри семей — вариации по флагам (DBH-style)
4. Cast expansion (8–12 speaking faces max for full game v1)
5. Antihero DLC hooks flagged in data, not built yet

**Exit:** любой новый контент знает, в какую ветку/флаг он пишет.

### Phase F — Content widen
- More cases / days inside Halden
- More source types
- Harder CLS rules
- denser radio/phone/terminal traffic
- New wings only when Wing B feel is sacred and copied

### Phase G — Systems harden
- Save graph, flag debugger, ending evaluator
- Accessibility (text size, colorblind conflicts, subtitle radio)
- Performance on low-end Windows

### Phase H — Ship loop
- Trailer from real gameplay (decrypt → conflict → submit → human reaction)
- itch/Steam page
- Localization pass (RU/EN) if needed

---

## 4. Team model (you + AI agents)

| Lane | Owner | AI helps with |
|---|---|---|
| Design lock | You | Drafts, matrices, checklists |
| Godot 4 greybox | You + code agents | Interaction, UI state, flags |
| Narrative | You approve | Dialogue drafts, branch tables |
| Art direction | You approve | Concept briefs, Blockbench kits, faces |
| Audio | You approve | SFX list, temp bed, radio filters |

**Rule:** агент не двигает pillar без твоего «ок» на feel-check slice.

---

## 5. Near-term schedule (next concrete steps)

### Step 1 — This session block
1. ~~Confirm engine~~ → **Godot 4 locked**
2. ~~Decryption screen grammar~~ → `DECRYPTION_SCREEN_GRAMMAR.md`
3. ~~Wing B paper map~~ → `WING_B_PAPER_MAP.md`
4. ~~Case 0 CLS rule card~~ → `CLS7_CASE0_RULES.md`

### Step 2
5. ~~Dialogue/flag matrix Case 0~~ → `CASE0_DIALOGUE_FLAG_MATRIX.md`
5b. ~~Concept art lock~~ → `docs/concept/*_LOCK*`
5c. ~~External AI assets (chars + rooms)~~ → `assets/models/*.glb` + `assets-src/previews/*`
6. Godot 4 project scaffold + character controller + interact
6b. Import GLBs, unify scale/meters, assemble Wing B from 3 rooms
6c. Rig pass (A-pose → armature; face = blendshapes later)

### Step 3
7. Three stations playable (Interview / Decrypt+Alibi / CLS-7)
8. Feel checklist playtest (you)

### Step 4
9. Polish only after Step 3 pass (neck seams, mitten hands, delight textures)

---

## 6. Risk register

| Risk | Why it kills feel | Mitigation |
|---|---|---|
| DBH-scale too early | Empty corridors + unfinished endings | Slice gate; ending *families* |
| Text walls | Loses EDC body | Verb rule from GDD |
| Pretty art before loop | Beautiful boredom | Phase C before D |
| Trying to mod EDC | Legal + wrong genre | Own Godot 4 project |
| 10 secret words forced | Design mush | Only 4 core words in v1 |
| Antihero DLC early | Splits focus | Hooks in data only |

---

## 7. Definition of “feels like the game”

Человек со стороны после 25 минут говорит:

> «Я как будто на смене в Halden. Резал запись, боялся submit, Owen уже смотрит на меня иначе. Хочу узнать, кто ещё был в 22:17.»

Если этой фразы нет — план не выполнен, контент не расширяем.
