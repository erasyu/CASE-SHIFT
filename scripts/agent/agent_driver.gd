extends Node
## Local HTTP Agent Driver on 127.0.0.1:8765. Only with --agent-play.

const PORT := 8765
const Obs := preload("res://scripts/agent/agent_observation.gd")

var wing: Node
var player: CharacterBody2D
var server := TCPServer.new()
var clients: Array[StreamPeerTCP] = []
var buffers: Dictionary = {} # peer_id -> String
var move_hold := ""
var move_frames := 0
var shot_serial := 0


func boot(w: Node, p: CharacterBody2D) -> void:
	wing = w
	player = p
	var err := server.listen(PORT, "127.0.0.1")
	if err != OK:
		push_error("[AGENT] listen failed: " + error_string(err))
		return
	print("[AGENT] http://127.0.0.1:%d  GET /state /shot  POST /act /teleport" % PORT)
	GameBus.radio_line.connect(func(line: String): FlagStore.set_flag("agent_last_radio", line))
	set_process(true)


func _process(_delta: float) -> void:
	if server.is_connection_available():
		var c := server.take_connection()
		clients.append(c)
		buffers[c.get_instance_id()] = ""
	_pump_move()
	var dead: Array[StreamPeerTCP] = []
	for c in clients:
		c.poll()
		if c.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			dead.append(c)
			continue
		var n := c.get_available_bytes()
		if n <= 0:
			continue
		var id := c.get_instance_id()
		buffers[id] = str(buffers.get(id, "")) + c.get_utf8_string(n)
		_try_serve(c, id)
	for c in dead:
		buffers.erase(c.get_instance_id())
		clients.erase(c)


func _pump_move() -> void:
	if move_hold == "" or player == null:
		return
	if move_frames <= 0:
		Input.action_release(move_hold)
		move_hold = ""
		return
	if not Input.is_action_pressed(move_hold):
		Input.action_press(move_hold)
	move_frames -= 1


func _try_serve(c: StreamPeerTCP, id: int) -> void:
	var buf: String = str(buffers.get(id, ""))
	var sep := buf.find("\r\n\r\n")
	if sep < 0:
		return
	var head := buf.substr(0, sep)
	var rest := buf.substr(sep + 4)
	var lines := head.split("\r\n")
	if lines.is_empty():
		buffers[id] = ""
		return
	var req := lines[0].split(" ")
	if req.size() < 2:
		buffers[id] = ""
		return
	var method := req[0]
	var path := req[1]
	var content_len := 0
	for line in lines:
		if line.to_lower().begins_with("content-length:"):
			content_len = int(line.split(":")[1].strip_edges())
	if rest.length() < content_len:
		return
	var body := rest.substr(0, content_len)
	buffers[id] = rest.substr(content_len)
	_handle(c, method, path, body)


func _handle(c: StreamPeerTCP, method: String, path: String, body: String) -> void:
	var q := path.split("?")[0]
	if method == "GET" and q == "/state":
		_json(c, 200, Obs.collect(wing, player))
		return
	if method == "GET" and q == "/shot":
		_shot_async(c)
		return
	if method == "POST" and q == "/act":
		_act(c, body)
		return
	if method == "POST" and q == "/teleport":
		_teleport(c, body)
		return
	if method == "GET" and q == "/":
		_json(c, 200, {"service": "CASE_SHIFT_agent", "port": PORT})
		return
	_json(c, 404, {"error": "not_found", "path": q})


