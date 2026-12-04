extends Node2D
## Field of view of a person in the past. Furniture blocks sight (collision layer 1).

const RAYS := 18

var facing := Vector2.DOWN
var reach := 118.0
var half := deg_to_rad(34.0)
var alert := false


func _physics_process(_delta: float) -> void:
	queue_redraw()


func _eye() -> Vector2:
	return global_position + Vector2(0, -4)


func _hit(to: Vector2) -> Vector2:
	var q := PhysicsRayQueryParameters2D.create(_eye(), to, 1)
	var res := get_world_2d().direct_space_state.intersect_ray(q)
	return res.position if res else to


func sees(target: Vector2) -> bool:
	var aim := target + Vector2(0, -4)
	var d := aim - _eye()
	if d.length() < 14.0:
		return true
	if d.length() > reach or absf(facing.angle_to(d)) > half:
		return false
	return _hit(aim).distance_to(aim) < 1.0


func _draw() -> void:
	var base := facing.angle()
	var pts: Array[Vector2] = []
	for i in RAYS + 1:
		var a := base - half + 2.0 * half * float(i) / RAYS
		pts.append(to_local(_hit(_eye() + Vector2.from_angle(a) * reach)))
	var origin := to_local(_eye())
	var tone := Color(0.95, 0.35, 0.28, 0.34) if alert else Color(1.0, 0.82, 0.45, 0.2)
	for i in RAYS:
		if absf((pts[i] - origin).cross(pts[i + 1] - origin)) > 2.0:
			draw_colored_polygon(PackedVector2Array([origin, pts[i], pts[i + 1]]), tone)
		draw_line(pts[i], pts[i + 1], Color(tone.r, tone.g, tone.b, 0.75), 1.0)
	draw_line(origin, pts[0], Color(tone.r, tone.g, tone.b, 0.6), 1.0)
	draw_line(origin, pts[RAYS], Color(tone.r, tone.g, tone.b, 0.6), 1.0)
