extends Node2D
## Wing B for the murder case: present day, body, people, and the jumps into the past.

const Room := preload("res://scripts/world/room.gd")
const Actor := preload("res://scripts/world/shift_actor.gd")
const Spot := preload("res://scripts/world/interactable_2d.gd")
const Wing := preload("res://scripts/world/wing_b_2d.gd")
const D := preload("res://scripts/case/case_data.gd")
const State := preload("res://scripts/case/case_state.gd")
const Cone := preload("res://scripts/case/vision_cone.gd")
const UI := preload("res://scripts/case/case_ui.gd")

const IDS := ["courtyard","canteen","lift","shift","copy","gate","interview","archive","cls","lockers"]
const COLS := 5
const SPAWN_ROOM := "archive"
const SPAWN_AT := Vector2(360, 316)
const MARK := Vector2(320, 268)
const BODY := Vector2(250, 224)
const NPCS := {
	"clara": ["interview", Vector2(300, 188)],
	"mara": ["canteen", Vector2(478, 178)],
	"elliot": ["lift", Vector2(430, 196)],
	"owen": ["gate", Vector2(340, 200)],
}

var state := State.new()
var ui: CanvasLayer
var player: CharacterBody2D
var rooms := {}
var people := {}
var spots := {}
var present_nodes: Array[Node] = []
var past_nodes: Array[Node] = []
var guards: Array[Dictionary] = []
var guide_ring := Line2D.new()
var world_tint := CanvasModulate.new()
var past_left := 0.0
var past_clock := 0.0
var past_return := Vector2.ZERO
var seen_cooldown := 0.0
var music := AudioStreamPlayer.new()
var ambient := AudioStreamPlayer.new()
var sound := AudioStreamPlayer.new()
var footsteps := AudioStreamPlayer.new()
var audio := {}
var music_key := ""
var camera_room := ""
var extra_nodes: Array[Node] = []
var bubbles := {}
var qa := false


func _ready() -> void:
	y_sort_enabled = true
	add_to_group("wing_b")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--case-qa="):
			qa = true
	if qa:
		state.slot = "user://case-qa.save"
	GameBus.station_busy = false
	_build_rooms()
	_build_audio()
	_build_signage()
	_build_scene_of_crime()
	_build_people()
	_build_spots()
	_build_ring()
	add_child(world_tint)
	player = load("res://scenes/player_2d.tscn").instantiate()
	add_child(player)
	player.campaign = null
	player.wing = self
	player.global_position = point(SPAWN_ROOM, SPAWN_AT.x, SPAWN_AT.y)
	player.get_node("Camera2D").reset_smoothing()
	var loaded := false
	if not qa and bool(get_tree().root.get_meta("case_continue", false)):
		loaded = state.load_game()
	ui = UI.new()
	ui.world = self
	ui.state = state
	add_child(ui)
	state.changed.connect(_on_state)
	_refresh()
	_set_music("music_night")
	if loaded:
		ui.resume()
	else:
		ui.prologue()
	if qa:
		var bot: Node = load("res://scripts/case/case_qa.gd").new()
		bot.world = self
		add_child(bot)


func point(room: String, x: float, y: float) -> Vector2:
	return rooms[room].position + Vector2(x, y)


func room_at(p: Vector2) -> String:
	var c := Vector2i(floori(p.x / 640), floori(p.y / 368))
	return IDS[c.y * COLS + c.x] if c.x >= 0 and c.x < COLS and c.y >= 0 and c.y < 2 else ""


# ---------------------------------------------------------------- build

func _build_rooms() -> void:
	for i in IDS.size():
		var id: String = IDS[i]
		var room: Room = (load("res://scenes/rooms/" + id + ".tscn") as PackedScene).instantiate()
		room.position = Vector2(i % COLS * 640, floori(i / float(COLS)) * 368)
		add_child(room)
		rooms[id] = room


