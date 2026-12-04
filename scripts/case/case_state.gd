extends RefCounted
## Pure rules of the murder case. No nodes: testable headless.

const D := preload("res://scripts/case/case_data.gd")
const COORDS := preload("res://scripts/autoload/night_campaign.gd").ROOM_COORDS
const SLOT := "user://case-murder.save"
const ALPHABET := "АБВГДЕЖЗИЙКЛМНОПРСТУФХЦЧШЩЪЫЬЭЮЯ"
const PLAIN := "ЧАСЫ ДАЛА Я. КОПИРКУ ПОД ЖУРНАЛ. АРХИВ. ДВАДЦАТЬ ДВА НОЛЬ ПЯТЬ"
const SHIFT := 9

signal changed
signal gained(id: String)

var have := {}        ## evidence ids and story marks
var done_jumps := {}
var seen_act := 0
var mistakes := 0
var caught := 0
var jump_misses := 0
var final_step := 0
var ending := ""
var past := ""        ## active jump id, "" = present
var slot := SLOT


func has(id: String) -> bool:
	return have.has(id)


func give(id: String) -> bool:
	if have.has(id):
		return false
	have[id] = true
	if D.EVIDENCE.has(id):
		gained.emit(id)
	changed.emit()
	return true


func evidence_list() -> Array:
	var out: Array = []
	for id in D.EVIDENCE:
		if have.has(id):
			out.append(id)
	return out


func act() -> int:
	if has("decoded") and done_jumps.has("j2") and has("page"):
		return 4
	if has("note"):
		return 3
	if done_jumps.has("j1"):
		return 2
	return 1


## One next step: {text, room, spot}. spot is a world station id ("" = none).
func objective() -> Dictionary:
	if past != "":
		return {"text": str(D.JUMPS[past].goal), "room": str(D.JUMPS[past].room), "spot": "past_goal"}
	if has("solved"):
		if final_step < D.FINAL.size():
			return _o("Клара в допросной. Сломай её защиту", "interview", "clara")
		return _o("Часы [T]: архив, 22:10, до удара. Или подай дело на посту CLS", "cls", "cls")
	if not has("watch"):
		return _o("Осмотри тело в архиве", "archive", "body")
	if not has("cup"):
		return _o("Осмотри стол рядом с телом", "archive", "cup")
	if not done_jumps.has("j1"):
		return _o("Часы [T]: перенесись в архив. Минута — на разбитых часах Веры", "archive", "mark")
	if not has("clara_shaken"):
		return _o("Допроси свидетеля — Клару", "interview", "clara")
	if not has("note"):
		return _o("Чашка столовская. Спроси Мару", "canteen", "mara")
	if not has("decoded"):
		if not has("receipt"):
			return _o("Найди, когда Вера брала чай", "canteen", "till")
		return _o("Расшифруй записку за своим столом", "shift", "desk")
	if not done_jumps.has("j2"):
		if not has("carbon"):
			return _o("Возьми копирку", "copy", "copier")
		return _o("Часы [T]: перенесись в архив. Минута — в конце расшифровки", "archive", "mark")
	if not has("page"):
		return _o("Проверь подклад журнала", "archive", "logdesk")
	if not has("press"):
		return _o("«Ищите пресс». Копировальная", "copy", "bin")
	if not has("badge"):
		return _o("Откуда бейдж? Загляни в шкафчики", "lockers", "locker")
	if not has("elliot_alibi"):
		return _o("Спроси Эллиота про бейдж", "lift", "elliot")
	if not done_jumps.has("j3"):
		return _o("Часы [T]: перенесись в столовую, 22:17, и проверь алиби", "canteen", "mark")
	return _o("Собери версию на посту CLS", "cls", "cls")


func _o(text: String, room: String, spot: String) -> Dictionary:
	return {"text": text, "room": room, "spot": spot}


func jump_unlocked(id: String) -> bool:
	if done_jumps.has(id) and id != "j4":
		return false
	if id == "j4" and (final_step < D.FINAL.size() or ending != ""):
		return false
	for need in D.JUMPS[id].need:
		if not has(str(need)):
			return false
	return true


## {ok, jump, line}. A miss never costs progress; the third miss spells the source out.
func attempt(x: int, y: int, z: int, time_raw: String) -> Dictionary:
	if past != "":
		return {"ok": false, "jump": "", "line": "Ты уже в прошлом."}
	var when: String = preload("res://scripts/autoload/night_campaign.gd").parse_chrono_time(time_raw)
	var room := ""
	for id in COORDS:
		var c: Array = COORDS[id]
		if int(c[0]) == x and int(c[1]) == y and int(c[2]) == z:
			room = str(id)
	if when != "" and room != "":
		for id in D.JUMPS:
			var j: Dictionary = D.JUMPS[id]
			if j.room == room and j.time == when and jump_unlocked(id):
				past = id
				changed.emit()
				return {"ok": true, "jump": id, "line": str(j.why)}
	jump_misses += 1
	var line := "Часы молчат: в этой минуте тебе пока нечего искать."
	if when == "":
		line = "Минута не читается. Формат ЧЧ:ММ."
	elif room == "":
		line = "Таких координат в крыле нет. Посмотри на метку на полу."
	if jump_misses >= 3:
		var next := _next_jump()
		if next != "":
			var c: Array = COORDS[D.JUMPS[next].room]
			line += "\nПодсказка: %d · %d · %d, %s." % [c[0], c[1], c[2], D.JUMPS[next].time]
	changed.emit()
	return {"ok": false, "jump": "", "line": line}


