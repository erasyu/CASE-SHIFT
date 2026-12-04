extends Node2D
## Cozy apartment after first night. Think or sleep.

const Spot := preload("res://scripts/world/interactable_2d.gd")
const Actor := preload("res://scripts/world/shift_actor.gd")
const HomePlayer := preload("res://scripts/world/home_player.gd")

var player: CharacterBody2D
var ui: CanvasLayer
var panel: PanelContainer
var music := AudioStreamPlayer.new()
var _lamp: Polygon2D
var _city: ColorRect
var _sleeping := false

const COPPER := Color("#c9885a")
const LAMP := Color("#e8c49a")
const CITY := Color("#6a8fa8")


func _ready() -> void:
	GameBus.station_busy = false
	FlagStore.set_flag("at_home", true)
	_build_room()
	_build_player()
	_build_spots()
	_build_ui()
	_music()
	_breathe()
	GameBus.announce_radio("Дом. Лампа твоя. Сон — когда готов.")
	_shot()


func _build_room() -> void:
	var surround := ColorRect.new()
	surround.position = Vector2(-800, -800)
	surround.size = Vector2(2400, 2000)
	surround.color = Color("#0c1014")
	surround.z_index = -5
	add_child(surround)
	var bg := Sprite2D.new()
	bg.name = "HomeArt"
	bg.centered = false
	bg.z_index = -4
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var path := "res://assets/night/world/home_interior.png"
	if ResourceLoader.exists(path):
		bg.texture = load(path)
		var tex := bg.texture.get_size()
		bg.scale = Vector2(640.0 / tex.x, 368.0 / tex.y)
	add_child(bg)
	_solid(Rect2(0, 0, 640, 118))
	_solid(Rect2(0, 0, 72, 368))
	_solid(Rect2(568, 0, 72, 368))
	_solid(Rect2(0, 340, 640, 28))
	_solid(Rect2(88, 148, 150, 58))
	_solid(Rect2(278, 142, 78, 58))
	_solid(Rect2(430, 136, 132, 92))


func _solid(r: Rect2) -> void:
	var body := StaticBody2D.new()
	body.position = r.position + r.size * 0.5
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = r.size
	cs.shape = shape
	body.add_child(cs)
	body.collision_layer = 1
	add_child(body)


func _wall(r: Rect2) -> void:
	_prop(r, Color("#3a2f2a"))
	var body := StaticBody2D.new()
	body.position = r.position + r.size * 0.5
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = r.size
	cs.shape = shape
	body.add_child(cs)
	body.collision_layer = 1
	add_child(body)


func _prop(r: Rect2, color: Color) -> void:
	var rect := ColorRect.new()
	rect.position = r.position
	rect.size = r.size
	rect.color = color
	add_child(rect)


func _build_player() -> void:
	player = CharacterBody2D.new()
	player.set_script(HomePlayer)
	player.name = "Player"
	player.collision_layer = 2
	player.collision_mask = 1
	player.position = Vector2(320, 280)
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 10
	col.shape = shape
	player.add_child(col)
	var cast := Actor.new()
	cast.name = "ShiftActor"
	cast.identity = "analyst"
	player.add_child(cast)
	cast.set_physics_process(false)
	var cam := Camera2D.new()
	cam.name = "Camera2D"
	cam.enabled = true
	player.add_child(cam)
	var prompt := Label.new()
	prompt.name = "Prompt"
	prompt.position = Vector2(-70, -36)
	prompt.add_theme_font_size_override("font_size", 12)
	prompt.add_theme_color_override("font_color", Color("#f2e6d4"))
	prompt.hide()
	player.add_child(prompt)
	add_child(player)


func _build_spots() -> void:
	_spot(Vector2(168, 224), "think", "E — Обдумать", LAMP, Vector2(10, 10))
	_spot(Vector2(500, 246), "sleep", "E — Лечь спать", COPPER, Vector2(10, 10))


func _spot(at: Vector2, act: String, prompt: String, color: Color, mark_size: Vector2) -> void:
	var spot := Spot.new()
	spot.position = at
	spot.station_id = ""
	spot.prompt = prompt
	spot.set_meta("home_act", act)
	spot.before_open = func(_sid: String) -> void:
		_on_spot(str(spot.get_meta("home_act")))
	add_child(spot)
	var mark := ColorRect.new()
	mark.name = "HomeSpotMark"
	mark.size = mark_size
	mark.position = -mark_size * 0.5
	# Invisible hit-cue: E prompt + «Лечь спать» button carry the UX.
	mark.color = Color(color.r, color.g, color.b, 0.0)
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spot.add_child(mark)


func _on_spot(act: String) -> void:
	match act:
		"think":
			_show_think()
		"sleep":
			_sleep()


