extends "res://scripts/ui/station_page.gd"
const V = preload("res://data/case0/voices.gd")
const Words = preload("res://scripts/ui/word_ui.gd")
const Strip = preload("res://scripts/ui/tape_strip.gd")
const Rec = preload("res://data/case0/record.gd")
var response := ""
var reaction := 0

func render() -> void:
	var c := campaign()
	if c and int(c.get("chapter")) <= 1:
		if station == "chrono_mark" or station.begins_with("past_"):
			Words.chrono(self)
			return
		Words.talk(self)
		return
	reset()
	coach("talk", "Кнопки внизу — твой ответ. Одна. Esc — уйти.")
	if c and int(c.get("chapter")) >= 2:
		var card: Dictionary = c.call("options",station)
		var speaker := str(V.STATIONS.get(station,["analyst"])[0])
		if int(c.get("chapter")) >= 4:
			_dawn_splash(str(card.get("title","")), str(c.call("ending_id")))
			reaction = _ending_face(str(c.call("ending_id")))
		_plate(speaker,str(card.get("title","Ведомость")),str(card.get("body","")))
		if station == "copy":
			_copy_strip(c)
		for opt in card.get("options",[]):
			button(str(opt.id),str(opt.label),_campaign_choice.bind(str(opt.id)))
		return
	var sid := station
	if sid == "booth":
		sid = "elliot"
	if sid == "owen" and FlagStore.get_flag("owen_private",false):
		sid = "owen_private"
	if sid not in V.STATIONS:
		sid = "terminal"
	var data: Array = V.STATIONS[sid]
	var memory_id: String = CaseState.decisions.get("last:"+sid,"")
	var body := str(data[2])
	if memory_id in V.CHOICES:
		body = str(V.CHOICES[memory_id].reply)
	if sid == "owen" and CaseState.decisions.has("call"):
		body = "«У телефона горела вторая лампа. Я сказал, что звонил сам»." if FlagStore.get_flag("owen_view") == "soft" else "«Твой номер в журнале. Я его вычёркивать не стану»."
	if sid == "interview" and CaseState.decisions.has("hard") and CaseState.decisions.has("shadow"):
		body = "Клара не поднимает глаз. «Только под диктофон. Всё остальное у вас уже есть»."
	if sid == "elliot" and FlagStore.get_flag("missed_elliot", false):
		body = "Окно выдачи пусто. На стекле два жирных щелчка ногтем — Эллиот уже ушёл со смены окна."
	if sid == "owen" and FlagStore.get_flag("missed_owen", false) and not CaseState.decisions.has("tip"):
		body = "Оуэн на посту. «Перерыв был. Кружку забери с подоконника, если нужна. Листок — уже нет»."
	if sid == "terminal" and CaseState.dirty_count() > 0:
		body = "На доске видна монтажная вставка. CLS прочитает её как вашу правку — даже если алиби чистое по минутам."
	if sid == "gate" and FlagStore.get_flag("tipped_owen", false):
		body = "В журнале уже лежит резервная строка Оуэна. Дежурный кивает на неё молча."
	_plate(data[0],data[1],response if response != "" else body)
	for id in data[3]:
		var opt: Dictionary = V.CHOICES[id]
		if CaseState.decisions.has(id) or (opt.has("group") and CaseState.decisions.has(opt.group)):
			continue
		if opt.has("need") and not CaseState.decisions.has(opt.need):
			continue
		if opt.has("flag") and not FlagStore.get_flag(opt.flag,false):
			continue
		if opt.has("noflag") and FlagStore.get_flag(opt.noflag,false):
			continue
		var b := button(id,opt.label,_choose.bind(sid,id))
		if int(opt.get("cost",0)) > int(FlagStore.get_flag("shift_ticks")):
			b.disabled = true
			b.text += "  ·  смена исчерпана"
	if sid == "terminal":
		button("phone_link","Снять трубку · внутренняя линия",func(): GameBus.open_station("phone"))

