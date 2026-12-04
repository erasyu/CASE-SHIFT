extends Area3D
class_name Interactable
## Generic E-interact hotspot

@export var prompt: String = "E — Interact"
@export var station_id: String = ""
@export var one_shot: bool = false

var _used: bool = false


func _ready() -> void:
	add_to_group("interactable")
	collision_layer = 4
	collision_mask = 0
	monitoring = true
	monitorable = true
	if not has_node("CollisionShape3D"):
		var cs := CollisionShape3D.new()
		var shape := SphereShape3D.new()
		shape.radius = 1.1
		cs.shape = shape
		add_child(cs)


func get_prompt() -> String:
	return prompt


func on_interact(_player: Node) -> void:
	if one_shot and _used:
		return
	_used = true
	if station_id != "":
		GameBus.open_station(station_id)
	print("[INTERACT] ", name, " / ", station_id)
