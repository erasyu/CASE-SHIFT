extends VBoxContainer
## Place witness + note cards onto minute slots.

signal solved
signal failed(hint: String)

const PAPER := Color("#e6e5ce")
const JADE := Color("#a8cdc4")
const AMBER := Color("#f0bd80")
const SLOTS := ["2214", "2217", "2221"]
const LABELS := {"2214": "22:14", "2217": "22:17", "2221": "22:21"}

var _hand := ""
var _place := {"witness": "", "note": ""}
var _locked := false
var _status: Label
var _card_btns := {}
var _slot_btns := {}


func _ready() -> void:
	add_theme_constant_override("separation", 10)
	modulate.a = 0.0
	var tw := create_tween()
	## Container child: animate alpha only. Moving position overlapped the header.
	tw.tween_property(self, "modulate:a", 1.0, 0.2)
	_build()


func complete_alibi() -> void:
	_place = {"witness": "2217", "note": "2214"}
	_check(true)


func _wire_seed() -> int:
	var seed := int(FlagStore.get_flag("wire_seed", 0))
	if seed == 0:
		seed = int(Time.get_ticks_msec() % 9973) + 1
		FlagStore.set_flag("wire_seed", seed)
	return seed


func _build() -> void:
	var title := Label.new()
	title.text = "Клара — на 22:17. Записка о двери — на 22:14."
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", PAPER)
	add_child(title)
	var cards := HBoxContainer.new()
	cards.add_theme_constant_override("separation", 10)
	add_child(cards)
	for pair in [["witness", "Клара · приход"], ["note", "Записка · дверь"]]:
		var b := Button.new()
		b.text = str(pair[1])
		b.custom_minimum_size = Vector2(0, 48)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 16)
		b.pressed.connect(_take.bind(str(pair[0])))
		_card_btns[pair[0]] = b
		cards.add_child(b)
	var slots := HBoxContainer.new()
	slots.add_theme_constant_override("separation", 10)
	add_child(slots)
	var order: Array = SLOTS.duplicate()
	var rot := _wire_seed() % 3
	if rot > 0:
		var head: Array = order.slice(rot, order.size())
		head.append_array(order.slice(0, rot))
		order = head
	for id in order:
		var sid := str(id)
		var b := Button.new()
		b.text = str(LABELS[sid])
		b.custom_minimum_size = Vector2(0, 56)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 18)
		b.pressed.connect(_drop.bind(sid))
		_slot_btns[sid] = b
		slots.add_child(b)
	var check := Button.new()
	check.text = "Проверить"
	check.custom_minimum_size = Vector2(0, 48)
	check.add_theme_font_size_override("font_size", 18)
	check.pressed.connect(func(): _check(false))
	add_child(check)
	_status = Label.new()
	_status.add_theme_font_size_override("font_size", 16)
	_status.add_theme_color_override("font_color", AMBER)
	add_child(_status)
	_refresh()


func _take(card: String) -> void:
	if _locked:
		return
	_hand = card
	_status.text = "В руке: %s. Теперь минута." % ("свидетель" if card == "witness" else "записка")


func _drop(minute: String) -> void:
	if _locked:
		return
	if _hand == "":
		_status.text = "Сначала возьми карточку сверху."
		return
	_place[_hand] = minute
	_hand = ""
	_refresh()
	if str(_place.witness) != "" and str(_place.note) != "":
		_check(false)


func _refresh() -> void:
	for id in SLOTS:
		var w: bool = str(_place.get("witness", "")) == id
		var n: bool = str(_place.get("note", "")) == id
		var parts: PackedStringArray = [str(LABELS[id])]
		if w:
			parts.append("Свид.")
		if n:
			parts.append("Зап.")
		_slot_btns[id].text = " · ".join(parts)
	var w_id := str(_place.get("witness", ""))
	var n_id := str(_place.get("note", ""))
	if w_id == "" and n_id == "" and _hand == "":
		_status.text = "Возьми карточку сверху, потом минуту."
	elif w_id != "" and n_id != "":
		_status.text = ""
	elif w_id != "" or n_id != "":
		_status.text = "Ещё одну карточку."
	else:
		_status.text = "Возьми карточку сверху, потом минуту."


func _check(force: bool) -> void:
	if _locked:
		return
	if _place.witness == "" or _place.note == "":
		if not force:
			failed.emit("Положи обе карточки.")
			_status.text = "Положи обе карточки."
		return
	if _place.witness != "2217":
		failed.emit("Клара пришла в 22:17.")
		_status.text = "Клара пришла в 22:17."
		return
	if _place.note != "2214":
		failed.emit("Дверь открыли в 22:14.")
		_status.text = "Дверь открыли в 22:14."
		return
	_locked = true
	_status.text = "Дверь — 22:14. Эллиот вошёл в 22:17."
	solved.emit()
