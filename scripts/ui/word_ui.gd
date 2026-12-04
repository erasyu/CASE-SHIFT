extends RefCounted
## First-night tasks: one word, one minigame.

const VictimLineup := preload("res://scripts/ui/minigames/victim_lineup.gd")
const WitnessRecord := preload("res://scripts/ui/minigames/witness_record.gd")
const DecryptWires := preload("res://scripts/ui/minigames/decrypt_wires.gd")
const AlibiSlots := preload("res://scripts/ui/minigames/alibi_slots.gd")

static func talk(page: Node) -> void:
	var step := _step()
	var id := str(step.get("id", "victim"))
	var station := str(page.get("station"))
	if station == "terminal" and str(FlagStore.get_flag("victim_pick", "")) != "":
		_named(page, step)
	elif station == "interview" and bool(FlagStore.get_flag("witness_recorded", false)):
		_noted(page, step)
	elif id == "victim" and station == "terminal":
		_victim(page, step)
	elif id == "witness" and station == "interview":
		_witness(page, step)
	else:
		_early(page, step)


static func decrypt(page: Node) -> void:
	var step := _step()
	if bool(FlagStore.get_flag("decrypt_solved", false)) and str(step.get("id", "")) != "decrypt":
		page.reset()
		page.text_line("ДЕШИФРОВКА", 14, page.JADE)
		page.text_line("Вторую дверь архива в 22:14 открыл не Эллиот.", 22, page.AMBER)
		page.text_line(str(step.get("verb", "")), 20, page.PAPER)
		return
	if str(step.get("id", "")) != "decrypt":
		_early(page, step)
		return
	_cipher(page)


static func alibi(page: Node) -> void:
	var step := _step()
	var id := str(step.get("id", ""))
	if id not in ["alibi", "result", "done"]:
		_early(page, step)
		return
	_clock(page, id == "alibi")


static func closed_post(page: Node) -> void:
	var step := _step()
	if str(step.get("id", "")) == "result":
		page.reset()
		page.text_line("ОТВЕТ", 14, page.JADE)
		page.text_line("Четыре строки уже на экране.", 22, page.PAPER)
		page.text_line("Кнопка внизу закрывает смену.", 18, page.JADE)
		return
	_early(page, step)


const PAST := {
	"door": ["22:14 · вторая дверь", "Мара выходит из архива. Дверь не захлопывает — оставляет на щеколде.", "Не открыла. Оставила."],
	"ticket": ["22:14 · пол у стеллажа", "Служебный талон Оуэна Пайка. Тот самый, по которому в 22:17 войдёт Эллиот.", "Чужой талон уже здесь."],
	"log": ["22:14 · журнал архива", "Графа «вход» пуста. Подписи Эллиота нет. Его здесь ещё нет.", "Журнал молчит про Эллиота."],
}


static func chrono(page: Node) -> void:
	## Stations: chrono_mark (floor plate) and past_door / past_ticket / past_log.
	page.reset()
	var station := str(page.get("station"))
	var camp: Node = Engine.get_main_loop().root.get_node_or_null("/root/NightCampaign")
	if station.begins_with("past_"):
		_past(page, camp, station.trim_prefix("past_"))
		return
	var mark := "45 · 22 · 111"
	if camp:
		mark = str(camp.call("room_mark", "archive"))
	page.text_line("МЕТКА МЕСТА · АРХИВ B-06", 14, page.JADE)
	page.text_line(mark, 40, page.AMBER)
	if bool(FlagStore.get_flag("chrono_seen", false)):
		page.text_line("Момент уже в бланке. Можно домой.", 18, page.PAPER)
		return
	if not bool(FlagStore.get_flag("first_night_card", false)):
		page.text_line("Краской по бетону. Зачем аналитику координаты — пока не ясно.", 18, page.PAPER)
		return
	page.text_line("Место есть. Минута — из алиби. Часы — T.", 18, page.PAPER)
	var b := Button.new()
	b.name = "OpenWatch"
	b.text = "Открыть часы · T"
	b.custom_minimum_size = Vector2(0, 48)
	b.add_theme_font_size_override("font_size", 18)
	b.pressed.connect(func() -> void:
		GameBus.close_station(station)
		GameBus.chrono_dial_requested.emit())
	page.content.add_child(b)


static func _past(page: Node, camp: Node, ev: String) -> void:
	var spec: Array = PAST.get(ev, ["22:14", "Пусто.", ""])
	var station := str(page.get("station"))
	page.text_line(str(spec[0]).to_upper(), 14, page.JADE)
	page.text_line(str(spec[1]), 22, page.AMBER)
	if bool(FlagStore.get_flag("chrono_ev_" + ev, false)):
		page.text_line("Уже в памяти.", 18, page.JADE)
		return
	if not bool(FlagStore.get_flag("chrono_past", false)):
		page.text_line("Здесь только пыль настоящего.", 18, page.PAPER)
		return
	var b := Button.new()
	b.name = "Remember"
	b.text = "Запомнить"
	b.custom_minimum_size = Vector2(0, 48)
	b.add_theme_font_size_override("font_size", 18)
	b.pressed.connect(func() -> void:
		if camp and camp.has_method("chrono_collect"):
			camp.call("chrono_collect", ev)
		_toast(true, str(spec[2]))
		GameBus.close_station(station))
	page.content.add_child(b)


static func _step() -> Dictionary:
	var camp: Node = Engine.get_main_loop().root.get_node_or_null("/root/NightCampaign")
	if camp and camp.has_method("word_progress"):
		return camp.word_progress()
	return {"id": "victim", "badge": "ЖЕРТВА", "n": "1 / 4", "verb": "Назови, кто жертва"}


