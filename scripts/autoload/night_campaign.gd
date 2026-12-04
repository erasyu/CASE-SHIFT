extends Node
## After each choice, ask options() for the same station again. Walking is free.
signal campaign_changed
const D := preload("res://scripts/campaign/night_dossiers.gd")
const RESULTS := ["pass_clean","pass_dirty","pass_system","fail"]
const SLOT := "user://night-shift-v1.save"
## Chrono-Review: every room has a floor mark X · Y · Z (column · row · room no).
## The watch jumps only to the crime scene at the crime minute.
const ROOM_COORDS := {
	"courtyard": [41, 18, 104], "canteen": [43, 18, 105], "lift": [45, 18, 106],
	"shift": [47, 18, 107], "copy": [49, 18, 108], "gate": [41, 22, 109],
	"interview": [43, 22, 110], "archive": [45, 22, 111], "cls": [47, 22, 112],
	"lockers": [49, 22, 113],
}
const ROOM_RU := {
	"courtyard": "двор", "canteen": "столовая", "lift": "лифты", "shift": "сменный зал",
	"copy": "копировальная", "gate": "проходная", "interview": "допросная",
	"archive": "архив", "cls": "пост CLS-7", "lockers": "шкафчики",
}
const CHRONO_ROOM := "archive"
const CHRONO_TIME := "22:14"
const CHRONO_EVIDENCE := ["door", "ticket", "log"]
var chapter:int = 1
var player_pos:Vector2 = Vector2.INF
var save_error := ""
var slot := SLOT
var _flags: Node
var _case: Node
var _defaults: Dictionary
var _station := ""
var _confirm := ""
var _notice := ""
var _queued := false
var _busy := false
var _n := {} # All case decisions belong to a single save generation.

func _fresh() -> Dictionary:
	return {"result":"","stage":0,"ticks":3,"papers":[{},{}],"picks":[[-1,-1,-1],[-1,-1,-1]],
		"findings":["",""],"count":0,"answers":["",""],"exhibits":["",""],"objections":["",""],"rulings":["",""],
		"witness":"","ending":"","mara_note":"","scars":{}}

func _ready() -> void:
	_flags = get_node("/root/FlagStore")
	_case = get_node("/root/CaseState")
	_defaults = _flags.get_script().get_script_constant_map().get("DEFAULTS",_flags.flags).duplicate(true)
	_n = _fresh()
	if "--night-campaign-test" in OS.get_cmdline_user_args():
		slot = "user://night-shift-qa.save"
	load_game()
	_flags.flags_changed.connect(func(_k, _v): _queue_save())
	_case.inventory_changed.connect(_queue_save)
	_case.board_changed.connect(_queue_save)

func _queue_save() -> void:
	if not _busy and not _queued:
		_queued = true
		call_deferred("_flush")

func _flush() -> void:
	if _queued:
		save_game()

func _snapshot() -> Dictionary:
	var xy: Array = [player_pos.x,player_pos.y] if player_pos.is_finite() else []
	return {"version":1,"chapter":chapter,"pos":xy,"night":_n.duplicate(true),
		"flags":_flags.flags.duplicate(true),"case":_case.call("serialize")}

func _restore(s: Dictionary) -> void:
	_busy = true
	chapter = int(s.chapter)
	_n = s.night.duplicate(true)
	var xy: Array = s.pos
	player_pos = Vector2(xy[0],xy[1]) if xy.size() == 2 else Vector2.INF
	_restore_flags(s.flags)
	_case.call("restore",s.case)
	_busy = false
	_queued = false

func _restore_flags(values: Dictionary) -> void:
	if _flags.has_method("restore"):
		_flags.call("restore",values)
	else:
		_flags.flags = _defaults.duplicate(true)
		_flags.flags.merge(values,true)

func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path,FileAccess.READ)
	if f == null or f.get_length() > 4194304:
		return {}
	var json := JSON.new()
	if json.parse(f.get_as_text()) != OK: return {}
	var envelope = json.data
	if not envelope is Dictionary or not envelope.get("payload") is String:
		return {}
	var payload:String = envelope.payload
	if payload.sha256_text() != envelope.get("sha256",""):
		return {}
	# Preserve int/float identity: Array.has(1) rejects JSON's float 1.0 in Godot.
	# Objects are explicitly disallowed while decoding untrusted files.
	var s = Marshalls.base64_to_variant(payload,false)
	if not s is Dictionary or s.get("version") != 1 or not s.get("chapter") in [1,2,3,4]:
		return {}
	if not s.get("flags") is Dictionary or not s.get("case") is Dictionary or not s.get("pos") is Array:
		return {}
	if not s.pos.size() in [0,2]:
		return {}
	for v in s.pos:
		if not (v is float or v is int) or not is_finite(v):
			return {}
	if not s.get("night") is Dictionary:
		return {}
	var n:Dictionary = s.night
	var fresh := _fresh()
	for k in fresh:
		if not n.has(k):
			n[k] = fresh[k]
	s.night = n
	if not n.has_all(fresh.keys()) or not n.stage in [0,1] or not n.count in [0,1] or not n.ticks in [0,1,2,3]:
		return {}
	for key in ["papers","picks","findings","answers","exhibits","objections","rulings"]:
		if not n[key] is Array or n[key].size() != 2:
			return {}
	for i in 2:
		if not n.papers[i] is Dictionary or not n.picks[i] is Array or n.picks[i].size() != 3:
			return {}
		for p in n.picks[i]:
			if not p in [-1,0,1,2]: return {}
		for k in n.papers[i]:
			if not k in D.DOSSIERS[i].papers: return {}
		if not n.findings[i] in ["","ok","open","wrong"] or not n.rulings[i] in ["","upheld","limited","disputed"]: return {}
		if n.answers[i] != "" and not n.answers[i] in ANSWERS[i]: return {}
		if n.exhibits[i] != "" and not n.exhibits[i] in EXHIBITS[i]: return {}
		if n.objections[i] != "" and not n.objections[i] in COUNTER[i]: return {}
	if not n.witness in ["","owen","elliot","clara","mara"]: return {}
	if not str(n.get("mara_note","")) in ["","window","tea","copy","seal","shame","ticket","cut"]: return {}
	if not n.has("scars") or not n.scars is Dictionary:
		n.scars = {}
	for sk in n.scars:
		if not str(n.scars[sk]) in ["match","cut","dirty"]: return {}
	if (s.chapter >= 3 or n.stage == 1) and n.findings[0] == "": return {}
	if s.chapter >= 3 and n.findings[1] == "": return {}
	if s.chapter == 4 and "" in n.rulings: return {}
	if s.case.get("version") != 1 or not s.case.get("fragments") is Array or not s.case.get("board") is Array: return {}
	for key in ["fragments","board"]:
		for row in s.case[key]:
			if not row is Dictionary or not row.get("id") is String: return {}
	if not s.case.get("decisions") is Dictionary or not s.case.get("receipt") is Dictionary: return {}
	if s.chapter >= 2 and not n.result in RESULTS: return {}
	if s.chapter == 4 and not n.ending in D.ENDINGS: return {}
	return s

func load_game() -> bool:
	for path in [slot,slot+".bak"]:
		var s := _read(path)
		if not s.is_empty():
			_restore(s)
			_confirm = ""
			save_error = ""
			_notice = "Смена восстановлена из резервной записи." if path != slot else ""
			campaign_changed.emit()
			return true
	return false

func _fail_save() -> bool:
	save_error = "Не удалось записать смену. Проверьте свободное место и повторите сохранение."
	return false

func save_game() -> bool:
	if _busy: return false
	_queued = false
	var tmp := slot+".tmp"
	var bak := slot+".bak"
	var payload := Marshalls.variant_to_base64(_snapshot(),false)
	var f := FileAccess.open(tmp,FileAccess.WRITE)
	if f == null: return _fail_save()
	f.store_string(JSON.stringify({"payload":payload,"sha256":payload.sha256_text()}))
	f.flush()
	f.close()
	if _read(tmp).is_empty(): return _fail_save()
	if not _read(slot).is_empty():
		if DirAccess.copy_absolute(slot,bak+".tmp") != OK: return _fail_save()
		if _read(bak+".tmp").is_empty(): return _fail_save()
		if DirAccess.rename_absolute(bak+".tmp",bak) != OK: return _fail_save()
	if DirAccess.rename_absolute(tmp,slot) != OK: return _fail_save()
	save_error = ""
	return true

