extends Control
const R = preload("res://data/case0/record.gd")
const COLORS := {"clean":"#94b9b1","raw":"#718688","dirty":"#d48370","gap":"#46585d","lie":"#d8a266","noise":"#566069"}
signal picked(id: String)
var events: Array = []
var selected := ""
var sources := ["clara","cam","gate"]
var hits := []

func _ready() -> void:
	custom_minimum_size = Vector2(0,108)
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	resized.connect(queue_redraw)

func _x(t: int) -> float:
	return 51+(size.x-60)*(t-R.START)/float(R.END-R.START)

func _draw() -> void:
	hits.clear()
	draw_rect(Rect2(Vector2.ZERO,size),Color("#142027"))
	for i in sources.size():
		draw_rect(Rect2(51,9+i*24,size.x-60,18),Color("#273942"))
		draw_string(get_theme_default_font(),Vector2(5,23+i*24),["ОРТ","Б-14","ЖРН"][i],HORIZONTAL_ALIGNMENT_LEFT,44,13,Color("#b7c8bb"))
	for t in range(R.START,R.END+1,60):
		var x := _x(t)
		draw_line(Vector2(x,5),Vector2(x,77),Color("#42545a"))
	for e in events:
		var idx := sources.find(e.source)
		if idx < 0:
			continue
		var rect := Rect2(_x(e.t0),10+idx*24,maxf(3.0,_x(e.t1)-_x(e.t0)-1),16)
		draw_rect(rect,Color(COLORS.get(e.state,"#718688")))
		# Carrier signatures: optical sync, voice waveform, and relay teeth.
		for px in range(2,int(rect.size.x)-2,4 if idx == 0 else 8):
			var x := rect.position.x+px
			var mid := rect.get_center().y
			var amplitude := 1+absi((px*13+int(e.t0))%6)
			if e.state == "gap":
				continue
			if idx == 0:
				draw_line(Vector2(x,mid-amplitude),Vector2(x,mid+amplitude),Color("#324548"))
			elif idx == 1:
				draw_rect(Rect2(x,rect.position.y+2,3,2),Color("#33464c"))
				draw_rect(Rect2(x,rect.end.y-4,3,2),Color("#33464c"))
			else:
				draw_line(Vector2(x,mid+4),Vector2(x,mid-3),Color("#455754"))
		if e.state == "gap":
			draw_line(rect.position,rect.end,Color("#d8a266"),2)
		# Scar ledger: cut / stitch / dirty read on the strip itself.
		var scar := str(e.get("scar",""))
		if scar == "cut":
			var mx := rect.get_center().x
			draw_line(Vector2(mx,rect.position.y),Vector2(mx,rect.end.y),Color("#f0bd80"),2)
		elif scar == "stitch":
			draw_line(Vector2(rect.position.x+2,rect.end.y-2),Vector2(rect.end.x-2,rect.position.y+2),Color("#a8cdc4"),1)
			draw_line(Vector2(rect.position.x+2,rect.position.y+2),Vector2(rect.end.x-2,rect.end.y-2),Color("#a8cdc4"),1)
		elif scar == "dirty":
			draw_rect(Rect2(rect.position.x+1,rect.position.y+1,4,rect.size.y-2),Color("#be695a"))
		if selected == e.id:
			draw_rect(rect,Color("#f5d490"),false,2)
		hits.append([rect,e.id])
	for k in R.KEYS:
		var x := _x(k)
		draw_line(Vector2(x,1),Vector2(x,78),Color("#d8a266"))
		draw_rect(Rect2(x-2,1,5,4),Color("#e9c997"))
		draw_string(get_theme_default_font(),Vector2(x-15,99),R.clock(k).left(5),HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color("#e9c997"))

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for i in range(hits.size()-1,-1,-1):
			if hits[i][0].has_point(event.position):
				picked.emit(hits[i][1])
				accept_event()
				return