func _build_signage() -> void:
	for id in Wing.RU_DOORS:
		var dirs: Dictionary = Wing.RU_DOORS[id]
		for dir in dirs:
			var at: Vector2 = Wing.DOOR_PLATE[dir]
			var plate := ColorRect.new()
			var caption := str(dirs[dir])
			plate.position = at
			plate.size = Vector2(maxi(72, caption.length() * 7 + 14), 14)
			plate.color = Color("#253b40")
			plate.z_index = 3
			rooms[id].add_child(plate)
			_text(rooms[id], caption, at + Vector2(4, -1), 10, Color("#c4cbb7"), 4)
	for id in Wing.RU_FLOOR:
		var title: String = Wing.RU_FLOOR[id]
		_text(rooms[id], "Халден / B-" + str(Wing.RU_WING_NUM[id]), Vector2(56, 37), 8, Color("#a8bcb4"), -2)
		_text(rooms[id], title, Vector2(30, 55), mini(18, maxi(11, 230 / maxi(title.length(), 1))), Color("#f4c783"), -2)
	_text(rooms.courtyard, "ХАЛДЕН / СТОЛОВАЯ", Vector2(50, 41), 11, Color("#f4c783"), -2)
	for id in IDS:
		var c: Array = State.COORDS[id]
		var box := Node2D.new()
		box.z_index = -2
		box.position = Vector2(286, 236) if id == "courtyard" else MARK
		rooms[id].add_child(box)
		var frame := Line2D.new()
		frame.points = PackedVector2Array([Vector2(-68, -13), Vector2(68, -13), Vector2(68, 16), Vector2(-68, 16)])
		frame.closed = true
		frame.width = 1.0
		frame.default_color = Color("#8a9990", 0.55)
		box.add_child(frame)
		var big := _text(box, "%d · %d · %d" % [c[0], c[1], c[2]], Vector2(-68, -13), 14, Color("#9fb0a8", 0.9), 0)
		big.size = Vector2(136, 18)
		big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var small := _text(box, "B-%s · %s" % [str(Wing.RU_WING_NUM[id]), str(Wing.RU_FLOOR.get(id, "двор")).to_lower()], Vector2(-68, 3), 8, Color("#8a9990", 0.8), 0)
		small.size = Vector2(136, 12)
		small.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _text(host: Node, value: String, at: Vector2, size_px: int, tone: Color, z: int) -> Label:
	var l := Label.new()
	if OS.has_feature("web"):  # the engine font has no arrows
		for pair in [["←", "‹"], ["→", "›"], ["↑", "^"], ["↓", "v"]]:
			value = value.replace(pair[0], pair[1])
	l.text = value
	l.position = at
	l.z_index = z
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", tone)
	host.add_child(l)
	return l


func vera_sprite(lying: bool) -> Node2D:
	## Vera has no sheet of her own: Clara's frames, ash-grey and cold.
	var holder := Node2D.new()
	var s := Sprite2D.new()
	s.texture = load("res://assets/night/cast/vera_idle.png")
	s.hframes = 4
	s.vframes = 4
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if lying:
		s.rotation = -PI * 0.5
		s.position = Vector2(0, -6)
	else:
		s.position = Vector2(0, -14)
	holder.add_child(s)
	return holder


func _build_scene_of_crime() -> void:
	_text(rooms.canteen, "ЧАЙ · ТАЛОНЫ", Vector2(449, 116), 9, Color("#f6cf8e"), 3)
	var chalk := Line2D.new()
	chalk.points = PackedVector2Array([Vector2(-21, -10), Vector2(-9, -17), Vector2(7, -15), Vector2(19, -11),
		Vector2(23, -3), Vector2(13, 4), Vector2(-3, 3), Vector2(-18, 5), Vector2(-24, -2)])
	chalk.closed = true
	chalk.width = 1.0
	chalk.default_color = Color("#e6e5ce", 0.7)
	chalk.position = point("archive", BODY.x, BODY.y)
	chalk.z_index = -1
	add_child(chalk)
	present_nodes.append(chalk)
	var body := vera_sprite(true)
	body.position = point("archive", BODY.x, BODY.y)
	add_child(body)
	present_nodes.append(body)
	var n := 1
	for at in [Vector2(214, 240), Vector2(282, 206), Vector2(199, 192)]:
		var tag := Node2D.new()
		tag.position = point("archive", at.x, at.y)
		var tri := Polygon2D.new()
		tri.polygon = PackedVector2Array([Vector2(-5, 3), Vector2(0, -7), Vector2(5, 3)])
		tri.color = Color("#f0c85a")
		tag.add_child(tri)
		_text(tag, str(n), Vector2(-3, -8), 7, Color("#18212b"), 1)
		add_child(tag)
		present_nodes.append(tag)
		n += 1
	for x in [196.0, 356.0]:
		var post := Line2D.new()
		post.points = PackedVector2Array([point("archive", x, 250), point("archive", x, 232)])
		post.width = 2.0
		post.default_color = Color("#f0c85a")
		add_child(post)
		present_nodes.append(post)
	var tape := Line2D.new()
	tape.points = PackedVector2Array([point("archive", 196, 234), point("archive", 276, 242), point("archive", 356, 234)])
	tape.width = 2.0
	tape.default_color = Color("#f0c85a", 0.85)
	tape.z_index = 1
	add_child(tape)
	present_nodes.append(tape)


