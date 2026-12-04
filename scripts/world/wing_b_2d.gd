extends Node2D
signal wing_ready
const Room := preload("res://scripts/world/room.gd")
const Actor := preload("res://scripts/world/shift_actor.gd")
const Spot := preload("res://scripts/world/interactable_2d.gd")
const COLS := 5
const IDS := ["courtyard","canteen","lift","shift","copy","gate","interview","archive","cls","lockers"]
const SPAWN := Vector2(247,151)
const OWEN_START := Vector2(215,122)
const NAMES := {"terminal":"Стол аналитика","courtyard":"Окно столовой","canteen":"Мара · окно выдачи","gate":"Журнал проходной","phone":"Внутренний телефон","interview":"Клара Орт","owen":"Оуэн Пайк","elliot":"Эллиот Вейн","decrypt":"Считыватель кассет","alibi":"Стол сверки","cls7":"Пост CLS-7","copy":"Копировальная","lockers":"Шкафчики","chrono_mark":"Метка места","past_door":"Вторая дверь · 22:14","past_ticket":"След на полу · 22:14","past_log":"Журнал архива · 22:14"}
## English door plates + floor titles are PNG-baked (generate_wing.py). Cover plates, overlay Russian.
const RU_DOORS := {
	"courtyard": {"E": "столовая →", "S": "ворота ↓"},
	"canteen": {"W": "← двор", "E": "лифт →", "S": "допрос ↓"},
	"lift": {"W": "← столовая", "E": "смена →", "S": "архив ↓"},
	"shift": {"W": "← лифт", "E": "копир →", "S": "CLS-7 ↓"},
	"gate": {"N": "двор ↑", "E": "допрос →"},
	"interview": {"W": "← ворота", "E": "архив →", "N": "столовая ↑"},
	"archive": {"W": "← допрос", "N": "лифт ↑", "E": "CLS-7 →"},
	"cls": {"N": "смена ↑", "W": "← архив"},
	"copy": {"W": "← смена", "S": "шкафчики ↓"},
	"lockers": {"N": "копир ↑", "W": "← CLS-7"},
}
const RU_FLOOR := {
	"canteen": "Столовая",
	"lift": "Лифты",
	"shift": "Сменный зал",
	"gate": "Проходная",
	"interview": "Допросная",
	"archive": "Архив",
	"cls": "CLS-7",
	"copy": "Копировальная",
	"lockers": "Шкафчики",
}
const RU_WING_NUM := {
	"courtyard": "01", "canteen": "02", "lift": "03", "shift": "04", "cls": "05",
	"archive": "06", "interview": "07", "gate": "08", "copy": "09", "lockers": "10",
}
const FLOOR_MARK := Vector2(320, 268)
const DOOR_PLATE := {
	"W": Vector2(17, 157),
	"E": Vector2(558, 157),
	"N": Vector2(354, 84),
	"S": Vector2(337, 335),
}
var built := false
var rooms := {}
var people := {}
var stations := {}
var grid := AStarGrid2D.new()
var sealed := false
var chapter := 1
var remaining_break := 18.0
var schedule_time := 0.0
var snap_time := 0.0
var service_clock := 0.0
var service_leg := 0
var owen_phase := "break"
var cup := Node2D.new()
var campaign: Node
var player: CharacterBody2D
var ambient := AudioStreamPlayer.new()
var music := AudioStreamPlayer.new()
var sound := AudioStreamPlayer.new()
var footsteps := AudioStreamPlayer.new()
var audio_cache := {}
var overflow_board: Node2D
var copy_notice: Node2D
var seal_card := Sprite2D.new()
var previous_room := ""
var music_key := ""
var prev_window_owen := true
var prev_window_mara := true
var prev_window_elliot := true
var mara_called := false
var amber_glow: Polygon2D
var copy_glow: Polygon2D
var guide_ring := Line2D.new()
var world_tint := CanvasModulate.new()
var corridor_was_open := true
var gate_soft_seal := false
var _home_exit_said := false
## Chrono-Review past layer (archive, 22:14). Built on jump, freed on return.
const PAST_ROOM := "archive"
## "Second door" of the archive = east door to CLS-7 (local 624, 176..240).
const PAST_SPOTS := {"door": Vector2(566, 226), "ticket": Vector2(236, 312), "log": Vector2(162, 178)}
var in_past := false
var past_nodes: Array[Node] = []
var past_return := Vector2.INF
var _people_seen := {}
var _home_pulse: Tween

