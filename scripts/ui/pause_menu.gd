extends CanvasLayer
## Esc pause when no station is open.

const Chrome = preload("res://scripts/ui/menu_chrome.gd")
const TITLE := "res://scenes/ui/title.tscn"

var shade: ColorRect
var panel: PanelContainer
var stack: VBoxContainer
var open := false
var mode := "pause"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 40
	visible = false
	shade = ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.05, 0.07, 0.09, 0.78)
	add_child(shade)
	panel = PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -260
	panel.offset_right = 260
	panel.offset_top = -220
	panel.offset_bottom = 220
	panel.add_theme_stylebox_override("panel", Chrome.box(Chrome.PANEL, Chrome.AMBER, 20))
	add_child(panel)
	stack = VBoxContainer.new()
	stack.add_theme_constant_override("separation", 10)
	panel.add_child(stack)
	Chrome.apply_theme(panel)


func _show_pause() -> void:
	mode = "pause"
	_clear()
	Chrome.label("ПАУЗА", 24, Chrome.AMBER, stack)
	Chrome.label("Смена на столе. Можно сохранить и выйти в меню.", 15, Chrome.JADE, stack)
	Chrome.button("Продолжить", close_pause, stack)
	Chrome.button("Сохранить смену", _save, stack)
	Chrome.button("Настройки", _settings, stack)
	Chrome.button("В главное меню", _to_title, stack)
	Chrome.button("Выход из игры", func(): _persist(); get_tree().quit(), stack)
	_focus()


func _settings() -> void:
	mode = "settings"
	_clear()
	Chrome.settings_panel(stack, _show_pause)
	_focus()


func _clear() -> void:
	for c in stack.get_children():
		stack.remove_child(c)
		c.queue_free()


func _focus() -> void:
	for c in stack.get_children():
		if c is BaseButton and not c.disabled:
			c.grab_focus()
			return


func open_pause() -> void:
	if open:
		return
	open = true
	visible = true
	get_tree().paused = true
	_show_pause()


func close_pause() -> void:
	if not open:
		return
	open = false
	visible = false
	get_tree().paused = false


func _save() -> void:
	_persist()
	_show_pause()
	Chrome.label("Смена записана на диск.", 15, Chrome.JADE, stack)


func _persist() -> void:
	var wing := get_tree().get_first_node_in_group("wing_b")
	var campaign := get_node_or_null("/root/NightCampaign")
	if wing and wing.get("player") and campaign:
		if wing.has_method("snapshot_people"):
			wing.call("snapshot_people")
		campaign.player_pos = wing.player.global_position
		campaign.save_game()
	elif campaign:
		campaign.save_game()


func _to_title() -> void:
	_persist()
	get_tree().paused = false
	open = false
	get_tree().change_scene_to_file(TITLE)


func _input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	if get_node_or_null("/root/GameBus") and GameBus.station_busy:
		return
	get_viewport().set_input_as_handled()
	if open and mode == "settings":
		_show_pause()
		return
	if open:
		close_pause()
	else:
		open_pause()
