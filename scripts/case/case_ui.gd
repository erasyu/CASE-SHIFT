extends CanvasLayer
## All screens of the case: HUD, dialogue, interrogation, cipher, board, notebook, cinematics.

const D := preload("res://scripts/case/case_data.gd")
const State := preload("res://scripts/case/case_state.gd")
const Chrome := preload("res://scripts/ui/menu_chrome.gd")
const Dial := preload("res://scripts/ui/chrono_dial.gd")
const PAST_SHADER := preload("res://scripts/ui/past_filter.gdshader")
const CASE_SCENE := "res://scenes/case.tscn"
const TITLE := "res://scenes/ui/title.tscn"

const INK := Color("#121a22")
const PAPER := Color("#e6e5ce")
const JADE := Color("#a8cdc4")
const AMBER := Color("#f0bd80")
const RED := Color("#e07a66")
const VIOLET := Color("#b9a4ff")

const PAST_TEXT := {
	"j1": "Снаружи кто-то прикладывает бейдж. Щелчок, зелёная лампа. Дверь не открывают: человек и не собирался входить. На запястье у щели — синее пятно.\n\nТы оборачиваешься. Вера уже лежит. Чай в чашке подёрнулся плёнкой.",
	"j2": "Синий лист ложится под страницу. Вера не оборачивается.\n\nТы слышишь её карандаш: «Двадцать два десять…» Хочется крикнуть. Часы уже тянут назад.",
	"j3": "Эллиот дует на кружку. Над окном — 22:17.\n\n«Мара, только без чека». Он не мог быть у архива.",
	"j4": "Ты перехватываешь запястье на замахе. Пресс тяжело бьёт в пол.\n\nКлара смотрит на твои часы и всё понимает. Вера оборачивается.",
}

var world: Node2D
var state: State
var root := Control.new()
var past_filter: ColorRect
var fade: ColorRect
var hud := Control.new()
var modal: Control
var modal_closable := true
var cine: Control
var cine_lines: Array = []
var cine_done: Callable
var cine_label: Label
var cine_tween: Tween
var act_chip: Label
var goal_label: Label
var past_label: Label
var past_panel: PanelContainer
var watch_btn: Button
var toasts: VBoxContainer
var shift_value := 0
var picks: Array = [-1, -1, -1, -1, -1]


func _ready() -> void:
	layer = 10
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Chrome.apply_theme(root)
	add_child(root)
	past_filter = ColorRect.new()
	past_filter.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	past_filter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = PAST_SHADER
	past_filter.material = mat
	past_filter.hide()
	root.add_child(past_filter)
	var vignette := preload("res://scripts/ui/vignette_overlay.gd").new()
	root.add_child(vignette)
	fade = ColorRect.new()
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade.color = Color(0.03, 0.05, 0.07, 0.0)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fade)
	_build_hud()
	GameBus.station_opened.connect(_on_station)
	state.gained.connect(_on_gained)
	state.changed.connect(_refresh_hud)
	_refresh_hud()


# ---------------------------------------------------------------- widgets

## The web build only has the engine font, which lacks a few symbols.
func _sym(text: String) -> String:
	if not OS.has_feature("web"):
		return text
	for pair in [["▸", "›"], ["◆", "•"], ["◇", "·"], ["◄", "<"], ["►", ">"]]:
		text = text.replace(pair[0], pair[1])
	return text


func _box(fill: Color, edge: Color, width: int = 2, pad: int = 18) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = edge
	s.set_border_width_all(width)
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = pad * 0.7
	s.content_margin_bottom = pad * 0.7
	return s


func _label(parent: Control, text: String, size_px: int, tone: Color = PAPER, wrap: bool = true) -> Label:
	var l := Label.new()
	l.text = _sym(text)
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", tone)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _button(parent: Control, id: String, text: String, action: Callable, size_px: int = 18) -> Button:
	var b := Button.new()
	b.name = id
	b.text = _sym(text)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.custom_minimum_size = Vector2(0, 44)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", size_px)
	b.add_theme_color_override("font_color", PAPER)
	b.add_theme_color_override("font_hover_color", AMBER)
	b.add_theme_color_override("font_disabled_color", Color(0.6, 0.65, 0.63, 0.55))
	b.add_theme_stylebox_override("normal", _box(Color("#22313a"), Color("#45595d"), 1, 12))
	b.add_theme_stylebox_override("hover", _box(Color("#31474f"), JADE, 1, 12))
	b.add_theme_stylebox_override("pressed", _box(Color("#4a5a52"), AMBER, 2, 12))
	b.add_theme_stylebox_override("disabled", _box(Color("#1a242b"), Color("#2c3a40"), 1, 12))
	var focus := _box(Color.TRANSPARENT, AMBER, 2, 12)
	b.add_theme_stylebox_override("focus", focus)
	b.pressed.connect(action)
	parent.add_child(b)
	return b


