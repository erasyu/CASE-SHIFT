extends Node
## Scripted full playthrough with screenshots. Run: -- --case-qa=C:/dir
## Walks the real UI (button presses), teleports instead of walking.

var world: Node2D
var dir := ""
var fails := 0
var shots := 0
var acts_shot := {}


const MOVES := {"move_left": Vector2.LEFT, "move_right": Vector2.RIGHT, "move_forward": Vector2.UP, "move_back": Vector2.DOWN}


func _release() -> void:
	for a in MOVES:
		Input.action_release(a)


func _steer(target: Vector2) -> void:
	var d: Vector2 = (target - world.player.global_position).normalized()
	for a in MOVES:
		var k: float = d.dot(MOVES[a])
		if k > 0.25:
			Input.action_press(a, k)
		else:
			Input.action_release(a)


## Waypoints from the player to within `near` of target, around furniture.
func _route(target: Vector2, near: float) -> Array:
	var space := world.get_world_2d().direct_space_state
	var shape := RectangleShape2D.new()
	shape.size = Vector2(11, 9)
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = shape
	q.collision_mask = 1
	var start: Vector2 = world.player.global_position
	var came := {Vector2i.ZERO: Vector2i.ZERO}
	var queue: Array[Vector2i] = [Vector2i.ZERO]
	var head := 0
	while head < queue.size() and head < 9000:
		var cell := queue[head]
		head += 1
		if (start + Vector2(cell) * 8.0).distance_to(target) <= near:
			var out: Array = []
			while cell != Vector2i.ZERO:
				out.push_front(start + Vector2(cell) * 8.0)
				cell = came[cell]
			return out
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = cell + d
			if came.has(next):
				continue
			q.transform = Transform2D(0.0, start + Vector2(next) * 8.0)
			if not space.intersect_shape(q, 1).is_empty():
				continue
			came[next] = cell
			queue.append(next)
	return []


func _walk(target: Vector2, near: float = 20.0) -> void:
	for p in _route(target, near):
		var frames := 0
		while world.player.global_position.distance_to(p) > 4.0 and frames < 60:
			_steer(p)
			await get_tree().physics_frame
			frames += 1
	_release()


func _until(condition: Callable, what: String, limit: float = 25.0) -> void:
	var spent := 0.0
	while not condition.call() and spent < limit:
		await get_tree().physics_frame
		spent += 1.0 / Engine.physics_ticks_per_second
	_ok(spent < limit, "waited too long: " + what)


func _walk_use(station: String) -> void:
	await _walk(world.spots[station].global_position)
	await get_tree().physics_frame
	var used: String = world.player.use_nearby()
	_ok(used == station, "walk to %s (got '%s', caught=%d)" % [station, used, world.state.caught])
	await _wait(0.35)


## Flood fill with the real player collider: where can feet actually get?
func _walkable_from(start: Vector2) -> Array:
	var space := world.get_world_2d().direct_space_state
	var shape := RectangleShape2D.new()
	shape.size = Vector2(8, 6)
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = shape
	q.collision_mask = 1
	const STEP := 6.0
	var seen := {Vector2i.ZERO: true}
	var queue: Array[Vector2i] = [Vector2i.ZERO]
	var out: Array = [start]
	var head := 0
	while head < queue.size():
		var cell := queue[head]
		head += 1
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = cell + d
			if seen.has(next):
				continue
			seen[next] = true
			var p := start + Vector2(next) * STEP
			if p.x < 0 or p.y < 0 or p.x > 3200 or p.y > 736:
				continue
			q.transform = Transform2D(0.0, p)
			if not space.intersect_shape(q, 1).is_empty():
				continue
			queue.append(next)
			out.append(p)
	return out


func _reachable(cells: Array, target: Vector2) -> bool:
	var space := world.get_world_2d().direct_space_state
	for p in cells:
		if p.distance_to(target) >= 27.0:
			continue
		var q := PhysicsRayQueryParameters2D.create(p, target, 1)
		if p.distance_to(target) <= 1.0 or space.intersect_ray(q).is_empty():
			return true
	return false