func _act(c: StreamPeerTCP, body: String) -> void:
	var data: Variant = JSON.parse_string(body)
	if typeof(data) != TYPE_DICTIONARY:
		_json(c, 400, {"error": "bad_json"})
		return
	var op := str(data.get("op", ""))
	match op:
		"move":
			var dir := str(data.get("dir", "up"))
			var frames := clampi(int(data.get("frames", 12)), 1, 120)
			var action: String = str({
				"up": "move_forward", "down": "move_back",
				"left": "move_left", "right": "move_right",
				"forward": "move_forward", "back": "move_back",
			}.get(dir, ""))
			if action == "":
				_json(c, 400, {"error": "bad_dir"})
				return
			if move_hold != "":
				Input.action_release(move_hold)
			move_hold = action
			move_frames = frames
			Input.action_press(action)
			_json(c, 200, {"ok": true, "op": "move", "dir": dir, "frames": frames})
		"interact":
			if player == null:
				_json(c, 500, {"error": "no_player"})
				return
			var used: String = player.use_nearby()
			_json(c, 200, {"ok": used != "", "used": used, "busy": GameBus.station_busy})
		"choose":
			var oid := str(data.get("option_id", data.get("id", "")))
			var ok := _press_option(oid)
			_json(c, 200, {"ok": ok, "option_id": oid})
		"close":
			if GameBus.station_busy:
				GameBus.close_station("")
			_json(c, 200, {"ok": true, "busy": GameBus.station_busy})
		"flags":
			## QA shortcut (agent-play only): {"op":"flags","set":{"alibi_ok":true}}
			var bag: Variant = data.get("set", {})
			if typeof(bag) == TYPE_DICTIONARY:
				for k in bag:
					FlagStore.set_flag(str(k), bag[k])
			_json(c, 200, {"ok": true})
		"chrono":
			## Type into the Chrono dial: {"op":"chrono","x":"45","y":"22","z":"111","t":"22:14","go":true}
			var d: Node = get_tree().root.find_child("ChronoDial", true, false)
			if d == null:
				GameBus.chrono_dial_requested.emit()
				await get_tree().process_frame
				d = get_tree().root.find_child("ChronoDial", true, false)
			if d == null:
				_json(c, 409, {"error": "dial_unavailable"})
				return
			d.call("fill", str(data.get("x", "")), str(data.get("y", "")), str(data.get("z", "")), str(data.get("t", "")))
			if bool(data.get("go", false)):
				d.call("submit")
			_json(c, 200, {"ok": true, "past": FlagStore.get_flag("chrono_past", false), "line": FlagStore.get_flag("chrono_line", "")})
		"wait":
			_json(c, 200, {"ok": true, "sec": float(data.get("sec", 0.2))})
		"save":
			if wing and wing.campaign and wing.campaign.has_method("save_game"):
				wing.snapshot_people()
				wing.campaign.player_pos = player.global_position
				_json(c, 200, {"ok": bool(wing.campaign.call("save_game"))})
			else:
				_json(c, 500, {"error": "no_campaign"})
		_:
			_json(c, 400, {"error": "unknown_op", "op": op})


func _press_option(oid: String) -> bool:
	if oid == "":
		return false
	var tree := get_tree()
	for b in tree.root.find_children("*", "Button", true, false):
		if not (b is Button) or b.disabled or not b.visible:
			continue
		if str(b.name) == oid or str(b.name) == oid.validate_node_name() or str(b.text).begins_with(oid):
			b.emit_signal("pressed")
			return true
	return false


func _teleport(c: StreamPeerTCP, body: String) -> void:
	var data: Variant = JSON.parse_string(body)
	if typeof(data) != TYPE_DICTIONARY:
		_json(c, 400, {"error": "bad_json"})
		return
	var room_id := str(data.get("room", ""))
	if wing == null or player == null or not wing.rooms.has(room_id):
		_json(c, 400, {"error": "bad_room"})
		return
	var spot := str(data.get("station", data.get("spot", "")))
	var dest: Vector2 = wing.point(room_id, 320, 208)
	if spot != "" and wing.has_method("station_position"):
		var at: Vector2 = wing.station_position(spot)
		if at.is_finite():
			dest = at + Vector2(0, 18)
	elif room_id == "shift":
		dest = wing.point(room_id, 170, 190)
	elif room_id == "interview":
		dest = wing.point(room_id, 242, 200)
	elif room_id == "cls":
		dest = wing.point(room_id, 379, 200)
	player.global_position = dest
	FlagStore.set_flag("player_room", room_id)
	_json(c, 200, {"ok": true, "room": room_id, "pos": [player.global_position.x, player.global_position.y]})


func _shot_async(c: StreamPeerTCP) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	shot_serial += 1
	var dir := "user://agent"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var path := "%s/shot_%04d.png" % [dir, shot_serial]
	var err := img.save_png(path)
	_json(c, 200 if err == OK else 500, {
		"ok": err == OK,
		"path": path,
		"abs": ProjectSettings.globalize_path(path),
		"error": error_string(err),
	})


func _json(c: StreamPeerTCP, code: int, data: Dictionary) -> void:
	var payload := JSON.stringify(data)
	var reason: String = str({200: "OK", 400: "Bad Request", 404: "Not Found", 500: "Error"}.get(code, "OK"))
	var msg := "HTTP/1.1 %d %s\r\nContent-Type: application/json; charset=utf-8\r\nContent-Length: %d\r\nConnection: close\r\nAccess-Control-Allow-Origin: *\r\n\r\n%s" % [code, reason, payload.to_utf8_buffer().size(), payload]
	c.put_data(msg.to_utf8_buffer())
	c.disconnect_from_host()