func press(id: String) -> bool:
	## QA hook: press a visible button by node name.
	var b := root.find_child(id, true, false) as Button
	if b == null or b.disabled:
		return false
	b.pressed.emit()
	return true


func room_fade() -> void:
	fade.color.a = 0.85
	fade.create_tween().tween_property(fade, "color:a", 0.0, 0.22)


func _build_hud() -> void:
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hud)
	var chip := PanelContainer.new()
	chip.position = Vector2(14, 12)
	chip.add_theme_stylebox_override("panel", _box(Color(0.07, 0.1, 0.13, 0.92), AMBER, 2, 14))
	hud.add_child(chip)
	act_chip = _label(chip, "", 18, AMBER, false)
	var goal := PanelContainer.new()
	goal.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	goal.offset_left = -444
	goal.offset_right = -14
	goal.offset_top = 12
	goal.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	goal.add_theme_stylebox_override("panel", _box(Color(0.07, 0.1, 0.13, 0.92), Color("#45595d"), 1, 14))
	hud.add_child(goal)
	goal_label = _label(goal, "", 16, PAPER)
	goal_label.custom_minimum_size = Vector2(400, 0)
	var keys := PanelContainer.new()
	keys.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	keys.grow_vertical = Control.GROW_DIRECTION_BEGIN
	keys.offset_left = 14
	keys.offset_top = -12
	keys.offset_bottom = -12
	keys.add_theme_stylebox_override("panel", _box(Color(0.07, 0.1, 0.13, 0.86), Color("#2f4148"), 1, 10))
	hud.add_child(keys)
	_label(keys, "WASD — ход   ·   E — действие   ·   T — часы   ·   Tab — дело", 14, Color(0.9, 0.9, 0.82, 0.9), false)
	watch_btn = _button(hud, "watch", "ЧАСЫ · T", func() -> void: open_dial(), 17)
	watch_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	watch_btn.focus_mode = Control.FOCUS_NONE
	watch_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	watch_btn.offset_left = -150
	watch_btn.offset_right = -14
	watch_btn.offset_top = -58
	watch_btn.offset_bottom = -12
	toasts = VBoxContainer.new()
	toasts.position = Vector2(14, 66)
	toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toasts.add_theme_constant_override("separation", 6)
	hud.add_child(toasts)
	past_panel = PanelContainer.new()
	past_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	past_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	past_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	past_panel.offset_top = -74
	past_panel.offset_bottom = -42
	past_panel.add_theme_stylebox_override("panel", _box(Color(0.09, 0.06, 0.17, 0.94), VIOLET, 2, 18))
	past_panel.hide()
	hud.add_child(past_panel)
	past_label = _label(past_panel, "", 19, PAPER, false)


func _refresh_hud() -> void:
	var act: Array = D.ACTS[state.act()]
	act_chip.text = "%s · %s" % [act[0], act[1]]
	goal_label.text = _sym("▸ ") + str(state.objective().text)
	watch_btn.visible = state.past == ""


func toast(text: String, tone: Color = AMBER) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _box(Color(0.07, 0.1, 0.13, 0.95), tone, 2, 14))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	toasts.add_child(p)
	_label(p, text, 17, tone, false)
	p.modulate.a = 0.0
	var t := p.create_tween()
	t.tween_property(p, "modulate:a", 1.0, 0.2)
	t.tween_interval(3.0)
	t.tween_property(p, "modulate:a", 0.0, 0.5)
	t.tween_callback(p.queue_free)


func _on_gained(id: String) -> void:
	toast("+ УЛИКА   " + str(D.EVIDENCE[id][0]))
	world.play_sound("mark")


# ---------------------------------------------------------------- modal core

func close_modal() -> void:
	if modal:
		modal.queue_free()
		root.remove_child(modal)
		modal = null
	GameBus.station_busy = false