func _ready() -> void:
	y_sort_enabled = true
	add_to_group("wing_b")
	campaign = get_node_or_null("/root/NightCampaign")
	for i in IDS.size():
		var id: String = IDS[i]
		var room: Room = (load("res://scenes/rooms/"+id+".tscn") as PackedScene).instantiate()
		room.position = Vector2(i%COLS*640,floori(i/float(COLS))*368)
		add_child(room)
		rooms[id] = room
	make_station("courtyard",point("courtyard",202,120))
	make_station("gate",point("gate",459,153))
	make_station("terminal",point("shift",170,166))
	make_station("chrono_mark",point("archive",FLOOR_MARK.x,FLOOR_MARK.y))
	make_station("phone",point("shift",484,183))
	make_station("decrypt",point("archive",162,170))
	make_station("alibi",point("archive",426,276))
	make_station("cls7",point("cls",379,168))
	make_station("copy",point("copy",250,180))
	make_station("lockers",point("lockers",220,190))
	overflow_board = make_station("alibi",point("shift",225,284))
	overflow_board.prompt = "E · Выездной стол сверки"
	_build_home_door()
	copy_notice = make_station("decrypt",point("lift",342,345))
	copy_notice.prompt = "E · Прочесть акт опечатывания"
	seal_card.texture = load("res://assets/night/world/sealnotice.png")
	seal_card.position = point("lift",344,333)
	add_child(seal_card)
	build_cup()
	for id in ["clara","owen","elliot","mara","porter"]:
		var actor := Actor.new()
		actor.name = str(id).capitalize()
		actor.identity = id
		people[id] = actor
		add_child(actor)
		if id!="porter":
			make_station(str({"clara":"interview","mara":"canteen"}.get(id,id)),Vector2.ZERO,actor)
	actor_place("owen",OWEN_START)
	actor_place("clara",point("interview",242,171))
	actor_place("elliot",point("gate",488,154))
	actor_place("mara",point("canteen",480,157))
	actor_place("porter",point("gate",547,170))
	people.owen.arrived.connect(_owen_arrived)
	people.mara.arrived.connect(_mara_arrived)
	amber_glow = _light_pool(Color(0.9, 0.62, 0.28, 0.28), point("canteen", 470, 150))
	copy_glow = _light_pool(Color(0.55, 0.78, 0.82, 0.26), point("copy", 250, 168))
	add_child(ambient)
	add_child(music)
	add_child(sound)
	add_child(footsteps)
	footsteps.volume_db = -16
	ambient.volume_db = -23
	music.volume_db = -18
	sound.volume_db = -9
	sound.max_polyphony = 3
	ambient.bus = "SFX"
	music.bus = "Music"
	sound.bus = "SFX"
	footsteps.bus = "SFX"
	for id in ["archive","recorder","buzzer","step","ambient_floor","ambient_courtyard","cut","stitch","export","reject","pass","door","mark","music_night","music_duty","music_dawn","music_classical"]:
		var file := "res://assets/night/audio/"+str(id)+".wav"
		if ResourceLoader.exists(file): audio_cache[id] = load(file)
	ambient.finished.connect(func(): if ambient.stream: ambient.play())
	music.finished.connect(func(): if music.stream: music.play())
	GameBus.station_busy = false
	FlagStore.set_flag("player_room", room_at(SPAWN) if room_at(SPAWN) != "" else "courtyard")
	_build_ru_signage()
	_build_guide_ring()
	_build_phase_locks()
	world_tint.name = "WorldTint"
	add_child(world_tint)
	corridor_was_open = true
	refresh_world(true)
	_set_music(_music_key_now())
	if campaign: campaign.campaign_changed.connect(_on_campaign)
	FlagStore.flags_changed.connect(_on_flag)
	GameBus.station_closed.connect(_react_talk)
	built = true
	wing_ready.emit()
	if bool(FlagStore.get_flag("chrono_past", false)):
		# Saved mid-jump: the watch pulls the analyst back on load.
		call_deferred("_resume_after_load")
	print("[WING QA] WASD/arrows, Shift, E. Two-way circuits: court > canteen > lift > shift > CLS > archive > interview > gate > court. Use --wing-route-qa with --night-campaign-test for isolated physical navigation checks.")

func point(id: String,x: float,y: float) -> Vector2:
	return rooms[id].position+Vector2(x,y)

func room_at(p: Vector2) -> String:
	var c := Vector2i(floori(p.x/640),floori(p.y/368))
	return IDS[c.y*COLS+c.x] if c.x>=0 and c.x<COLS and c.y>=0 and c.y<2 else ""

func chapter_now() -> int:
	return int(campaign.chapter) if campaign else 1

func actor_place(id: String,p: Vector2) -> void:
	people[id].global_position = p
	people[id].path = PackedVector2Array()
	people[id].destination = Vector2.INF

func _build_home_door() -> void:
	var door := Spot.new()
	door.name = "HomeDoor"
	door.station_id = ""
	door.prompt = "E · Уйти домой"
	door.active = false
	door.before_open = func(_sid: String) -> void:
		FlagStore.set_flag("at_home", true)
		get_tree().change_scene_to_file("res://scenes/home/home.tscn")
	add_child(door)
	door.position = point("shift", 520, 200)
	if not stations.has("home_door"):
		stations["home_door"] = []
	stations["home_door"].append(door)
	var mark := ColorRect.new()
	mark.name = "HomeMark"
	mark.size = Vector2(22, 36)
	mark.position = Vector2(-11, -18)
	mark.color = Color("#f0bd80", 0.45)
	door.add_child(mark)
	_sync_home_exit()


func _home_exit_wanted() -> bool:
	return (
		chapter_now() <= 1
		and bool(FlagStore.get_flag("first_night_card", false))
		and bool(FlagStore.get_flag("chrono_seen", false))
		and not bool(FlagStore.get_flag("at_home", false))
	)


func _sync_home_exit() -> void:
	var want := _home_exit_wanted()
	var doors: Array = stations.get("home_door", [])
	for door in doors:
		door.active = want
		var mark := door.get_node_or_null("HomeMark") as ColorRect
		if mark == null:
			continue
		if want:
			_pulse_home_mark(mark)
		elif _home_pulse and _home_pulse.is_valid():
			_home_pulse.kill()
			mark.modulate = Color.WHITE
	# Defer radio: ResultCard «Закрыть смену» may set first_night_card then _go_home same frame.
	if want and not _home_exit_said:
		call_deferred("_announce_home_exit_if_needed")


func _announce_home_exit_if_needed() -> void:
	if _home_exit_said or not is_inside_tree() or not _home_exit_wanted():
		return
	_home_exit_said = true
	GameBus.announce_radio("Выход — дверь домой. E.")


