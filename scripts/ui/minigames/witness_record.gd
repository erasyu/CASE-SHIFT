extends VBoxContainer
## One-click witness note. No hold-to-record.

signal solved
signal reasked

const PAPER := Color("#e6e5ce")
const JADE := Color("#a8cdc4")
const AMBER := Color("#f0bd80")
const RED := Color("#be695a")

var _locked := false
var _line_lab: Label
var _rec_lab: Label
var _btn: Button


func _ready() -> void:
	add_theme_constant_override("separation", 12)
	modulate.a = 0.0
	var tw := create_tween()
	## Container child: animate alpha only. Moving position overlapped the header.
	tw.tween_property(self, "modulate:a", 1.0, 0.2)
	_build()


func complete_record() -> void:
	_finish()


func set_line(text: String) -> void:
	if _line_lab:
		_line_lab.text = "«%s»" % text


func _build() -> void:
	var head := Label.new()
	head.text = "Клара говорит. Нажми «Записать» — фраза в деле."
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.add_theme_font_size_override("font_size", 18)
	head.add_theme_color_override("font_color", JADE)
	add_child(head)

	_line_lab = Label.new()
	_line_lab.text = "«Лица не разобрала.»"
	_line_lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line_lab.add_theme_font_size_override("font_size", 24)
	_line_lab.add_theme_color_override("font_color", PAPER)
	add_child(_line_lab)

	var hint := Label.new()
	hint.text = "Нажми «Записать», когда готов."
	hint.add_theme_font_size_override("font_size", 16)
	hint.add_theme_color_override("font_color", AMBER)
	add_child(hint)

	_rec_lab = Label.new()
	_rec_lab.text = ""
	_rec_lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rec_lab.add_theme_font_size_override("font_size", 20)
	_rec_lab.add_theme_color_override("font_color", RED)
	add_child(_rec_lab)

	_btn = Button.new()
	_btn.text = "Записать"
	_btn.custom_minimum_size = Vector2(0, 56)
	_btn.add_theme_font_size_override("font_size", 20)
	_btn.pressed.connect(_on_record)
	add_child(_btn)

	if not bool(FlagStore.get_flag("witness_reasked", false)):
		var again := Button.new()
		again.text = "Переспросить"
		again.custom_minimum_size = Vector2(0, 44)
		again.add_theme_font_size_override("font_size", 16)
		again.pressed.connect(func(): reasked.emit())
		add_child(again)


func _on_record() -> void:
	if _locked:
		return
	_locked = true
	_btn.disabled = true
	_rec_lab.text = "● REC"
	var tw := create_tween()
	tw.tween_property(_rec_lab, "modulate:a", 0.3, 0.15)
	tw.tween_property(_rec_lab, "modulate:a", 1.0, 0.15)
	tw.tween_property(_rec_lab, "modulate:a", 0.3, 0.15)
	tw.tween_property(_rec_lab, "modulate:a", 1.0, 0.15)
	tw.tween_callback(_finish)


func _finish() -> void:
	_rec_lab.text = "Готово · в деле"
	_rec_lab.add_theme_color_override("font_color", AMBER)
	solved.emit()
