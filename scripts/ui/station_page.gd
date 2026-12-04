extends VBoxContainer

const R = preload("res://data/case0/record.gd")
const EVAL = preload("res://scripts/systems/cls_evaluator.gd")
const INK := Color("#18212b")
const PAPER := Color("#e6e5ce")
const JADE := Color("#a8cdc4")
const AMBER := Color("#f0bd80")
var station := ""
var content: VBoxContainer
var feedback: Label
var return_focus := ""
var saved_scroll := 0

func campaign() -> Node:
	return get_node_or_null("/root/NightCampaign")

func persist() -> void:
	var c := campaign()
	if c and not c.call("save_game"):
		message("Не удалось записать смену на диск. Прогресс пока только в этой игре.")

func box(fill: Color, edge: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = edge
	s.set_border_width_all(1)
	s.content_margin_left = 10
	s.content_margin_right = 10
	s.content_margin_top = 5
	s.content_margin_bottom = 5
	return s

func setup(id: String) -> void:
	station = id
	content = $Content
	feedback = $Feedback
	feedback.add_theme_color_override("font_color",AMBER)
	render()

func render() -> void:
	pass

func coach(key: String, text: String) -> void:
	if bool(FlagStore.get_flag("coach_"+key, false)):
		return
	FlagStore.set_flag("coach_"+key, true)
	text_line(text, 15, AMBER)

func reset() -> void:
	var focus := get_viewport().gui_get_focus_owner()
	return_focus = focus.name if focus and is_ancestor_of(focus) else ""
	var sc := get_parent() as ScrollContainer
	saved_scroll = sc.scroll_vertical if sc else 0
	for c in content.get_children():
		content.remove_child(c)
		c.queue_free()
	call_deferred("_focus_after")

func _focus_after() -> void:
	if not is_inside_tree():
		return
	var buttons := content.find_children("*","Button",true,false)
	var sc := get_parent() as ScrollContainer
	if sc:
		sc.scroll_vertical = saved_scroll
	for b in buttons:
		if str(b.name) == return_focus and not b.disabled:
			b.grab_focus()
			return
	for b in buttons:
		if not b.disabled:
			b.grab_focus()
			if sc:
				sc.set_deferred("scroll_vertical",0)
			return
	var close := get_tree().get_first_node_in_group("station_close") as Button
	if close:
		close.grab_focus()

func message(text: String) -> void:
	feedback.text = text
	var notice := get_tree().get_first_node_in_group("station_notice") as Label
	if notice:
		notice.text = text
		notice.visible = not text.is_empty()
	else:
		feedback.visible = not text.is_empty()

func text_line(text: String, size_px: int = 17, color: Color = PAPER, parent: Control = null) -> Label:
	var l := Label.new()
	l.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size",size_px)
	l.add_theme_color_override("font_color",color)
	(parent if parent else content).add_child(l)
	return l

func button(id: String, text: String, action: Callable, parent: Control = null, active: bool = false) -> Button:
	var b := Button.new()
	b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	b.name = id.validate_node_name()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.custom_minimum_size = Vector2(0,44)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_stylebox_override("normal",box(Color("#344a50") if active else Color("#263640"),JADE if active else Color("#45595d")))
	b.add_theme_stylebox_override("hover",box(Color("#3a5158"),JADE))
	b.add_theme_stylebox_override("pressed",box(Color("#40565a"),AMBER))
	var focus := box(Color.TRANSPARENT,AMBER)
	focus.set_border_width_all(2)
	b.add_theme_stylebox_override("focus",focus)
	b.add_theme_font_size_override("font_size", 18)
	b.add_theme_color_override("font_color",PAPER)
	b.pressed.connect(action)
	b.mouse_entered.connect(func():
		if not is_inside_tree():
			return
		b.pivot_offset = b.size * 0.5
		var t := create_tween()
		t.tween_property(b, "scale", Vector2(1.02, 1.02), 0.08))
	b.mouse_exited.connect(func():
		if not is_inside_tree():
			return
		var t := create_tween()
		t.tween_property(b, "scale", Vector2.ONE, 0.08))
	b.button_down.connect(func():
		if not is_inside_tree():
			return
		b.pivot_offset = b.size * 0.5
		var t := create_tween()
		t.tween_property(b, "scale", Vector2(0.98, 0.98), 0.06))
	b.add_to_group("station_choice")
	(parent if parent else content).add_child(b)
	return b

func row() -> HBoxContainer:
	var h := HBoxContainer.new()
	content.add_child(h)
	return h

func play_recorder() -> void:
	var audio := get_tree().get_first_node_in_group("station_audio") as AudioStreamPlayer
	if audio and audio.stream:
		audio.play()

func play_sfx(id: String) -> void:
	var wing := get_tree().get_first_node_in_group("wing_b")
	if wing and wing.has_method("play_sound"):
		wing.call("play_sound", id)
		return
	play_recorder()