func _check_reach(label: String, ids: Array) -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	var cells := _walkable_from(world.player.global_position)
	for id in ids:
		_ok(_reachable(cells, world.spots[id].global_position), "%s: cannot walk to %s" % [label, id])
	print("[QA] reach %s: %d cells, %d targets" % [label, cells.size(), ids.size()])


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--case-qa="):
			dir = arg.trim_prefix("--case-qa=")
	_run.call_deferred()


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	shots += 1
	get_viewport().get_texture().get_image().save_png("%s/%02d_%s.png" % [dir, shots, label])


func _ok(cond: bool, what: String) -> void:
	if not cond:
		fails += 1
		print("[QA FAIL] ", what)


func _press(id: String) -> void:
	await _wait(0.12)
	_ok(world.ui.press(id), "button " + id)
	await _wait(0.12)


func _use(station: String) -> void:
	var s: Node2D = world.spots[station]
	world.player.global_position = s.global_position + Vector2(0, 10)
	world.player.get_node("Camera2D").reset_smoothing()
	await _wait(0.25)
	var used: String = world.player.use_nearby()
	_ok(used == station, "interact %s (got '%s')" % [station, used])
	await _wait(0.35)


func _skip_cards() -> void:
	await _wait(0.4)
	if world.ui.cine and world.state.seen_act > 1 and not acts_shot.has(world.state.seen_act):
		acts_shot[world.state.seen_act] = true
		await _wait(0.5)
		await _shot("act%d" % world.state.seen_act)
	while world.ui.cine:
		world.ui.cine_lines.clear()
		world.ui._end_cinematic()
		await _wait(0.5)


func _spot(id: String) -> void:
	await _use("spot:" + id)
	await _press("ok")


func _lie(who: String, st: int, ev: String) -> void:
	await _use("talk:" + who)
	await _press("press_lie")
	await _press("st%d" % st)
	await _press("ev_" + ev)


