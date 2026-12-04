extends Node2D
## Room geometry, exits, occlusion and authored dressing share local coordinates.
const SIZE := Vector2(640, 368)
const ART := "res://assets/night/world/"
const DRESSING := {
	"courtyard": [["bench",122,192],["post",35,237],["drum",282,133],["bench",536,302],["post",604,269],["trolley",478,145],["planter",91,330],["cycles",219,321],["drum",360,300],["plant",560,150]],
	"canteen": [["table",133,172],["table",180,279],["bench",181,305],["bench",129,199],["hatch",481,149],["trolley",537,172],["table",457,276],["plant",70,160],["cabinet",560,280]],
	"lift": [["plant",81,147],["bench",142,277],["post",572,145],["trolley",544,295],["board",143,149],["cabinet",80,280],["plant",560,300]],
	"shift": [["desk",170,157],["telephone",484,175],["desk",225,275],["plant",58,289],["printer",555,283],["cabinet",554,143],["plant",400,300],["cabinet",90,150]],
	"gate": [["machine",459,145],["bench",132,258],["post",91,150],["cabinet",551,150],["board",506,282],["rail",156,160],["rail",253,160],["trolley",300,300],["post",580,280]],
	"interview": [["table",208,189],["bench",207,227],["cabinet",502,145],["plant",68,298],["post",235,151],["board",492,284],["cabinet",80,160],["plant",560,300]],
	"archive": [["desk",162,160],["shelf",499,148],["board",426,266],["shelf",108,288],["trolley",526,294],["cabinet",91,144],["shelf",300,150],["cabinet",560,280]],
	"cls": [["machine",379,161],["bench",179,275],["cabinet",461,147],["plant",70,146],["board",506,282],["post",100,280],["cabinet",560,280]],
	"copy": [["printer",250,168],["desk",400,250],["shelf",120,160],["cabinet",520,150],["trolley",160,280],["plant",540,290]],
	"lockers": [["cabinet",140,160],["cabinet",220,160],["cabinet",300,160],["bench",180,280],["board",480,170],["post",520,280]],
}
const WIDTH := {"desk":76,"telephone":76,"bench":71,"shelf":84,"board":75,"cabinet":32,"table":74,"plant":19,"machine":35,"post":8,"trolley":49,"drum":18,"printer":41,"cycles":91,"planter":82,"hatch":88,"rail":67}
@export var room_id := ""
@export var floor_row := 0
@export var doors := ""
var solids: Array[Rect2] = []
var actors: Node2D
var seal_nodes: Array[Node2D] = []
var seal_rects: Array[Rect2] = []
var phase_lock_nodes: Array[Node2D] = []
var phase_lock_rects: Array[Rect2] = []
var _sealed := false
var _phase_locked := false

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tiles("Floor", ART+"floor.png", true)
	tiles("MasonryAndLight", ART+room_id+".png", false)
	actors = Node2D.new()
	actors.name = "Furniture"
	actors.y_sort_enabled = true
	y_sort_enabled = true
	add_child(actors)
	for prop in DRESSING[room_id]:
		add_prop(str(prop[0]), Vector2(prop[1],prop[2]))
	wall("N",Rect2(0,0,640,111),Rect2(288,0,64,111))
	wall("S",Rect2(0,352,640,16),Rect2(288,352,64,16))
	wall("W",Rect2(0,0,16,368),Rect2(0,176,16,64))
	wall("E",Rect2(624,0,16,368),Rect2(624,176,16,64))
	_door_lights()
	_live_atmosphere()


func _door_lights() -> void:
	var glow := Color("#7ab8a8", 0.55)
	for ch in doors:
		var band := Polygon2D.new()
		band.z_index = -2
		match ch:
			"N":
				band.polygon = PackedVector2Array([Vector2(288, 102), Vector2(352, 102), Vector2(352, 108), Vector2(288, 108)])
			"S":
				band.polygon = PackedVector2Array([Vector2(288, 356), Vector2(352, 356), Vector2(352, 364), Vector2(288, 364)])
			"W":
				band.polygon = PackedVector2Array([Vector2(4, 176), Vector2(10, 176), Vector2(10, 240), Vector2(4, 240)])
			"E":
				band.polygon = PackedVector2Array([Vector2(630, 176), Vector2(636, 176), Vector2(636, 240), Vector2(630, 240)])
			_:
				continue
		band.color = glow
		add_child(band)

func tiles(label: String, path: String, floor_layer: bool) -> void:
	var tex := load(path) as Texture2D
	var atlas := TileSetAtlasSource.new()
	atlas.texture = tex
	atlas.texture_region_size = Vector2i(16,16)
	var set_ := TileSet.new()
	set_.tile_size = Vector2i(16,16)
	set_.add_source(atlas,0)
	var l := TileMapLayer.new()
	l.name = label
	l.tile_set = set_
	l.z_index = -4 if floor_layer else -3
	add_child(l)
	var img: Image = null if floor_layer else tex.get_image()
	for y in range(23):
		for x in range(40):
			var c := Vector2i(x,y)
			var src := Vector2i(posmod(x*31+y*11+x*y,8),floor_row) if floor_layer else c
			if not floor_layer and img.get_region(Rect2i(c*16,Vector2i(16,16))).get_used_rect().size == Vector2i.ZERO:
				continue
			if not atlas.has_tile(src): atlas.create_tile(src)
			l.set_cell(c,0,src)