func _pulse_home_mark(mark: ColorRect) -> void:
	if _home_pulse and _home_pulse.is_valid():
		_home_pulse.kill()
	mark.modulate = Color(1.2, 1.05, 0.85, 1.0)
	_home_pulse = create_tween()
	_home_pulse.set_loops()
	_home_pulse.tween_property(mark, "modulate:a", 0.35, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_home_pulse.tween_property(mark, "modulate:a", 1.0, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _build_ru_signage() -> void:
	for room_id in RU_DOORS:
		if not rooms.has(room_id):
			continue
		var room: Node2D = rooms[room_id]
		var dirs: Dictionary = RU_DOORS[room_id]
		for dir in dirs:
			_ru_door_plate(room, str(dir), str(dirs[dir]))
	_mask_courtyard_english()
	for rid in RU_FLOOR:
		if rooms.has(rid):
			_mask_interior_floor(rooms[rid], rid)
	for rid in IDS:
		_floor_mark(rooms[rid], str(rid))


func _mask_interior_floor(room: Node2D, rid: String) -> void:
	## English already erased from the PNG (tools/clean_room_signs.py): plain captions only.
	var title: String = RU_FLOOR[rid]
	var num: String = str(RU_WING_NUM.get(rid, "00"))
	var fs_top := mini(18, maxi(11, 230 / maxi(title.length(), 1)))
	_sign_label(room, "Халден / B-" + num, Vector2(56, 37), 8, Color("#a8bcb4"))
	_sign_label(room, title, Vector2(30, 55), fs_top, Color("#f4c783"))
	if rid == "gate":
		_sign_label(room, "вход", Vector2(549, 72), 11, Color("#e6e5ce"))
	elif rid == "interview":
		_sign_label(room, "запись", Vector2(524, 50), 11, Color("#f0bd80"))


func _sign_label(room: Node2D, text: String, at: Vector2, font_size: int, tone: Color) -> Label:
	var lab := Label.new()
	lab.text = text
	lab.position = at
	lab.add_theme_font_size_override("font_size", font_size)
	lab.add_theme_color_override("font_color", tone)
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lab.z_index = -2
	room.add_child(lab)
	return lab


func _floor_mark(room: Node2D, rid: String) -> void:
	## Chrono-Review coordinates painted on the floor: X · Y · Z = column · row · room.
	var mark := str(campaign.call("room_mark", rid)) if campaign and campaign.has_method("room_mark") else ""
	if mark == "":
		return
	var box := Node2D.new()
	box.name = "FloorMark"
	box.z_index = -2
	box.position = Vector2(286, 236) if rid == "courtyard" else FLOOR_MARK
	room.add_child(box)
	var frame := Line2D.new()
	frame.points = PackedVector2Array([Vector2(-68, -13), Vector2(68, -13), Vector2(68, 16), Vector2(-68, 16)])
	frame.closed = true
	frame.width = 1.0
	frame.default_color = Color("#8a9990", 0.55)
	box.add_child(frame)
	var lab := Label.new()
	lab.text = mark
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab.position = Vector2(-68, -13)
	lab.size = Vector2(136, 18)
	lab.add_theme_font_size_override("font_size", 14)
	lab.add_theme_color_override("font_color", Color("#9fb0a8", 0.85))
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(lab)
	var sub := Label.new()
	sub.text = "B-%s · %s" % [str(RU_WING_NUM.get(rid, "00")), str(RU_FLOOR.get(rid, "двор")).to_lower()]
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.position = Vector2(-68, 3)
	sub.size = Vector2(136, 12)
	sub.add_theme_font_size_override("font_size", 8)
	sub.add_theme_color_override("font_color", Color("#8a9990", 0.75))
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(sub)


func _ru_door_plate(room: Node2D, dir: String, caption: String) -> void:
	var at: Vector2 = DOOR_PLATE[dir]
	var plate := ColorRect.new()
	plate.name = "RuDoorMask" + dir
	plate.position = at
	plate.size = Vector2(maxi(72, caption.length() * 7 + 14), 14)
	plate.color = Color("#253b40")
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.z_index = 3
	room.add_child(plate)
	var edge := ColorRect.new()
	edge.position = Vector2(0, 13)
	edge.size = Vector2(plate.size.x, 1)
	edge.color = Color("#78918a")
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_child(edge)
	var lab := Label.new()
	lab.name = "RuDoorLabel" + dir
	lab.text = caption
	lab.position = at + Vector2(4, -1)
	lab.add_theme_font_size_override("font_size", 10)
	lab.add_theme_color_override("font_color", Color("#c4cbb7"))
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lab.z_index = 4
	room.add_child(lab)


func _mask_courtyard_english() -> void:
	if not rooms.has("courtyard"):
		return
	var room: Node2D = rooms.courtyard
	_sign_label(room, "ХАЛДЕН / СТОЛОВАЯ", Vector2(50, 41), 11, Color("#f4c783"))
	_sign_label(room, "ворота", Vector2(589, 72), 9, Color("#c4cbb7"))


func make_station(id: String,p: Vector2,host: Node2D = null) -> Spot:
	var s := Spot.new()
	s.name = "Use"+id.capitalize()
	s.station_id = id
	s.prompt = "E · "+str(NAMES[id])
	s.before_open = _before_open
	(host if host else self).add_child(s,true)
	s.position = p
	if not stations.has(id): stations[id] = []
	stations[id].append(s)
	return s

func build_cup() -> void:
	add_child(cup)
	cup.position = Vector2(207,96)
	cup.z_index = 1
	for part in [[0,0,6,6,"e5c59c"],[1,5,4,2,"9e8a73"],[6,1,3,1,"d9bb96"],[8,2,1,2,"d9bb96"],[6,4,2,1,"d9bb96"],[1,0,4,1,"675347"]]:
		var rect := Polygon2D.new()
		var r := Rect2(part[0],part[1],part[2],part[3])
		rect.polygon = PackedVector2Array([r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)])
		rect.color = Color(part[4])
		cup.add_child(rect)

func _before_open(id: String) -> void:
	if id in ["courtyard","canteen","lift","shift","gate","interview","archive","cls","terminal","phone","copy","lockers"]:
		play_sound("door")
	if id in ["interview","decrypt","cls7","gate","chrono_mark"] or id.begins_with("past_"): play_sound("recorder")
	if id == "owen":
		FlagStore.set_flag("owen_private",owen_phase=="break" and chapter==1)
		FlagStore.set_flag("owen_in_courtyard",owen_phase=="break" and chapter==1)
	snapshot_people()
	if player and campaign: campaign.player_pos = player.global_position

func play_sound(id: String) -> void:
	if not audio_cache.has(id) or DisplayServer.get_name()=="headless": return
	if id=="step":
		footsteps.stream = audio_cache[id]
		footsteps.play()
		return
	sound.stream = audio_cache[id]
	sound.play()

func _react_talk(id: String) -> void:
	var who := ""
	match id:
		"interview":
			who = "clara"
		"owen":
			who = "owen"
		"elliot":
			who = "elliot"
		"canteen":
			who = "mara"
	if who == "" or not people.has(who):
		return
	var nudge: Vector2 = people[who].global_position + Vector2(28, 16)
	send_actor(who, nudge, "work")
	play_sound("door")


func _on_flag(key: String,_value: Variant) -> void:
	if key in ["first_night_card", "at_home", "chrono_seen"]:
		_sync_home_exit()
	if key == "chrono_past":
		if bool(_value) and not in_past:
			enter_past()
		elif not bool(_value) and in_past:
			exit_past()
	if key.begins_with("chrono_ev_") and bool(_value):
		mark_past_taken(key.trim_prefix("chrono_ev_"))
	if key == "copy_alarm" and bool(_value):
		GameBus.announce_radio("Копировальная: грязный шов. Мара идёт к валу.")
		send_actor("mara", point("copy", 320, 208), "work")
		mara_called = true
		return
	if key in ["cls_result","dirty_export","access_archive","clara_hard","phoned_elliot","tipped_owen","shift_ticks"]:
		refresh_world(false)

func _on_campaign() -> void:
	var fresh: bool = not campaign.player_pos.is_finite()
	var load_pos: bool = player and player.global_position.distance_to(campaign.player_pos)>2
	refresh_world(fresh or load_pos)
	if player and (fresh or load_pos):
		player.global_position = safe_spawn(campaign.player_pos)
		player.get_node("Camera2D").reset_smoothing()

func refresh_world(restore: bool) -> void:
	var old_chapter := chapter
	chapter = chapter_now()
	var result := str(FlagStore.get_flag("cls_result","none"))
	var lock := chapter>=2 and (result in ["pass_dirty","fail"] or bool(FlagStore.get_flag("dirty_export",false)) or not bool(FlagStore.get_flag("access_archive",true)))
	var changed := sealed!=lock
	sealed = lock
	rooms.archive.set_sealed(sealed)
	stations.alibi[0].active = not sealed
	stations.decrypt[0].active = not sealed
	overflow_board.active = sealed
	copy_notice.active = sealed
	seal_card.visible = sealed
	var corridor_open := chapter >= 2 or bool(FlagStore.get_flag("corridor_open", false)) or bool(FlagStore.get_flag("case0_done", false))
	var corridor_changed := corridor_was_open != corridor_open
	corridor_was_open = corridor_open
	_apply_corridor_lock(not corridor_open)
	gate_soft_seal = sealed and result in ["pass_dirty", "fail"]
	if rooms.has("gate"):
		rooms.gate.set_phase_lock(gate_soft_seal)
	_apply_world_tint()
	if grid.region.size == Vector2i.ZERO or changed or corridor_changed:
		rebuild_navigation()
	elif gate_soft_seal:
		rebuild_navigation()
	var saved: Dictionary = FlagStore.get_flag("wing_people",{})
	if restore:
		var same := int(saved.get("chapter",-1))==chapter
		for id in people:
			var xy: Array = saved.get(id,[]) if same else []
			if xy.size()==2 and walkable(Vector2(xy[0],xy[1])):
				actor_place(id,Vector2(xy[0],xy[1]))
			else:
				actor_place(id,{"clara":point("interview",242,171),"owen":OWEN_START,"elliot":point("gate",488,154),"mara":point("canteen",480,157),"porter":point("gate",547,170)}[id])
		owen_phase = str(saved.get("phase","break")) if same else "break"
		remaining_break = float(saved.get("break",18.0)) if same else 18.0
	if chapter>1: owen_phase = "duty"
	elif int(FlagStore.get_flag("shift_ticks",6))<=4 and owen_phase=="break":
		end_break()
	cup.visible = owen_phase!="break"
	if player and sealed and room_at(player.global_position)=="archive":
		player.global_position = point("lift",320,324)
		if campaign: campaign.player_pos = player.global_position
	for id in people:
		if sealed and room_at(people[id].global_position)=="archive":
			actor_place(id,point("lift",342,324))
		elif changed:
			actor_place(id,people[id].global_position)
	if old_chapter!=chapter or restore or changed: schedule_time = 0
	if old_chapter!=chapter and not restore:
		_chapter_radio(old_chapter, chapter, result)
	if changed and sealed and not restore:
		GameBus.announce_radio("Архив опечатан. Копия журнала — у Мары. Сверка временно в сменном зале.")
		if gate_soft_seal:
			GameBus.announce_radio("Проходная на замке до утра. Обход — через двор.")
	if corridor_changed and corridor_was_open and not restore:
		GameBus.announce_radio("Открыли служебный коридор: копировальная и шкафчики.")
		play_sound("door")
	refresh_schedules()
	_apply_wing_residue(result)
	_sync_schedule_windows(true)
	_set_music(_music_key_now())


func _build_phase_locks() -> void:
	rooms.shift.ensure_phase_lock("E", Rect2(624, 176, 16, 64))
	rooms.copy.ensure_phase_lock("W", Rect2(0, 176, 16, 64))
	rooms.copy.ensure_phase_lock("S", Rect2(288, 352, 64, 16))
	rooms.lockers.ensure_phase_lock("N", Rect2(288, 95, 64, 12))
	rooms.lockers.ensure_phase_lock("W", Rect2(0, 176, 16, 64))
	rooms.cls.ensure_phase_lock("E", Rect2(624, 176, 16, 64))
	rooms.gate.ensure_phase_lock("E", Rect2(624, 176, 16, 64))


func _apply_corridor_lock(locked: bool) -> void:
	rooms.shift.set_phase_lock(locked)
	rooms.copy.set_phase_lock(locked)
	rooms.lockers.set_phase_lock(locked)
	rooms.cls.set_phase_lock(locked)
	if stations.has("copy"):
		for s in stations.copy:
			s.active = not locked
	if stations.has("lockers"):
		for s in stations.lockers:
			s.active = not locked


func _apply_world_tint() -> void:
	var low := chapter <= 1 and int(FlagStore.get_flag("shift_ticks", 6)) <= 2
	if chapter >= 4:
		world_tint.color = Color(1.08, 0.98, 0.86)
	elif chapter >= 2:
		world_tint.color = Color(0.82, 0.9, 0.96)
	elif low:
		world_tint.color = Color(0.92, 0.84, 0.84)
	else:
		world_tint.color = Color(0.94, 0.96, 0.98)


func _apply_wing_residue(result: String) -> void:
	var detained := chapter >= 2 and result == "pass_system"
	var residue := str(FlagStore.get_flag("wing_residue",""))
	var mark := chapter >= 3 or residue.contains("f0:")
	var tone := Color.WHITE
	if chapter >= 4:
		mark = true
		tone = Color("#f0bd80")
	elif result == "pass_dirty":
		tone = Color("#d48370")
	rooms.shift.highlight_prop("printer", tone, mark and result != "pass_system")
	rooms.lockers.highlight_prop("board", tone, mark)
	rooms.gate.highlight_prop("trolley", Color("#a8cdc4"), detained)
	rooms.interview.highlight_prop("post", Color("#d48370"), bool(FlagStore.get_flag("missed_owen", false)) or bool(FlagStore.get_flag("clara_hard", false)))
	rooms.canteen.highlight_prop("hatch", Color("#f0bd80"), bool(FlagStore.get_flag("missed_mara", false)))
	if chapter >= 2:
		rooms.courtyard.highlight_prop("drum", Color("#be695a"), result == "pass_dirty" or result == "fail")
	cup.visible = owen_phase != "break"
	if bool(FlagStore.get_flag("missed_elliot", false)) and people.has("porter"):
		people.porter.gesture = "work"


func _has_mara_contact() -> bool:
	if bool(FlagStore.get_flag("morning_mara_talk", false)):
		return true
	if not campaign or not (campaign.get("_n") is Dictionary):
		return false
	var n: Dictionary = campaign._n
	if str(n.get("mara_note","")) != "":
		return true
	for bag in n.get("papers", []):
		if bag is Dictionary and (bag.has("teeth") or bag.has("carbon") or bag.has("invoice")):
			return true
	return false


func _sync_schedule_windows(restore: bool = false) -> void:
	var owen_open := chapter == 1 and owen_phase == "break"
	var mara_open := (int(service_leg) % 3 == 0) or sealed
	var elliot_open := bool(people.elliot.visible) and (int(service_leg) % 3 != 2)
	if not restore:
		if prev_window_owen and not owen_open and not bool(FlagStore.get_flag("tipped_owen", false)):
			if chapter == 1:
				FlagStore.set_flag("missed_owen", true)
		if prev_window_mara and not mara_open and chapter >= 2 and not _has_mara_contact():
			FlagStore.set_flag("missed_mara", true)
		if prev_window_elliot and not elliot_open and people.elliot.visible and chapter >= 2:
			if not bool(FlagStore.get_flag("phoned_elliot", false)) and not bool(FlagStore.get_flag("gate_rupture_known", false)):
				FlagStore.set_flag("missed_elliot", true)
	prev_window_owen = owen_open
	prev_window_mara = mara_open
	prev_window_elliot = elliot_open
	FlagStore.set_flag("window_owen", owen_open)
	FlagStore.set_flag("window_mara", mara_open)
	FlagStore.set_flag("window_elliot", elliot_open)


func _chapter_radio(from_ch: int, to_ch: int, result: String) -> void:
	match to_ch:
		2:
			match result:
				"pass_clean":
					GameBus.announce_radio("Смена 02. Чистая квитанция в папке. Новая опись уже на столе.")
				"pass_dirty":
					GameBus.announce_radio("Смена 02. Монтажная вставка отмечена. Архив закрыт до сверки.")
				"pass_system":
					GameBus.announce_radio("Смена 02. Согласованная версия подшита. Вейна нет на этаже.")
				"fail":
					GameBus.announce_radio("Смена 02. Дело снято со смены. Утренний пакет всё равно ждёт.")
				_:
					GameBus.announce_radio("Смена 02. Новая папка в сменном зале.")
		3:
			GameBus.announce_radio("Смена 03. Ваша табличка стоит с другой стороны стола.")
		4:
			GameBus.announce_radio("Смена 04. Комиссия ждёт подпись. Карандаш — с двумя концами.")
		_:
			pass
	if from_ch > 0:
		play_sound("buzzer")

func end_break() -> void:
	if owen_phase!="break": return
	owen_phase = "lift"
	cup.show()
	play_sound("buzzer")
	GameBus.announce_radio("Зуммер перерыва. Оуэн оставляет кружку на подоконнике и идёт к лифту.")
	snapshot_people()
	refresh_schedules()

func _mara_arrived() -> void:
	if not mara_called:
		return
	mara_called = false
	send_actor("mara", point("canteen", 480, 157), "work")
	FlagStore.set_flag("copy_alarm", false)

func _light_pool(tint: Color, at: Vector2) -> Polygon2D:
	var pool := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 14:
		var a := TAU * float(i) / 14.0
		pts.append(Vector2(cos(a) * 78.0, sin(a) * 40.0))
	pool.polygon = pts
	pool.color = tint
	pool.z_index = 4
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	pool.material = mat
	pool.position = at
	pool.visible = false
	add_child(pool)
	return pool

func _owen_arrived() -> void:
	if owen_phase=="lift":
		owen_phase = "keys"
		schedule_time = 0
		people.owen.row = 3
		snapshot_people()

func send_actor(id: String,target: Vector2,gesture: String) -> void:
	var a: Actor = people[id]
	a.gesture = gesture
	if a.destination.distance_to(target)<1: return
	var route := route_between(a.global_position,target)
	if route.size()>0: a.assign_route(route,target)

func refresh_schedules() -> void:
	# Mara / porter: three-stop loops so the wing breathes without scripted cutscenes.
	var mara_stops := [
		point("canteen",480,157),
		point("canteen",530,181),
		point("canteen",457,276),
	]
	var porter_stops := [
		point("gate",547,170),
		point("gate",493,269),
		point("gate",506,282),
	]
	if sealed:
		mara_stops[2] = point("lift",342,300)
	if chapter >= 3:
		porter_stops[2] = point("gate",459,153)
	var leg := int(service_leg) % 3
	send_actor("mara", mara_stops[leg], "work")
	send_actor("porter", porter_stops[leg], "work" if leg != 1 else "idle")
	var hard := bool(FlagStore.get_flag("clara_hard",false))
	var called := bool(FlagStore.get_flag("phoned_elliot",false))
	var tired := int(FlagStore.get_flag("shift_ticks",6))<=2
	if owen_phase in ["lift","keys"]:
		send_actor("owen",point("lift",412,127),"work")
	elif owen_phase=="duty":
		var pos := point("interview",156,160) if called else point("shift",222,246)
		send_actor("owen",pos,"work")
	else:
		people.owen.row = 1
		people.owen.gesture = "idle"
	var clara_pos := point("interview",242,171)
	if hard:
		clara_pos = point("lift",341,323) if sealed else point("archive",214,149)
	if chapter>=3: clara_pos = point("interview",242,171)
	send_actor("clara",clara_pos,"work")
	var detained := chapter>=2 and str(FlagStore.get_flag("cls_result",""))=="pass_system"
	people.elliot.visible = not detained
	stations.elliot[0].active = not detained
	if not detained:
		var pos := point("lift",549,158) if (tired or called) else point("gate",488,154)
		send_actor("elliot",pos,"work")

func snapshot_people() -> void:
	var state := {"chapter":chapter,"phase":owen_phase,"break":remaining_break}
	for id in people:
		var p: Vector2 = people[id].global_position
		state[id] = [snappedf(p.x,0.1),snappedf(p.y,0.1)]
	FlagStore.flags["wing_people"] = state

func _physics_process(delta: float) -> void:
	if not built or GameBus.station_busy: return
	if in_past:
		_hold_in_past()
	service_clock += delta
	if service_clock >= 12:
		service_clock = 0
		service_leg = (int(service_leg) + 1) % 3
		refresh_schedules()
		_sync_schedule_windows()
		_apply_wing_residue(str(FlagStore.get_flag("cls_result","none")))
	if owen_phase=="break":
		remaining_break -= delta
		if remaining_break<=0: end_break()
	elif owen_phase=="keys":
		schedule_time += delta
		if schedule_time>10:
			owen_phase = "duty"
			refresh_schedules()
	snap_time += delta
	if snap_time>0.25:
		snap_time = 0
		snapshot_people()
		if player:
			var loc := room_at(player.global_position)
			if loc!=previous_room:
				previous_room = loc
				FlagStore.set_flag("player_room", loc)
				if amber_glow: amber_glow.visible = loc == "canteen"
				if copy_glow: copy_glow.visible = loc == "copy"
				var key := _ambient_key(loc)
				var track: AudioStream = audio_cache.get(key)
				if ambient.stream!=track:
					ambient.stream = track
					if track and DisplayServer.get_name()!="headless": ambient.play()
				_set_music(_music_key_now())
	_aim_guide()

func _build_guide_ring() -> void:
	var pts := PackedVector2Array()
	for i in 18:
		var a := TAU * float(i) / 18.0
		pts.append(Vector2(cos(a), sin(a)) * 20.0)
	guide_ring.points = pts
	guide_ring.closed = true
	guide_ring.width = 5.0
	var low := chapter <= 1 and int(FlagStore.get_flag("shift_ticks", 6)) <= 2
	guide_ring.default_color = Color("#be695a") if low else Color("#f0bd80")
	guide_ring.z_index = 8
	guide_ring.visible = false
	add_child(guide_ring)

func _aim_guide() -> void:
	if campaign == null or not campaign.has_method("guide"):
		guide_ring.visible = false
		return
	var g: Dictionary = campaign.guide()
	var who := str(g.get("who", ""))
	var low := chapter <= 1 and int(FlagStore.get_flag("shift_ticks", 6)) <= 2
	var hot := Color("#be695a") if low else Color("#f0bd80")
	guide_ring.default_color = hot
	for id in people:
		people[id].sprite.modulate = hot if id == who else Color.WHITE
	var at := Vector2.INF
	var here := room_at(player.global_position) if player else str(FlagStore.get_flag("player_room", ""))
	var want := str(g.get("room", ""))
	if who != "" and people.has(who) and people[who].visible and room_at(people[who].global_position) == here:
		at = people[who].global_position
	elif str(g.get("spot", "")) != "" and here == want:
		at = station_position(str(g.get("spot", "")))
	elif want != "" and here != "" and here != want:
		at = _door_toward(here, want)
	elif who != "" and people.has(who) and people[who].visible:
		at = people[who].global_position
	else:
		at = station_position(str(g.get("spot", "")))
	guide_ring.visible = at.is_finite()
	if not at.is_finite():
		return
	guide_ring.global_position = at + Vector2(0, -2)
	var pulse := 1.0 + 0.14 * sin(float(Time.get_ticks_msec()) / 170.0)
	var on_door := want != "" and here != "" and here != want
	guide_ring.scale = Vector2(pulse, pulse if on_door else pulse * 0.42)


func _door_toward(from_id: String, to_id: String) -> Vector2:
	## Put the ring on the exit gap that reduces grid distance to target.
	if not rooms.has(from_id) or not rooms.has(to_id):
		return Vector2.INF
	var fi := IDS.find(from_id)
	var ti := IDS.find(to_id)
	if fi < 0 or ti < 0:
		return Vector2.INF
	var fx := fi % COLS
	var fy := int(fi / float(COLS))
	var tx := ti % COLS
	var ty := int(ti / float(COLS))
	var local := Vector2(320, 208)
	if ty > fy:
		local = Vector2(320, 340)
	elif ty < fy:
		local = Vector2(320, 120)
	elif tx > fx:
		local = Vector2(600, 208)
	elif tx < fx:
		local = Vector2(40, 208)
	return rooms[from_id].position + local

func walkable(p: Vector2) -> bool:
	var id := room_at(p)
	return id!="" and rooms[id].free_at(p-rooms[id].position)

func safe_spawn(p: Vector2) -> Vector2:
	if not p.is_finite() or not walkable(p): return SPAWN
	if sealed and room_at(p)=="archive": return point("lift",320,324)
	return p

func rebuild_navigation() -> void:
	grid.region = Rect2i(0,0,COLS*40,46)
	grid.cell_size = Vector2(16,16)
	grid.offset = Vector2(8,8)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	grid.update()
	for y in range(46):
		for x in range(COLS*40):
			var c := Vector2i(x,y)
			grid.set_point_solid(c,not walkable(grid.get_point_position(c)))

func nearest_cell(p: Vector2) -> Vector2i:
	var cell := Vector2i((p/16).floor())
	var best := Vector2i(-1,-1)
	var distance := INF
	for y in range(-2,3):
		for x in range(-2,3):
			var c := cell+Vector2i(x,y)
			if not grid.region.has_point(c) or grid.is_point_solid(c): continue
			var dist := p.distance_squared_to(grid.get_point_position(c))
			if dist<distance:
				distance = dist
				best = c
	return best

func _ambient_key(loc: String) -> String:
	match loc:
		"courtyard", "canteen":
			return "ambient_courtyard"
		"archive", "cls", "interview", "lockers", "copy":
			return "archive"
		_:
			return "ambient_floor"


func _music_key_now() -> String:
	if chapter >= 4:
		return "music_dawn"
	if chapter <= 1 and int(FlagStore.get_flag("shift_ticks", 6)) <= 2:
		return "music_duty"
	if audio_cache.has("music_classical"):
		return "music_classical"
	if previous_room in ["courtyard", "canteen"] or owen_phase == "break":
		return "music_night"
	return "music_duty"


func _set_music(key: String) -> void:
	if key == "" or key == music_key:
		return
	if not audio_cache.has(key):
		return
	music_key = key
	music.stream = audio_cache[key]
	if DisplayServer.get_name() != "headless":
		music.play()


## Public QA APIs. Paths use the same feet clearance as real walking NPCs.
func route_between(from: Vector2,to: Vector2) -> PackedVector2Array:
	var start := nearest_cell(from)
	var end := nearest_cell(to)
	if start.x<0 or end.x<0: return PackedVector2Array()
	var path := grid.get_point_path(start,end)
	if path.size()>0 and walkable(to): path.append(to)
	return path

func station_position(id: String) -> Vector2:
	for spot in stations.get(id,[]):
		if spot.active: return spot.global_position
	return Vector2.INF

func station_route(id: String,from: Vector2 = SPAWN) -> PackedVector2Array:
	var p := station_position(id)
	return route_between(from,p) if p.is_finite() else PackedVector2Array()

func route_report() -> Dictionary:
	var report := {}
	for id in stations:
		report[id] = station_route(id).size()
	return report


func _resume_after_load() -> void:
	if campaign and campaign.has_method("chrono_return"):
		campaign.call("chrono_return")


func enter_past() -> void:
	## 22:14 in the archive: live cast hidden, three amber traces to read.
	if in_past or not rooms.has(PAST_ROOM):
		return
	in_past = true
	past_return = player.global_position if player else Vector2.INF
	_people_seen.clear()
	for id in people:
		_people_seen[id] = people[id].visible
		people[id].visible = false
		for spot in stations.get(str({"clara":"interview","mara":"canteen"}.get(id, id)), []):
			if spot.get_parent() == people[id]:
				spot.active = false
	for id in ["decrypt", "alibi", "chrono_mark"]:
		for spot in stations.get(id, []):
			spot.active = false
	world_tint.color = Color(0.84, 0.74, 1.06)
	var ghost := Actor.new()
	ghost.name = "PastMara"
	ghost.identity = "mara"
	ghost.gesture = "walk"
	ghost.row = 2
	ghost.modulate = Color(0.85, 0.75, 1.25, 0.62)
	add_child(ghost)
	ghost.set_physics_process(false)
	ghost.global_position = point(PAST_ROOM, 470, 214)
	past_nodes.append(ghost)
	var drift := ghost.create_tween().set_loops()
	drift.tween_property(ghost, "global_position", point(PAST_ROOM, 606, 214), 2.8)
	drift.tween_property(ghost, "modulate:a", 0.0, 0.5)
	drift.tween_callback(func() -> void: ghost.global_position = point(PAST_ROOM, 470, 214))
	drift.tween_property(ghost, "modulate:a", 0.62, 0.5)
	var anim := Timer.new()
	anim.wait_time = 0.12
	anim.autostart = true
	anim.timeout.connect(func() -> void: ghost.animate("walk", 0.12))
	ghost.add_child(anim)
	var ticket := Polygon2D.new()
	ticket.polygon = PackedVector2Array([Vector2(-6, -3), Vector2(6, -4), Vector2(7, 3), Vector2(-5, 4)])
	ticket.color = Color("#f0bd80")
	ticket.position = point(PAST_ROOM, PAST_SPOTS.ticket.x, PAST_SPOTS.ticket.y - 4)
	ticket.z_index = 1
	add_child(ticket)
	past_nodes.append(ticket)
	for ev in PAST_SPOTS:
		var at: Vector2 = PAST_SPOTS[ev]
		var glow := _past_glow(point(PAST_ROOM, at.x, at.y - 6))
		glow.name = "PastGlow_" + str(ev)
		glow.visible = not bool(FlagStore.get_flag("chrono_ev_" + str(ev), false))
		past_nodes.append(glow)
		var spot := make_station("past_" + str(ev), point(PAST_ROOM, at.x, at.y))
		past_nodes.append(spot)
	if player:
		player.global_position = point(PAST_ROOM, 320, 300)
		player.get_node("Camera2D").reset_smoothing()
		if campaign: campaign.player_pos = player.global_position
	FlagStore.set_flag("player_room", PAST_ROOM)
	play_sound("archive")
	GameBus.chrono_jump.emit(true)


func _past_glow(at: Vector2) -> Polygon2D:
	var pool := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 12:
		var a := TAU * float(i) / 12.0
		pts.append(Vector2(cos(a) * 16.0, sin(a) * 7.0))
	pool.polygon = pts
	pool.color = Color(0.94, 0.74, 0.5, 0.45)
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	pool.material = mat
	pool.position = at
	pool.z_index = 2
	add_child(pool)
	var pulse := pool.create_tween().set_loops()
	pulse.tween_property(pool, "modulate:a", 0.35, 0.6).set_trans(Tween.TRANS_SINE)
	pulse.tween_property(pool, "modulate:a", 1.0, 0.6).set_trans(Tween.TRANS_SINE)
	return pool


func mark_past_taken(ev: String) -> void:
	for node in past_nodes:
		if is_instance_valid(node) and str(node.name) == "PastGlow_" + ev:
			node.visible = false


func _hold_in_past() -> void:
	if player == null:
		return
	if room_at(player.global_position) != PAST_ROOM:
		player.global_position = point(PAST_ROOM, 320, 300)
		player.get_node("Camera2D").reset_smoothing()
		GameBus.announce_radio("22:14 держит тебя в архиве. R — вернуться.")


func exit_past() -> void:
	if not in_past:
		return
	in_past = false
	for node in past_nodes:
		if is_instance_valid(node):
			node.queue_free()
	past_nodes.clear()
	for ev in PAST_SPOTS:
		stations.erase("past_" + str(ev))
	for id in people:
		people[id].visible = bool(_people_seen.get(id, true))
		for spot in stations.get(str({"clara":"interview","mara":"canteen"}.get(id, id)), []):
			if spot.get_parent() == people[id]:
				spot.active = true
	for spot in stations.get("chrono_mark", []):
		spot.active = true
	if player:
		var back := past_return if past_return.is_finite() and walkable(past_return) else point(PAST_ROOM, 320, 300)
		player.global_position = back
		player.get_node("Camera2D").reset_smoothing()
		if campaign: campaign.player_pos = player.global_position
	refresh_world(false)
	play_sound("pass")
	GameBus.chrono_jump.emit(false)