func advance_case(result:String) -> bool:
	if chapter != 1 or not result in RESULTS: return false
	if not bool(_flags.get_flag("first_night_card", false)): return false
	var previous := _snapshot()
	_busy = true
	_flags.set_flag("cls_result",result)
	_flags.set_flag("case0_done",true)
	_flags.set_flag("corridor_open", true)
	_n.result = result
	chapter = 2
	_flags.set_flag("night_summary", _night_summary_line(result))
	var bus: Node = Engine.get_main_loop().root.get_node_or_null("/root/GameBus")
	if bus and bus.has_method("announce_radio"):
		bus.call("announce_radio", str(_flags.get_flag("night_summary", "")))
	_busy = false
	return _commit(previous)


func _night_summary_line(result: String) -> String:
	# Короткая рация: жюри читает кольцо/J, не роман.
	match result:
		"pass_clean", "pass_dirty", "pass_system", "fail":
			return "Утро. Сначала Мара · столовая."
		_:
			return "Утро. Сначала Мара · столовая."

func _commit(previous: Dictionary) -> bool:
	if not save_game():
		_restore(previous)
		campaign_changed.emit()
		return false
	campaign_changed.emit()
	return true

func _flag(k:String) -> bool:
	return bool(_flags.flags.get(k,false))

func _sealed() -> bool:
	return _n.result in ["pass_dirty","fail"] or _flag("dirty_export") or not _flag("access_archive")

func _o(id:String,label:String) -> Dictionary:
	return {"id":id,"label":label}

func _page(title:String,body:String,actions:Array = []) -> Dictionary:
	var note := "\n\n"+_notice if _notice != "" else ""
	if save_error != "": note += "\n\n"+save_error
	return {"title":title,"body":body+note,"options":actions}

func ending_id() -> String:
	return str(_n.get("ending",""))

func has_save() -> bool:
	return not _read(slot).is_empty() or not _read(slot+".bak").is_empty()

func begin_new_shift() -> void:
	_busy = true
	chapter = 1
	player_pos = Vector2.INF
	var kept_clears := int(_flags.get_flag("clear_count", 0))
	_restore_flags({})
	_flags.set_flag("clear_count", kept_clears)
	_flags.set_flag("wire_seed", int(Time.get_ticks_msec() % 9973) + 1)
	_case.call("reset_slice")
	_n = _fresh()
	_confirm = ""
	_notice = ""
	save_error = ""
	_busy = false
	_queued = false
	save_game()
	if kept_clears >= 1:
		var bus: Node = Engine.get_main_loop().root.get_node_or_null("/root/GameBus")
		if bus and bus.has_method("announce_radio"):
			bus.call("announce_radio", "Повторное окно 22:14. Тот же Эллиот. Другой порядок на столе.")
	campaign_changed.emit()

func pending_scar() -> String:
	return _pending_scar()

const ROOM_LABEL := {
	"courtyard": "Служебный двор",
	"canteen": "Столовая",
	"lift": "Лифтовый холл",
	"shift": "Сменный зал",
	"copy": "Копировальная",
	"gate": "Проходная",
	"interview": "Допросная",
	"archive": "Архив обзора",
	"cls": "Пост CLS-7",
	"lockers": "Шкафчики",
}


func _objective(title: String, state: String, where: String, why: String, room: String = "") -> Dictionary:
	return {"title": title, "state": state, "where": where, "why": why, "room": room}


func objectives() -> Array:
	var out: Array = []
	if chapter <= 1:
		return _first_night_objectives()
	if chapter >= 4:
		return [_objective("Рассвет · "+str(D.ENDINGS.get(_n.ending,["Итог"])[0]), "done", "—", _scar_ledger())]
	var i := int(_n.stage) if chapter == 2 else 1
	# Утро: сначала Мара — иначе guide() хватает папку раньше стыда.
	if chapter == 2 and not _flag("morning_mara_talk"):
		out.append(_objective(
			"Мара · столовая",
			"open",
			"→ столовая",
			"Она оставила дверь в 22:14. Спроси про подпись — назовёт Лид.",
			"canteen"))
	elif chapter == 2 and _flag("morning_mara_talk"):
		out.append(_objective("Мара · разговор", "done", "столовая", "Подписала строку. Дверь оставила. Лид.", "canteen"))
	var scar := _pending_scar()
	if scar != "":
		out.append(_objective(
			"Шов · "+scar,
			"open",
			"→ копировальная (восток сменного зала)",
			"Станция «Копировальная» (E). match / cut / dirty.",
			"copy"))
	elif not _n.scars.is_empty():
		out.append(_objective("Швы на копиях", "done", "копировальная", _scar_ledger(), "copy"))
	if chapter == 2 and str(_n.findings[i]) == "":
		if int(_n.ticks) <= 0 and not _supported(i):
			out.append(_objective(
				"Дособрать папку",
				"blocked",
				"архив · стол сверки · CLS",
				"Запросы кончились. Сдают то, что уже в папке."))
		else:
			var alibi_room := "shift" if _sealed() else "archive"
			var folder_why := "Эллиот ещё в деле. Собери путь кассеты и сдай. На CLS: честная / быстрая против Лид / разрыв."
			if not _flag("morning_mara_talk"):
				folder_why = "После столовой — улики, стол сверки, пост CLS. " + folder_why
			var folder := _objective(
				"Новая папка",
				"open",
				"стол сверки, потом пост CLS",
				folder_why,
				alibi_room)
			folder["spot"] = "alibi"
			out.append(folder)
	elif chapter == 2:
		out.append(_objective("Папка "+str(i+1), "done", "—", str(_n.findings[i])))
	if chapter >= 3 and str(_n.rulings[1]) == "":
		out.append(_objective(
			"Комиссия слушает Клару",
			"open",
			"допросная, потом сверка, потом CLS",
			"Сначала её слова. Потом бумага. Потом подпись.",
			"interview"))
	elif chapter >= 3:
		out.append(_objective("Подписи комиссии", "done", "CLS-7", _ruling_text(1), "cls"))
	if _flag("missed_owen"):
		out.append(_objective("Шкафчик Оуэна", "blocked", "шкафчики", "Листок уже не выдают. Крючок пуст.", "lockers"))
	elif _flag("locker_taken") or _n.papers[0].has("cup"):
		out.append(_objective("Шкафчик Оуэна", "done", "шкафчики", "Талон уже в папке.", "lockers"))
	elif chapter >= 2:
		out.append(_objective(
			"Шкафчик Оуэна",
			"open",
			"→ шкафчики (юго-восток крыла)",
			"Запасной талон. Станция «Шкафчики» (E).",
			"lockers"))
	if _sealed():
		out.append(_objective(
			"Архив",
			"blocked",
			"—",
			"Опечатан. Кассеты — у Мары; копии — в копировальной."))
	return out


func _did(key: String) -> bool:
	return _case != null and _case.decisions.has(key)


func _first_night_objectives() -> Array:
	var stage := str(word_progress().get("id", "victim"))
	var rank := {"victim": 0, "witness": 1, "decrypt": 2, "alibi": 3, "result": 4, "done": 5}
	var here := int(rank.get(stage, 0))
	var rows: Array = [
		["Жертва", "Кого вписали", "Сменный зал · стол", "Три лица. Кого машина уже назвала.", "shift", "terminal", ""],
		["Свидетель", "Минута прихода, не двери", "Допросная", "Один клик «Записать». Можно переспросить.", "interview", "", "clara"],
		["Дешифровка", "Кто не открывал дверь", "Архив", "Три знака. Ключ на бумаге.", "archive", "decrypt", ""],
		["Алиби", "Разведи 22:14 и 22:17", "Архив · стол сверки", "Клара на 22:17. Записка на 22:14.", "archive", "alibi", ""],
	]
	var out: Array = []
	for i in rows.size():
		var spec: Array = rows[i]
		var state := "done" if i < here else ("open" if i == here else "blocked")
		if here >= 4:
			state = "done"
		var title := str(spec[1]) if state == "open" else str(spec[0])
		var why := str(spec[3]) if state != "blocked" else "Сначала слово выше."
		var item := _objective(title, state, str(spec[2]), why, str(spec[4]))
		item["spot"] = str(spec[5])
		item["who"] = str(spec[6])
		out.append(item)
	if stage == "result":
		var card := _objective("Прочитай ответ", "open", "Архив · стол сверки", "Кнопка «Прочитать ответ» на этом столе. Потом «Уйти домой».", "archive")
		card["spot"] = "alibi"
		out.append(card)
	elif stage == "done" and not _flag("at_home"):
		if not _flag("chrono_seen"):
			var g := _chrono_guide()
			var watch := _objective(str(g.say), "open", "Архив · метка на полу", str(g.do), CHRONO_ROOM)
			watch["spot"] = str(g.spot)
			out.append(watch)
		else:
			var home := _objective("Уйти домой", "open", "Карточка ответа", "Кнопка «Домой».", "shift")
			home["spot"] = "home_door"
			out.append(home)
	return out