func add_prop(kind: String, at: Vector2) -> void:
	var prop := Node2D.new()
	prop.name = kind
	prop.position = at
	actors.add_child(prop,true)
	var sprite := Sprite2D.new()
	sprite.texture = load(ART+kind+".png")
	sprite.centered = false
	sprite.position = Vector2(-floorf(sprite.texture.get_width()/2.0),-sprite.texture.get_height()+2)
	var shadow := Polygon2D.new()
	var half := float(WIDTH[kind])/2
	shadow.polygon = PackedVector2Array([Vector2(-half,-9),Vector2(half,-7),Vector2(half+7,2),Vector2(-half+5,3)])
	shadow.color = Color("#13292e99")
	prop.add_child(shadow)
	prop.add_child(sprite)
	var depth := 16.0 if kind in ["desk","table","shelf","telephone"] else 9.0
	solid(Rect2(at-Vector2(half,depth), Vector2(half*2,depth)),true)

func solid(r: Rect2, permanent: bool) -> StaticBody2D:
	if permanent: solids.append(r)
	var body := StaticBody2D.new()
	body.position = r.get_center()
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = r.size
	cs.shape = rect
	body.add_child(cs)
	add_child(body)
	return body

func wall(dir: String,r: Rect2,gap: Rect2) -> void:
	if not doors.contains(dir):
		solid(r,true)
		return
	if dir in ["N","S"]:
		solid(Rect2(r.position,Vector2(gap.position.x,r.size.y)),true)
		solid(Rect2(Vector2(gap.end.x,r.position.y),Vector2(r.end.x-gap.end.x,r.size.y)),true)
	else:
		solid(Rect2(r.position,Vector2(r.size.x,gap.position.y)),true)
		solid(Rect2(Vector2(r.position.x,gap.end.y),Vector2(r.size.x,r.end.y-gap.end.y)),true)
	if room_id=="archive":
		var line_rect := Rect2(288,95,64,12) if dir=="N" else gap
		seal_rects.append(line_rect)
		var body := solid(line_rect,false)
		body.name = "EvidenceSeal"+dir
		var band := Polygon2D.new()
		var half := line_rect.size/2
		band.polygon = PackedVector2Array([ -half,Vector2(half.x,-half.y),half,Vector2(-half.x,half.y)])
		band.color = Color("#b39968")
		body.add_child(band)
		for k in range(4):
			var stripe := Line2D.new()
			var p := Vector2(-half.x+5+k*14,-4) if dir=="N" else Vector2(-5,-half.y+4+k*14)
			stripe.points = PackedVector2Array([p,p+Vector2(8,7)])
			stripe.width = 3
			stripe.default_color = Color("#273941")
			body.add_child(stripe)
		seal_nodes.append(body)
		body.collision_layer = 0
		body.hide()

func set_sealed(on: bool) -> void:
	_sealed = on
	for body in seal_nodes:
		body.visible = on
		body.collision_layer = 1 if on else 0


func ensure_phase_lock(dir: String, gap: Rect2) -> void:
	## Build a visible door bar once; toggle with set_phase_lock.
	for body in phase_lock_nodes:
		if body.name == "PhaseLock"+dir:
			return
	var line_rect := gap
	if dir == "N":
		line_rect = Rect2(288, 95, 64, 12)
	elif dir == "S":
		line_rect = Rect2(288, 352, 64, 12)
	elif dir == "W":
		line_rect = Rect2(0, 176, 16, 64)
	elif dir == "E":
		line_rect = Rect2(624, 176, 16, 64)
	phase_lock_rects.append(line_rect)
	var body := solid(line_rect, false)
	body.name = "PhaseLock"+dir
	var band := Polygon2D.new()
	var half := line_rect.size / 2
	band.polygon = PackedVector2Array([-half, Vector2(half.x, -half.y), half, Vector2(-half.x, half.y)])
	band.color = Color("#be695a", 0.92)
	body.add_child(band)
	var tape := Polygon2D.new()
	var inset := line_rect.size * 0.22
	tape.polygon = PackedVector2Array([
		Vector2(-half.x + inset.x, -half.y + inset.y),
		Vector2(half.x - inset.x, -half.y + inset.y),
		Vector2(half.x - inset.x, half.y - inset.y),
		Vector2(-half.x + inset.x, half.y - inset.y),
	])
	tape.color = Color("#f0bd80", 0.55)
	body.add_child(tape)
	phase_lock_nodes.append(body)
	body.collision_layer = 0
	body.hide()


func set_phase_lock(on: bool) -> void:
	_phase_locked = on
	for body in phase_lock_nodes:
		body.visible = on
		body.collision_layer = 1 if on else 0