func _open_modal(width: float, edge: Color = AMBER, dim: float = 0.72, bottom: bool = false, closable: bool = true) -> VBoxContainer:
	close_modal()
	GameBus.station_busy = true
	modal_closable = closable
	modal = ColorRect.new()
	modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	(modal as ColorRect).color = Color(0.03, 0.05, 0.07, dim)
	root.add_child(modal)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _box(Color(0.07, 0.1, 0.14, 0.98), edge, 2, 24))
	card.set_anchors_preset(Control.PRESET_CENTER_BOTTOM if bottom else Control.PRESET_CENTER)
	card.offset_left = -width * 0.5
	card.offset_right = width * 0.5
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.grow_vertical = Control.GROW_DIRECTION_BEGIN if bottom else Control.GROW_DIRECTION_BOTH
	if bottom:
		card.offset_top = -22
		card.offset_bottom = -22
	modal.add_child(card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	card.add_child(col)
	modal.modulate.a = 0.0
	modal.create_tween().tween_property(modal, "modulate:a", 1.0, 0.15)
	return col


func _focus_first() -> void:
	if modal == null:
		return
	for b in modal.find_children("*", "Button", true, false):
		if not b.disabled:
			b.grab_focus.call_deferred()
			return


func _type(l: Label, per_char: float = 0.012) -> void:
	l.visible_ratio = 0.0
	l.create_tween().tween_property(l, "visible_ratio", 1.0, clampf(l.text.length() * per_char, 0.2, 2.2))


## Dialogue box with portrait. Returns the column where buttons go.
func _speech(who: String, text: String, face: int = 0, extra: String = "", typed: bool = true) -> VBoxContainer:
	var col := _open_modal(1060, AMBER, 0.45, true)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	col.add_child(row)
	var path := "res://assets/night/cast/%s_portrait.png" % who
	if ResourceLoader.exists(path):
		var atlas := AtlasTexture.new()
		atlas.atlas = load(path)
		atlas.region = Rect2(face * 64, 0, 64, 64)
		var pic := TextureRect.new()
		pic.texture = atlas
		pic.custom_minimum_size = Vector2(192, 192)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		pic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(pic)
	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 8)
	row.add_child(side)
	var p: Dictionary = D.PEOPLE.get(who, {"name": who, "role": ""})
	_label(side, "%s   ·   %s" % [p.name, p.role] if p.role != "" else str(p.name), 15, JADE)
	var body := _label(side, text, 20, PAPER)
	if typed:
		_type(body)
	if extra != "":
		_label(side, extra, 16, AMBER)
	var actions := VBoxContainer.new()
	actions.add_theme_constant_override("separation", 6)
	side.add_child(actions)
	return actions


func _stamp(word: String, tone: Color) -> void:
	var l := Label.new()
	l.text = word
	l.add_theme_font_size_override("font_size", 64)
	l.add_theme_color_override("font_color", tone)
	l.add_theme_color_override("font_outline_color", INK)
	l.add_theme_constant_override("outline_size", 16)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.set_anchors_preset(Control.PRESET_CENTER_TOP)
	l.grow_horizontal = Control.GROW_DIRECTION_BOTH
	l.offset_top = 120
	root.add_child(l)
	var flash := ColorRect.new()
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flash.color = Color(tone.r, tone.g, tone.b, 0.45)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(flash)
	flash.create_tween().tween_property(flash, "color:a", 0.0, 0.4)
	flash.create_tween().tween_callback(flash.queue_free).set_delay(0.45)
	l.pivot_offset = Vector2(l.get_minimum_size().x * 0.5, 40)
	l.scale = Vector2(2.2, 2.2)
	var t := l.create_tween()
	t.tween_property(l, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK)
	t.tween_interval(1.1)
	t.tween_property(l, "modulate:a", 0.0, 0.35)
	t.tween_callback(l.queue_free)
	_shake()


func _shake() -> void:
	var cam := world.player.get_node("Camera2D") as Camera2D
	var t := cam.create_tween()
	for off in [Vector2(6, -3), Vector2(-5, 4), Vector2(3, -2), Vector2(-2, 1), Vector2.ZERO]:
		t.tween_property(cam, "offset", off, 0.04)


# ---------------------------------------------------------------- routing

func _on_station(id: String) -> void:
	if id.begins_with("talk:"):
		open_talk(id.trim_prefix("talk:"))
	elif id.begins_with("spot:"):
		open_spot(id.trim_prefix("spot:"))
	elif id.begins_with("mark:"):
		open_dial(id.trim_prefix("mark:"))
	elif id == "desk":
		open_desk()
	elif id == "cls":
		open_cls()
	elif id == "past_goal":
		open_past_goal()
	elif id == "past_extra":
		open_past_extra()


