extends RefCounted
## Shared paper-protocol chrome for title / pause / settings.

const INK := Color("#18212b")
const PAPER := Color("#e6e5ce")
const JADE := Color("#a8cdc4")
const AMBER := Color("#f0bd80")
const PANEL := Color("#1a2830")
const EDGE := Color("#45595d")


static func box(fill: Color, edge: Color, pad: float = 10.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = edge
	s.set_border_width_all(1)
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = pad * 0.6
	s.content_margin_bottom = pad * 0.6
	return s


static func apply_theme(root: Control) -> void:
	var typeface := SystemFont.new()
	typeface.font_names = PackedStringArray(["Segoe UI", "Noto Sans", "Arial"])
	typeface.oversampling = 3.0
	var theme := Theme.new()
	theme.default_font = typeface
	root.theme = theme
	root.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


static func label(text: String, size_px: int, color: Color, parent: Control) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", color)
	parent.add_child(l)
	return l


static func button(text: String, action: Callable, parent: Control) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(0, 48)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_stylebox_override("normal", box(Color("#263640"), EDGE))
	b.add_theme_stylebox_override("hover", box(Color("#3a5158"), JADE))
	b.add_theme_stylebox_override("pressed", box(Color("#40565a"), AMBER))
	var focus := box(Color.TRANSPARENT, AMBER)
	focus.set_border_width_all(2)
	b.add_theme_stylebox_override("focus", focus)
	b.add_theme_color_override("font_color", PAPER)
	b.pressed.connect(action)
	parent.add_child(b)
	return b


static func settings_panel(parent: Control, on_back: Callable) -> VBoxContainer:
	var store: Node = Engine.get_main_loop().root.get_node("/root/SettingsStore")
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	parent.add_child(col)
	label("НАСТРОЙКИ", 22, PAPER, col)
	label("Громкость и экран. Значения пишутся на диск при «Сохранить».", 15, JADE, col)
	_slider(col, "Общая", store.master, func(v): store.set_master(v))
	_slider(col, "Музыка", store.music, func(v): store.set_music(v))
	_slider(col, "Эффекты", store.sfx, func(v): store.set_sfx(v))
	var fs := CheckButton.new()
	fs.text = "Полный экран"
	fs.button_pressed = store.fullscreen
	fs.add_theme_color_override("font_color", PAPER)
	fs.toggled.connect(func(on): store.set_fullscreen(on))
	col.add_child(fs)
	button("Сохранить настройки", func(): store.commit(), col)
	button("Назад", on_back, col)
	return col


static func _slider(parent: Control, title: String, value: float, setter: Callable) -> void:
	label(title, 15, JADE, parent)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.01
	slider.value = value
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.custom_minimum_size = Vector2(180, 28)
	var readout := Label.new()
	readout.custom_minimum_size = Vector2(48, 0)
	readout.add_theme_color_override("font_color", PAPER)
	readout.text = "%d%%" % int(round(value * 100.0))
	slider.value_changed.connect(func(v):
		setter.call(v)
		readout.text = "%d%%" % int(round(v * 100.0))
	)
	row.add_child(slider)
	row.add_child(readout)