func _next_jump() -> String:
	for id in D.JUMPS:
		if jump_unlocked(id) and not done_jumps.has(id):
			return id
	return ""


## Where the watch can lead right now, for the dial: {place, clue, x, y, z, time}. Empty = nowhere yet.
func jump_guide() -> Dictionary:
	var id := _next_jump()
	if id == "":
		return {}
	var j: Dictionary = D.JUMPS[id]
	var c: Array = COORDS[j.room]
	return {"place": str(j.place), "clue": str(j.clue), "x": int(c[0]), "y": int(c[1]), "z": int(c[2]), "time": str(j.time)}


func finish_jump(success: bool) -> void:
	var id := past
	if id == "":
		return
	past = ""
	if success:
		done_jumps[id] = true
		jump_misses = 0
		match id:
			"j1": give("past_dead")
			"j2": give("planted")
			"j3": give("past_tea")
			"j4": ending = "saved"
	changed.emit()


func spotted() -> void:
	caught += 1
	changed.emit()


## Present evidence against one statement. Returns true on a breakthrough.
func present(who: String, statement: int, evidence: String) -> bool:
	var t: Dictionary = D.TALK[who]
	if broke(who):
		return false
	if statement == int(t.break_i) and evidence == str(t.evidence) and has(evidence):
		have["broke_" + who] = true
		if who == "clara":
			have["clara_shaken"] = true
		for id in t.give:
			give(str(id))
		changed.emit()
		return true
	mistakes += 1
	changed.emit()
	return false


func broke(who: String) -> bool:
	return has("broke_" + who)


func board_ready() -> bool:
	for id in D.BOARD_NEED:
		if not has(str(id)):
			return false
	return true


func missing_for_board() -> int:
	var n := 0
	for id in D.BOARD_NEED:
		if not has(str(id)):
			n += 1
	return n


## Returns the number of wrong links; 0 means the case holds.
func submit_board(picks: Array) -> int:
	if not board_ready():
		return -1
	var wrong := 0
	for i in D.BOARD.size():
		if i >= picks.size() or int(picks[i]) != int(D.BOARD[i][2]):
			wrong += 1
	if wrong == 0:
		give("solved")
	else:
		mistakes += 1
		changed.emit()
	return wrong


func final_present(evidence: String) -> bool:
	if not has("solved") or final_step >= D.FINAL.size():
		return false
	if evidence == str(D.FINAL[final_step].need):
		final_step += 1
		changed.emit()
		return true
	mistakes += 1
	changed.emit()
	return false


func end_with(id: String) -> void:
	if ending == "" and D.ENDINGS.has(id):
		ending = id
		changed.emit()


func rank() -> String:
	var score := mistakes + caught
	if ending == "machine":
		return "—"
	if score <= 1:
		return "S"
	if score <= 4:
		return "A"
	return "B"


static func cipher(text: String, shift: int) -> String:
	var out := ""
	for ch in text:
		var i := ALPHABET.find(ch)
		out += ch if i < 0 else ALPHABET[posmod(i + shift, ALPHABET.length())]
	return out


static func ciphertext() -> String:
	return cipher(PLAIN, SHIFT)


func try_decode(shift: int) -> bool:
	if shift != SHIFT or not has("note") or not has("receipt"):
		return false
	give("decoded")
	return true


# --- save ---

func dump() -> Dictionary:
	return {"have": have.keys(), "jumps": done_jumps.keys(), "act": seen_act, "mistakes": mistakes,
		"caught": caught, "final": final_step, "ending": ending}


func load_dump(d: Dictionary) -> void:
	have.clear()
	done_jumps.clear()
	for k in d.get("have", []):
		have[str(k)] = true
	for k in d.get("jumps", []):
		done_jumps[str(k)] = true
	seen_act = int(d.get("act", 0))
	mistakes = int(d.get("mistakes", 0))
	caught = int(d.get("caught", 0))
	final_step = int(d.get("final", 0))
	ending = str(d.get("ending", ""))
	past = ""
	changed.emit()


func save_game() -> void:
	var f := FileAccess.open(slot, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(dump()))


func load_game() -> bool:
	if not FileAccess.file_exists(slot):
		return false
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(slot))
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	load_dump(parsed)
	return true


func wipe() -> void:
	if FileAccess.file_exists(slot):
		DirAccess.remove_absolute(slot)
