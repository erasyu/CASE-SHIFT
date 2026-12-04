extends Node2D

@onready var wing: Node2D = $WingB


func _ready() -> void:
	var player_scene: PackedScene = load("res://scenes/player_2d.tscn")
	var player: CharacterBody2D = player_scene.instantiate()
	if not bool(wing.get("built")):
		await wing.wing_ready
	wing.add_child(player)
	wing.player = player
	var campaign := get_node_or_null("/root/NightCampaign")
	player.global_position = wing.safe_spawn(campaign.player_pos if campaign else Vector2.INF)
	if campaign: campaign.player_pos = player.global_position
	player.get_node("Camera2D").reset_smoothing()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--wing-shot="):
			_capture(arg.trim_prefix("--wing-shot="))
	var args := OS.get_cmdline_user_args()
	if "--agent-play" in args or "--demo-reel" in args:
		if campaign and campaign.has_method("begin_new_shift"):
			campaign.call("begin_new_shift")
			player.global_position = wing.safe_spawn(Vector2.INF)
			campaign.player_pos = player.global_position
			if wing.has_method("refresh_world"):
				wing.call("refresh_world", false)
	if "--agent-play" in args:
		var driver := Node.new()
		driver.set_script(load("res://scripts/agent/agent_driver.gd"))
		add_child(driver)
		driver.call("boot", wing, player)
	if "--demo-reel" in args:
		var reel := Node.new()
		reel.set_script(load("res://scripts/agent/demo_reel.gd"))
		add_child(reel)
		reel.call("boot", wing, player)
	if "--wing-route-qa" in OS.get_cmdline_user_args():
		if not "--night-campaign-test" in OS.get_cmdline_user_args():
			push_error("Use --wing-route-qa with --night-campaign-test (isolated QA save).")
			get_tree().quit(2)
			return
		var qa := Node.new()
		qa.set_script(load("res://scripts/world/route_qa.gd"))
		add_child(qa)
		qa.call_deferred("run",wing,player)

func _capture(path: String) -> void:
	# Native viewport capture for release QA; no export or HUD dependency.
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var err := image.save_png(path)
	print("[WING SHOT] ",path," : ",error_string(err))
	get_tree().quit(0 if err==OK else 1)

func _notification(what: int) -> void:
	if what==NOTIFICATION_WM_CLOSE_REQUEST and is_instance_valid(wing):
		var campaign: Node = wing.campaign
		if is_instance_valid(campaign) and is_instance_valid(wing.player):
			wing.snapshot_people()
			campaign.player_pos = wing.player.global_position
			campaign.save_game()