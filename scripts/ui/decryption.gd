extends "res://scripts/ui/station_page.gd"
const Words = preload("res://scripts/ui/word_ui.gd")
const Strip = preload("res://scripts/ui/tape_strip.gd")
const Monitor = preload("res://scripts/ui/carrier_monitor.gd")
var monitor := Monitor.new()
var source := "cam"
var selected := ""
var partner := ""
var playhead := 0
var burn_armed := false
var mark_menu := false

func _ready() -> void:
	add_child(monitor)

func render() -> void:
	var c := campaign()
	if c and int(c.get("chapter")) <= 1:
		Words.decrypt(self)
		return
	reset()
	coach("desk", "Выбери кусок → Закрепить → На доску.")
	var frags := CaseState.list_pocket(source)
	text_line("МОНТАЖНЫЙ СТОЛ",14,JADE)
	var h := row()
	for s in R.SOURCES:
		button("source_"+s,R.SOURCES[s],_source.bind(s),h,source == s)
	if frags.is_empty():
		text_line("Кассета пуста. Проверьте другой источник.")
		return
	if selected == "":
		selected = frags[0].id
	var f := CaseState.get_fragment(selected)
	if f.is_empty():
		return
	var strip := Strip.new()
	strip.events = frags
	strip.selected = selected
	strip.picked.connect(_select)
	content.add_child(strip)
	text_line("%s   /   %s%s" % [f.label,R.STATES[f.state]," · ЯКОРЬ" if f.anchored else ""],20)
	text_line("%s   ·   %s" % [R.span(f),R.PEOPLE[f.body]],16,JADE)
	playhead = clampi(playhead,int(f.t0),int(f.t1))
	if playhead == int(f.t0) or playhead == int(f.t1):
		playhead = floori((f.t0+f.t1)*0.5)
	var cursor := text_line("Головка: "+R.clock(playhead),16,AMBER)
	var slider := HSlider.new()
	slider.name = "Playhead"
	slider.custom_minimum_size = Vector2(0,30)
	slider.min_value = int(f.t0)
	slider.max_value = int(f.t1)
	slider.step = 1
	slider.value = playhead
	slider.value_changed.connect(func(v): playhead = int(v); cursor.text = "Головка: "+R.clock(playhead); play_recorder())
	content.add_child(slider)
	if source == "cam" or (source == "gate" and CaseState.get_fragment("gate_rupture").unlocked):
		button("listen","Прослушать обрыв · 22:17, ход ×10" if source == "cam" else "Прослушать возврат реле · 22:21, ход ×10",_listen)
	h = row()
	button("anchor","Закрепить",_anchor,h)
	button("export","На доску",_export,h)
	h = row()
	button("cut","Разрезать",_cut,h)
	button("stitch","Сшить…" if partner == "" else "Сбросить шов",_arm_stitch,h)
	button("mark","Пометить…",func(): mark_menu = not mark_menu; render(),h)
	if mark_menu:
		h = row()
		for st in ["clean","lie","dirty","noise"]:
			button("mark_"+st,R.STATES[st],_mark.bind(st),h)
	button("burn","Подтвердить уничтожение · 1 деление" if burn_armed else "Уничтожить носитель…",_burn)
	text_line("КАРМАН  /  ВЫБЕРИТЕ ВТОРОЙ КРАЙ" if partner != "" else "КАРМАН  /  ВЫБЕРИТЕ ЗАПИСЬ",14,JADE)
	for g in frags:
		button("file_"+str(g.id),"%s  ·  %s  ·  %s" % [R.clock(g.t0),g.label,R.STATES[g.state]],_select.bind(g.id),null,g.id == selected)

func _source(s: String) -> void:
	monitor.stop()
	source = s
	selected = ""
	partner = ""
	burn_armed = false
	mark_menu = false
	message("")
	render()

func _unhandled_key_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or selected == "" or not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.physical_keycode:
		KEY_C: _cut()
		KEY_V: _arm_stitch()
		KEY_T: _anchor()
		KEY_E: _export()
		KEY_M:
			mark_menu = not mark_menu
			render()
		_: return
	get_viewport().set_input_as_handled()

func _listen() -> void:
	if monitor.playing:
		monitor.stop()
		message("Прослушивание остановлено.")
	else:
		monitor.audition(source)
		message("Сигнал Б-14: десять секунд записи, сорок секунд тишины, возврат изображения." if source == "cam" else "Журнал Б: за первым импульсом слышен второй короткий щелчок.")

func _select(id: String) -> void:
	if partner != "":
		var result := CaseState.stitch(partner,id)
		partner = ""
		selected = result.get("id",selected)
		message(result.message)
		if result.has("id"):
			play_sfx("stitch")
			persist()
		else:
			play_sfx("reject")
	else:
		selected = id
		message("")
		play_recorder()
	playhead = 0
	burn_armed = false
	mark_menu = false
	render()

func _anchor() -> void:
	if CaseState.anchor(selected):
		message("Якорь поставлен: "+R.span(CaseState.get_fragment(selected)))
		play_sfx("mark")
		persist()
	else:
		message("Шум нельзя привязать. Сначала сверьте запись.")
		play_sfx("reject")
	render()

func _export() -> void:
	var msg := str(CaseState.export_to_board(selected))
	message(msg)
	var failed := msg.begins_with("Экспорт невозможен") or msg.begins_with("Cannot") or msg.begins_with("Missing")
	play_sfx("reject" if failed else "export")
	persist()
	render()

func _cut() -> void:
	var result := CaseState.cut(selected,playhead)
	message(result.message)
	if result.has("id"):
		selected = result.id
		play_sfx("cut")
		persist()
	else:
		play_sfx("reject")
	render()

func _arm_stitch() -> void:
	partner = selected if partner == "" else ""
	message("Выберите примыкающую запись в кармане или на дорожке." if partner != "" else "")
	if partner != "":
		play_sfx("stitch")
	render()

func _mark(st: String) -> void:
	message(CaseState.mark(selected,st))
	mark_menu = false
	play_sfx("mark")
	persist()
	render()

func _burn() -> void:
	if not burn_armed:
		burn_armed = true
		message("Носитель и его копия с доски будут уничтожены.")
		play_sfx("mark")
	elif CaseState.burn(selected):
		burn_armed = false
		partner = ""
		selected = ""
		message("Носитель уничтожен.")
		play_sfx("reject")
		persist()
	else:
		burn_armed = false
		message("Не осталось делений смены.")
		play_sfx("reject")
	render()
