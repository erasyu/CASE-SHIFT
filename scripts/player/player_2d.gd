extends CharacterBody2D
const Actor := preload("res://scripts/world/shift_actor.gd")
@export var walk_speed := 119.0
@export var sprint_speed := 175.0
@export var interact_range := 28.0
var cast := Actor.new()
var stride := 0.0
var walking := false
var wing: Node
var campaign: Node
@onready var prompt: Label = $Prompt

func _ready() -> void:
	add_to_group("analyst")
	cast.identity = "analyst"
	add_child(cast)
	cast.set_physics_process(false)
	wing = get_tree().get_first_node_in_group("wing_b")
	campaign = get_node_or_null("/root/NightCampaign")
	prompt.hide()
	get_viewport().size_changed.connect(_fit_world)
	_fit_world()

func _fit_world() -> void:
	var view := get_viewport_rect().size
	var zoom_factor := maxf(view.x/640.0,view.y/360.0)
	$Camera2D.zoom = Vector2.ONE*zoom_factor

func _physics_process(delta: float) -> void:
	if GameBus.station_busy:
		velocity = Vector2.ZERO
		prompt.hide()
		cast.animate("work",delta)
		return
	var dir := Input.get_vector("move_left","move_right","move_forward","move_back")
	velocity = dir*(sprint_speed if Input.is_action_pressed("sprint") else walk_speed)
	var before := global_position
	move_and_slide()
	var traveled := before.distance_to(global_position)
	if dir.length_squared()>0.01: cast.direct(dir)
	cast.animate("walk" if traveled>0.01 else "idle",delta)
	if traveled>0.01:
		walking = true
		stride += traveled
		if stride>=29:
			stride = 0
			if wing: wing.play_sound("step")
		if campaign: campaign.player_pos = global_position
	elif walking:
		walking = false
		if campaign and not "--wing-route-qa" in OS.get_cmdline_user_args():
			wing.snapshot_people()
			campaign.save_game()
	var target := interact_target()
	prompt.visible = target!=null
	if target:
		prompt.text = target.get_prompt()
		# Keep the world prompt visible near the outer camera edges.
		var cam_x: float = get_viewport().get_canvas_transform().affine_inverse().origin.x
		var span: float = get_viewport_rect().size.x/$Camera2D.zoom.x
		prompt.size.x = minf(192,span-6)
		prompt.position.x = clampf(-prompt.size.x/2,cam_x-global_position.x+3,cam_x+span-global_position.x-prompt.size.x-3)

func interact_target() -> Area2D:
	var best: Area2D
	var near := interact_range
	for node in get_tree().get_nodes_in_group("interactable"):
		if not node is Area2D or not node.get("active"): continue
		var d := global_position.distance_to(node.global_position)
		if d>=near: continue
		# Do not operate a station through a partition or high counter.
		var q := PhysicsRayQueryParameters2D.create(global_position,node.global_position,1)
		if d>1 and not get_world_2d().direct_space_state.intersect_ray(q).is_empty(): continue
		near = d
		best = node
	return best

func use_nearby() -> String:
	if GameBus.station_busy: return ""
	var target := interact_target()
	if not target: return ""
	GameBus.interact_requested.emit(target)
	target.on_interact(self)
	return str(target.station_id)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and not GameBus.station_busy:
		if use_nearby()!="": get_viewport().set_input_as_handled()
