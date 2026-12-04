extends Node
## Run from the actual main scene: --headless -- --wing-route-qa --night-campaign-test
var errors: Array[String] = []
var transitions := {}
var opened := ""

func walk_route(wing: Node,player: CharacterBody2D,path: PackedVector2Array,label: String) -> bool:
	if path.is_empty():
		errors.append(label+": navigation has no path")
		return false
	for goal in path:
		var before := wing.room_at(player.global_position) as String
		while player.global_position.distance_to(goal)>.05:
			var d := player.global_position.direction_to(goal)*minf(6.0,player.global_position.distance_to(goal))
			if player.move_and_collide(d):
				errors.append("%s: real collision at %s toward %s"%[label,player.global_position,goal])
				return false
		var after := wing.room_at(player.global_position) as String
		if before!=after: transitions[before+">"+after] = true
	return true

func use(wing: Node,player: CharacterBody2D,id: String) -> void:
	var route: PackedVector2Array = wing.station_route(id,player.global_position)
	if not walk_route(wing,player,route,id): return
	opened = ""
	var used: String = player.use_nearby()
	if used!=id or opened!=id or not GameBus.station_busy:
		errors.append("%s: expected actual station signal, got %s/%s"%[id,used,opened])
	if GameBus.station_busy: GameBus.close_station(opened)

func run(wing: Node,player: CharacterBody2D) -> void:
	await get_tree().physics_frame
	var camp: Node = wing.campaign
	if not camp and ResourceLoader.exists("res://scripts/autoload/night_campaign.gd"):
		camp = Node.new()
		camp.set_script(load("res://scripts/autoload/night_campaign.gd"))
		camp.name = "NightCampaign"
		get_tree().root.add_child(camp)
		wing.campaign = camp
		player.campaign = camp
		camp.campaign_changed.connect(wing._on_campaign)
	if not camp:
		errors.append("NightCampaign unavailable; sealed-route integration not verified")
	if camp:
		camp.slot = "user://wing-route-qa.save"
		camp.chapter = 1
		camp.set("_n",camp.call("_fresh"))
	FlagStore.flags.erase("wing_people")
	for k in ["clara_hard","dirty_export","phoned_elliot"]:
		FlagStore.flags[k] = false
	FlagStore.flags.merge({
		"shift_ticks": 6,
		"access_archive": true,
		"cls_result": "none",
		"case0_done": false,
		"corridor_open": false,
		"night_summary": "",
	}, true)
	if camp:
		camp.chapter = 1
	wing.refresh_world(true)
	player.global_position = wing.SPAWN
	# N1 phase: copy/lockers must stay closed until CLS.
	if not wing.route_between(player.global_position, wing.point("copy", 320, 208)).is_empty():
		errors.append("N1 corridor should block copy")
	FlagStore.set_flag("corridor_open", true)
	wing.refresh_world(false)
	for move in [["move_forward",Vector2.UP,3],["move_back",Vector2.DOWN,0],["move_left",Vector2.LEFT,1],["move_right",Vector2.RIGHT,2]]:
		Input.action_press(move[0])
		player._physics_process(1.0/60)
		if player.velocity.normalized().distance_to(move[1])>.001 or player.cast.row!=move[2]:
			errors.append("Input/animation mismatch: "+move[0])
		Input.action_release(move[0])
	Input.action_press("move_forward")
	Input.action_press("move_right")
	player._physics_process(1.0/60)
	if absf(player.velocity.length()-player.walk_speed)>.01: errors.append("Diagonal walking speed mismatch")
	Input.action_release("move_forward")
	Input.action_release("move_right")
	GameBus.station_opened.connect(func(id: String): opened=id)
	# Explicit neighboring room centers force all ten door pairs in both directions.
	for room_id in ["courtyard","canteen","lift","shift","cls","archive","interview","gate","courtyard",
		"gate","interview","canteen","interview","archive","lift","archive","cls","shift","lift","canteen","courtyard"]:
		var dest: Vector2 = wing.point(room_id,320,208)
		walk_route(wing,player,wing.route_between(player.global_position,dest),"door "+room_id)
	for extra in ["shift","copy","lockers","cls","lockers","copy","shift"]:
		var dest: Vector2 = wing.point(extra,320,208)
		walk_route(wing,player,wing.route_between(player.global_position,dest),"door "+extra)
	if transitions.size()!=26: errors.append("Expected 26 directed doors, got %d"%transitions.size())
	for id in ["courtyard","owen","canteen","gate","elliot","interview","decrypt","alibi","cls7","phone","terminal","copy","lockers"]:
		use(wing,player,id)
	if not bool(FlagStore.get_flag("owen_private",false)): errors.append("Courtyard conversation not private")
	wing.end_break()
	for i in 2000:
		wing.people.owen._physics_process(.02)
		if wing.owen_phase=="keys": break
	if wing.owen_phase!="keys" or not wing.cup.visible or wing.room_at(wing.people.owen.global_position)!="lift":
		errors.append("Owen failed to leave his cup and walk to the lift")
	use(wing,player,"owen")
	if bool(FlagStore.get_flag("owen_private",true)): errors.append("Late Owen still private")
	if camp:
		FlagStore.set_flag("first_night_card", true)
		if not camp.advance_case("pass_dirty"):
			errors.append("Could not save the actual dirty verdict")
		wing.refresh_world(false)
		if not wing.sealed or not wing.route_between(player.global_position,wing.point("archive",320,208)).is_empty():
			errors.append("Dirty archive accessible")
		for block in [[Vector2(320,82),Vector2.DOWN*32],[Vector2(-12,205),Vector2.RIGHT*40],[Vector2(652,205),Vector2.LEFT*40]]:
			var start: Vector2 = wing.rooms.archive.global_position+block[0]
			if not player.test_move(Transform2D(0,start),block[1]):
				errors.append("Seal lacks a physics barrier: "+str(start))
		for id in ["canteen","decrypt","alibi","gate","cls7"]: use(wing,player,id)
		camp.options("canteen")
		if not camp.choose("m0:take:carbon"):
			errors.append("Mara cannot actually give her alternate carbon copy")
		var saved_feet: Vector2 = player.global_position
		var saved_owen: Vector2 = wing.people.owen.global_position
		wing.snapshot_people()
		camp.player_pos = saved_feet
		if not camp.save_game(): errors.append("Failed to save player and schedule")
		player.global_position = wing.SPAWN
		wing.actor_place("owen",wing.OWEN_START)
		if not camp.load_game() or player.global_position.distance_to(saved_feet)>1 or wing.people.owen.global_position.distance_to(saved_owen)>1 or not wing.cup.visible:
			errors.append("Load lost the player's feet, Owen's position, or his cup")
	for id in ["analyst","owen","elliot","clara"]:
		var a: Node = player.cast if id=="analyst" else wing.people[id]
		if a.sheets.size()!=3: errors.append(id+": animation sheets absent")
	for id in ["step","recorder","archive","buzzer","ambient_floor","ambient_courtyard","cut","stitch","export","reject","pass","door","mark"]:
		if not wing.audio_cache.has(id): errors.append(id+": audio not imported")
	print("[WING QA] directed doors=",transitions.size(),"; opening, actual station signals, Owen departure, sealed route and alternate desk; issues=",errors)
	for line in errors: push_error(line)
	wing.ambient.stop()
	wing.footsteps.stop()
	wing.sound.stop()
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().quit(0 if errors.is_empty() else 1)