func word_progress() -> Dictionary:
	if chapter > 1:
		return {}
	var pick := str(_flags.get_flag("victim_pick", ""))
	var witness := bool(_flags.get_flag("witness_recorded", false))
	var code := bool(_flags.get_flag("decrypt_solved", false))
	var alibi_ok := bool(_flags.get_flag("alibi_ok", false))
	var card := bool(_flags.get_flag("first_night_card", false))
	if pick == "":
		return {"id": "victim", "badge": "ЖЕРТВА", "n": "1 / 4", "verb": "Кого вписали"}
	if not witness:
		return {"id": "witness", "badge": "СВИДЕТЕЛЬ", "n": "2 / 4", "verb": "Минута прихода, не двери"}
	if not code:
		return {"id": "decrypt", "badge": "ДЕШИФРОВКА", "n": "3 / 4", "verb": "Кто не открывал дверь"}
	if not alibi_ok:
		return {"id": "alibi", "badge": "АЛИБИ", "n": "4 / 4", "verb": "Разведи 22:14 и 22:17"}
	if not card:
		return {"id": "result", "badge": "ОТВЕТ", "n": "4 / 4", "verb": "Прочитай ответ смены"}
	if not bool(_flags.get_flag("chrono_seen", false)):
		if _flag("chrono_past"):
			return {"id": "chrono_past", "badge": "22:14", "n": "%d / 3" % chrono_evidence_count(), "verb": "Собери улики прошлого"}
		if _flag("chrono_returned"):
			return {"id": "chrono_choice", "badge": "ЧАСЫ", "n": "%d / 3" % chrono_evidence_count(), "verb": "Что сделать с увиденным"}
		return {"id": "chrono", "badge": "ЧАСЫ", "n": "T", "verb": "Место + минута → часы"}
	return {"id": "done", "badge": "СМЕНА", "n": "4 / 4", "verb": "Смена закрыта"}


func result_lines() -> PackedStringArray:
	var pick := str(_flags.get_flag("victim_pick", ""))
	var names := {"mara": "Мара", "nobody": "Никто", "clara": "Клара", "owen": "Оуэн"}
	var victim := "Эллиот — тот, кого вписали, не тот, кто открыл дверь."
	if pick != "" and pick != "elliot":
		victim = "В графе — %s. Под ударом всё равно Эллиот." % str(names.get(pick, pick))
	return PackedStringArray([
		victim,
		"Клара видела его у двери в 22:17.",
		"Дверь была открыта до него.",
		"Дверь — 22:14. Эллиот вошёл в 22:17 по чужому талону.",
	])


func home_thoughts() -> PackedStringArray:
	var pick := str(_flags.get_flag("victim_pick", ""))
	var replay := int(_flags.get_flag("clear_count", 0)) >= 1
	var names := {"mara": "Мара", "nobody": "Никто", "clara": "Клара", "owen": "Оуэн"}
	var line0 := "На стекле — отражение крыла B. Уже не в первый раз." if replay else "Четыре слова — и один человек на линии огня."
	var line1 := "Эллиота назвали виноватым быстрее, чем я успел дойти до архива."
	if pick != "" and pick != "elliot":
		line1 = "В графе — %s. Под ударом всё равно Эллиот." % str(names.get(pick, pick))
	var line2 := "Клара помнит время. Записка — кто не трогал дверь. Часы — что минуты не врут."
	if bool(_flags.get_flag("witness_reasked", false)):
		line2 = "Сначала лица не разобрала. После переспроса — дверь уже была открыта."
	if bool(_flags.get_flag("chrono_seen", false)):
		line2 = "Chrono показал 22:14. Я видел дверь до Эллиота."
		if _flag("chrono_ev_door"):
			line2 = "Chrono показал 22:14: Мара оставила дверь. Эллиота там не было."
		if bool(_flags.get_flag("chrono_intervene", false)):
			line2 = "Я внёс 22:14 в дело. Улик: %d из 3. Бланк это чует." % chrono_evidence_count()
		elif bool(_flags.get_flag("chrono_frame_elliot", false)):
			line2 = "Я зафиксировал кадр против него. Утром CLS это повторит."
	var line3 := "Чай остыл. Улики нет. Можно спать — это тоже работа." if replay else "Отчёт сдан. Талон Оуэна привёл его. Лид велела срезать сорок секунд."
	return PackedStringArray([line0, line1, line2, line3])


func _cls_ai_brief() -> String:
	if not _flag("chrono_seen"):
		return "CLS-судья ждёт цепочку. Пока только бланк."
	if _flag("chrono_intervene") and chrono_evidence_count() > 0:
		return "CLS: «Временной допуск: %d улики из 22:14. Рекомендую честную цепочку.»" % chrono_evidence_count()
	if _flag("chrono_intervene"):
		return "CLS: «Вмешательство без улик. Разрыв кадра не доказан.»"
	if _flag("chrono_frame_elliot"):
		return "CLS: «Кадр 22:14 закреплён на носителе Э. Вероятность вины повышена.»"
	if _flag("chrono_leave"):
		return "CLS: «Наблюдение без вмешательства. Цепочку всё равно нужно закрыть.»"
	return "CLS: «Chrono-след в деле. Решаю по подписи.»"


func first_night_result() -> String:
	if str(_flags.get_flag("victim_pick", "")) == "elliot":
		return "pass_clean"
	return "pass_system"


func answer_due() -> bool:
	return chapter <= 1 and bool(_flags.get_flag("alibi_ok", false)) and bool(_flags.get_flag("result_ready", false)) and not bool(_flags.get_flag("at_home", false))


func wake_morning() -> bool:
	if chapter != 1 or not bool(_flags.get_flag("first_night_card", false)):
		return false
	if not bool(_flags.get_flag("slept_home", false)):
		_flags.add_int("clear_count", 1, 0, 99)
		_flags.set_flag("slept_home", true)
	return advance_case(first_night_result())


func close_first_night() -> void:
	if chapter > 1 or bool(_flags.get_flag("first_night_card", false)):
		return
	_flags.set_flag("first_night_card", true)
	_flags.set_flag("chrono_unlocked", true)
	var pick := str(_flags.get_flag("victim_pick", ""))
	var summary := "Смена закрыта. Часы ждут: место и минута."
	if pick != "" and pick != "elliot" and bool(_flags.get_flag("witness_reasked", false)):
		summary = "Смена закрыта. Часы ждут. В отчёте — и твой выбор, и уточнение."
	_flags.set_flag("night_summary", summary)
	var bus: Node = Engine.get_main_loop().root.get_node_or_null("/root/GameBus")
	if bus and bus.has_method("announce_radio"):
		bus.call("announce_radio", summary)
	campaign_changed.emit()


func _chrono_guide() -> Dictionary:
	if _flag("chrono_past"):
		for ev in CHRONO_EVIDENCE:
			if not _flag("chrono_ev_" + str(ev)):
				var says := {"door": "Кто у второй двери", "ticket": "Что на полу", "log": "Что в журнале"}
				return {"who": "", "spot": "past_" + str(ev), "say": str(says[ev]), "do": "22:14 · E у янтарного следа. R — вернуться.", "room": CHRONO_ROOM}
		return {"who": "", "spot": "", "say": "Вернуться", "do": "R — назад в смену.", "room": CHRONO_ROOM}
	if _flag("chrono_returned"):
		return {"who": "", "spot": "", "say": "Решение по кадру", "do": "Один выбор на карточке часов.", "room": ""}
	return {"who": "", "spot": "chrono_mark", "say": "Место и минута", "do": "Метка на полу архива. Минута — из алиби. T — часы.", "room": CHRONO_ROOM}