func _copy_strip(c: Node) -> void:
	var key := str(c.call("pending_scar")) if c.has_method("pending_scar") else ""
	var scar := ""
	if key == "" and c.get("_n") is Dictionary:
		var scars: Dictionary = c._n.get("scars", {})
		if not scars.is_empty():
			key = str(scars.keys()[0])
			scar = str(scars[key])
	if key == "":
		return
	var strip := Strip.new()
	strip.events = [{
		"id": key, "source": "cam", "t0": Rec.START + 180, "t1": Rec.START + 420,
		"state": "dirty" if scar == "dirty" else "clean", "scar": scar, "label": key
	}]
	strip.selected = key
	content.add_child(strip)

func _dawn_splash(title: String, ending: String) -> void:
	var banner := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#1a2430")
	style.border_color = Color("#f0bd80")
	style.set_border_width_all(1)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	banner.add_theme_stylebox_override("panel", style)
	content.add_child(banner)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	banner.add_child(col)
	var head := Label.new()
	head.text = "РАССВЕТ · КРЫЛО B"
	head.add_theme_font_size_override("font_size", 14)
	head.add_theme_color_override("font_color", AMBER)
	col.add_child(head)
	var line := Label.new()
	line.text = title if title != "" else "Решение комиссии"
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.add_theme_font_size_override("font_size", 22)
	line.add_theme_color_override("font_color", PAPER)
	col.add_child(line)
	if ending != "":
		var tag := Label.new()
		tag.text = "Итог смены · %s" % ending
		tag.add_theme_font_size_override("font_size", 13)
		tag.add_theme_color_override("font_color", JADE)
		col.add_child(tag)

func _ending_face(ending: String) -> int:
	match ending:
		"expose", "appeal", "protect":
			return 1
		"ratify":
			return 2
		_:
			return 0

func _plate(actor: String,title: String,body: String) -> void:
	var h := row()
	h.add_theme_constant_override("separation",18)
	var portrait := TextureRect.new()
	portrait.custom_minimum_size = Vector2(128,128)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var path := "res://assets/night/cast/%s_portrait.png" % actor
	if ResourceLoader.exists(path):
		var atlas := AtlasTexture.new()
		atlas.atlas = load(path)
		atlas.region = Rect2(clampi(reaction,0,2)*64,0,64,64)
		portrait.texture = atlas
	h.add_child(portrait)
	var lines := VBoxContainer.new()
	lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(lines)
	var names := {"clara":"КЛАРА ОРТ","elliot":"ЭЛЛИОТ ВЕЙН","owen":"ОУЭН ПАЙК","mara":"МАРА","analyst":"АНАЛИТИК"}
	text_line("%s   /   КРЫЛО Б" % names.get(actor,"АНАЛИТИК"),14,JADE,lines)
	text_line(title,25,PAPER,lines)
	text_line(body,18,PAPER)

func _campaign_choice(id: String) -> void:
	var c := campaign()
	if not c:
		return
	play_recorder()
	c.call("choose",id)
	if is_inside_tree() and not is_queued_for_deletion():
		reaction = _campaign_face(id)
		render()

func _campaign_face(id: String) -> int:
	if id.begins_with("new:"):
		return 0
	if "object:" in id or id.begins_with("end:ratify") or id.begins_with("seal:end:ratify"):
		return 2
	if id.begins_with("end:") or id.begins_with("seal:") or id.ends_with(":sign") or id.ends_with(":swear"):
		return 1
	if "say:" in id or "cite:" in id or "call:" in id or "note:" in id:
		return 1
	if "stamp:" in id or "take:" in id or "pick:" in id:
		return 1
	return 1

func _choose(sid: String,id: String) -> void:
	var opt: Dictionary = V.CHOICES[id]
	if CaseState.decisions.has(id) or CaseState.decisions.has(opt.get("group","")):
		return
	if not FlagStore.spend_shift(int(opt.get("cost",0))):
		message("На это действие не осталось времени.")
		return
	CaseState.decisions[id] = true
	CaseState.decisions["last:"+sid] = id
	if opt.has("group"):
		CaseState.decisions[opt.group] = id
	for key in opt.get("set",{}):
		FlagStore.set_flag(key,opt["set"][key])
	for key in opt.get("add",{}):
		FlagStore.add_int(key,opt["add"][key],-2 if key == "elliot_trust" else 0,2 if key == "elliot_trust" else 3)
	for tag in opt.get("unlock",[]):
		CaseState.unlock(tag)
	reaction = 2 if id in ["hard","threat","procedure"] else 1
	response = opt.reply
	play_recorder()
	persist()
	render()