# ---------------------------------------------------------------- present-day search

func open_spot(id: String) -> void:
	var d: Dictionary = D.SPOTS[id]
	var need := str(d.get("need", ""))
	var col := _open_modal(760, AMBER, 0.55)
	_label(col, str(d.label).to_upper(), 15, JADE)
	if need != "" and not state.has(need):
		_label(col, str(d.get("closed", "Пока здесь нечего искать.")), 22)
	else:
		_type(_label(col, str(d.text), 22))
		for ev in d.give:
			state.give(str(ev))
			var item: Array = D.EVIDENCE[ev]
			var card := PanelContainer.new()
			card.add_theme_stylebox_override("panel", _box(Color("#16222a"), Color("#5d6f66"), 1, 14))
			col.add_child(card)
			var inner := VBoxContainer.new()
			card.add_child(inner)
			_label(inner, str(item[0]), 19, AMBER)
			_label(inner, str(item[1]), 17)
	_button(col, "ok", "Дальше", close_modal)
	_focus_first()


# ---------------------------------------------------------------- people

func open_talk(who: String) -> void:
	if who == "clara" and state.has("solved"):
		open_final()
		return
	var t: Dictionary = D.TALK[who]
	var done := state.broke(who)
	var actions := _speech(who, str(t.after) if done else str(t.hello), 2 if done else 0)
	if not done:
		_button(actions, "press_lie", "Поймать на лжи — предъявить улику", func() -> void: open_statements(who))
	_button(actions, "leave", "Уйти", close_modal)
	_focus_first()


func open_statements(who: String) -> void:
	var t: Dictionary = D.TALK[who]
	var actions := _speech(who, "Какая фраза — ложь?", 1, "", false)
	for i in t.statements.size():
		_button(actions, "st%d" % i, "«%s»" % t.statements[i], func() -> void: open_evidence(who, i))
	_button(actions, "leave", "Назад", func() -> void: open_talk(who))
	_focus_first()


func _evidence_grid(parent: Control, action: Callable) -> void:
	var list := state.evidence_list()
	var many := list.size() > 10
	var grid := GridContainer.new()
	grid.columns = 3 if many else 2
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	parent.add_child(grid)
	## What the highlighted piece actually shows, before it is thrown on the table.
	var info := _label(parent, "Наведи на улику — здесь появится, что в ней видно.", 15, JADE)
	info.name = "ev_info"
	info.custom_minimum_size = Vector2(0, 46)
	for ev in list:
		var item: Array = D.EVIDENCE[ev]
		var b := _button(grid, "ev_" + str(ev), str(item[0]), func() -> void: action.call(str(ev)), 14 if many else 15)
		b.custom_minimum_size = Vector2(256 if many else 380, 36)
		var describe := func() -> void:
			info.text = _sym(str(item[1]))
			info.add_theme_color_override("font_color", PAPER)
		b.mouse_entered.connect(describe)
		b.focus_entered.connect(describe)


func open_evidence(who: String, statement: int) -> void:
	var t: Dictionary = D.TALK[who]
	var actions := _speech(who, "«%s»" % t.statements[statement], 1, "Какая улика это опровергает?", false)
	_evidence_grid(actions, func(ev: String) -> void: _present(who, statement, ev))
	_button(actions, "leave", "Назад", func() -> void: open_statements(who))
	_focus_first()


func _present(who: String, statement: int, ev: String) -> void:
	var t: Dictionary = D.TALK[who]
	if state.present(who, statement, ev):
		var actions := _speech(who, str(t.reply), 2)
		_button(actions, "ok", "Записать", close_modal)
		_stamp("ПРОТИВОРЕЧИЕ", RED)
		world.play_sound("stitch")
	else:
		var actions := _speech(who, str(t.wrong), 0)
		_button(actions, "again", "Попробовать иначе", func() -> void: open_statements(who))
		_button(actions, "leave", "Уйти", close_modal)
		world.play_sound("reject")
		_shake()
	_focus_first()


