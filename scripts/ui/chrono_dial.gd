extends ColorRect
## Chrono-Review wristwatch dial. Coordinates X · Y · Z + minute ЧЧ:ММ -> jump.
## The campaign decides (chrono_attempt); this node only collects input and plays the spin.

signal jumped
signal closed

const PAPER := Color("#e6e5ce")
const JADE := Color("#a8cdc4")
const AMBER := Color("#f0bd80")
const RED := Color("#d48370")
const VIOLET := Color("#b9a4ff")

var intro := false
## Optional rules owner: func(x, y, z, time) -> {ok, line, hint}. Default: NightCampaign.
var attempt_fn: Callable
## Optional help block: {place, clue, x, y, z, time}; {"none": text} when there is nowhere to go.
var guide: Dictionary = {}
var _x: LineEdit
var _y: LineEdit
var _z: LineEdit
var _t: LineEdit
var _status: Label
var _hint: Label
var _go: Button
var _card: PanelContainer
var _face: Control
var _busy := false


class Face extends Control:
	## Watch face: hands follow the typed minute, spin on a jump.
	var hour := 0.0
	var minute := 0.0
	var spin := 0.0
	var glow := 0.0

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.5 - 4.0
		draw_circle(c, r + 3.0, Color(0.94, 0.74, 0.5, 0.25 + glow * 0.5))
		draw_circle(c, r, Color("#121a22"))
		draw_arc(c, r, 0.0, TAU, 64, Color("#f0bd80"), 2.0, true)
		for i in 12:
			var a := TAU * float(i) / 12.0 - PI * 0.5
			var inner := r - (9.0 if i % 3 == 0 else 5.0)
			draw_line(c + Vector2(cos(a), sin(a)) * inner, c + Vector2(cos(a), sin(a)) * (r - 2.0), Color("#a8cdc4"), 2.0 if i % 3 == 0 else 1.0)
		var ma := TAU * (minute / 60.0) - PI * 0.5 - spin * 3.0
		var ha := TAU * ((fmod(hour, 12.0) + minute / 60.0) / 12.0) - PI * 0.5 - spin
		draw_line(c, c + Vector2(cos(ha), sin(ha)) * r * 0.5, Color("#e6e5ce"), 4.0, true)
		draw_line(c, c + Vector2(cos(ma), sin(ma)) * r * 0.78, Color("#f0bd80"), 2.0, true)
		draw_circle(c, 3.0, Color("#f0bd80"))


func _ready() -> void:
	name = "ChronoDial"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color(0.04, 0.03, 0.09, 0.9)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.18)
	_x.call_deferred("grab_focus")


func _build() -> void:
	_card = PanelContainer.new()
	_card.name = "Card"
	_card.set_anchors_preset(Control.PRESET_CENTER)
	_card.offset_left = -300
	_card.offset_right = 300
	_card.offset_top = 0
	_card.offset_bottom = 0
	_card.grow_vertical = Control.GROW_DIRECTION_BOTH
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.08, 0.13, 0.98)
	style.border_color = AMBER
	style.set_border_width_all(2)
	style.content_margin_left = 24
	style.content_margin_right = 24
	style.content_margin_top = 18
	style.content_margin_bottom = 18
	_card.add_theme_stylebox_override("panel", style)
	add_child(_card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	_card.add_child(col)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 18)
	col.add_child(top)
	_face = Face.new()
	_face.custom_minimum_size = Vector2(96, 96)
	top.add_child(_face)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_child(titles)
	titles.add_child(_label("CHRONO-REVIEW", 26, AMBER))
	var sub := "Место и минута преступления." if intro else "Три числа места. Минута ЧЧ:ММ."
	titles.add_child(_label(sub, 16, PAPER))
	if not guide.is_empty():
		_build_guide(col)
	col.add_child(_label("КООРДИНАТЫ  ·  метка на полу", 13, JADE))
	var coords := HBoxContainer.new()
	coords.add_theme_constant_override("separation", 8)
	col.add_child(coords)
	_x = _field("ChronoX", "X", 3, 92)
	_y = _field("ChronoY", "Y", 3, 92)
	_z = _field("ChronoZ", "Z", 3, 110)
	coords.add_child(_x)
	coords.add_child(_label("·", 28, JADE))
	coords.add_child(_y)
	coords.add_child(_label("·", 28, JADE))
	coords.add_child(_z)
	col.add_child(_label("МИНУТА", 13, JADE))
	_t = _field("ChronoTime", "ЧЧ:ММ", 5, 150)
	_t.text_changed.connect(func(_s: String) -> void: _sync_face())
	col.add_child(_t)
	_status = _label("", 17, RED)
	_status.name = "ChronoStatus"
	col.add_child(_status)
	_hint = _label("Подсказка: дешифровка назвала дверь, алиби — минуту." if intro else "", 14, JADE)
	_hint.name = "ChronoHint"
	col.add_child(_hint)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	col.add_child(row)
	_go = Button.new()
	_go.name = "ChronoGo"
	_go.text = "Перенести"
	_go.custom_minimum_size = Vector2(0, 50)
	_go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_go.add_theme_font_size_override("font_size", 20)
	_go.pressed.connect(submit)
	row.add_child(_go)
	var shut := Button.new()
	shut.name = "ChronoClose"
	shut.text = "Позже · Esc"
	shut.custom_minimum_size = Vector2(150, 50)
	shut.add_theme_font_size_override("font_size", 16)
	shut.pressed.connect(close)
	row.add_child(shut)


