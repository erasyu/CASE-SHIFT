extends Node

signal inventory_changed
signal board_changed
const R = preload("res://data/case0/record.gd")
const WIN_START := R.START
const WIN_END := R.END
const KEY_A := R.START + 180
const KEY_B := R.START + 420

var fragments: Array[Dictionary] = []
var board: Array[Dictionary] = []
var decisions := {}
var receipt := {}
var serial := 0

func _ready() -> void:
	reset_slice()

func reset_slice() -> void:
	fragments.clear()
	board.clear()
	decisions.clear()
	receipt.clear()
	serial = 0
	for row in R.FACTS:
		fragments.append({"id":row[0],"origin":row[0],"source":row[1],"label":row[2],"t0":R.START+row[3],"t1":R.START+row[4],"state":row[5],"original":row[5],"body":row[6],"place":row[7],"claim":row[8],"lock":row[9],"unlocked":row[9]=="","anchored":false,"burned":false,"scar":""})
	inventory_changed.emit()
	board_changed.emit()

func serialize() -> Dictionary:
	return {"version":1,"fragments":fragments.duplicate(true),"board":board.duplicate(true),"decisions":decisions.duplicate(true),"receipt":receipt.duplicate(true),"serial":serial}

func restore(data: Dictionary) -> void:
	reset_slice()
	if int(data.get("version",0)) != 1:
		return
	fragments.assign(data.get("fragments",fragments).duplicate(true))
	board.assign(data.get("board",[]).duplicate(true))
	decisions = data.get("decisions",{}).duplicate(true)
	receipt = data.get("receipt",{}).duplicate(true)
	serial = int(data.get("serial",0))
	inventory_changed.emit()
	board_changed.emit()

func unlock(tag: String) -> void:
	for f in fragments:
		if f.lock == tag:
			f.unlocked = true
	inventory_changed.emit()

func get_fragment(id: String) -> Dictionary:
	for f in fragments:
		if f.id == id:
			return f
	return {}

func list_pocket(source: String = "") -> Array[Dictionary]:
	return fragments.filter(func(f): return f.unlocked and not f.burned and (source.is_empty() or source == f.source))

func _available(f: Dictionary) -> bool:
	return not f.is_empty() and f.unlocked and not f.burned

func mark(id: String, state: String) -> String:
	var f := get_fragment(id)
	if not _available(f):
		return "Носитель недоступен."
	if f.original != "raw" or state not in ["clean","lie","dirty","noise"]:
		return "Исходная пометка защищена: подмену, показание и обрыв нельзя превратить в подлинник."
	f.state = state
	f.scar = "dirty" if state == "dirty" else ("cut" if state == "lie" else "match")
	f.anchored = false
	remove_from_board(id)
	inventory_changed.emit()
	return "Пометка изменена. Закрепите обновлённую запись."

func anchor(id: String) -> bool:
	var f := get_fragment(id)
	if not _available(f) or f.state == "noise":
		return false
	if f.state == "raw":
		f.state = "clean"
	f.anchored = true
	inventory_changed.emit()
	return true

func export_to_board(id: String) -> String:
	var f := get_fragment(id)
	if not _available(f) or not f.anchored or f.state not in ["clean","dirty","gap","lie"]:
		return "Экспорт невозможен: сначала закрепите пригодный фрагмент на его времени."
	remove_from_board(id)
	board.append(f.duplicate(true))
	_sync_board()
	return "На доске: «%s»." % f.label

func remove_from_board(id: String) -> void:
	for i in range(board.size()-1,-1,-1):
		if board[i].id == id:
			board.remove_at(i)
	_sync_board()

func _sync_board() -> void:
	FlagStore.set_flag("dirty_export",dirty_count()>0)
	board_changed.emit()

func dirty_count() -> int:
	return board.filter(func(e): return e.state == "dirty").size()

func burn(id: String) -> bool:
	var f := get_fragment(id)
	if not _available(f) or not FlagStore.spend_shift(1):
		return false
	f.burned = true
	f.anchored = false
	remove_from_board(id)
	inventory_changed.emit()
	return true

func cut(id: String, t: int) -> Dictionary:
	var f := get_fragment(id)
	if not _available(f) or t <= int(f.t0) or t >= int(f.t1):
		return {"message":"Курсор должен стоять внутри записи, не на её краю."}
	var right := f.duplicate(true)
	serial += 1
	right.id = "%s/%d" % [f.origin,serial]
	right.t0 = t
	right.anchored = false
	f.t1 = t
	f.anchored = false
	f.scar = "cut"
	right.scar = "cut"
	remove_from_board(id)
	fragments.append(right)
	inventory_changed.emit()
	return {"id":right.id,"message":"Разрез на %s. Обе части в кармане." % R.clock(t)}

func stitch(a: String, b: String) -> Dictionary:
	var f := get_fragment(a)
	var g := get_fragment(b)
	if not _available(f) or not _available(g) or a == b:
		return {"message":"Выберите два разных фрагмента."}
	for k in ["source","state","original","claim","body","place"]:
		if f[k] != g[k]:
			return {"message":"У записей разные источники, пометки или показания. Шов не подтверждён."}
	if f.t0 > g.t0:
		var swap := f
		f = g
		g = swap
	var delta := int(g.t0)-int(f.t1)
	if delta != 0:
		return {"message":("Между краями %d с пустой ленты." if delta > 0 else "Записи перекрываются на %d с.") % absi(delta)}
	remove_from_board(f.id)
	remove_from_board(g.id)
	f.t1 = g.t1
	f.anchored = false
	f.scar = "stitch"
	if f.origin != g.origin:
		f.label = "%s / %s" % [f.label,g.label]
	fragments.erase(g)
	inventory_changed.emit()
	return {"id":f.id,"message":"Шов принят. Сверьте начало склеенной записи."}