func _make_actor(identity: String, at: Vector2) -> Actor:
	var a := Actor.new()
	a.identity = identity
	add_child(a)
	a.global_position = at
	a.set_physics_process(false)
	return a


func _build_people() -> void:
	for id in NPCS:
		var at: Vector2 = NPCS[id][1]
		var a := _make_actor(id, point(NPCS[id][0], at.x, at.y))
		people[id] = a
		_spot("talk:" + id, "E · Говорить: " + str(D.PEOPLE[id].name).capitalize(), Vector2(0, 8), a)


func _spot(id: String, prompt: String, at: Vector2, host: Node = null) -> Spot:
	var s := Spot.new()
	s.station_id = id
	s.prompt = prompt
	s.position = at
	s.before_open = func(_sid: String) -> void: play_sound("recorder")
	(host if host else self).add_child(s)
	spots[id] = s
	return s


func _build_spots() -> void:
	for id in D.SPOTS:
		var d: Dictionary = D.SPOTS[id]
		_spot("spot:" + id, "E · " + str(d.label), point(d.room, d.at.x, d.at.y))
	_spot("desk", "E · Твой стол", point("shift", 170, 176))
	_spot("cls", "E · Пост CLS-7", point("cls", 379, 180))
	for id in IDS:
		var at := Vector2(286, 236) if id == "courtyard" else MARK
		_spot("mark:" + id, "E · Метка места · часы", point(id, at.x, at.y))


func _build_ring() -> void:
	var pts := PackedVector2Array()
	for i in 20:
		pts.append(Vector2.from_angle(TAU * i / 20.0) * 18.0)
	guide_ring.points = pts
	guide_ring.closed = true
	guide_ring.width = 3.0
	guide_ring.default_color = Color("#f0bd80")
	guide_ring.z_index = 8
	add_child(guide_ring)


# ---------------------------------------------------------------- audio

func _build_audio() -> void:
	for id in ["archive","recorder","buzzer","step","ambient_floor","ambient_courtyard","cut","stitch","export",
			"reject","pass","door","mark","music_night","music_duty","music_dawn","music_classical"]:
		var file := "res://assets/night/audio/%s.wav" % id
		if ResourceLoader.exists(file):
			audio[id] = load(file)
	for p in [music, ambient, sound, footsteps]:
		add_child(p)
	music.bus = "Music"
	ambient.bus = "SFX"
	sound.bus = "SFX"
	footsteps.bus = "SFX"
	music.volume_db = -17
	ambient.volume_db = -22
	sound.volume_db = -8
	footsteps.volume_db = -16
	sound.max_polyphony = 4
	music.finished.connect(func(): music.play())
	ambient.finished.connect(func(): ambient.play())
	if audio.has("archive") and DisplayServer.get_name() != "headless":
		ambient.stream = audio.archive
		ambient.play()


func play_sound(id: String) -> void:
	if not audio.has(id) or DisplayServer.get_name() == "headless":
		return
	if id == "step":
		footsteps.stream = audio[id]
		footsteps.play()
		return
	sound.stream = audio[id]
	sound.play()


func snapshot_people() -> void:
	pass


