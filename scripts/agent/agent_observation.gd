extends RefCounted
## Snapshot for Agent Driver / critic subagents.


static func enabled() -> bool:
	return "--agent-play" in OS.get_cmdline_user_args()


static func collect(wing: Node, player: Node) -> Dictionary:
	var camp := wing.get("campaign") as Node
	if camp == null:
		camp = Engine.get_main_loop().root.get_node_or_null("/root/NightCampaign")
	var room := ""
	if wing.has_method("room_at") and player:
		room = str(wing.call("room_at", player.global_position))
	var guide: Dictionary = {}
	if camp and camp.has_method("guide"):
		guide = camp.call("guide")
	var near: Array = []
	if player and player.has_method("interact_target"):
		var t: Area2D = player.call("interact_target")
		if t:
			near.append({"id": str(t.get("station_id")), "prompt": str(t.get_prompt())})
	var opts: Array = []
	if GameBus.station_busy:
		opts = _open_options()
	return {
		"ok": true,
		"chapter": int(camp.get("chapter")) if camp else 1,
		"room": room,
		"pos": [snappedf(player.global_position.x, 0.1), snappedf(player.global_position.y, 0.1)] if player else [],
		"ticks": int(FlagStore.get_flag("shift_ticks", 0)),
		"station_busy": GameBus.station_busy,
		"guide": guide,
		"stations_near": near,
		"dialogue_options": opts,
		"corridor_open": bool(FlagStore.get_flag("corridor_open", false)),
		"flags": {
			"cls_result": str(FlagStore.get_flag("cls_result", "none")),
			"case0_done": bool(FlagStore.get_flag("case0_done", false)),
			"sealed_feel": bool(FlagStore.get_flag("access_archive", true)) == false or str(FlagStore.get_flag("cls_result", "")) in ["pass_dirty", "fail"],
			"missed_owen": bool(FlagStore.get_flag("missed_owen", false)),
			"tipped_owen": bool(FlagStore.get_flag("tipped_owen", false)),
			"gate_rupture_known": bool(FlagStore.get_flag("gate_rupture_known", false)),
			"player_room": str(FlagStore.get_flag("player_room", "")),
		},
		"last_radio": str(FlagStore.get_flag("agent_last_radio", "")),
	}


static func _open_options() -> Array:
	var out: Array = []
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return out
	for b in tree.get_nodes_in_group("station_choice"):
		if b is BaseButton and not b.disabled and b.visible:
			out.append({"id": str(b.name), "label": str(b.text)})
	if out.is_empty():
		for b in tree.root.find_children("*", "Button", true, false):
			if b is Button and b.visible and not b.disabled and b.get_parent() != null:
				var p := str(b.get_path())
				if "StationPanel" in p or "Scroll" in p:
					out.append({"id": str(b.name), "label": str(b.text)})
	return out