func _dial(room: String, time: String) -> void:
	world.ui.open_dial()
	await _wait(0.3)
	var c: Array = world.state.COORDS[room]
	world.ui.modal.fill(str(c[0]), str(c[1]), str(c[2]), time)
	await _wait(0.2)
	world.ui.modal.submit()
	await _wait(1.8)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	var st = world.state
	await _wait(1.8)
	await _shot("prologue")
	await _skip_cards()
	await _shot("start_archive")
	await _check_reach("present", world.spots.keys())
	await _use("spot:body")
	await _wait(1.0)
	await _shot("body")
	await _press("ok")
	await _spot("cup")
	await _spot("shelf")
	world.ui.open_dial()
	await _wait(0.4)
	await _shot("dial")
	var reveal := world.ui.modal.find_child("ChronoReveal", true, false) as Button
	_ok(reveal != null, "dial offers the answer")
	if reveal:
		reveal.pressed.emit()
		await _wait(0.3)
		await _shot("dial_revealed")
	world.ui.modal.close()
	await _dial("archive", "22:17")
	_ok(st.past == "j1", "jump j1")
	await _wait(1.6)
	await _shot("past_j1")
	await _check_reach("j1", ["past_goal", "past_extra"])
	await _walk_use("past_extra")
	await _shot("find_watch")
	await _press("remember")
	_ok(st.has("past_watch"), "hidden find j1")
	await _walk_use("past_goal")
	await _wait(1.8)
	await _shot("past_text")
	await _press("remember")
	await _skip_cards()
	world.player.global_position = world.point("interview", 330, 300)
	await _wait(0.6)
	await _shot("bark")
	await _use("talk:clara")
	await _wait(1.0)
	await _shot("talk_clara")
	await _press("press_lie")
	await _press("st1")
	await _shot("evidence_pick")
	await _press("ev_past_dead")
	await _wait(0.5)
	await _shot("contradiction")
	await _press("ok")
	await _lie("mara", 0, "cup")
	await _press("ok")
	await _skip_cards()
	await _spot("till")
	await _use("desk")
	await _shot("cipher_closed")
	for i in 9:
		_ok(world.ui.press("shift_plus"), "shift")
	await _wait(0.3)
	await _shot("cipher_open")
	await _press("accept")
	_ok(st.has("decoded"), "decoded")
	await _spot("copier")
	await _dial("archive", "22:05")
	_ok(st.past == "j2", "jump j2")
	await _wait(2.4)
	await _shot("stealth_j2")
	await _check_reach("j2", ["past_goal"])
	world._restart_past()
	await _until(func() -> bool: return world.guards[0].node.global_position.x > world.point("archive", 290, 0).x, "Vera leaves the desk")
	await _walk_use("past_goal")
	await _press("remember")
	await _spot("logdesk")
	await _skip_cards()
	await _spot("bin")
	await _spot("locker")
	await _spot("gatelog")
	await _lie("owen", 0, "gatelog")
	await _press("ok")
	await _lie("elliot", 0, "badge")
	await _press("ok")
	await _dial("canteen", "22:17")
	_ok(st.past == "j3", "jump j3")
	await _wait(2.2)
	await _shot("stealth_j3")
	await _check_reach("j3", ["past_goal"])
	await _check_reach("j3x", ["past_extra"])
	world._restart_past()
	await _until(func() -> bool: return world.guards[0].node.global_position.x < world.point("canteen", 330, 0).x, "Mara walks away")
	await _walk_use("past_extra")
	await _press("remember")
	_ok(st.has("past_ledger"), "hidden find j3")
	await _walk(world.point("canteen", 330, 320), 12.0)
	await _until(func() -> bool: return world.guards[0].i == 0 and world.guards[0].node.global_position.distance_to(world.guards[0].path[0][0]) < 2.0, "Mara back at the hatch")
	await _walk_use("past_goal")
	await _press("remember")
	await _use("talk:clara")
	await _press("leave")
	world.ui.open_notebook()
	await _wait(0.4)
	await _shot("notebook")
	await _press("ok")
	await _use("cls")
	await _shot("cls")
	await _press("board")
	var picks := [1, 1, 2, 1, 2]
	for i in picks.size():
		await _press("pick_%d_%d" % [i, picks[i]])
	await _shot("board")
	await _press("submit")
	await _wait(0.6)
	await _shot("solved")
	await _press("ok")
	await _use("talk:clara")
	await _shot("final")
	for ev in ["badge", "page", "press"]:
		await _press("ev_" + ev)
		await _wait(0.2)
		await _press("ok")
	await _shot("confession")
	await _press("to_cls")
	await _dial("archive", "22:10")
	_ok(st.past == "j4", "jump j4")
	await _wait(2.5)
	await _shot("climax")
	await _check_reach("j4", ["past_goal"])
	# Let her pass, then catch up from behind on foot.
	world._restart_past()
	var killer: Node2D = world.guards[-1].node
	await _until(func() -> bool: return killer.global_position.x < world.point("archive", 400, 0).x, "Clara passes")
	var grabbed := ""
	var tries := 0
	while grabbed != "past_goal" and tries < 20 and st.past == "j4":
		await _walk(killer.global_position + Vector2(30, 0), 8.0)
		var near: Area2D = world.player.interact_target()
		if near and near.station_id == "past_goal":
			grabbed = world.player.use_nearby()
		tries += 1
	_ok(grabbed == "past_goal", "grab from behind (caught=%d)" % st.caught)
	await _wait(0.4)
	await _press("remember")
	await _wait(2.6)
	await _shot("ending")
	_ok(st.ending == "saved", "true ending")
	_ok(st.caught == 0, "walked every stealth scene unseen")
	print("[QA] shots=%d fails=%d mistakes=%d caught=%d" % [shots, fails, st.mistakes, st.caught])
	get_tree().quit(0 if fails == 0 else 1)