func _build_guide(col: VBoxContainer) -> void:
	var box := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.16, 0.13, 0.28, 0.9)
	style.border_color = VIOLET
	style.set_border_width_all(1)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 8
	style.content_margin_bottom = 10
	box.add_theme_stylebox_override("panel", style)
	col.add_child(box)
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 4)
	box.add_child(inner)
	if guide.has("none"):
		inner.add_child(_label("Часам пока некуда вести.", 17, AMBER))
		inner.add_child(_label("Сначала: " + str(guide.none), 15, PAPER))
		return
	inner.add_child(_label("КУДА:  %s  ·  %d · %d · %d" % [guide.place, guide.x, guide.y, guide.z], 17, AMBER))
	var when := _label("КОГДА:  " + str(guide.clue), 16, PAPER)
	inner.add_child(when)
	var reveal := Button.new()
	reveal.name = "ChronoReveal"
	reveal.text = "Не понимаю — подставить ответ"
	reveal.custom_minimum_size = Vector2(0, 34)
	reveal.add_theme_font_size_override("font_size", 15)
	reveal.pressed.connect(func() -> void:
		fill(str(guide.x), str(guide.y), str(guide.z), str(guide.time))
		when.text = "КОГДА:  %s. Теперь нажми «Перенести»." % guide.time
		reveal.disabled = true
		_go.grab_focus())
	inner.add_child(reveal)


func _label(text: String, size_px: int, tone: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", tone)
	return l


func _field(id: String, hint: String, max_len: int, width: float) -> LineEdit:
	var e := LineEdit.new()
	e.name = id
	e.placeholder_text = hint
	e.max_length = max_len
	e.custom_minimum_size = Vector2(width, 48)
	e.alignment = HORIZONTAL_ALIGNMENT_CENTER
	e.add_theme_font_size_override("font_size", 26)
	e.add_theme_color_override("font_color", AMBER)
	e.add_theme_color_override("font_placeholder_color", Color(0.65, 0.7, 0.68, 0.45))
	var box := StyleBoxFlat.new()
	box.bg_color = Color("#0d1319")
	box.border_color = Color("#45595d")
	box.set_border_width_all(1)
	e.add_theme_stylebox_override("normal", box)
	var focus := box.duplicate()
	focus.border_color = AMBER
	focus.set_border_width_all(2)
	e.add_theme_stylebox_override("focus", focus)
	e.text_submitted.connect(func(_s: String) -> void: submit())
	return e


func fill(x: String, y: String, z: String, t: String) -> void:
	## QA / agent hook: type the four fields at once.
	_x.text = x
	_y.text = y
	_z.text = z
	_t.text = t
	_sync_face()


func _sync_face() -> void:
	var camp := get_node_or_null("/root/NightCampaign")
	var when := str(camp.call("parse_chrono_time", _t.text)) if camp else ""
	if when == "":
		return
	var parts := when.split(":")
	(_face as Face).hour = float(parts[0])
	(_face as Face).minute = float(parts[1])
	_face.queue_redraw()


func submit() -> void:
	if _busy:
		return
	var camp := get_node_or_null("/root/NightCampaign")
	if not attempt_fn.is_valid() and (camp == null or not camp.has_method("chrono_attempt")):
		return
	var digits := func(e: LineEdit) -> int:
		var only := ""
		for ch in e.text:
			if ch >= "0" and ch <= "9":
				only += ch
		return int(only) if only != "" else -1
	var judge := attempt_fn if attempt_fn.is_valid() else Callable(camp, "chrono_attempt")
	var res: Dictionary = judge.call(digits.call(_x), digits.call(_y), digits.call(_z), _t.text)
	if bool(res.get("ok", false)):
		_jump_fx()
		return
	_status.text = str(res.get("line", "Мимо."))
	var hint := str(res.get("hint", ""))
	if hint != "":
		_hint.text = hint
	_wing_sfx("reject")
	var shake := create_tween()
	var base := _card.position.x
	for dx in [10.0, -8.0, 6.0, -3.0, 0.0]:
		shake.tween_property(_card, "position:x", base + dx, 0.04)


func _jump_fx() -> void:
	_busy = true
	_status.add_theme_color_override("font_color", VIOLET)
	_status.text = "Перенос…"
	_go.disabled = true
	_wing_sfx("stitch")
	var face := _face as Face
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_method(func(v: float) -> void:
		face.spin = v
		face.glow = clampf(v / 6.0, 0.0, 1.0)
		face.queue_redraw(), 0.0, TAU * 2.0, 0.9).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "color", Color(0.86, 0.78, 1.0, 1.0), 0.9).set_ease(Tween.EASE_IN)
	tw.chain().tween_property(self, "modulate:a", 0.0, 0.45)
	tw.chain().tween_callback(func() -> void:
		jumped.emit()
		queue_free())


func close() -> void:
	if _busy:
		return
	closed.emit()
	queue_free()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close()


func _wing_sfx(id: String) -> void:
	var wing := get_tree().get_first_node_in_group("wing_b")
	if wing and wing.has_method("play_sound"):
		wing.call("play_sound", id)