static func _early(page: Node, step: Dictionary) -> void:
	page.reset()
	page.text_line("%s   %s" % [step.get("badge", ""), step.get("n", "")], 14, page.JADE)
	page.text_line(str(step.get("verb", "К кольцу")), 28, page.AMBER)


static func _toast(ok: bool, line: String) -> void:
	FlagStore.set_flag("word_toast", "%s|%s|%d" % ["ВЕРНО" if ok else "ЗАПИСАНО", line, Time.get_ticks_msec()])


static func _named(page: Node, step: Dictionary) -> void:
	page.reset()
	var names := {"elliot": "Эллиот", "mara": "Мара", "nobody": "Никто", "clara": "Клара", "owen": "Оуэн"}
	var who := str(names.get(str(FlagStore.get_flag("victim_pick", "")), "—"))
	page.text_line("Жертва: %s" % who, 28, page.AMBER)
	page.text_line(str(step.get("verb", "")), 20, page.PAPER)


static func _noted(page: Node, step: Dictionary) -> void:
	page.reset()
	page.text_line("Свидетель · 22:17", 26, page.AMBER)
	page.text_line(str(step.get("verb", "")), 22, page.JADE)


static func _victim(page: Node, step: Dictionary) -> void:
	page.reset()
	page.text_line("%s   %s" % [step.badge, step.n], 14, page.JADE)
	page.text_line(str(step.verb), 20, page.AMBER)
	var game: Node = VictimLineup.new()
	page.content.add_child(game)
	game.solved.connect(func(who: String):
		if str(FlagStore.get_flag("victim_pick", "")) != "":
			return
		FlagStore.set_flag("victim_pick", who)
		if who == "elliot":
			_toast(true, "Эллиот. Не виноват — просто удобный. Записала.")
		else:
			_toast(false, "Записала. Завтра спросят, зачем ты усложнил.")
		page.persist()
		page.render())


static func _witness(page: Node, step: Dictionary) -> void:
	page.reset()
	page.text_line("%s   %s" % [step.badge, step.n], 14, page.JADE)
	page.text_line(str(step.verb), 20, page.AMBER)
	var game: Node = WitnessRecord.new()
	page.content.add_child(game)
	var again := bool(FlagStore.get_flag("witness_reasked", false))
	if again:
		game.set_line("У двери в 22:17. Дверь к тому моменту уже открыли.")
	game.reasked.connect(func():
		FlagStore.set_flag("witness_reasked", true)
		page.persist()
		page.render())
	game.solved.connect(func():
		if bool(FlagStore.get_flag("witness_recorded", false)):
			return
		FlagStore.set_flag("witness_recorded", true)
		_toast(true, "Клара помнит минуту. Я — что архив не спит.")
		page.persist()
		page.render())


static func _cipher(page: Node) -> void:
	page.reset()
	var step := _step()
	page.text_line("%s   %s" % [step.badge, step.n], 14, page.JADE)
	page.text_line(str(step.verb), 20, page.AMBER)
	if bool(FlagStore.get_flag("decrypt_solved", false)):
		page.text_line("Вторую дверь архива в 22:14 открыл не Эллиот.", 22, page.AMBER)
		return
	var game: Node = DecryptWires.new()
	page.content.add_child(game)
	game.failed.connect(func(hint: String): page.message(hint))
	game.solved.connect(func():
		if bool(FlagStore.get_flag("decrypt_solved", false)):
			return
		FlagStore.set_flag("decrypt_solved", true)
		_toast(true, "Вторую дверь архива в 22:14 открыл не Эллиот.")
		page.persist()
		page.render())


static func _clock(page: Node, can_edit: bool) -> void:
	page.reset()
	var step := _step()
	page.text_line("%s   %s" % [step.badge, step.n], 14, page.JADE)
	if bool(FlagStore.get_flag("alibi_ok", false)):
		page.text_line("Дверь открыли раньше, чем он пришёл.", 22, page.AMBER)
		page.text_line("Клара — 22:17. Записка — 22:14.", 18, page.PAPER)
		if not bool(FlagStore.get_flag("result_ready", false)):
			var read := Button.new()
			read.text = "Прочитать ответ"
			read.custom_minimum_size = Vector2(0, 48)
			read.add_theme_font_size_override("font_size", 18)
			read.pressed.connect(func() -> void:
				FlagStore.set_flag("result_ready", true)
				page.persist()
				page.render())
			page.content.add_child(read)
			read.grab_focus()
		else:
			page.text_line("Ответ уже на экране.", 18, page.JADE)
		return
	page.text_line(str(step.verb), 20, page.AMBER)
	if not can_edit:
		page.text_line("Сначала закончи предыдущие слова.", 18, page.PAPER)
		return
	var game: Node = AlibiSlots.new()
	page.content.add_child(game)
	game.failed.connect(func(hint: String): page.message(hint))
	game.solved.connect(func():
		if bool(FlagStore.get_flag("alibi_ok", false)):
			return
		FlagStore.set_flag("alibi_witness", "2217")
		FlagStore.set_flag("alibi_code", "2217")
		FlagStore.set_flag("alibi_ok", true)
		FlagStore.set_flag("result_ready", true)
		_toast(true, "Дверь — 22:14. Эллиот вошёл в 22:17 по чужому талону.")
		page.persist()
		# Жюри не ищет «Прочитать ответ» — сразу карточка смены.
		GameBus.close_station(str(page.get("station")))
		page.render())
