extends Node
## Auto walkthrough for --write-movie / trailer capture. Flag: --demo-reel

var wing: Node
var player: CharacterBody2D


func boot(w: Node, p: CharacterBody2D) -> void:
	wing = w
	player = p
	process_mode = Node.PROCESS_MODE_ALWAYS
	call_deferred("_run")


func _hold(action: String, frames: int) -> void:
	Input.action_press(action)
	for _i in frames:
		await get_tree().process_frame
	Input.action_release(action)


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _go(room: String, local := Vector2(320, 208)) -> void:
	if wing and wing.has_method("point"):
		player.global_position = wing.point(room, local.x, local.y)
		FlagStore.set_flag("player_room", room)
	await _wait(0.25)


func _run() -> void:
	await _wait(0.6)
	# Courtyard wander
	await _go("courtyard", Vector2(260, 220))
	await _hold("move_right", 40)
	await _hold("move_up", 28)
	await _hold("move_left", 24)
	await _wait(0.4)
	# Mess / canteen
	await _go("canteen", Vector2(300, 210))
	await _hold("move_right", 36)
	await _hold("move_down", 20)
	await _wait(0.35)
	# Lift
	await _go("lift", Vector2(320, 240))
	await _hold("move_up", 30)
	await _hold("move_right", 34)
	await _wait(0.3)
	# Shift desk + open terminal
	await _go("shift", Vector2(170, 190))
	await _wait(0.2)
	if player.has_method("use_nearby"):
		player.use_nearby()
	await _wait(1.6)
	GameBus.close_station("")
	await _wait(0.35)
	await _hold("move_right", 45)
	await _hold("move_down", 20)
	# Interview
	await _go("interview", Vector2(240, 200))
	await _hold("move_left", 18)
	await _hold("move_up", 16)
	if player.has_method("use_nearby"):
		player.use_nearby()
	await _wait(1.2)
	GameBus.close_station("")
	await _wait(0.3)
	# Archive
	await _go("archive", Vector2(320, 220))
	await _hold("move_right", 40)
	await _hold("move_up", 24)
	await _wait(0.4)
	# CLS
	await _go("cls", Vector2(360, 200))
	await _hold("move_left", 20)
	await _hold("move_up", 18)
	if player.has_method("use_nearby"):
		player.use_nearby()
	await _wait(1.1)
	GameBus.close_station("")
	await _wait(0.3)
	# Gate walk
	await _go("gate", Vector2(400, 200))
	await _hold("move_left", 50)
	await _hold("move_down", 22)
	await _hold("move_right", 30)
	await _wait(0.5)
	# Back to court atmosphere
	await _go("courtyard", Vector2(280, 200))
	await _hold("move_right", 35)
	await _hold("move_up", 25)
	await _wait(0.8)
	print("[DEMO REEL] done")
	get_tree().quit(0)
