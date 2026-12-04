extends CharacterBody2D
## Simple walker for the home apartment.

const Actor := preload("res://scripts/world/shift_actor.gd")

@export var walk_speed := 110.0
var cast: Node
var prompt: Label


func _ready() -> void:
	add_to_group("analyst")
	cast = get_node_or_null("ShiftActor")
	if cast == null:
		for c in get_children():
			if c.get_script() == Actor:
				cast = c
				break
	prompt = get_node_or_null("Prompt")
	if prompt:
		prompt.hide()
	var cam := get_node_or_null("Camera2D") as Camera2D
	if cam:
		cam.limit_left = 0
		cam.limit_top = 0
		cam.limit_right = 640
		cam.limit_bottom = 368
		get_viewport().size_changed.connect(func():
			var view := get_viewport_rect().size
			cam.zoom = Vector2.ONE * maxf(view.x / 640.0, view.y / 360.0))
		var view := get_viewport_rect().size
		cam.zoom = Vector2.ONE * maxf(view.x / 640.0, view.y / 360.0)


func _physics_process(delta: float) -> void:
	if GameBus.station_busy:
		velocity = Vector2.ZERO
		if cast and cast.has_method("animate"):
			cast.animate("idle", delta)
		if prompt:
			prompt.hide()
		return
	var dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	velocity = dir * walk_speed
	move_and_slide()
	if cast and cast.has_method("direct") and dir.length_squared() > 0.01:
		cast.direct(dir)
	if cast and cast.has_method("animate"):
		cast.animate("walk" if velocity.length_squared() > 1.0 else "idle", delta)
	var target := _target()
	if prompt:
		prompt.visible = target != null
		if target:
			prompt.text = target.get_prompt()


func _target() -> Area2D:
	var best: Area2D
	var near := 36.0
	for node in get_tree().get_nodes_in_group("interactable"):
		if not node is Area2D or not node.get("active"):
			continue
		var d := global_position.distance_to(node.global_position)
		if d < near:
			near = d
			best = node
	return best


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and not GameBus.station_busy:
		var target := _target()
		if target:
			target.on_interact(self)
			get_viewport().set_input_as_handled()
