extends PanelContainer
## Pinned case list: open / blocked / done. J expands it.

const PAPER := Color("#e6e5ce")
const JADE := Color("#a8cdc4")
const AMBER := Color("#f0bd80")
const RED := Color("#be695a")
const INK := Color(0.07, 0.1, 0.13, 0.94)

var expanded := false
var compact := false
var list := VBoxContainer.new()
var head := Label.new()
var rule := HSeparator.new()
var foot := Label.new()
var _last_badge := ""
var _pulse: Tween
var _edge: StyleBoxFlat
var _edge_tween: Tween

const ROOM_LABEL := {
	"courtyard": "двор",
	"canteen": "столовая",
	"lift": "лифты",
	"shift": "сменный зал",
	"copy": "копировальная",
	"gate": "проходная",
	"interview": "допросная",
	"archive": "архив",
	"cls": "CLS-7",
	"lockers": "шкафчики",
}

const ORDER := {"open": 0, "blocked": 1, "done": 2}

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_edge = StyleBoxFlat.new()
	_edge.bg_color = INK
	_edge.border_color = AMBER
	_edge.set_border_width_all(1)
	_edge.content_margin_left = 10
	_edge.content_margin_right = 10
	_edge.content_margin_top = 8
	_edge.content_margin_bottom = 8
	add_theme_stylebox_override("panel", _edge)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 4)
	add_child(col)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_theme_font_size_override("font_size", 16)
	head.add_theme_color_override("font_color", AMBER)
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(head)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(rule)
	list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	list.add_theme_constant_override("separation", 6)
	col.add_child(list)
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot.add_theme_font_size_override("font_size", 12)
	foot.add_theme_color_override("font_color", Color(0.9, 0.9, 0.81, 0.72))
	foot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	foot.text = "J · свернуть список"
	col.add_child(foot)
	custom_minimum_size = Vector2(160, 0)
	refresh()