func chrono_evidence_count() -> int:
	var n := 0
	for ev in CHRONO_EVIDENCE:
		if _flag("chrono_ev_" + str(ev)):
			n += 1
	return n


static func room_mark(room_id: String) -> String:
	var c: Array = ROOM_COORDS.get(room_id, [])
	if c.size() != 3:
		return ""
	return "%d · %d · %d" % [int(c[0]), int(c[1]), int(c[2])]


static func parse_chrono_time(raw: String) -> String:
	var digits := ""
	for ch in raw.strip_edges():
		if ch >= "0" and ch <= "9":
			digits += ch
	if digits.length() == 3:
		digits = "0" + digits
	if digits.length() != 4:
		return ""
	var h := int(digits.substr(0, 2))
	var m := int(digits.substr(2, 2))
	if h > 23 or m > 59:
		return ""
	return "%02d:%02d" % [h, m]


func chrono_attempt(x: int, y: int, z: int, time_raw: String) -> Dictionary:
	## Returns {ok, line, hint}. Never soft-locks: the third miss names the source.
	if not _flag("first_night_card") or _flag("chrono_seen"):
		return {"ok": false, "line": "Часы запечатаны.", "hint": ""}
	if _flag("chrono_past") or _flag("chrono_returned"):
		return {"ok": false, "line": "Часы остыли. Один перенос за смену.", "hint": ""}
	var when := parse_chrono_time(time_raw)
	var room := ""
	for id in ROOM_COORDS:
		var c: Array = ROOM_COORDS[id]
		if int(c[0]) == x and int(c[1]) == y and int(c[2]) == z:
			room = str(id)
			break
	var ok := room == CHRONO_ROOM and when == CHRONO_TIME
	if ok:
		_flags.set_flag("chrono_past", true)
		_flags.set_flag("chrono_line", "22:14 · архив")
		campaign_changed.emit()
		return {"ok": true, "line": "Перенос. Архив, 22:14.", "hint": ""}
	_flags.add_int("chrono_tries", 1, 0, 99)
	var tries := int(_flags.get_flag("chrono_tries", 0))
	var line := "Часы не нашли момент."
	if when == "":
		line = "Минута не читается. Формат ЧЧ:ММ."
	elif room == "":
		line = "Таких координат нет в крыле B."
	elif room != CHRONO_ROOM and when == CHRONO_TIME:
		line = "%s, %s — пусто. Дверь была не здесь." % [str(ROOM_RU.get(room, room)).capitalize(), when]
	elif room == CHRONO_ROOM:
		line = "Архив верно. В %s там тихо — дверь ещё закрыта или уже нет." % when
	else:
		line = "%s, %s — ничего. Ни места, ни минуты." % [str(ROOM_RU.get(room, room)).capitalize(), when]
	var hint := ""
	if tries >= 3:
		hint = "Место: вторая дверь архива — метка на полу. Минута: когда открыли дверь (алиби)."
	elif tries >= 2:
		hint = "Дешифровка назвала дверь. Алиби — минуту."
	_flags.set_flag("chrono_line", line)
	return {"ok": false, "line": line, "hint": hint}


func chrono_collect(ev: String) -> bool:
	if not _flag("chrono_past") or ev not in CHRONO_EVIDENCE or _flag("chrono_ev_" + ev):
		return false
	_flags.set_flag("chrono_ev_" + ev, true)
	_flags.set_flag("chrono_evidence", chrono_evidence_count())
	campaign_changed.emit()
	return true


func chrono_return() -> void:
	if not _flag("chrono_past"):
		return
	_flags.set_flag("chrono_past", false)
	_flags.set_flag("chrono_returned", true)
	var n := chrono_evidence_count()
	var line := "Назад в смену. Улик из 22:14: %d / 3." % n
	_flags.set_flag("chrono_line", line)
	var bus: Node = Engine.get_main_loop().root.get_node_or_null("/root/GameBus")
	if bus and bus.has_method("announce_radio"):
		bus.call("announce_radio", line)
	campaign_changed.emit()


func finish_chrono(choice: String) -> void:
	if bool(_flags.get_flag("chrono_seen", false)):
		return
	_flags.set_flag("chrono_intervene", choice == "intervene")
	_flags.set_flag("chrono_frame_elliot", choice == "frame")
	_flags.set_flag("chrono_leave", choice == "leave")
	_flags.set_flag("chrono_past", false)
	_flags.set_flag("chrono_returned", true)
	_flags.set_flag("chrono_seen", true)
	var line := "Ты видел момент. Бланк уже другой."
	match choice:
		"intervene":
			line = "Ты внёс прошлое в дело. Хроника дрогнула." if chrono_evidence_count() > 0 else "Ты вмешался вслепую. Хроника дрогнула."
		"frame":
			line = "Кадр зафиксирован. CLS это запомнит."
		"leave":
			line = "Только смотрел. Это тоже след."
	_flags.set_flag("night_summary", line)
	var bus: Node = Engine.get_main_loop().root.get_node_or_null("/root/GameBus")
	if bus and bus.has_method("announce_radio"):
		bus.call("announce_radio", line)
	campaign_changed.emit()


func guide() -> Dictionary:
	if chapter <= 1 and _flag("first_night_card") and not _flag("at_home") and not _flag("chrono_seen"):
		return _chrono_guide()
	if chapter <= 1 and _flag("first_night_card") and not _flag("at_home"):
		return {
			"who": "",
			"spot": "home_door",
			"say": "Уйти домой",
			"do": "Кнопка «Домой» на карточке.",
			"room": "shift",
		}
	if chapter <= 1 and _flag("first_night_card"):
		return {"who": "", "spot": "", "say": "Смена закрыта.", "do": "Ты дома.", "room": ""}
	for row in objectives():
		if str(row.get("state", "")) != "open":
			continue
		return _guide_pack(row)
	return {"who": "", "spot": "", "say": "Сейчас некого ловить.", "do": "Ходи по крылу. J — список дел.", "room": ""}


func _guide_pack(row: Dictionary) -> Dictionary:
	var room := str(row.get("room", ""))
	var title := str(row.get("title", ""))
	var who := ""
	var spot := ""
	match room:
		"interview":
			who = "clara"
		"courtyard":
			who = "owen"
		"gate":
			who = "elliot"
		"canteen":
			who = "mara"
		"shift":
			spot = "terminal"
		"archive":
			spot = "decrypt"
		"copy":
			spot = "copy"
		"lockers":
			spot = "lockers"
		"cls":
			spot = "cls7"
	if title.find("цепоч") >= 0 or title.find("сверк") >= 0:
		spot = "alibi"
		who = ""
	if str(row.get("spot", "")) != "":
		spot = str(row.get("spot", ""))
		if str(row.get("who", "")) == "":
			who = ""
	if str(row.get("who", "")) != "":
		who = str(row.get("who", ""))
	var here := str(_flags.get_flag("player_room", "")) if _flags else ""
	var route := _route_hint(here, room)
	var where := str(row.get("where", ""))
	var why := str(row.get("why", ""))
	var do_line := where + ". " + why
	if route != "" and here != room and here != "":
		do_line = route + " → " + where + ". " + why
	elif here == room and here != "":
		do_line = "Здесь. " + why
	var say := title
	if chapter == 2 and not _flag("morning_mara_talk") and room != "canteen":
		say = "Сначала Мара · столовая"
	return {
		"who": who,
		"spot": spot,
		"say": say,
		"do": do_line,
		"room": room,
	}