func _set_music(key: String) -> void:
	if key == music_key or not audio.has(key):
		return
	music_key = key
	music.stream = audio[key]
	if DisplayServer.get_name() != "headless":
		music.play()


# ---------------------------------------------------------------- state

func _on_state() -> void:
	_refresh()
	if not qa and state.past == "":
		if state.ending != "":
			state.wipe()
		else:
			state.save_game()


func _refresh() -> void:
	var now := state.past == ""
	for id in spots:
		var s: Spot = spots[id]
		if not is_instance_valid(s):
			continue
		if not str(id).begins_with("past"):
			s.active = now
	for n in present_nodes:
		n.visible = now
	for id in people:
		people[id].visible = now


func _process(delta: float) -> void:
	_animate_people(delta)
	_frame_room()
	_aim_ring()


## People notice you: they turn when you come close and say something when you walk in.
func _animate_people(delta: float) -> void:
	for id in people:
		var a: Actor = people[id]
		var to := player.global_position - a.global_position
		if state.past == "" and to.length() < 110.0 and room_at(player.global_position) == str(NPCS[id][0]):
			a.direct(to)
			a.animate("idle", delta)
		else:
			a.row = 0
			a.animate("work", delta)
		var bubble: Label = bubbles.get(id)
		if bubble:
			bubble.visible = not GameBus.station_busy and state.past == "" and to.length() > 46.0


func bark_line(id: String) -> String:
	for entry in D.BARKS.get(id, []):
		if str(entry[0]) == "" or state.has(str(entry[0])):
			return str(entry[1])
	return ""


func _bark(id: String) -> void:
	if bubbles.has(id):
		bubbles[id].queue_free()
		bubbles.erase(id)
	var l := Label.new()
	l.text = bark_line(id)
	l.size = Vector2(190, 16)
	l.position = Vector2(-95, -54)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.z_index = 9
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", 10)
	l.add_theme_color_override("font_color", Color("#e6e5ce"))
	l.add_theme_color_override("font_outline_color", Color("#121a22"))
	l.add_theme_constant_override("outline_size", 6)
	people[id].add_child(l)
	bubbles[id] = l
	var t := l.create_tween()
	t.tween_interval(4.0)
	t.tween_property(l, "modulate:a", 0.0, 0.5)
	t.tween_callback(func() -> void:
		bubbles.erase(id)
		l.queue_free())


func _physics_process(delta: float) -> void:
	if state.past == "" or GameBus.station_busy:
		return
	seen_cooldown = maxf(0.0, seen_cooldown - delta)
	past_clock += delta
	for g in guards:
		_move_guard(g, delta)
	var limit := float(D.JUMPS[state.past].limit)
	if limit > 0.0:
		past_left -= delta
		if past_left <= 0.0:
			ui.toast("Завод кончился. Часы тянут назад.", Color("#d48370"))
			leave_past(false)
			return
	for g in guards:
		var cone: Node2D = g.cone
		if cone and seen_cooldown <= 0.0 and cone.sees(player.global_position):
			_caught()
			return
		if g.get("strike", false) and (g.node as Node2D).global_position.distance_to(g.path[-1][0]) < 2.0:
			ui.toast("Слишком поздно. Удар. Часы отбрасывают назад.", Color("#d48370"))
			play_sound("reject")
			state.spotted()
			_restart_past()
			return


func _move_guard(g: Dictionary, delta: float) -> void:
	var a: Actor = g.node
	var path: Array = g.path
	var stop: Array = path[g.i]
	var target: Vector2 = stop[0]
	if a.global_position.distance_to(target) > 1.5:
		var dir := (target - a.global_position).normalized()
		a.global_position = a.global_position.move_toward(target, float(g.speed) * delta)
		a.direct(dir)
		a.animate("walk", delta)
		if g.cone:
			g.cone.facing = dir
	else:
		var look: Vector2 = stop[2]
		a.direct(look)
		a.animate("idle", delta)
		if g.cone:
			g.cone.facing = look
		g.wait += delta
		if g.wait >= float(stop[1]):
			g.wait = 0.0
			if not g.get("strike", false):
				g.i = (int(g.i) + 1) % path.size()


