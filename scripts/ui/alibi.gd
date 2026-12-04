extends "res://scripts/ui/station_page.gd"
const Words = preload("res://scripts/ui/word_ui.gd")
const Strip = preload("res://scripts/ui/tape_strip.gd")
var selected := ""

func render() -> void:
	var c := campaign()
	if c and int(c.get("chapter")) <= 1:
		Words.alibi(self)
		return
	reset()
	coach("board", "Нужен вес 2 и 2. Потом пост CLS, на юг.")
	var verdict := EVAL.evaluate(CaseState.board,int(FlagStore.get_flag("profile_flag")))
	text_line("ДОСКА  ·  22:14—22:31",22)
	text_line("Клара, камера, журнал. Чем больше разных источников, тем больше вес.",16,JADE)
	var strip := Strip.new()
	strip.events = CaseState.board
	strip.selected = selected
	strip.picked.connect(_pick)
	content.add_child(strip)
	text_line("Вес:   22:17  ·  %s / 2,0       22:21  ·  %s / 2,0" % verdict.weights,17,AMBER)
	if CaseState.board.is_empty():
		text_line("Пусто. Вернись к монтажному столу: закрепи запись и нажми «На доску».")
	else:
		for e in CaseState.board:
			button("select_"+str(e.id),"%s  ·  %s  ·  %s" % [R.span(e),e.label,R.STATES[e.state]],_pick.bind(e.id),null,selected == e.id)
		if selected != "":
			button("remove","Снять выбранную запись с доски",_remove)
	button("desk","Перейти к монтажному столу",func(): GameBus.open_station("decrypt"))

func _pick(id: String) -> void:
	selected = id
	var f := CaseState.get_fragment(id)
	message("%s: %s · %s." % [R.SOURCES[f.source],R.PEOPLE[f.body],R.PLACES[f.place]])
	render()

func _remove() -> void:
	CaseState.remove_from_board(selected)
	selected = ""
	message("Булавка снята. Оригинал остался в монтажной.")
	persist()
	render()