func open_final() -> void:
	if state.final_step >= D.FINAL.size():
		var done := _speech("clara", "«Сорок секунд. Из-за сорока секунд…» Клара больше не поправляет манжету.", 2,
			"На твоём запястье щёлкают часы. Доступен последний перенос: архив, 22:10.")
		_button(done, "to_dial", "Вернуться и спасти Веру — открыть часы", func() -> void: open_dial())
		_button(done, "to_cls", "Оставить как есть — подать дело на посту CLS", close_modal)
		_focus_first()
		return
	var layer_def: Dictionary = D.FINAL[state.final_step]
	var pips := "◆ ".repeat(D.FINAL.size() - state.final_step) + "◇ ".repeat(state.final_step)
	var actions := _speech("clara", str(layer_def.say), 0, "ЗАЩИТА КЛАРЫ   " + pips)
	_evidence_grid(actions, _final_present)
	_button(actions, "leave", "Отступить", close_modal)
	_focus_first()


func _final_present(ev: String) -> void:
	var step := state.final_step
	if state.final_present(ev):
		var actions := _speech("clara", str(D.FINAL[step].reply), 2)
		_button(actions, "ok", "Дальше", open_final)
		_stamp("СЛОМАНО %d / 3" % (step + 1), RED)
		world.play_sound("stitch")
	else:
		var actions := _speech("clara", "«И это всё, что у тебя есть?»", 1)
		_button(actions, "ok", "Другая улика", open_final)
		world.play_sound("reject")
		_shake()
	_focus_first()


# ---------------------------------------------------------------- cipher

func open_desk() -> void:
	if not state.has("note") or state.has("decoded"):
		var col := _open_modal(760)
		_label(col, "ТВОЙ СТОЛ", 15, JADE)
		if state.has("decoded"):
			_label(col, State.PLAIN, 24, AMBER)
		else:
			_label(col, "Бланк отчёта. Фамилия «Вейн» уже впечатана машиной. Подписи нет — пока.", 22)
		_button(col, "ok", "Встать", close_modal)
		_focus_first()
		return
	var col := _open_modal(940, VIOLET)
	_label(col, "ДЕШИФРОВКА · ЗАПИСКА ВЕРЫ САНД", 15, JADE)
	_label(col, State.ciphertext(), 24, Color("#8fa39c"))
	_label(col, "Карандашом внизу: «Сдвиг — минута, когда я взяла чай».", 17, AMBER)
	var live := _label(col, "", 30, PAPER)
	live.custom_minimum_size = Vector2(890, 96)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	col.add_child(row)
	var minus := _button(row, "shift_minus", "◄", func() -> void: pass, 24)
	var num := _label(row, "", 30, AMBER, false)
	num.custom_minimum_size = Vector2(200, 0)
	num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var plus := _button(row, "shift_plus", "►", func() -> void: pass, 24)
	var status := _label(col, "", 17, RED)
	var update := func() -> void:
		num.text = "СДВИГ  %d" % shift_value
		live.text = State.cipher(State.ciphertext(), -shift_value)
		live.add_theme_color_override("font_color", AMBER if shift_value == State.SHIFT else PAPER)
	minus.pressed.connect(func() -> void:
		shift_value = posmod(shift_value - 1, State.ALPHABET.length())
		world.play_sound("step")
		update.call())
	plus.pressed.connect(func() -> void:
		shift_value = posmod(shift_value + 1, State.ALPHABET.length())
		world.play_sound("step")
		update.call())
	update.call()
	_button(col, "accept", "Принять расшифровку", func() -> void:
		if state.try_decode(shift_value):
			close_modal()
			_stamp("РАСШИФРОВАНО", AMBER)
			world.play_sound("pass")
		else:
			status.text = "Это ещё не её слова." if state.has("receipt") else "Ты пока не знаешь, когда она брала чай. Проверь кассу столовой."
			world.play_sound("reject"))
	_button(col, "ok", "Отложить", close_modal)
	_focus_first()


# ---------------------------------------------------------------- CLS and board

func open_cls() -> void:
	state.give("cls")
	var col := _open_modal(820, RED)
	_label(col, "CLS-7 · СИСТЕМА СХОДИМОСТИ", 15, JADE)
	_label(col, "ЭЛЛИОТ ВЕЙН — 97 %", 36, RED)
	_label(col, "«Бейдж Вейна: 22:17. Свидетель Орт видела, как он вошёл». Отчёт составлен из твоих оборотов.", 18)
	if state.has("solved"):
		if state.final_step >= D.FINAL.size():
			_button(col, "file", "Подать дело: убийца — Клара Орт", func() -> void:
				state.end_with("filed")
				ending())
			_button(col, "to_dial", "Сначала — часы: архив, 22:10", func() -> void: open_dial())
		else:
			_label(col, "Версия сошлась. Теперь пусть Клара скажет это сама — она в допросной.", 18, AMBER)
	elif state.board_ready():
		_button(col, "board", "Собрать свою версию на доске", open_board)
	else:
		var b := _button(col, "board", "Доска дела: не хватает улик — %d" % state.missing_for_board(), func() -> void: pass)
		b.disabled = true
	_button(col, "sign", "Подписать вывод машины (Эллиот)", _confirm_sign, 16)
	_button(col, "ok", "Отойти", close_modal)
	_focus_first()