func _route_hint(from_id: String, to_id: String) -> String:
	## Short door chain on the 2×5 wing. Empty if already there / unknown.
	const ORDER := ["courtyard","canteen","lift","shift","copy","gate","interview","archive","cls","lockers"]
	var a := ORDER.find(from_id)
	var b := ORDER.find(to_id)
	if a < 0 or b < 0 or a == b:
		return ""
	var ax := a % 5
	var ay := int(a / 5)
	var bx := b % 5
	var by := int(b / 5)
	var parts: PackedStringArray = []
	if ay != by:
		parts.append("вниз" if by > ay else "вверх")
	if ax != bx:
		parts.append("вправо" if bx > ax else "влево")
	var step := a + (1 if b > a else -1)
	var next_id := str(ORDER[step])
	var via := {
		"canteen": "столовую",
		"lift": "лифт",
		"shift": "сменный зал",
		"copy": "копировальную",
		"gate": "проходную",
		"interview": "допросную",
		"archive": "архив",
		"cls": "пост CLS",
		"lockers": "шкафчики",
		"courtyard": "двор",
	}
	return "%s, через %s" % [" · ".join(parts), str(via.get(next_id, next_id))]

func options(station_id:String) -> Dictionary:
	if _station != station_id:
		_confirm = ""
		_notice = ""
	_station = station_id
	return _view(station_id)

func _view(st:String) -> Dictionary:
	if not D.STATIONS.has(st): return _page("Крыло B","Здесь нет рабочего места.")
	if chapter == 1: return _page("I · Окно 22:14","Первичная проверка — на посту CLS-7.")
	if chapter == 4: return _epilogue()
	if chapter == 2: return _middle(st)
	return _hearing(st)

func _first_slip() -> String:
	match str(_n.result):
		"pass_clean": return "Первую ленту приняли без правок. "+("В личном журнале осталась отметка о монтаже. До сверки шкаф опечатан." if _sealed() else "Ваш пропуск ещё открывает шкаф подлинников.")
		"pass_dirty": return "Алиби принято с правкой. Шкаф опечатан; копии выдают люди."
		"pass_system": return "Ваш отчёт оставил Эллиота единственным обвиняемым. Его увели с рабочего места."
	return "Первое дело снято с вашей смены. Шкаф запечатан, но вам оставили право собирать расписки."

func _source(st:String,i:int) -> String:
	if i == 0:
		match st:
			"gate": return "stub"
			"decrypt": return "" if _sealed() else "teeth"
			"interview": return "carbon" if not _flag("clara_hard") else ""
			"canteen": return "carbon" if _sealed() or _flag("clara_hard") else "cup"
			"owen": return "cup"
	else:
		match st:
			"phone": return "call"
			"decrypt": return "" if _sealed() else "ribbon"
			"canteen": return "invoice"
			"elliot": return "" if _n.result == "pass_system" else "click"
			"gate": return "click"
			"owen": return "ribbon" if _sealed() else ""
	return ""

func _people(st:String,i:int) -> String:
	match st:
		"interview":
			if _flag("clara_hard"):
				var line := "Клара натягивает манжету до костяшек. «Только под диктофон». Нажимает запись сама. «В столовой найдёте Мару. Мой голос у вас уже есть»."
				if _n.scars.has("teeth"): line += " Она кивает на ваш пакет: «На копии уже виден шов. Не притворяйтесь, что его не было»."
				return line
			if _flag("silhouette_known"):
				return "Клара смотрит мимо вас, на пустую лампочку. «Второй воротник вы уже записали. Больше я не повторяю»."
			return "Клара закатывает манжету: на запястье синий полумесяц копирки. «Я не разглядела лицо. Лучше посмотрите, на чём мы расписывались»."
		"owen":
			if _flag("missed_owen"):
				return "Оуэн уже на посту. Кружка сухо стоит на подоконнике. «Перерыв кончился. Листок мог бы забрать, пока я курил. Теперь только через Лид»."
			if _flag("phoned_elliot"): return "Оуэн сдаёт связку ключей по одному. «Пока ты говорил с Вейном, моим ключом отметили пост. Теперь спрашивают меня». На крючке он оставил дубликат ленты."
			if str(_n.result) == "pass_dirty":
				return "Оуэн не смотрит на кружку. «Твоя вставка в квитанции. Я её видел раньше, чем ты успел спрятать»."
			return "Оуэн ставит кружку точно в сухой круг. «Листок можно забрать. Ключ — нет. Я однажды уже подписался за чужую руку»."
		"elliot":
			if _n.result == "pass_system": return "На верстаке осталась отвёртка, обмотанная пластырем. Наряд Вейна перенесли к проходной вместе с описью изъятого."
			if _flag("missed_elliot"):
				return "Эллиот ушёл с окна выдачи. На стекле жирный отпечаток двух щелчков ногтем. Показание теперь только из наряда на столе."
			if _flag("phoned_elliot"): return "Эллиот узнаёт ваш голос раньше, чем оборачивается. «Тот щёлк справа, помнишь? Это возврат, не второй вход». Он позволяет самому нажать реле."
			return "Эллиот щёлкает реле костяшкой. Слышно два удара. «Если в табеле запишут двух техников, зарплату тоже дважды дадут?» Он не улыбается."
		"phone":
			if _flag("phoned_elliot"):
				return "Рут уже отметила ваш номер красным. «Повторный вызов на ту же линию пойдёт в утренний отчёт без вас»."
			return "У телефонистки Рут карандаш на резинке, как ключ от раздевалки. При разговоре она не смотрит в журнал. Номера помнит; слова сверяет."
		"decrypt":
			if _sealed():
				return D.GATE_COPY
			if _pending_scar() != "":
				return "На столе лежит копия без метки шва. Архивистка ждёт: «Пока не поставите match, cut или dirty — в комиссию это не пойдёт»."
			return "Архивистка вынимает бумагу не пальцами, а краешком чистого конверта."
		"canteen":
			if _flag("missed_mara") and not _n.papers[i].has("teeth") and not _n.papers[i].has("carbon"):
				return "Мары нет у окна. На стойке остывший чай и записка: «Вернусь после раздачи. Копии без меня не даю»."
			if _flag("morning_mara_talk"):
				return "Мара больше не прячет взгляд. «Я просто подписала строку. Мне сказали, это бумага». И тише: «Я не открывала дверь. Я её оставила. Сказали — Лид»."
			if _sealed():
				return "Мара стоит боком к опечатанной двери архива. «Сюда теперь ходят за копией, не за чаем». Копирку она держит между двумя меню, как щит."
			if _n.papers[i].has("teeth"):
				var scar := str(_n.scars.get("teeth",""))
				if scar == "dirty":
					return "Мара видит вашу метку dirty. «Это уже не мой скол. Это ваш»."
				return "Мара уже знает, зачем вы здесь: глядит на вмятину на своём пальце, будто примеряет чужой зуб щипцов."
			if _flag("clara_hard"):
				return "Мара не спрашивает про Клару. «Если человека загнали под диктофон, я всё равно варю чай. Только кружку не путаю»."
			if chapter >= 2:
				return "Мара переливает чай и не смотрит на дверь архива. «Если про бланк — спрашивай. Про дверь в 22:14 я тоже скажу. Мне стыдно»."
			return "Мара переливает чай из блюдца обратно: кружку надо вернуть. Копирку она держит отдельно от талонов, между двумя меню."
		"courtyard":
			if _sealed():
				return "В луже отражается жёлтая лента у лифта. Дежурный курит так, чтобы дым не шёл в сторону опечатанного крыла."
			if _flag("missed_owen"):
				return "Сухой круг от кружки уже размыт дождём. Оуэн ушёл. В луже — только табель."
			return D.COURT[i]
		"gate":
			if _flag("dirty_export"):
				return "Дежурный постукивает по вашей квитанции. «На обороте вставка. Синяя полоса всё равно ставится — но утром спросят»."
			return "Дежурный прижимает корешок степлером без скоб. Синяя полоса означает приём вещи, не проход человека."
		"terminal":
			if _flag("dirty_export") and not _n.scars.has("receipt"):
				return "На столе аналитика — ваша же квитанция с монтажной вставкой. Пока не сверите шов (match/cut/dirty), слушание опрёт её против вас."
			if str(_n.findings[0]) == "ok":
				return "Первая папка закрыта зелёной скрепкой. Вторая ждёт справа, тяжелее."
			if str(_n.findings[0]) == "wrong":
				return "На первой папке красная скрепка «спорно». Комиссия уже видела ярлык."
	return ""