func _caught() -> void:
	for g in guards:
		if g.cone:
			g.cone.alert = true
	state.spotted()
	play_sound("reject")
	ui.seen_flash()
	_restart_past()


# ---------------------------------------------------------------- past

func enter_past() -> void:
	## state.past is already set by CaseState.attempt.
	past_return = player.global_position
	GameBus.station_busy = false
	world_tint.color = Color(0.84, 0.76, 1.06)
	_set_music("music_duty")
	_refresh()
	_restart_past()
	ui.on_past(true)
	play_sound("stitch")


func _restart_past() -> void:
	_clear_past()
	var id := state.past
	var j: Dictionary = D.JUMPS[id]
	var room: String = j.room
	past_left = float(j.limit)
	past_clock = 0.0
	seen_cooldown = 1.2
	var spawn := Vector2(320, 330)
	match id:
		"j1":
			var body := vera_sprite(true)
			body.position = point(room, BODY.x, BODY.y)
			add_child(body)
			past_nodes.append(body)
			var shadow := _make_actor("clara", point(room, 604, 220))
			shadow.modulate = Color(0.12, 0.08, 0.2, 0.85)
			shadow.row = 1
			shadow.animate("idle", 0.0)
			past_nodes.append(shadow)
			_glint(point(room, 614, 192), Color("#5f8cff"))
			_goal(point(room, 570, 226), "E · Восточная дверь")
		"j2":
			spawn = Vector2(214, 332)
			var vera := _vera_actor(point(room, 188, 204))
			_guard(vera, 52.0, [[point(room, 188, 204), 3.2, Vector2.UP], [point(room, 470, 206), 4.4, Vector2.UP]], true)
			_goal(point(room, 148, 186), "E · Подложить копирку")
		"j3":
			spawn = Vector2(300, 336)
			var elliot := _make_actor("elliot", point(room, 428, 184))
			elliot.row = 3
			elliot.animate("idle", 0.0)
			past_nodes.append(elliot)
			var mara := _make_actor("mara", point(room, 492, 182))
			past_nodes.append(mara)
			_guard(mara, 48.0, [[point(room, 492, 182), 3.6, Vector2.DOWN], [point(room, 250, 200), 2.4, Vector2.LEFT]], true)
			_goal(point(room, 392, 216), "E · Рассмотреть, кто у окна")
		"j4":
			spawn = Vector2(250, 334)
			var vera2 := _vera_actor(point(room, 176, 206))
			vera2.row = 3
			vera2.animate("idle", 0.0)
			var clara := _make_actor("clara", point(room, 556, 226))
			past_nodes.append(clara)
			_guard(clara, 36.0, [[point(room, 556, 226), 1.0, Vector2.LEFT], [point(room, 204, 208), 0.2, Vector2.LEFT]], true)
			guards[-1].i = 1
			guards[-1].strike = true
			var grab := _goal(Vector2.ZERO, "E · Перехватить руку", clara)
			grab.position = Vector2(14, 0)
	if D.EXTRAS.has(id) and not state.has(str(D.EXTRAS[id].id)):
		var x: Dictionary = D.EXTRAS[id]
		var spot := _spot("past_extra", "E · " + str(x.label), point(room, x.at.x, x.at.y))
		past_nodes.append(spot)
		_glint(spot.position + Vector2(0, -4), Color("#8f6bff"))
		extra_nodes = [spot, past_nodes[-1]]
	player.global_position = point(room, spawn.x, spawn.y)
	player.get_node("Camera2D").reset_smoothing()


func drop_extra() -> void:
	spots.erase("past_extra")
	for n in extra_nodes:
		if is_instance_valid(n):
			n.queue_free()
	extra_nodes.clear()


func _vera_actor(at: Vector2) -> Actor:
	var a := _make_actor("vera", at)
	past_nodes.append(a)
	return a


func _guard(node: Actor, speed: float, path: Array, cone_on: bool) -> void:
	var cone: Node2D = null
	if cone_on:
		cone = Cone.new()
		cone.facing = path[0][2]
		cone.z_index = -1
		node.add_child(cone)
	guards.append({"node": node, "speed": speed, "path": path, "i": 0, "wait": 0.0, "cone": cone})