func _confirm_sign() -> void:
	var col := _open_modal(700, RED)
	_label(col, "Подписать 97 %?", 30, RED)
	_label(col, "Это конец расследования. Исправить будет нельзя.", 19)
	_button(col, "sign_yes", "Подписать", func() -> void:
		state.end_with("machine")
		ending())
	_button(col, "ok", "Нет. Я ещё не закончил", close_modal).grab_focus.call_deferred()


func open_board() -> void:
	var col := _open_modal(1180, AMBER, 0.86)
	_label(col, "ДОСКА ДЕЛА · соберите, что произошло на самом деле", 22, AMBER)
	for i in D.BOARD.size():
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		col.add_child(row)
		var q := _label(row, str(D.BOARD[i][0]), 17, JADE, false)
		q.custom_minimum_size = Vector2(150, 0)
		var group := ButtonGroup.new()
		for k in D.BOARD[i][1].size():
			var b := _button(row, "pick_%d_%d" % [i, k], str(D.BOARD[i][1][k]), func() -> void: pass, 15)
			b.toggle_mode = true
			b.button_group = group
			b.button_pressed = picks[i] == k
			b.pressed.connect(func() -> void: picks[i] = k)
	var status := _label(col, "Все пять звеньев должны держаться одновременно.", 17, PAPER)
	_button(col, "submit", "Проверить версию", func() -> void:
		if picks.has(-1):
			status.text = "Заполни все пять строк."
			return
		var wrong := state.submit_board(picks)
		if wrong == 0:
			var actions := _speech("analyst",
				"21:50 — куртка с бейджем в шкафчике. 22:11 — удар прессом. 22:13 — стрелки на её часах переведены. 22:17 — чужой бейдж у двери.\n\nКлара Орт.", 1)
			_button(actions, "ok", "Идти к ней", close_modal)
			_stamp("ВЕРСИЯ СОШЛАСЬ", AMBER)
			world.play_sound("pass")
			_focus_first()
		else:
			status.text = "Не держатся звеньев: %d. Перечитай дело (Tab)." % wrong
			status.add_theme_color_override("font_color", RED)
			world.play_sound("reject")
			_shake())
	_button(col, "ok", "Отложить", close_modal)
	_focus_first()


# ---------------------------------------------------------------- notebook

func open_notebook() -> void:
	var col := _open_modal(900, JADE, 0.82)
	var list := state.evidence_list()
	_label(col, "ДЕЛО В. САНД   ·   улик: %d" % list.size(), 24, AMBER)
	_label(col, "▸ " + str(state.objective().text), 17, JADE)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(850, 450)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	var inner := VBoxContainer.new()
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inner.add_theme_constant_override("separation", 8)
	scroll.add_child(inner)
	if list.is_empty():
		_label(inner, "Пока пусто. Начни с тела.", 18)
	for ev in list:
		var item: Array = D.EVIDENCE[ev]
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _box(Color("#16222a"), Color("#3d5058"), 1, 12))
		inner.add_child(card)
		var v := VBoxContainer.new()
		card.add_child(v)
		_label(v, "%s   ·   %s" % [item[0], item[2]], 17, AMBER)
		_label(v, str(item[1]), 16)
	_button(col, "ok", "Закрыть · Tab", close_modal)
	_focus_first()


# ---------------------------------------------------------------- watch and past

func open_dial(from_room: String = "") -> void:
	if state.past != "" or cine:
		return
	close_modal()
	modal_closable = true
	GameBus.station_busy = true
	var dial := Dial.new()
	dial.attempt_fn = state.attempt
	var help: Dictionary = state.jump_guide()
	dial.guide = help if not help.is_empty() else {"none": str(state.objective().text)}
	modal = dial
	root.add_child(dial)
	dial.closed.connect(func() -> void:
		modal = null
		GameBus.station_busy = false)
	dial.jumped.connect(func() -> void:
		modal = null
		world.enter_past())
	world.play_sound("recorder")
	if from_room != "":
		var c: Array = State.COORDS[from_room]
		toast("Метка под ногами: %d · %d · %d" % [c[0], c[1], c[2]], JADE)