func free_at(p: Vector2) -> bool:
	for r in solids:
		if r.grow(5).has_point(p): return false
	if _sealed:
		for r in seal_rects:
			if r.grow(5).has_point(p): return false
	if _phase_locked:
		for r in phase_lock_rects:
			if r.grow(5).has_point(p): return false
	return true


func _live_atmosphere() -> void:
	## Cheap life: rain, lamp breath, machine blink. No new colliders.
	match room_id:
		"courtyard":
			_rain()
			_steam(Vector2(202, 118))
			_puddle(Vector2(248, 210))
			_pulse_named("post", Color("#d8a266"), 0.35, 1.8)
		"canteen":
			_steam(Vector2(481, 140))
			_pulse_named("hatch", Color("#d8a266"), 0.22, 2.4)
		"interview":
			_pulse_named("post", Color("#d8a266"), 0.4, 1.5)
		"shift":
			_blink_named("printer", Color("#94b9b1"), 0.55)
		"gate":
			_blink_named("machine", Color("#be695a"), 0.9)
		"cls":
			_blink_named("machine", Color("#be695a"), 1.1)
		"archive":
			_pulse_named("desk", Color("#94b9b1"), 0.18, 2.0)
		"copy":
			_blink_named("printer", Color("#94b9b1"), 0.7)
		"lockers":
			_pulse_named("post", Color("#94b9b1"), 0.2, 2.6)


func highlight_prop(prop_name: String, tone: Color, on: bool) -> void:
	if actors == null:
		return
	var prop := actors.get_node_or_null(NodePath(prop_name))
	if prop == null:
		return
	for child in prop.get_children():
		if child is CanvasItem:
			child.modulate = tone if on else Color.WHITE


func _rain() -> void:
	var rain := CPUParticles2D.new()
	rain.name = "Rain"
	rain.amount = 48
	rain.lifetime = 1.15
	rain.preprocess = 0.6
	rain.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	rain.emission_rect_extents = Vector2(310, 8)
	rain.direction = Vector2(0.12, 1)
	rain.spread = 6
	rain.initial_velocity_min = 90
	rain.initial_velocity_max = 150
	rain.gravity = Vector2(12, 55)
	rain.scale_amount_min = 0.6
	rain.scale_amount_max = 1.2
	rain.color = Color(0.72, 0.82, 0.86, 0.32)
	rain.position = Vector2(320, 28)
	rain.z_index = 6
	add_child(rain)


func _pulse_named(kind: String, tint: Color, strength: float, period: float) -> void:
	for prop in actors.get_children():
		if prop.name != kind:
			continue
		var glow := Polygon2D.new()
		glow.polygon = PackedVector2Array([Vector2(-6,-28),Vector2(6,-28),Vector2(4,-10),Vector2(-4,-10)])
		glow.color = Color(tint.r, tint.g, tint.b, strength)
		glow.z_index = 1
		prop.add_child(glow)
		var tw := create_tween().set_loops()
		tw.tween_property(glow, "modulate:a", 0.35, period).set_trans(Tween.TRANS_SINE)
		tw.tween_property(glow, "modulate:a", 1.0, period).set_trans(Tween.TRANS_SINE)


func _blink_named(kind: String, tint: Color, period: float) -> void:
	for prop in actors.get_children():
		if prop.name != kind:
			continue
		var led := Polygon2D.new()
		led.polygon = PackedVector2Array([Vector2(-2,-22),Vector2(2,-22),Vector2(2,-18),Vector2(-2,-18)])
		led.color = tint
		led.z_index = 2
		prop.add_child(led)
		var tw := create_tween().set_loops()
		tw.tween_property(led, "modulate:a", 0.15, period * 0.35)
		tw.tween_property(led, "modulate:a", 1.0, period * 0.65)


func _steam(at: Vector2) -> void:
	var steam := CPUParticles2D.new()
	steam.name = "Steam"
	steam.amount = 14
	steam.lifetime = 1.8
	steam.preprocess = 0.8
	steam.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	steam.emission_sphere_radius = 6
	steam.direction = Vector2(0, -1)
	steam.spread = 28
	steam.initial_velocity_min = 8
	steam.initial_velocity_max = 18
	steam.gravity = Vector2(4, -12)
	steam.scale_amount_min = 0.8
	steam.scale_amount_max = 1.6
	steam.color = Color(0.78, 0.84, 0.86, 0.22)
	steam.position = at
	steam.z_index = 5
	add_child(steam)


func _puddle(at: Vector2) -> void:
	var ring := Polygon2D.new()
	ring.name = "Puddle"
	ring.polygon = PackedVector2Array([
		Vector2(-18, -4), Vector2(-6, -8), Vector2(10, -6), Vector2(20, 0),
		Vector2(8, 6), Vector2(-10, 5), Vector2(-20, 1),
	])
	ring.color = Color(0.35, 0.48, 0.52, 0.28)
	ring.position = at
	ring.z_index = -2
	add_child(ring)
	var tw := create_tween().set_loops()
	tw.tween_property(ring, "scale", Vector2(1.06, 1.04), 2.2).set_trans(Tween.TRANS_SINE)
	tw.tween_property(ring, "scale", Vector2.ONE, 2.2).set_trans(Tween.TRANS_SINE)