func _pending_scar() -> String:
	var i := int(_n.stage)
	for k in ["teeth","ribbon","stub","carbon","receipt"]:
		if k == "receipt":
			if _flag("dirty_export") and not _n.scars.has("receipt"):
				return "receipt"
			continue
		if _n.papers[i].has(k) and not _n.scars.has(k):
			return str(k)
	return ""

func _scar_actions(prefix:String) -> Array:
	var key := _pending_scar()
	var a := []
	if key == "":
		return a
	a.append(_o(prefix+"scar:"+key+":match","Сверка · match — края совпали"))
	a.append(_o(prefix+"scar:"+key+":cut","Сверка · cut — виден разрез"))
	a.append(_o(prefix+"scar:"+key+":dirty","Сверка · dirty — монтажная вставка"))
	return a

func _window_allows(paper:String) -> bool:
	match paper:
		"cup":
			if _flag("missed_owen"): return false
			return _flag("window_owen")
		"teeth","carbon","invoice":
			if paper == "teeth" and _flag("missed_mara") and not _flag("window_mara"): return false
			if paper in ["carbon","invoice"] and _flag("missed_mara") and not _n.papers[int(_n.stage)].has(paper):
				# Still allow if window open; block only when missed and window shut.
				if not _flag("window_mara"): return false
			return true
		"click":
			if _flag("missed_elliot"): return false
			return _flag("window_elliot")
	return true

func _list_papers(i:int) -> String:
	var labels := PackedStringArray()
	for k in _n.papers[i]:
		if D.DOSSIERS[i].papers.has(k): labels.append(D.DOSSIERS[i].papers[k][0])
	return ", ".join(labels) if not labels.is_empty() else "пока ничего"

func _middle(st:String) -> Dictionary:
	var i := int(_n.stage)
	var d:Dictionary = D.DOSSIERS[i]
	var prefix := "m%d:" % i
	var a := []
	var meter := "\n\nЗапросов до сдачи: %d. В папке: %s." % [int(_n.ticks),_list_papers(i)]
	if st == "terminal":
		var prior := _first_slip() if i == 0 else str(D.DOSSIERS[0][_n.findings[0]])
		for k in _n.papers[i]:
			a.append(_o(prefix+"read:"+str(k),"Перечитать: "+str(d.papers[k][0])))
		var sheet := "\n\n"+str(d.papers[_confirm.get_slice(":",1)][1]) if _confirm.begins_with("read:") else ""
		var scar_note := ""
		if not _n.scars.is_empty():
			scar_note = "\n\nМетки швов: "+str(_n.scars)
		return _page(d.title,prior+"\n\n"+d.brief+meter+sheet+scar_note,a)
	if st == "alibi":
		var lines := PackedStringArray()
		for row in 3:
			var p := int(_n.picks[i][row])
			lines.append("%s — %s" % [d.question[row],d.picks[row][p] if p >= 0 else "не указано"])
		if _confirm.begins_with("row:"):
			var row := int(_confirm.get_slice(":",1))
			for j in 3: a.append(_o(prefix+"pick:%d:%d"%[row,j],d.picks[row][j]))
			return _page(d.question[row],"\n".join(lines)+meter,a)
		for row in 3: a.append(_o(prefix+"row:%d"%row,d.question[row]))
		return _page("Стол сверки · "+str(d.title),"\n".join(lines)+"\n\nМенять до подачи можно бесплатно."+meter,a)
	if st == "cls7":
		var full:bool = not _n.picks[i].has(-1)
		if _confirm in ["file","file_honest","file_fast","open"]:
			a.append(_o(prefix+"stamp:"+_confirm,"Подписать без возможности исправления"))
			a.append(_o(prefix+"cancel","Вернуться к материалам"))
		else:
			if full:
				a.append(_o(prefix+"file_honest","Честная цепочка · Мара, талон, срез"))
				a.append(_o(prefix+"file_fast","Быстрая против Лид · вырезать звено · 97%"))
			a.append(_o(prefix+"open","Оставить разрыв · Эллиот под подозрением"))
		var summary := PackedStringArray()
		for row in 3:
			var k := int(_n.picks[i][row])
			summary.append(d.picks[row][k] if k >= 0 else "не указано")
		var chain_help := "\n\nТри пути. Честная — медленно. Быстрая — машина примет чужой срез. Разрыв — честно, но Эллиот остаётся в графе."
		var ai := _cls_ai_brief()
		if ai != "":
			chain_help += "\n\n"+ai
		return _page("Акт передачи · "+str(d.title)," → ".join(summary)+chain_help+meter,a)
	if st == "copy":
		var pending := _pending_scar()
		var body_copy := "Лампа копира холодная. Копия без метки шва в комиссию не идёт."
		if pending == "":
			body_copy = "На валу пусто. Все лежащие копии уже помечены.\n\n"+_scar_ledger()
		else:
			body_copy = "На валу копия «%s». Поставьте шов так, как он лежит на ленте." % pending
			a.append_array(_scar_actions(prefix))
		return _page("Копировальная", body_copy+meter, a)
	if st == "lockers":
		return _locker_page()
	var source := _source(st,i)
	var body := _people(st,i)
	if source != "":
		var paper:Array = d.papers[source]
		if _n.papers[i].has(source):
			body += "\n\n"+str(paper[1])
			if _n.scars.has(source):
				body += "\nШов копии: "+str(_n.scars[source])+"."
		elif int(_n.ticks) > 0:
			if _window_allows(source):
				a.append(_o(prefix+"take:"+source,"Приобщить: %s · 1 запрос"%paper[0]))
			else:
				body += "\n\nОкно смены закрыто: «%s» сейчас не выдают. Состав папки изменится." % paper[0]
		else:
			body += "\n\nОкно запросов закрыто. Стол сверки и пост CLS работают без оплаты."
	elif st == "decrypt" and _sealed():
		body += "\n\nОбратитесь в столовую." if i == 0 else "\n\nОуэн хранит дубликат ленты."
	if st == "canteen":
		# Free talk — no tick cost. Does not alter dossier math.
		if _flag("chrono_seen") and not _n.get("mara_note",""):
			body += "\n\nМара смотрит на твои часы. «Ты снова смотрел туда, куда нельзя»."
		if not _n.get("mara_note",""):
			if _flag("window_mara") or not _flag("missed_mara"):
				if chapter >= 2:
					a.append(_o(prefix+"note:shame","Спросить про дверь в 22:14"))
					a.append(_o(prefix+"note:ticket","Показать талон Оуэна"))
					a.append(_o(prefix+"note:cut","Спросить про сорок секунд"))
				a.append(_o(prefix+"note:window","Спросить про окно приёма"))
				a.append(_o(prefix+"note:tea","Спросить про кружку Оуэна"))
				if _sealed() or i == 0:
					a.append(_o(prefix+"note:copy","Спросить про служебную копию"))
				if _sealed():
					a.append(_o(prefix+"note:seal","Спросить про опечатывание"))
			else:
				body += "\n\nМара пропустила ваше окно. Записки с окна больше нет — только остывший чай."
		elif D.MARA_NOTES.has(str(_n.mara_note)):
			body += "\n\n"+str(D.MARA_NOTES[_n.mara_note])
	return _page(D.STATIONS[st]+" · "+str(d.title),body+meter,a)

func _locker_page() -> Dictionary:
	if _flag("missed_owen"):
		return _page("Шкафчики","Крючок Оуэна пуст. Листок уже не выдают.",[])
	if _flag("locker_taken") or _n.papers[0].has("cup"):
		var residue := "Внутри кружка и пустой крючок."
		match str(_n.result):
			"pass_system": residue = "Шкаф Эллиота опечатан. На соседнем крючке тележка с изъятым."
			"pass_dirty": residue = "На дверце жёлтая бирка: «вставка»."
			"pass_clean": residue = "В шкафчике Эллиота осталась чужая кружка."
		return _page("Шкафчики", residue+"\n\nТалон уже в папке.",[])
	return _page("Шкафчики","Запасной талон на крючке Оуэна. Окно перерыва ещё не сорвано.",[_o("locker:take","Забрать талон")])

