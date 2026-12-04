extends Area2D
class_name Interactable2D
## E-interact hotspot (2D wing)

@export var prompt: String = "E — Interact"
@export var station_id: String = ""
@export var one_shot: bool = false
var active := true
var before_open: Callable

var _used: bool = false


func _ready() -> void:
	add_to_group("interactable")
	collision_layer = 4
	collision_mask = 0
	monitoring = true
	monitorable = true
	if not has_node("CollisionShape2D"):
		var cs := CollisionShape2D.new()
		var shape := CircleShape2D.new()
		shape.radius = 28.0
		cs.shape = shape
		add_child(cs)

func get_prompt() -> String:
	return prompt


func on_interact(_player: Node) -> void:
	if not active or GameBus.station_busy or (one_shot and _used):
		return
	_used = true
	if before_open.is_valid(): before_open.call(station_id)
	if station_id != "":
		GameBus.open_station(station_id)
	print("[INTERACT] ", name, " / ", station_id)