func on_past(entering: bool) -> void:
	past_filter.visible = entering
	past_panel.visible = entering
	_refresh_hud()
	if entering:
		var j: Dictionary = D.JUMPS[state.past]
		_stamp(str(j.title), VIOLET)
		if float(j.limit) > 0.0:
			toast("Жёлтый конус — взгляд. Мебель закрывает.  R — вернуться", JADE)
		if D.EXTRAS.has(state.past) and not state.has(str(D.EXTRAS[state.past].id)):
			toast("Бледный блик на полу — находка, мимо которой легко пройти", VIOLET)


func seen_flash() -> void:
	_stamp("ТЕБЯ УВИДЕЛИ", RED)
	toast("Время выплюнуло тебя к началу минуты.", RED)


func open_past_extra() -> void:
	if state.past == "" or not D.EXTRAS.has(state.past):
		close_modal()
		return
	var x: Dictionary = D.EXTRAS[state.past]
	var col := _open_modal(760, VIOLET, 0.6)
	_label(col, str(x.label).to_upper(), 15, VIOLET)
	_type(_label(col, str(x.text), 22), 0.012)
	world.drop_extra()
	state.give(str(x.id))
	_button(col, "remember", "Запомнить", close_modal)
	_focus_first()


func open_past_goal() -> void:
	var id := state.past
	if id == "":
		close_modal()
		return
	var col := _open_modal(780, VIOLET, 0.6, false, false)
	_label(col, str(D.JUMPS[id].title), 15, VIOLET)
	_type(_label(col, str(PAST_TEXT[id]), 22), 0.016)
	_button(col, "remember", "Запомнить" if id != "j4" else "…", func() -> void:
		close_modal()
		world.leave_past(true))
	_focus_first()


# ---------------------------------------------------------------- cinematics

func prologue() -> void:
	_cinematic(D.PROLOGUE.duplicate(), func() -> void: pass)


func resume() -> void:
	state.seen_act = 0


func _act_card(n: int) -> void:
	var a: Array = D.ACTS[n]
	_cinematic([["АКТ %s" % a[0], str(a[1]), str(a[2])]], func() -> void: pass)
	world.play_sound("buzzer")


func _cinematic(lines: Array, done: Callable) -> void:
	close_modal()
	GameBus.station_busy = true
	cine = ColorRect.new()
	cine.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	(cine as ColorRect).color = Color(0.015, 0.025, 0.035, 0.97)
	root.add_child(cine)
	cine_lines = lines
	cine_done = done
	cine.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			advance())
	advance()


func advance() -> void:
	if cine == null:
		return
	if cine_tween and cine_tween.is_running() and cine_label and cine_label.visible_ratio < 1.0:
		cine_tween.kill()
		cine_label.visible_ratio = 1.0
		return
	if cine_lines.is_empty():
		_end_cinematic()
		return
	for c in cine.get_children():
		cine.remove_child(c)
		c.queue_free()
	var line: Variant = cine_lines.pop_front()
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.add_theme_constant_override("separation", 14)
	cine.add_child(col)
	if line is Array:
		_centered(col, str(line[0]), 40, JADE)
		cine_label = _centered(col, str(line[1]), 88, AMBER)
		_centered(col, str(line[2]), 22, PAPER)
		col.modulate.a = 0.0
		col.create_tween().tween_property(col, "modulate:a", 1.0, 0.5)
		cine_tween = null
	else:
		cine_label = _centered(col, str(line), 32, PAPER)
		cine_label.visible_ratio = 0.0
		cine_tween = cine_label.create_tween()
		cine_tween.tween_property(cine_label, "visible_ratio", 1.0, clampf(str(line).length() * 0.028, 0.3, 2.4))
	var foot := _label(cine, "E / клик — дальше      Esc — пропустить", 14, Color(0.7, 0.75, 0.72, 0.7), false)
	foot.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	foot.grow_horizontal = Control.GROW_DIRECTION_BOTH
	foot.offset_top = -46
	world.play_sound("recorder")