func _supported(i:int) -> bool:
	for group in D.DOSSIERS[i].requires:
		var found := false
		for k in group:
			if _n.papers[i].has(k): found = true
		if not found: return false
	for r in 3:
		if int(_n.picks[i][r]) != D.DOSSIERS[i].key[r]: return false
	return true

func _actual() -> String:
	if _n.result == "fail": return "withdraw"
	if _n.result == "pass_system": return "accuse"
	if _n.result == "pass_dirty" or _flag("dirty_export"): return "amend"
	return "audit"

const ANSWERS := [
	{"audit":"Я удостоверил алиби без собственной правки.","amend":"Через мой стол прошла правка. Это моя ответственность.","accuse":"Моя подпись поддержала обвинение.","withdraw":"Первую ленту не приняли. Я не удостоверял вывод."},
	{"order":"Я утверждаю: правка сделана по распоряжению Лид.","transfer":"Могу подтвердить только путь копии.","limit":"У меня нет оснований назвать исполнителя."}
]
const EXHIBITS := [
	{"receipt":"Квитанция первого вердикта","roster":"Табель присутствия аналитика"},
	{"find2":"Заключение по заявке С-4","find1":"Заключение по передаче кассеты","limits":"Опись пределов проверки"}
]
const COUNTER := [
	{"initials":"Считать обе подписи автографами аналитика.","original":"Отличить регистрационную отметку от моей подписи.","void":"Объявить обе подписи недействительными."},
	{"heard":"Сослаться на слышимость разговора из коридора.","scope":"Ограничить показание тем, что источник мог проверить.","infer":"Приписать свидетелю вывод комиссии."}
]
const COUNSEL := [
	"Секретарь накладывает прозрачный лист на квитанцию. «В левом поле ваши инициалы, в правом те же. Значит, вы дважды подтвердили содержание?» Слева буквы состоят из точек принтера и впечатаны до заполнения; справа грифель режет уже заполненную строку.",
	"Председатель придвигает микрофон. «Если в пакете есть имя Лид, запишем, что ваш источник лично видел, как она резала ленту?» На лицевой стороне — люди, принявшие пакет; на обороте — документ, по которому установлен автор распоряжения. Графы очевидца правки нет."
]

func _available_witnesses() -> Dictionary:
	var w := {"mara":"Мара / за окно приёма"}
	if not _flag("clara_hard"): w["clara"]="Клара / за дежурный экземпляр"
	if _n.result != "pass_system" and (_flag("phoned_elliot") or int(_flags.flags.get("elliot_trust",0)) > 0): w["elliot"]="Эллиот / за наряд реле"
	if _flag("tipped_owen") or _flags.flags.get("owen_view") == "soft": w["owen"]="Оуэн / за копию записи"
	return w

func _scar_of(paper:String) -> String:
	return str(_n.scars.get(paper,""))

func _paper_filed(paper:String) -> bool:
	return _n.papers[0].has(paper) or _n.papers[1].has(paper) or _n.scars.has(paper)

func _ruling_from_scar(base:String, paper:String) -> String:
	# Physical copy scar can only worsen a clean argument. No copy filed → no scar gate.
	if not _paper_filed(paper) and paper != "receipt":
		return base
	var scar := _scar_of(paper)
	if base == "disputed":
		return "disputed"
	if scar == "" or scar == "dirty":
		return "disputed"
	if scar == "cut":
		return "limited"
	return base

func _ruling(c:int) -> String:
	var ans:String = _n.answers[c]
	var exhibit:String = _n.exhibits[c]
	if _n.objections[c] != ["original","scope"][c]: return "disputed"
	if c == 0:
		if ans != _actual() or exhibit != "receipt":
			return "disputed"
		if _flag("dirty_export"):
			return _ruling_from_scar("upheld","receipt")
		return "upheld"
	match ans:
		"order":
			if exhibit == "find2" and _n.findings[1] == "ok":
				return _ruling_from_scar("upheld","ribbon")
		"transfer":
			if exhibit == "find1" and _n.findings[0] == "ok":
				return _ruling_from_scar("upheld","teeth")
		"limit":
			if exhibit == "limits":
				return "limited"
	return "disputed"

func _deposition() -> String:
	match str(_n.witness):
		"elliot": return "Эллиот кладёт наряд на ладонь председателя: «Я расписался за реле. Копии видеть не мог». О механизме передачи он не свидетельствует."
		"owen": return "Оуэн сдаёт ключи прямо в стакан для карандашей. «У меня была копия ленты С-4. За ключ распишусь. За начальницу — нет»."
		"clara": return "Клара отгибает манжету, чтобы та не шуршала на записи. «Серую кассету приняли при мне. Лица за стеклом я не видела»."
		"mara": return "Мара приносит собственные щипцы: «Нажмите слабее. Всё равно остаётся скол». Председатель сам опечатывает пробный конверт."
	return "Пока никто не дал согласия выступить."

func _hearing(st:String) -> Dictionary:
	var c := int(_n.count)
	var pre := "h%d:"%c
	var a := []
	var ans:String = _n.answers[c]
	var ex:String = _n.exhibits[c]
	if _n.rulings[1] != "":
		if st == "cls7" or st == "terminal":
			var endings := ["recuse","ratify"]
			if _n.rulings[0] == "upheld" and _n.rulings[1] == "upheld": endings.push_front("appeal")
			if _n.witness != "": endings.push_front("protect")
			if "appeal" in endings and ans == "order" and _n.findings[0] == "ok" and _n.witness in ["owen","elliot"]: endings.push_front("expose")
			if _confirm.begins_with("end:"):
				a.append(_o("seal:"+_confirm,"Подписать окончательное решение"))
				a.append(_o(pre+"cancel","Отложить подпись"))
				return _page("На подпись",D.ENDINGS[_confirm.get_slice(":",1)][0]+"\n\nПосле подписи дело уйдёт из крыла.",a)
			var captions := {"expose":"Передать оба дела внешнему ревизору","protect":"Запечатать имя свидетеля","appeal":"Ходатайствовать о пересмотре","recuse":"Отвести себя от проверки","ratify":"Подтвердить действующий протокол"}
			for k in endings: a.append(_o("end:"+k,captions[k]))
			return _page("04:52 · Решение комиссии",_ruling_text(1)+"\n\n"+_deposition()+"\n\nДля пересмотра нужны два подтверждённых показания. Для внешней проверки — ещё обе доказанные цепочки и свидетель по наряду или ленте С-4.",a)
		return _page(D.STATIONS[st],"Протокол запечатан. Итоговое решение ждёт на посту CLS и за столом аналитика.")
	match st:
		"terminal":
			return _page(D.HEADS[c],D.HEAR_BRIEFS[c]+"\n\nПорядок: допросная → стол сверки → CLS. Документы для проверки лежат на проходной и в архиве.")
		"interview":
			for k in ANSWERS[c]:
				if k != ans: a.append(_o(pre+"say:"+k,ANSWERS[c][k]))
			return _page(D.HEADS[c],D.HEAR_BRIEFS[c]+"\n\nПод диктофон: "+str(ANSWERS[c].get(ans,"пока ничего.")),a)
		"alibi":
			for k in EXHIBITS[c]:
				if k != ex: a.append(_o(pre+"cite:"+k,EXHIBITS[c][k]))
			return _page("Приложение к показаниям","Под запись: "+str(ANSWERS[c].get(ans,"не заявлено"))+"\nПриобщено: "+str(EXHIBITS[c].get(ex,"ничего"))+"\n\nКвитанция отвечает за подпись, табель — только за присутствие. Заключение о подмене носителя не доказывает распоряжения начальницы.",a)
		"gate":
			var annotation := "\n\nВ журнале стола есть отметка о вашей монтажной правке. Квитанция и журнал отвечают на разные вопросы." if _flag("dirty_export") else ""
			return _page("Квитанция № B-17",str(D.RECEIPTS[_n.result])+annotation)
		"decrypt":
			var outcome := PackedStringArray()
			for i in 2: outcome.append(D.DOSSIERS[i][_n.findings[i]])
			return _page("Подшитые заключения","\n\n".join(outcome)+"\n\nПапка проходит по описи целиком. Отсутствие доказательств нельзя заменить подписью под описью.")
		"copy":
			return _page("Копировальная","Вал пуст: слушание читает уже поставленные швы.\n\n"+_scar_ledger())
		"lockers":
			return _locker_page()
		"phone","owen","elliot","canteen","courtyard":
			if c == 1 and _n.witness == "":
				var w := _available_witnesses()
				var direct := {"owen":"owen","elliot":"elliot","canteen":"mara"}
				for k in w:
					if st == "phone" or direct.get(st,"") == k: a.append(_o(pre+"call:"+k,"Вызвать: "+str(w[k])))
			return _page("Место для свидетеля",_deposition()+"\n\n"+("Комиссия оставляет место одному человеку. Вызов окончательный, отказ от вызова допустим." if c==1 else "Имена вызывают во второй части слушания."),a)
		"cls7":
			if ans != "" and ex != "":
				if _n.objections[c] == "" or _confirm == "counter":
					for k in COUNTER[c]:
						a.append(_o(pre+"object:"+k,COUNTER[c][k]))
					return _page("Встречный вопрос",COUNSEL[c],a)
				elif _confirm == "swear":
					a.append(_o(pre+"sign","Утвердить показание"))
					a.append(_o(pre+"cancel","Снять с подписи"))
				else:
					a.append(_o(pre+"swear","Зачитать перед подписью"))
					a.append(_o(pre+"counter","Исправить ответ на встречный вопрос"))
			var prior := (_ruling_text(0)+"\n\n") if c == 1 else ""
			return _page(D.HEADS[c],prior+"Слова: "+str(ANSWERS[c].get(ans,"дайте показание в допросной"))+"\nОпора: "+str(EXHIBITS[c].get(ex,"выберите приложение на столе сверки"))+"\nВозражение: "+str(COUNTER[c].get(_n.objections[c],"не заслушано"))+"\n\nПосле подписи исправления не принимаются.",a)
	return _page(D.STATIONS[st],D.HEAR_BRIEFS[c])

