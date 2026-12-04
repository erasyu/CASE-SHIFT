extends Node2D
## Feet are the navigation, interaction and y-sort origin for all four cast members.
var identity := ""
var sprite := Sprite2D.new()
var shadow := Polygon2D.new()
var sheets := {}
var path := PackedVector2Array()
var row := 0
var clock := 0.0
var pace := 82.0
var gesture := "idle"
var destination := Vector2.INF
var last_state := ""
signal arrived

func _ready() -> void:
	shadow.polygon = PackedVector2Array([Vector2(-7,-3),Vector2(-4,-5),Vector2(5,-5),Vector2(8,-2),Vector2(4,0),Vector2(-4,0)])
	shadow.color = Color("#132930ae")
	add_child(shadow)
	sprite.centered = false
	sprite.position = Vector2(-12,-30)
	sprite.hframes = 4
	sprite.vframes = 4
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(sprite)
	for state in ["idle","walk","work"]:
		var folder := "world" if identity in ["mara","porter"] else "cast"
		var file := "res://assets/night/%s/%s_%s.png"%[folder,identity,state]
		if ResourceLoader.exists(file): sheets[state] = load(file)
	animate("idle",0)

func animate(state: String, delta: float) -> void:
	if last_state != state:
		sprite.texture = sheets.get(state)
		last_state = state
		clock = 0.0
	clock += delta
	var rate := 7.0 if state == "walk" else (1.2 if state == "work" else 2.0)
	var phase := int(clock * rate) % 4
	var lift := state == "walk" and phase % 2 == 1
	sprite.position = Vector2(-12, -31 if lift else -30)
	shadow.scale = Vector2(0.78, 0.62) if lift else Vector2.ONE
	sprite.frame = row * 4 + phase

func direct(v: Vector2) -> void:
	if absf(v.x)>absf(v.y): row = 1 if v.x<0 else 2
	elif v.y!=0: row = 3 if v.y<0 else 0

func assign_route(points: PackedVector2Array, target: Vector2) -> void:
	path = points
	destination = target

func _physics_process(delta: float) -> void:
	if GameBus.station_busy: return
	var available := pace*delta
	var moving := not path.is_empty()
	while available>0 and not path.is_empty():
		var next := path[0]
		var dist := global_position.distance_to(next)
		if dist>0.1: direct(next-global_position)
		global_position = global_position.move_toward(next,available)
		available -= dist
		if global_position.distance_to(next)<0.02: path.remove_at(0)
	if moving and path.is_empty(): arrived.emit()
	animate("walk" if moving else gesture,delta)