func _build_ui() -> void:
	ui = CanvasLayer.new()
	ui.layer = 20
	add_child(ui)
	panel = PanelContainer.new()
	panel.visible = false
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -300
	panel.offset_right = 300
	panel.offset_top = -200
	panel.offset_bottom = 200
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#2a221c", 0.96)
	style.border_color = COPPER
	style.set_border_width_all(2)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 14
	style.content_margin_bottom = 14
	panel.add_theme_stylebox_override("panel", style)
	ui.add_child(panel)
	var sleep := Button.new()
	sleep.text = "Лечь спать · утро"
	sleep.custom_minimum_size = Vector2(260, 56)
	sleep.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	sleep.offset_left = -284
	sleep.offset_right = -16
	sleep.offset_top = -80
	sleep.offset_bottom = -16
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("#241f1a")
	normal.border_color = COPPER
	normal.set_border_width_all(2)
	normal.content_margin_left = 12
	normal.content_margin_right = 12
	sleep.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate()
	hover.bg_color = Color("#3a2c22")
	sleep.add_theme_stylebox_override("hover", hover)
	sleep.add_theme_stylebox_override("focus", hover)
	sleep.add_theme_font_size_override("font_size", 18)
	sleep.add_theme_color_override("font_color", LAMP)
	sleep.pressed.connect(_sleep)
	ui.add_child(sleep)
	var pulse := create_tween().set_loops()
	pulse.tween_property(sleep, "modulate", Color(1.08, 1.0, 0.92, 1.0), 0.7).set_trans(Tween.TRANS_SINE)
	pulse.tween_property(sleep, "modulate", Color.WHITE, 0.7).set_trans(Tween.TRANS_SINE)


func _show_think() -> void:
	GameBus.station_busy = true
	FlagStore.set_flag("home_thought", true)
	for c in panel.get_children():
		panel.remove_child(c)
		c.queue_free()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	panel.add_child(col)
	var title := Label.new()
	title.text = "Обдумать дело"
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", LAMP)
	col.add_child(title)
	var camp := get_node_or_null("/root/NightCampaign")
	var thoughts: PackedStringArray = camp.home_thoughts() if camp and camp.has_method("home_thoughts") else PackedStringArray()
	for line in thoughts:
		var lab := Label.new()
		lab.text = line
		lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lab.add_theme_font_size_override("font_size", 16)
		lab.add_theme_color_override("font_color", Color("#f2e6d4"))
		col.add_child(lab)
	var close := Button.new()
	close.text = "Закрыть"
	close.custom_minimum_size = Vector2(0, 48)
	close.pressed.connect(func():
		panel.hide()
		GameBus.station_busy = false)
	col.add_child(close)
	panel.visible = true
	panel.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(panel, "modulate:a", 1.0, 0.2)
	close.grab_focus()


func _sleep() -> void:
	if _sleeping:
		return
	_sleeping = true
	GameBus.station_busy = true
	var note := Label.new()
	var blamed := str(FlagStore.get_flag("victim_pick", "")) == "elliot"
	note.text = "Ты выдержал ночь. Эллиоту — ещё один рассвет." if blamed else "Система всё равно оставила его в деле."
	note.set_anchors_preset(Control.PRESET_CENTER)
	note.offset_left = -280
	note.offset_right = 280
	note.offset_top = -36
	note.offset_bottom = 36
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 22)
	note.add_theme_color_override("font_color", LAMP)
	note.z_index = 30
	ui.add_child(note)
	var fade := ColorRect.new()
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.color = Color(0, 0, 0, 0)
	fade.z_index = 20
	ui.add_child(fade)
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0, 1.0)
	tw.tween_interval(0.35)
	tw.tween_callback(_enter_morning)


func _enter_morning() -> void:
	var camp := get_node_or_null("/root/NightCampaign")
	var ok := false
	if camp and camp.has_method("wake_morning"):
		ok = bool(camp.call("wake_morning"))
	GameBus.station_busy = false
	if ok:
		get_tree().change_scene_to_file("res://scenes/main.tscn")
		return
	_sleeping = false
	GameBus.station_busy = false
	GameBus.announce_radio("Сейв не лёг. Ночь ещё держится.")


func _breathe() -> void:
	if _lamp:
		var lamp_tw := create_tween().set_loops()
		lamp_tw.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		lamp_tw.tween_property(_lamp, "modulate", Color(1, 1, 1, 0.92), 1.6)
		lamp_tw.tween_property(_lamp, "modulate", Color(1, 1, 1, 1.0), 1.6)
	if _city:
		var city_tw := create_tween().set_loops()
		city_tw.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		city_tw.tween_property(_city, "color:a", 0.72, 2.75)
		city_tw.tween_property(_city, "color:a", 0.55, 2.75)


func _shot() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--home-shot="):
			for _i in 8:
				await get_tree().process_frame
			var img := get_viewport().get_texture().get_image()
			img.save_png(arg.trim_prefix("--home-shot="))
			get_tree().quit()
			return


func _music() -> void:
	add_child(music)
	music.bus = "Music"
	music.volume_db = -10
	var path := "res://assets/night/audio/music_dawn.wav"
	if ResourceLoader.exists(path):
		music.stream = load(path)
		if DisplayServer.get_name() != "headless":
			music.play()
