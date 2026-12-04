extends CanvasLayer
## Boot title: new / continue / settings / quit. Skips under QA flags.

const Chrome = preload("res://scripts/ui/menu_chrome.gd")
const MAIN := "res://scenes/main.tscn"
const CASE := "res://scenes/case.tscn"
const CaseState := preload("res://scripts/case/case_state.gd")
const CLASSICAL := "res://assets/night/audio/music_classical.wav"
const BG := "res://assets/night/ui/title_bg.png"

var root: Control
var stack: VBoxContainer
var music := AudioStreamPlayer.new()
var mode := "main"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 30
	if _qa_boot():
		get_tree().change_scene_to_file.call_deferred(MAIN)
		return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--case-qa="):
			get_tree().change_scene_to_file.call_deferred(CASE)
			return
	_build()
	_play_classical()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--title-shot="):
			_capture(arg.trim_prefix("--title-shot="))
			return


func _qa_boot() -> bool:
	for arg in OS.get_cmdline_user_args():
		if arg in ["--night-campaign-test", "--wing-route-qa", "--agent-play", "--demo-reel"] or arg.begins_with("--wing-shot="):
			return true
	return false


func _play_classical() -> void:
	add_child(music)
	music.bus = "Music"
	music.volume_db = -6
	if ResourceLoader.exists(CLASSICAL):
		music.stream = load(CLASSICAL)
		music.finished.connect(func(): if music.stream: music.play())
		if DisplayServer.get_name() != "headless":
			music.play()


func _build() -> void:
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	Chrome.apply_theme(root)
	var bg := TextureRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	if ResourceLoader.exists(BG):
		bg.texture = load(BG)
	else:
		bg.modulate = Chrome.INK
	root.add_child(bg)
	var veil := ColorRect.new()
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.color = Color(0.06, 0.09, 0.12, 0.45)
	root.add_child(veil)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -260
	panel.offset_right = 260
	panel.offset_top = -200
	panel.offset_bottom = 200
	panel.add_theme_stylebox_override("panel", Chrome.box(Chrome.PANEL, Chrome.AMBER, 22))
	panel.modulate.a = 0.0
	root.add_child(panel)
	stack = VBoxContainer.new()
	stack.add_theme_constant_override("separation", 14)
	panel.add_child(stack)
	_show_main()
	var enter := create_tween()
	enter.tween_property(panel, "modulate:a", 1.0, 0.35).set_ease(Tween.EASE_OUT)


func _clear_stack() -> void:
	for c in stack.get_children():
		stack.remove_child(c)
		c.queue_free()


func _show_main() -> void:
	mode = "main"
	_clear_stack()
	Chrome.label("CASE / SHIFT", 40, Chrome.AMBER, stack)
	Chrome.label("Убийство в архиве. Часы, что возвращают в прошлое.", 17, Chrome.PAPER, stack)
	var can_continue := FileAccess.file_exists(CaseState.SLOT)
	var start := Chrome.button("Играть", _new_shift, stack)
	start.custom_minimum_size = Vector2(0, 56)
	start.add_theme_font_size_override("font_size", 22)
	start.add_theme_stylebox_override("normal", Chrome.box(Color("#2a3c44"), Chrome.AMBER, 14))
	start.add_theme_stylebox_override("hover", Chrome.box(Color("#3a5158"), Chrome.AMBER, 14))
	start.add_theme_stylebox_override("focus", Chrome.box(Color("#3a5158"), Color("#f0bd80"), 14))
	var cont := Chrome.button("Продолжить", _continue_shift, stack)
	cont.disabled = not can_continue
	if not can_continue:
		cont.visible = false
	Chrome.button("Настройки", _show_settings, stack)
	Chrome.button("Титры", _show_credits, stack)
	Chrome.button("Выход", func(): get_tree().quit(), stack)
	_focus_first()
	# Пульс как у топ-джемов: один CTA светится.
	var pulse := create_tween().set_loops()
	pulse.tween_property(start, "modulate", Color(1.08, 1.02, 0.9, 1.0), 0.8).set_trans(Tween.TRANS_SINE)
	pulse.tween_property(start, "modulate", Color.WHITE, 0.8).set_trans(Tween.TRANS_SINE)


func _show_settings() -> void:
	mode = "settings"
	_clear_stack()
	Chrome.settings_panel(stack, _show_main)
	_focus_first()


func _show_credits() -> void:
	mode = "credits"
	_clear_stack()
	Chrome.label("ТИТРЫ", 22, Chrome.PAPER, stack)
	Chrome.label(
		"HALDEN REVIEW COMPLEX · Крыло B\n\nВера Санд · жертва\nКлара Орт · свидетель\nЭллиот Вейн · обвиняемый\nОуэн Пайк · дежурный\nМара · столовая\nCLS-7 · машина\n\nCASE / SHIFT",
		16,
		Chrome.PAPER,
		stack,
	)
	Chrome.button("Назад", _show_main, stack)
	_focus_first()


func _focus_first() -> void:
	for c in stack.get_children():
		if c is BaseButton and not c.disabled:
			c.grab_focus()
			return


func _continue_shift() -> void:
	get_tree().root.set_meta("case_continue", true)
	get_tree().change_scene_to_file(CASE)


func _new_shift() -> void:
	if FileAccess.file_exists(CaseState.SLOT):
		DirAccess.remove_absolute(CaseState.SLOT)
	get_tree().root.set_meta("case_continue", false)
	get_tree().change_scene_to_file(CASE)


func _capture(path: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var err := get_viewport().get_texture().get_image().save_png(path)
	print("[TITLE SHOT] ", path, " : ", error_string(err))
	get_tree().quit(0 if err == OK else 1)


func _input(event: InputEvent) -> void:
	if mode != "main" and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_show_main()
