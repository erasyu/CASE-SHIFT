extends VBoxContainer
## Wire three symbols to their meanings (click left, then right).

signal solved
signal failed(hint: String)

const PAPER := Color("#e6e5ce")
const JADE := Color("#a8cdc4")
const AMBER := Color("#f0bd80")

const LEFT := [
	{"id": "two", "label": "2"},
	{"id": "star", "label": "★"},
	{"id": "cross", "label": "✕"},
]
const RIGHT := [
	{"id": "door", "label": "вторая дверь"},
	{"id": "open", "label": "её открыли"},
	{"id": "not_e", "label": "не Эллиот"},
]
const KEY := {"two": "door", "star": "open", "cross": "not_e"}

var _pick := ""
var _links := {}
var _locked := false
var _left_btns := {}
var _right_btns := {}
var _status: Label


func _ready() -> void:
	add_theme_constant_override("separation", 10)
	modulate.a = 0.0
	var tw := create_tween()
	## Container child: animate alpha only. Moving position overlapped the header.
	tw.tween_property(self, "modulate:a", 1.0, 0.2)
	_build()


func complete_wires() -> void:
	_links = KEY.duplicate()
	_win()


func _build() -> void:
	var title := Label.new()
	title.text = "Сначала нажми знак слева, потом его смысл справа."
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", PAPER)
	add_child(title)
	var key := Label.new()
	key.text = "Ключ на бумаге:  2 = дверь   ★ = открыли   ✕ = не Эллиот"
	key.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	key.add_theme_font_size_override("font_size", 16)
	key.add_theme_color_override("font_color", JADE)
	add_child(key)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(row)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 8)
	row.add_child(left)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 8)
	row.add_child(right)
	for item in LEFT:
		var b := _make_btn(str(item.id), str(item.label), true)
		_left_btns[item.id] = b
		left.add_child(b)
	for item in _right_order():
		var b := _make_btn(str(item.id), str(item.label), false)
		_right_btns[item.id] = b
		right.add_child(b)
	_status = Label.new()
	_status.add_theme_font_size_override("font_size", 16)
	_status.add_theme_color_override("font_color", AMBER)
	add_child(_status)


func _right_order() -> Array:
	var order: Array = RIGHT.duplicate()
	var seed := int(FlagStore.get_flag("wire_seed", 0))
	if seed == 0:
		seed = int(Time.get_ticks_msec() % 9973) + 1
		FlagStore.set_flag("wire_seed", seed)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	for i in range(order.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap = order[i]
		order[i] = order[j]
		order[j] = swap
	return order


func _make_btn(id: String, text: String, is_left: bool) -> Button:
	var b := Button.new()
	b.name = id
	b.text = text
	b.custom_minimum_size = Vector2(0, 48)
	b.add_theme_font_size_override("font_size", 20 if is_left else 16)
	b.pressed.connect(_tap.bind(id, is_left))
	return b


func _tap(id: String, is_left: bool) -> void:
	if _locked:
		return
	if is_left:
		_pick = id
		_status.text = "Знак выбран. Теперь смысл справа."
		return
	if _pick == "":
		_status.text = "Сначала выбери знак слева."
		return
	if KEY.get(_pick, "") != id:
		var pair_hint := {"two": "2 — это вторая дверь.", "star": "Звезда — её открыли.", "cross": "Крест — не Эллиот."}
		var hint := str(pair_hint.get(_pick, "Не та пара."))
		failed.emit(hint)
		_status.text = hint
		_pick = ""
		return
	_links[_pick] = id
	if _left_btns.has(_pick):
		_left_btns[_pick].disabled = true
	if _right_btns.has(id):
		_right_btns[id].disabled = true
	_pick = ""
	_status.text = "Соединено %d / 3" % _links.size()
	if _links.size() >= 3:
		_win()


func _win() -> void:
	if _locked:
		return
	_locked = true
	_status.text = "Вторую дверь архива в 22:14 открыл не Эллиот."
	solved.emit()