func _centered(parent: Control, text: String, size_px: int, tone: Color) -> Label:
	var l := _label(parent, text, size_px, tone, false)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _end_cinematic() -> void:
	if cine == null:
		return
	var gone := cine
	cine = null
	gone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t := gone.create_tween()
	t.tween_property(gone, "modulate:a", 0.0, 0.3)
	t.tween_callback(gone.queue_free)
	GameBus.station_busy = false
	if cine_done.is_valid():
		cine_done.call()


func ending() -> void:
	var id := state.ending
	if id == "":
		return
	close_modal()
	var e: Array = D.ENDINGS[id]
	var col := _open_modal(900, RED if id == "machine" else AMBER, 0.97, false, false)
	_label(col, "КОНЦОВКА %d из 3" % ({"machine": 1, "filed": 2, "saved": 3}[id]), 15, JADE)
	_label(col, str(e[0]), 38, RED if id == "machine" else AMBER)
	_type(_label(col, str(e[1]), 20), 0.02)
	if id != "machine":
		var extra := "Оуэн сам принёс объяснительную про перекур." if state.has("owen_saw") else "Оуэн так и не признался, где был в 22:13. Есть что искать."
		_label(col, extra, 17, JADE)
		var hidden := 0
		for clue in D.HIDDEN:
			if state.has(str(clue)):
				hidden += 1
		_label(col, "Скрытые следы: %d из %d" % [hidden, D.HIDDEN.size()], 17, VIOLET)
		_label(col, "Ранг следователя: %s    ·    ошибок: %d    ·    замечен в прошлом: %d" % [state.rank(), state.mistakes, state.caught], 18, PAPER)
	_label(col, "CASE / SHIFT · Жертва — Свидетель — Дешифровка — Алиби", 14, Color(0.7, 0.75, 0.72, 0.7))
	_button(col, "again", "Играть заново", func() -> void:
		get_tree().root.set_meta("case_continue", false)
		get_tree().change_scene_to_file(CASE_SCENE))
	_button(col, "title", "В главное меню", func() -> void: get_tree().change_scene_to_file(TITLE))
	world.play_sound("reject" if id == "machine" else "pass")
	_focus_first()


# ---------------------------------------------------------------- pause

func open_pause() -> void:
	var col := _open_modal(560, JADE, 0.82)
	_label(col, "ПАУЗА", 26, AMBER)
	_button(col, "ok", "Продолжить", close_modal)
	_button(col, "settings", "Настройки", func() -> void:
		var s := _open_modal(560, JADE, 0.82)
		Chrome.settings_panel(s, open_pause)
		_focus_first())
	_button(col, "restart", "Начать дело заново", func() -> void:
		state.wipe()
		get_tree().root.set_meta("case_continue", false)
		get_tree().change_scene_to_file(CASE_SCENE))
	_button(col, "title", "В главное меню", func() -> void: get_tree().change_scene_to_file(TITLE))
	_button(col, "quit", "Выйти из игры", func() -> void: get_tree().quit())
	_focus_first()


# ---------------------------------------------------------------- loop

func _process(_delta: float) -> void:
	if state.past != "":
		var j: Dictionary = D.JUMPS[state.past]
		var left := ""
		if float(j.limit) > 0.0:
			left = "   ·   %d с" % maxi(0, ceili(world.past_left))
		past_label.text = "%s%s   ·   R — назад" % [j.title, left]
	elif modal == null and cine == null and state.ending == "" and state.act() > state.seen_act:
		state.seen_act = state.act()
		_act_card(state.seen_act)
	hud.visible = cine == null


func _input(event: InputEvent) -> void:
	if cine:
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode == KEY_ESCAPE:
				cine_lines.clear()
				_end_cinematic()
			elif event.physical_keycode == KEY_E or event.keycode in [KEY_SPACE, KEY_ENTER]:
				advance()
			get_viewport().set_input_as_handled()
		return
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if modal is Dial:
		return
	var key: Key = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
	match key:
		KEY_E:
			var focused := get_viewport().gui_get_focus_owner() as Button
			if modal == null or focused == null or not str(focused.name) in ["ok", "remember"]:
				return
			focused.pressed.emit()
		KEY_ESCAPE:
			if modal and modal_closable:
				close_modal()
			elif modal == null:
				open_pause()
		KEY_TAB, KEY_J:
			if modal == null and not GameBus.station_busy:
				open_notebook()
			elif modal and modal.find_child("ok", true, false):
				close_modal()
		KEY_T:
			if modal == null:
				open_dial()
		KEY_R:
			if modal == null and state.past != "":
				world.leave_past(false)
		_:
			return
	get_viewport().set_input_as_handled()
