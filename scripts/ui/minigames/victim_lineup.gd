extends VBoxContainer
## Among Us-style identify: click the victim portrait.

signal solved(who: String)

const PAPER := Color("#e6e5ce")
const JADE := Color("#a8cdc4")
const AMBER := Color("#f0bd80")

var _locked := false
var _status: Label


func _ready() -> void:
	add_theme_constant_override("separation", 10)
	modulate.a = 0.0
	var tw := create_tween()
	## Container child: animate alpha only. Moving position overlapped the header.
	tw.tween_property(self, "modulate:a", 1.0, 0.2)
	_build()


func complete_elliot() -> void:
	_pick("elliot")


func _wire_seed() -> int:
	var seed := int(FlagStore.get_flag("wire_seed", 0))
	if seed == 0:
		seed = int(Time.get_ticks_msec() % 9973) + 1
		FlagStore.set_flag("wire_seed", seed)
	return seed


func _build() -> void:
	var title := Label.new()
	title.text = "Кого уже вписали виновным? Нажми на лицо."
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", PAPER)
	add_child(title)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	add_child(row)
	var order: Array = ["elliot", "mara", "nobody"]
	var rot := _wire_seed() % order.size()
	if rot > 0:
		var head: Array = order.slice(rot, order.size())
		head.append_array(order.slice(0, rot))
		order = head
	for who in order:
		row.add_child(_card(str(who)))
	_status = Label.new()
	_status.text = ""
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.add_theme_font_size_override("font_size", 16)
	_status.add_theme_color_override("font_color", AMBER)
	add_child(_status)


func _card(who: String) -> Button:
	var names := {"elliot": "Эллиот", "mara": "Мара", "nobody": "Никто"}
	var b := Button.new()
	b.name = "pick_" + who
	b.custom_minimum_size = Vector2(140, 160)
	b.clip_contents = true
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#263640")
	style.border_color = Color("#45595d")
	style.set_border_width_all(1)
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	b.add_theme_stylebox_override("normal", style)
	var hover := style.duplicate()
	hover.border_color = AMBER
	b.add_theme_stylebox_override("hover", hover)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 6)
	b.add_child(col)
	var face := TextureRect.new()
	face.custom_minimum_size = Vector2(96, 96)
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var path := "res://assets/night/cast/%s_portrait.png" % who
	var region := Rect2(0, 0, 64, 64)
	if not ResourceLoader.exists(path):
		# No portrait sheet for Mara: front idle frame of her wing sprite.
		path = "res://assets/night/world/%s_idle.png" % who
		region = Rect2(0, 0, 24, 32)
	if ResourceLoader.exists(path):
		var atlas := AtlasTexture.new()
		atlas.atlas = load(path)
		atlas.region = region
		face.texture = atlas
		col.add_child(face)
	else:
		var blank := Label.new()
		blank.text = "?"
		blank.custom_minimum_size = Vector2(96, 96)
		blank.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		blank.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		blank.add_theme_font_size_override("font_size", 56)
		blank.add_theme_color_override("font_color", Color(0.65, 0.72, 0.7, 0.6))
		blank.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(blank)
	var lab := Label.new()
	lab.text = str(names.get(who, who))
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab.add_theme_font_size_override("font_size", 16)
	lab.add_theme_color_override("font_color", PAPER)
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(lab)
	b.pressed.connect(_pick.bind(who))
	b.mouse_entered.connect(func():
		var t := create_tween()
		t.tween_property(b, "scale", Vector2(1.02, 1.02), 0.08)
		b.pivot_offset = b.size * 0.5)
	b.mouse_exited.connect(func():
		var t := create_tween()
		t.tween_property(b, "scale", Vector2.ONE, 0.08))
	return b


func _pick(who: String) -> void:
	if _locked:
		return
	_locked = true
	if who == "elliot":
		_status.add_theme_color_override("font_color", JADE)
		_status.text = "Верно."
		_status.modulate.a = 1.0
		var tw := create_tween()
		tw.tween_interval(0.25)
		tw.tween_callback(func(): solved.emit(who))
	else:
		_status.add_theme_color_override("font_color", AMBER)
		_status.text = "Система всё равно укажет на Эллиота."
		_status.modulate.a = 1.0
		var tw := create_tween()
		tw.tween_interval(0.25)
		tw.tween_callback(func(): solved.emit(who))