func _goal(at: Vector2, prompt: String, host: Node = null) -> Spot:
	var s := _spot("past_goal", prompt, at, host)
	past_nodes.append(s)
	if host == null:
		_glint(at + Vector2(0, -4), Color("#f0bd80"))
	return s


func _glint(at: Vector2, tone: Color) -> void:
	var pool := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 12:
		pts.append(Vector2(cos(TAU * i / 12.0) * 15.0, sin(TAU * i / 12.0) * 7.0))
	pool.polygon = pts
	pool.color = Color(tone.r, tone.g, tone.b, 0.55)
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	pool.material = mat
	pool.position = at
	pool.z_index = 2
	add_child(pool)
	var t := pool.create_tween().set_loops()
	t.tween_property(pool, "modulate:a", 0.3, 0.6)
	t.tween_property(pool, "modulate:a", 1.0, 0.6)
	past_nodes.append(pool)


func _clear_past() -> void:
	guards.clear()
	spots.erase("past_goal")
	spots.erase("past_extra")
	extra_nodes.clear()
	for n in past_nodes:
		if is_instance_valid(n):
			n.queue_free()
	past_nodes.clear()


func leave_past(success: bool) -> void:
	if state.past == "":
		return
	var id := state.past
	_clear_past()
	world_tint.color = Color.WHITE
	player.global_position = past_return
	player.get_node("Camera2D").reset_smoothing()
	_set_music("music_night")
	state.finish_jump(success)
	ui.on_past(false)
	play_sound("pass" if success else "cut")
	if success and id == "j4":
		ui.ending()


# ---------------------------------------------------------------- camera

## One room = one screen: nothing is cut off and the whole stealth puzzle is visible.
func _frame_room() -> void:
	var id := room_at(player.global_position)
	if id == "" or id == camera_room:
		return
	var first := camera_room == ""
	camera_room = id
	var cam := player.get_node("Camera2D") as Camera2D
	var origin: Vector2 = rooms[id].position
	cam.limit_left = int(origin.x)
	cam.limit_top = int(origin.y)
	cam.limit_right = int(origin.x) + 640
	cam.limit_bottom = int(origin.y) + 368
	cam.reset_smoothing()
	if not first:
		ui.room_fade()
	if state.past == "":
		for who in NPCS:
			if str(NPCS[who][0]) == id:
				_bark(who)


# ---------------------------------------------------------------- guide

func _aim_ring() -> void:
	var at := Vector2.INF
	var here := room_at(player.global_position)
	if state.past != "":
		if spots.has("past_goal") and is_instance_valid(spots.past_goal):
			at = spots.past_goal.global_position
	else:
		var o := state.objective()
		var want: String = o.room
		if here != want and here != "":
			at = _door_toward(here, want)
		else:
			var key := str(o.spot)
			if people.has(key):
				key = "talk:" + key
			elif D.SPOTS.has(key):
				key = "spot:" + key
			elif key == "mark":
				key = "mark:" + want
			if spots.has(key):
				at = spots[key].global_position
	guide_ring.visible = at.is_finite() and not GameBus.station_busy
	if not at.is_finite():
		return
	guide_ring.global_position = at + Vector2(0, -2)
	var pulse := 1.0 + 0.12 * sin(Time.get_ticks_msec() / 170.0)
	var on_door := state.past == "" and here != str(state.objective().room)
	guide_ring.scale = Vector2(pulse, pulse if on_door else pulse * 0.42)


func _door_toward(from_id: String, to_id: String) -> Vector2:
	var fi := IDS.find(from_id)
	var ti := IDS.find(to_id)
	if fi < 0 or ti < 0:
		return Vector2.INF
	var local := Vector2(320, 208)
	if ti / COLS > fi / COLS:
		local = Vector2(320, 340)
	elif ti / COLS < fi / COLS:
		local = Vector2(320, 120)
	elif ti % COLS > fi % COLS:
		local = Vector2(600, 208)
	elif ti % COLS < fi % COLS:
		local = Vector2(40, 208)
	return rooms[from_id].position + local