func _ruling_text(c:int) -> String:
	match str(_n.rulings[c]):
		"limited": return "Оговорка принята. Вы не приписали документам лишнего; комиссии нечего предъявить Лид от вашего имени."
		"upheld": return "Секретарь: «Приложение подтверждает сказанное». Ваш ответ оставлен в протоколе без оговорок."
	return "Секретарь: «Утверждение и приложение не сходятся». Оба листа остаются в деле, но вывод не принят."

func _scar_ledger() -> String:
	if _n.scars.is_empty():
		return "Лента сверки пуста: ни одного шва на копиях не отмечено."
	var lines := PackedStringArray()
	for k in _n.scars:
		lines.append("%s → %s" % [k, str(_n.scars[k])])
	return "Итоговая лента швов:\n"+("\n".join(lines))

func _epilogue() -> Dictionary:
	var e:Array = D.ENDINGS[_n.ending]
	var coda := "Клара забирает кассету своего допроса под расписку." if _flag("clara_hard") else "Клара сама выключает диктофон и впервые оставляет манжету как есть."
	if _flag("phoned_elliot"): coda += " Оуэн дожидается у телефона: на его вызов утром тоже придётся ответить."
	if _flag("missed_owen"): coda += " Кружку с подоконника утром снимает уже портье."
	if _flag("missed_elliot"): coda += " Наряд реле лежит без живого комментария Эллиота."
	if _confirm == "restart":
		return _page("Новая смена?","Текущее прохождение будет заменено: улики, подписи и итог. Начать с первого дела?",[_o("new:yes","Да, начать с первого дела"),_o("new:no","Нет, оставить это дело")])
	return _page("Рассвет · "+str(e[0]),str(e[1])+"\n\n"+str(D.AFTER[_n.result])+"\n\n"+_scar_ledger()+"\n\n"+coda+"\n\n"+D.CREDITS,[_o("new:ask","Начать другое прохождение…")])

func choose(id:String) -> bool:
	# Stale callbacks, double clicks and forged actions cannot spend a request.
	var allowed := false
	for o in _view(_station).options:
		if o.id == id: allowed = true
	if not allowed: return false
	var previous := _snapshot()
	_notice = ""
	var parts := id.split(":")
	match parts[0]:
		"m0","m1":
			var i := int(_n.stage)
			match parts[1]:
				"read": _confirm = "read:"+parts[2]
				"take":
					_n.papers[i][parts[2]] = true
					_n.ticks = int(_n.ticks)-1
					_notice = "Копия в папке. Шов ставят в копировальной: match / cut / dirty."
				"scar":
					if parts.size() >= 4 and parts[3] in ["match","cut","dirty"]:
						_n.scars[parts[2]] = parts[3]
						_notice = "Шов «%s» записан как %s." % [parts[2], parts[3]]
						_confirm = ""
						if parts[3] == "dirty":
							_flags.set_flag("copy_alarm", true)
				"row": _confirm = "row:"+parts[2]
				"pick":
					_n.picks[i][int(parts[2])] = int(parts[3])
					_confirm = ""
				"file","file_honest","file_fast","open": _confirm = parts[1]
				"cancel": _confirm = ""
				"note":
					if D.MARA_NOTES.has(parts[2]):
						_n.mara_note = parts[2]
						if parts[2] in ["shame","ticket","cut"]:
							_flags.set_flag("morning_mara_talk", true)
				"stamp":
					var mode := parts[2]
					_flags.set_flag("cls_chain_choice", mode)
					var finding := "open" if mode == "open" else ("ok" if _supported(i) else "wrong")
					if mode == "file_fast":
						finding = "ok"
						_flags.set_flag("dirty_export", true)
						_flags.add_int("profile_flag", 1, 0, 3)
					elif mode in ["file", "file_honest"]:
						var chrono_help := bool(_flags.get_flag("chrono_intervene", false)) and chrono_evidence_count() > 0
						finding = "ok" if (_supported(i) or bool(_flags.get_flag("morning_mara_talk", false)) or chrono_help) else "wrong"
					_n.findings[i] = finding
					_notice = D.DOSSIERS[i][finding]+"\nСледующую папку положили на стол аналитика."
					if mode == "file_fast":
						_notice = "Это сказала машина. Это написал ты.\n\n"+_notice
						var bus_fast: Node = Engine.get_main_loop().root.get_node_or_null("/root/GameBus")
						if bus_fast and bus_fast.has_method("announce_radio"):
							bus_fast.call("announce_radio", "Это сказала машина. Это написал ты.")
					elif bool(_flags.get_flag("chrono_seen", false)):
						_notice = _cls_ai_brief() + "\n\n" + _notice
					_confirm = ""
					_flags.set_flag("wing_residue", str(_flags.get_flag("wing_residue",""))+";f%d:%s"%[i,finding])
					if i == 0:
						_n.stage = 1
						_n.ticks = 3
					else: chapter = 3
		"h0","h1":
			var c := int(_n.count)
			match parts[1]:
				"counter": _confirm = "counter"
				"object":
					_n.objections[c] = parts[2]
					_confirm = ""
				"say": _n.answers[c] = parts[2]
				"cite": _n.exhibits[c] = parts[2]
				"call": _n.witness = parts[2]
				"swear": _confirm = "swear"
				"cancel": _confirm = ""
				"sign":
					_n.rulings[c] = _ruling(c)
					_n.count = 1
					_confirm = ""
		"locker":
			if parts.size() > 1 and parts[1] == "take" and not _flag("locker_taken") and not _flag("missed_owen") and not _n.papers[0].has("cup"):
				_n.papers[0]["cup"] = true
				_flags.set_flag("locker_taken", true)
				_notice = "Талон с крючка лёг в папку. Крючок пуст."
		"end": _confirm = id
		"seal":
			_n.ending = parts[2]
			chapter = 4
			_confirm = ""
			var bus := get_node_or_null("/root/GameBus")
			if bus:
				bus.announce_radio("Решение комиссии: %s." % str(D.ENDINGS[_n.ending][0]))
		"new":
			if parts[1] == "yes":
				_busy = true
				chapter = 1
				player_pos = Vector2.INF
				_restore_flags({})
				_case.call("reset_slice")
				_n = _fresh()
				_busy = false
			_confirm = "restart" if parts[1] == "ask" else ""
	return _commit(previous)