func refresh() -> void:
	var camp := get_node_or_null("/root/NightCampaign")
	var rows: Array = camp.objectives() if camp and camp.has_method("objectives") else []
	rows.sort_custom(func(a, b):
		var sa: int = int(ORDER.get(str(a.get("state", "")), 9))
		var sb: int = int(ORDER.get(str(b.get("state", "")), 9))
		return sa < sb)
	var g: Dictionary = camp.guide() if camp and camp.has_method("guide") else {}
	var now := str(g.get("say", ""))
	var where_line := ""
	if camp and camp.has_method("objectives"):
		for row in camp.objectives():
			if str(row.get("state", "")) == "open":
				where_line = str(row.get("where", ""))
				break
	var step: Dictionary = {}
	if camp and camp.has_method("word_progress") and int(camp.get("chapter")) <= 1 and not bool(FlagStore.get_flag("at_home", false)):
		step = camp.word_progress()
	# Collapsed: badge + verb only. Humans follow the ring, not a wall of text.
	if not step.is_empty() and str(step.get("id", "")) != "done":
		var badge := str(step.get("badge", ""))
		head.text = "%s  %s" % [badge, step.get("verb", now)]
		if badge != "" and badge != _last_badge and not compact:
			_last_badge = badge
			head.scale = Vector2(1.08, 1.08)
			head.pivot_offset = Vector2(80, 20)
			if _pulse and _pulse.is_valid():
				_pulse.kill()
			_pulse = create_tween()
			_pulse.tween_property(head, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		head.text = ("→  " + now) if now != "" else "→  —"
	if expanded and not compact and where_line != "" and where_line not in head.text:
		head.text += "\n" + where_line
	var live := not compact and camp != null and int(camp.get("chapter")) <= 1 and not step.is_empty() and str(step.get("id", "")) != "done"
	_edge_live(live)
	for child in list.get_children():
		list.remove_child(child)
		child.queue_free()
	if compact or not expanded:
		list.visible = false
		rule.visible = false
		foot.visible = false
		return
	list.visible = true
	rule.visible = true
	foot.visible = true
	var echoes := _cls_echo_lines(camp)
	if echoes.is_empty():
		foot.text = "J · свернуть"
	else:
		# Max 2 echo lines — quote wall kills jury attention.
		var short := PackedStringArray()
		for i in mini(2, echoes.size()):
			short.append(echoes[i])
		foot.text = "\n".join(short) + "\nJ · свернуть"
	var shown := 0
	for row in rows:
		if str(row.get("state", "")) == "done":
			continue
		if shown >= 3:
			break
		shown += 1
		var state := str(row.get("state", "open"))
		var title := Label.new()
		title.mouse_filter = Control.MOUSE_FILTER_IGNORE
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title.add_theme_font_size_override("font_size", 14)
		title.text = _mark(state) + "  " + str(row.get("title", ""))
		title.add_theme_color_override("font_color", _color(state))
		list.add_child(title)

func _cls_echo_lines(camp) -> PackedStringArray:
	if compact or not expanded:
		return PackedStringArray()
	var ch := int(camp.get("chapter")) if camp else 0
	var seen := bool(FlagStore.get_flag("cls_echo_seen", false))
	var pick := str(FlagStore.get_flag("victim_pick", ""))
	var wit := bool(FlagStore.get_flag("witness_recorded", false))
	var dec := bool(FlagStore.get_flag("decrypt_solved", false))
	var ali := bool(FlagStore.get_flag("alibi_ok", false))
	var show := seen or ch >= 1 or pick != "" or wit or dec or ali
	if not show:
		return PackedStringArray()
	var out := PackedStringArray()
	if seen or ch >= 1:
		out.append("«носитель изъял Э.» · CLS · вчерашняя смена")
		if seen:
			out.append("«сходимость» · CLS · вчерашняя смена")
	if pick == "elliot":
		out.append("«просто удобный» · CLS · первая ночь")
	elif pick != "":
		out.append("«зачем усложнил» · CLS · первая ночь")
	if wit:
		out.append("«архив не спит» · CLS · смена 14.03")
	if bool(FlagStore.get_flag("witness_reasked", false)):
		out.append("«дверь уже открыли» · CLS · переспрос")
	if dec:
		out.append("«в 22:14 — не Эллиот» · CLS · стол аналитика")
	if ali:
		out.append("«22:17 по чужому талону» · CLS · стол сверки")
	if bool(FlagStore.get_flag("chrono_seen", false)):
		out.append("«допуск 22:14» · Chrono · вспышка")
	if bool(FlagStore.get_flag("chrono_intervene", false)):
		out.append("«кадр сбит» · Chrono · вмешательство")
	elif bool(FlagStore.get_flag("chrono_frame_elliot", false)):
		out.append("«кадр на Э.» · Chrono · фиксация")
	if bool(FlagStore.get_flag("morning_mara_talk", false)):
		out.append("«я её оставила» · Мара · утро")
	var chain := str(FlagStore.get_flag("cls_chain_choice", ""))
	match chain:
		"file_fast":
			out.append("«это сказала машина» · CLS · быстрая")
		"file_honest":
			out.append("«честная цепочка» · CLS · подпись")
		"open":
			out.append("«разрыв открыт» · CLS · без звена")
	return out


func _edge_live(on: bool) -> void:
	if _edge == null:
		return
	if not on:
		if _edge_tween and _edge_tween.is_valid():
			_edge_tween.kill()
		_edge.border_color = AMBER
		return
	if _edge_tween and _edge_tween.is_valid():
		return
	_edge_tween = create_tween().set_loops()
	_edge_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_edge_tween.tween_property(_edge, "border_color:a", 0.85, 1.2)
	_edge_tween.tween_property(_edge, "border_color:a", 1.0, 1.2)


func _mark(state: String) -> String:
	match state:
		"done": return "●"
		"blocked": return "×"
		_: return "○"

func _color(state: String) -> Color:
	match state:
		"done": return PAPER
		"blocked": return RED
		_: return JADE