extends CanvasLayer

const DIALOGUE = preload("res://scenes/ui/dialogue.tscn")
const DESK = preload("res://scenes/ui/decryption.tscn")
const BOARD = preload("res://scenes/ui/alibi.tscn")
const CLS = preload("res://scenes/ui/submission.tscn")
const PAGES := {"decrypt":DESK,"alibi":BOARD,"cls7":CLS}
const RECORDER := "res://assets/night/audio/recorder.wav"
const DIAL := preload("res://scripts/ui/chrono_dial.gd")
const PAST_SHADER := preload("res://scripts/ui/past_filter.gdshader")
const PAST_SECONDS := 75.0
const VIOLET := Color("#b9a4ff")

@onready var root: Control = $Root
@onready var shade: Control = $Root/Shade
@onready var panel: PanelContainer = $Root/Shade/StationPanel
@onready var top: Label = $Root/Shade/StationPanel/Stack/Top/Title
@onready var scroll: ScrollContainer = $Root/Shade/StationPanel/Stack/Scroll
@onready var radio: Label = $Root/RadioLabel
var station := ""
var last_radio := ""
var _radio_fade: Tween
var journal: PanelContainer
var _ticks := -1
var _step := ""
var _board_n := -1
var _hit_tween: Tween
var _past_left := 0.0
var _past_done_at := -1.0

func _ready() -> void:
	var typeface := SystemFont.new()
	typeface.font_names = PackedStringArray(["Segoe UI","Noto Sans","Arial"])
	typeface.oversampling = 3.0
	var paper_theme := Theme.new()
	paper_theme.default_font = typeface
	root.theme = paper_theme
	root.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	journal = preload("res://scripts/ui/case_journal.gd").new()
	journal.name = "CaseJournal"
	root.add_child(journal)
	GameBus.station_opened.connect(_open)
	GameBus.station_closed.connect(_closed)
	GameBus.radio_line.connect(_radio)
	FlagStore.flags_changed.connect(_on_flag)
	var camp := get_node_or_null("/root/NightCampaign")
	if camp and camp.has_signal("campaign_changed"):
		camp.campaign_changed.connect(_on_step)
	if CaseState and CaseState.has_signal("board_changed"):
		CaseState.board_changed.connect(_on_board)
	GameBus.cls_submitted.connect(func(_result: String): _hit("СДАНО", Color("#f0bd80")))
	GameBus.chrono_dial_requested.connect(open_chrono_dial)
	GameBus.chrono_jump.connect(_on_chrono_jump)
	$Root/Shade/StationPanel/Stack/Top/Close.pressed.connect(_close)
	if ResourceLoader.exists(RECORDER):
		$Recorder.stream = load(RECORDER)
	$Recorder.bus = "SFX"
	root.set_anchors_preset(Control.PRESET_TOP_LEFT)
	get_viewport().size_changed.connect(_size_panel)
	_add_vignette()
	_add_controls_hint()
	_size_panel()
	_status()
	_ticks = int(FlagStore.get_flag("shift_ticks", 0))
	_remember_step()
	_maybe_brief()
	_maybe_cls_echo()
	_maybe_onboard_ring()
	_sync_chrono_ui()
	radio.modulate.a = 0.0
	if _chapter() >= 2:
		var morning := str(FlagStore.get_flag("night_summary", ""))
		if morning != "":
			GameBus.announce_radio(morning)

func _add_vignette() -> void:
	var vig := preload("res://scripts/ui/vignette_overlay.gd").new()
	vig.name = "Vignette"
	root.add_child(vig)
	root.move_child(vig, 0)


func _on_flag(key: String, value: Variant) -> void:
	_status()
	_refresh_journal()
	if key == "shift_ticks":
		var n := int(value)
		if _ticks >= 0 and n < _ticks:
			_hit("−1", Color("#be695a"))
			_radio("Решений осталось: %d" % n)
		_ticks = n
	if key == "victim_pick" and str(value) != "":
		var walk := root.get_node_or_null("ControlsHint")
		if walk:
			var fade := create_tween()
			fade.tween_property(walk, "modulate:a", 0.0, 0.8)
	if key == "word_toast":
		var parts := str(value).split("|")
		if parts.size() >= 2:
			var ok := parts[0] == "ВЕРНО"
			_hit(parts[0], Color("#a8cdc4") if ok else Color("#f0bd80"))
			_radio(parts[1])
		_sync_result_card()
	if key == "alibi_ok" or key == "result_ready" or key == "first_night_card":
		_sync_result_card()
	if key.begins_with("chrono_") or key in ["first_night_card", "at_home"]:
		_sync_chrono_ui()
	if key.begins_with("chrono_ev_") and bool(value):
		_hit("ПАМЯТЬ", VIOLET)
		_past_bar_text()
		if camp_evidence() >= 3 and _past_done_at < 0.0:
			_past_done_at = 1.6
			_radio("Все три следа. Часы тянут назад.")
	if key == "night_summary" and str(value) != "" and _chapter() >= 2:
		_hit("ИТОГ", Color("#f0bd80"))
		_radio(str(value))
	if key == "corridor_open" and bool(value):
		_hit("КОРИДОР", Color("#a8cdc4"))
	_on_step()
	if key == "seen_how":
		_maybe_cls_echo()
	if key == "cls_echo_seen" and bool(value):
		_maybe_onboard_ring()
	if key == "cls_chain_choice" and str(value) == "file_fast":
		_show_dirty_chain_card()


func _remember_step() -> void:
	var camp := get_node_or_null("/root/NightCampaign")
	if camp and camp.has_method("guide"):
		_step = str(camp.guide().get("say", ""))


func _on_step() -> void:
	_refresh_journal()
	var camp := get_node_or_null("/root/NightCampaign")
	if camp == null or not camp.has_method("guide"):
		return
	var say := str(camp.guide().get("say", ""))
	if _step != "" and say != _step:
		_hit("ДАЛЬШЕ", Color("#f0bd80"))
		var wing := get_tree().get_first_node_in_group("wing_b")
		if wing and wing.has_method("play_sound"):
			wing.call("play_sound", "mark")
	_step = say


func _on_board() -> void:
	var n := CaseState.board.size()
	if _board_n >= 0 and n > _board_n:
		_hit("НА ДОСКЕ", Color("#a8cdc4"))
		var wing := get_tree().get_first_node_in_group("wing_b")
		if wing and wing.has_method("play_sound"):
			wing.call("play_sound", "export")
	_board_n = n


func _hit(word: String, tone: Color) -> void:
	var flash := root.get_node_or_null("HitFlash") as ColorRect
	if flash == null:
		flash = ColorRect.new()
		flash.name = "HitFlash"
		flash.set_anchors_preset(Control.PRESET_FULL_RECT)
		flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(flash)
	flash.color = Color(tone.r, tone.g, tone.b, 0.28)
	var stamp := root.get_node_or_null("HitStamp") as Label
	if stamp == null:
		stamp = Label.new()
		stamp.name = "HitStamp"
		stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stamp.set_anchors_preset(Control.PRESET_CENTER)
		stamp.offset_left = -160
		stamp.offset_right = 160
		stamp.offset_top = -28
		stamp.offset_bottom = 28
		stamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		root.add_child(stamp)
	stamp.add_theme_font_size_override("font_size", 28 if root.size.x < 720 else 42)
	stamp.text = word
	stamp.modulate = Color(tone.r, tone.g, tone.b, 1.0)
	stamp.scale = Vector2(1.35, 1.35)
	stamp.pivot_offset = stamp.size * 0.5
	if _hit_tween and _hit_tween.is_valid():
		_hit_tween.kill()
	_hit_tween = create_tween()
	_hit_tween.set_parallel(true)
	_hit_tween.tween_property(flash, "color:a", 0.0, 0.35)
	_hit_tween.tween_property(stamp, "scale", Vector2.ONE, 0.18)
	_hit_tween.chain().tween_interval(0.55)
	_hit_tween.chain().tween_interval(2.0)
	_hit_tween.chain().tween_property(stamp, "modulate:a", 0.0, 0.35)


func _maybe_brief() -> void:
	## Один экран: ставка + CLS-цитата. Без тройного слайд-шоу.
	var ua := OS.get_cmdline_user_args()
	if "--night-campaign-test" in ua or "--agent-play" in ua or "--demo-reel" in ua:
		return
	if bool(FlagStore.get_flag("seen_how", false)):
		return
	var camp := get_node_or_null("/root/NightCampaign")
	if camp and int(camp.get("chapter")) > 1:
		FlagStore.set_flag("seen_how", true)
		FlagStore.set_flag("cls_echo_seen", true)
		return
	if root.get_node_or_null("HowTo") != null:
		return
	FlagStore.set_flag("cls_echo_open", true)
	var veil := ColorRect.new()
	veil.name = "HowTo"
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.color = Color(0.03, 0.06, 0.08, 0.72)
	veil.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(veil)
	var card := PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.offset_left = -280
	card.offset_right = 280
	card.offset_top = -160
	card.offset_bottom = 160
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.1, 0.13, 0.96)
	style.border_color = Color("#f0bd80")
	style.set_border_width_all(2)
	style.content_margin_left = 20
	style.content_margin_right = 20
	style.content_margin_top = 18
	style.content_margin_bottom = 18
	card.add_theme_stylebox_override("panel", style)
	veil.add_child(card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	card.add_child(col)
	var mark := Label.new()
	mark.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mark.add_theme_font_size_override("font_size", 22)
	mark.add_theme_color_override("font_color", Color("#f0bd80"))
	mark.text = "«носитель изъял Э.»\n________________"
	col.add_child(mark)
	var body := Label.new()
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_theme_font_size_override("font_size", 15)
	body.add_theme_color_override("font_color", Color("#e6e5ce"))
	body.text = "Кольцо + E · WASD · J"
	col.add_child(body)
	var go := Button.new()
	go.text = "К жертве"
	go.custom_minimum_size = Vector2(0, 52)
	go.add_theme_font_size_override("font_size", 20)
	go.pressed.connect(func() -> void:
		FlagStore.set_flag("cls_echo_open", false)
		if veil.get_parent():
			veil.get_parent().remove_child(veil)
		veil.queue_free()
		FlagStore.set_flag("seen_how", true)
		FlagStore.set_flag("cls_echo_seen", true)
		_maybe_onboard_ring())
	col.add_child(go)
	go.grab_focus()
	_wing_sfx("recorder")
	_hit("CLS", Color("#be695a"))


func _maybe_cls_echo() -> void:
	## Эхо CLS вшито в _maybe_brief() — отдельный слой не нужен.
	if bool(FlagStore.get_flag("cls_echo_seen", false)):
		return
	if bool(FlagStore.get_flag("seen_how", false)):
		FlagStore.set_flag("cls_echo_seen", true)
		_maybe_onboard_ring()


func _maybe_onboard_ring() -> void:
	var ua := OS.get_cmdline_user_args()
	if "--night-campaign-test" in ua or "--agent-play" in ua or "--demo-reel" in ua:
		return
	if bool(FlagStore.get_flag("hud_briefed", false)):
		return
	if _chapter() > 1:
		return
	if str(FlagStore.get_flag("victim_pick", "")) != "":
		return
	if not bool(FlagStore.get_flag("seen_how", false)):
		return
	if not bool(FlagStore.get_flag("cls_echo_seen", false)):
		return
	var line := "К кольцу."
	var camp := get_node_or_null("/root/NightCampaign")
	if camp and camp.has_method("guide"):
		var say := str(camp.guide().get("say", ""))
		if say != "":
			line = say
	GameBus.announce_radio(line)
	_wing_sfx("mark")
	FlagStore.set_flag("hud_briefed", true)

func _add_controls_hint() -> void:
	if root.get_node_or_null("ControlsHint"):
		return
	var hint := Label.new()
	hint.name = "ControlsHint"
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint.add_theme_font_size_override("font_size", 15)
	hint.add_theme_color_override("font_color", Color(0.9, 0.9, 0.81, 0.9))
	hint.text = "WASD   ·   E у кольца   ·   J"
	hint.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	hint.offset_left = 12
	hint.offset_bottom = -28
	root.add_child(hint)


func _chapter() -> int:
	var c := get_node_or_null("/root/NightCampaign")
	return int(c.get("chapter")) if c else 1

func _status() -> void:
	var s := "Смена %d" % _chapter()
	var camp := get_node_or_null("/root/NightCampaign")
	if _chapter() == 1 and camp and camp.has_method("word_progress"):
		var step: Dictionary = camp.word_progress()
		s = "%s   %s" % [step.get("badge", "ЖЕРТВА"), step.get("n", "1 / 4")]
		var pick := str(FlagStore.get_flag("victim_pick", ""))
		if pick != "":
			var names := {"elliot": "Эллиот", "mara": "Мара", "nobody": "Никто", "clara": "Клара", "owen": "Оуэн"}
			s += "   ·   Жертва: %s" % str(names.get(pick, pick))
	var summary := str(FlagStore.get_flag("night_summary", ""))
	if summary != "" and _chapter() >= 2:
		s = summary
	var shift := root.get_node_or_null("ShiftLabel") as Label
	if shift:
		shift.text = s


func _wing_sfx(id: String) -> void:
	var wing := get_tree().get_first_node_in_group("wing_b")
	if wing and wing.has_method("play_sound"):
		wing.call("play_sound", id)


func _show_dirty_chain_card() -> void:
	if root.get_node_or_null("DirtyChainCard") != null:
		return
	var ua := OS.get_cmdline_user_args()
	if "--night-campaign-test" in ua:
		return
	_wing_sfx("export")
	var veil := ColorRect.new()
	veil.name = "DirtyChainCard"
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.color = Color(0.04, 0.07, 0.09, 0.96)
	veil.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(veil)
	var card := PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.offset_left = -340
	card.offset_right = 340
	card.offset_top = -200
	card.offset_bottom = 200
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.1, 0.12, 0.99)
	style.border_color = Color("#d48370")
	style.set_border_width_all(2)
	style.content_margin_left = 24
	style.content_margin_right = 24
	style.content_margin_top = 20
	style.content_margin_bottom = 20
	card.add_theme_stylebox_override("panel", style)
	veil.add_child(card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	card.add_child(col)
	var title := Label.new()
	title.text = "CLS-7 · 97%"
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color("#f0bd80"))
	col.add_child(title)
	var line := Label.new()
	line.text = "Это сказала машина.\nЭто написал ты."
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.add_theme_font_size_override("font_size", 24)
	line.add_theme_color_override("font_color", Color("#e6e5ce"))
	col.add_child(line)
	var note := Label.new()
	note.text = "Звено вырезано. Сходимость против Лид принята.\nПодпись на бланке — твоя."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 16)
	note.add_theme_color_override("font_color", Color("#d48370"))
	col.add_child(note)
	var go := Button.new()
	go.text = "Принять"
	go.custom_minimum_size = Vector2(0, 52)
	go.add_theme_font_size_override("font_size", 18)
	go.disabled = true
	go.modulate.a = 0.4
	go.pressed.connect(func() -> void:
		if veil.get_parent():
			veil.get_parent().remove_child(veil)
		veil.queue_free())
	col.add_child(go)
	card.modulate.a = 0.0
	var enter := create_tween()
	enter.tween_property(card, "modulate:a", 1.0, 0.35).set_ease(Tween.EASE_OUT)
	enter.tween_callback(func() -> void:
		_wing_sfx("reject")
		_hit("ТЫ", Color("#d48370")))
	enter.tween_interval(1.1)
	enter.tween_callback(func() -> void:
		go.disabled = false
		go.modulate.a = 1.0
		go.grab_focus())


func _sync_result_card() -> void:
	## Shown once, before the night is closed. Closing opens the Chrono dial.
	var show_card := (
		_chapter() <= 1
		and bool(FlagStore.get_flag("result_ready", false))
		and not bool(FlagStore.get_flag("first_night_card", false))
		and not bool(FlagStore.get_flag("at_home", false))
	)
	var veil := root.get_node_or_null("ResultCard")
	if not show_card:
		if veil:
			veil.queue_free()
		return
	if veil != null:
		return
	veil = ColorRect.new()
	veil.name = "ResultCard"
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.color = Color(0.04, 0.07, 0.09, 0.94)
	veil.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(veil)
	var card := _card_panel(veil, Vector2(680, 0), Color("#f0bd80"))
	var col := VBoxContainer.new()
	col.name = "Stack"
	col.add_theme_constant_override("separation", 10)
	card.add_child(col)
	col.add_child(_card_label("Ответ смены", 28, Color("#f0bd80")))
	var camp := get_node_or_null("/root/NightCampaign")
	var lines: PackedStringArray = camp.result_lines() if camp and camp.has_method("result_lines") else PackedStringArray()
	for line in lines:
		col.add_child(_card_label(line, 18, Color("#e6e5ce")))
	var go := Button.new()
	go.name = "CloseBtn"
	go.text = "Закрыть смену → часы"
	go.custom_minimum_size = Vector2(0, 48)
	go.add_theme_font_size_override("font_size", 18)
	go.pressed.connect(func() -> void:
		if camp and camp.has_method("close_first_night"):
			camp.call("close_first_night")
		if is_instance_valid(veil):
			veil.queue_free()
		open_chrono_dial(true))
	col.add_child(go)
	go.grab_focus()


func _card_panel(veil: Control, size_px: Vector2, edge: Color) -> PanelContainer:
	var card := PanelContainer.new()
	card.name = "Card"
	card.set_anchors_preset(Control.PRESET_CENTER)
	var w := minf(size_px.x, root.size.x - 24.0)
	card.offset_left = -w * 0.5
	card.offset_right = w * 0.5
	# Height follows content; centred both ways (no empty tail under the buttons).
	card.offset_top = 0
	card.offset_bottom = 0
	card.grow_vertical = Control.GROW_DIRECTION_BOTH
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.09, 0.13, 0.98)
	style.border_color = edge
	style.set_border_width_all(2)
	style.content_margin_left = 22
	style.content_margin_right = 22
	style.content_margin_top = 18
	style.content_margin_bottom = 18
	card.add_theme_stylebox_override("panel", style)
	veil.add_child(card)
	return card


func _card_label(text: String, size_px: int, tone: Color) -> Label:
	var lab := Label.new()
	lab.text = text
	lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lab.add_theme_font_size_override("font_size", size_px)
	lab.add_theme_color_override("font_color", tone)
	return lab


func camp_evidence() -> int:
	var camp := get_node_or_null("/root/NightCampaign")
	return int(camp.call("chrono_evidence_count")) if camp and camp.has_method("chrono_evidence_count") else 0


func _chrono_ready() -> bool:
	return (
		_chapter() <= 1
		and bool(FlagStore.get_flag("first_night_card", false))
		and not bool(FlagStore.get_flag("chrono_seen", false))
		and not bool(FlagStore.get_flag("at_home", false))
	)


func _sync_chrono_ui() -> void:
	var can_dial := _chrono_ready() and not bool(FlagStore.get_flag("chrono_past", false)) and not bool(FlagStore.get_flag("chrono_returned", false))
	var watch := root.get_node_or_null("ChronoWatch") as Button
	if can_dial and watch == null:
		watch = Button.new()
		watch.name = "ChronoWatch"
		watch.text = "ЧАСЫ · T"
		watch.focus_mode = Control.FOCUS_NONE
		watch.add_theme_font_size_override("font_size", 18)
		watch.add_theme_color_override("font_color", Color("#f0bd80"))
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.07, 0.06, 0.13, 0.92)
		box.border_color = Color("#f0bd80")
		box.set_border_width_all(2)
		box.content_margin_left = 14
		box.content_margin_right = 14
		box.content_margin_top = 8
		box.content_margin_bottom = 8
		watch.add_theme_stylebox_override("normal", box)
		watch.add_theme_stylebox_override("hover", box)
		watch.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		watch.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		watch.grow_vertical = Control.GROW_DIRECTION_BEGIN
		watch.offset_right = -12
		watch.offset_bottom = -12
		watch.pressed.connect(func() -> void: open_chrono_dial())
		root.add_child(watch)
		var pulse := watch.create_tween().set_loops()
		pulse.tween_property(watch, "modulate:a", 0.55, 0.8).set_trans(Tween.TRANS_SINE)
		pulse.tween_property(watch, "modulate:a", 1.0, 0.8).set_trans(Tween.TRANS_SINE)
	elif not can_dial and watch != null:
		watch.queue_free()
	var in_past := bool(FlagStore.get_flag("chrono_past", false)) and _chrono_ready()
	var bar := root.get_node_or_null("PastBar")
	if in_past and bar == null:
		_build_past_bar()
	elif not in_past and bar != null:
		bar.queue_free()
	var filt := root.get_node_or_null("PastFilter")
	if in_past and filt == null:
		filt = ColorRect.new()
		filt.name = "PastFilter"
		filt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		filt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var mat := ShaderMaterial.new()
		mat.shader = PAST_SHADER
		filt.material = mat
		root.add_child(filt)
		# Under the HUD text, over the world.
		root.move_child(filt, 1)
	elif not in_past and filt != null:
		filt.queue_free()
	var want_choice := _chrono_ready() and bool(FlagStore.get_flag("chrono_returned", false)) and not bool(FlagStore.get_flag("chrono_past", false))
	if want_choice and root.get_node_or_null("ChronoCard") == null and root.get_node_or_null("ChronoDial") == null:
		_build_chrono_choice()
	elif not want_choice and not bool(FlagStore.get_flag("chrono_seen", false)):
		var old := root.get_node_or_null("ChronoCard")
		if old:
			old.queue_free()


func open_chrono_dial(intro: bool = false) -> void:
	if not _chrono_ready() or bool(FlagStore.get_flag("chrono_past", false)) or bool(FlagStore.get_flag("chrono_returned", false)):
		return
	if root.get_node_or_null("ChronoDial") != null:
		return
	if shade.visible:
		GameBus.close_station(station)
	var dial := DIAL.new()
	dial.intro = intro
	root.add_child(dial)
	GameBus.station_busy = true
	dial.closed.connect(func() -> void: GameBus.station_busy = false)
	dial.jumped.connect(func() -> void: GameBus.station_busy = false)
	_wing_sfx("recorder")


func dial() -> Node:
	return root.get_node_or_null("ChronoDial")


func _build_past_bar() -> void:
	var bar := PanelContainer.new()
	bar.name = "PastBar"
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.09, 0.06, 0.16, 0.9)
	box.border_color = VIOLET
	box.set_border_width_all(2)
	box.content_margin_left = 16
	box.content_margin_right = 16
	box.content_margin_top = 6
	box.content_margin_bottom = 6
	bar.add_theme_stylebox_override("panel", box)
	bar.set_anchors_preset(Control.PRESET_CENTER_TOP)
	bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bar.offset_top = 10
	var lab := Label.new()
	lab.name = "Text"
	lab.add_theme_font_size_override("font_size", 18)
	lab.add_theme_color_override("font_color", Color("#e6e5ce"))
	bar.add_child(lab)
	root.add_child(bar)
	_past_bar_text()


func _past_bar_text() -> void:
	var lab := root.get_node_or_null("PastBar/Text") as Label
	if lab == null:
		return
	var left := maxi(0, ceili(_past_left))
	lab.text = "22:14 · ПРОШЛОЕ   ·   следы %d / 3   ·   %d:%02d   ·   R — назад" % [camp_evidence(), left / 60, left % 60]


func _on_chrono_jump(entering: bool) -> void:
	if entering:
		_past_left = PAST_SECONDS
		_past_done_at = -1.0
		_sync_chrono_ui()
		_hit("22:14", VIOLET)
		_radio("Архив, 22:14. Три янтарных следа. E — запомнить.")
	else:
		_past_done_at = -1.0
		_hit("НАЗАД", Color("#a8cdc4"))
		_sync_chrono_ui()


func _process(delta: float) -> void:
	if not bool(FlagStore.get_flag("chrono_past", false)):
		return
	if _past_done_at >= 0.0:
		_past_done_at -= delta
		if _past_done_at <= 0.0:
			_return_from_past()
			return
	if GameBus.station_busy:
		return
	var before := ceili(_past_left)
	_past_left -= delta
	if ceili(_past_left) != before:
		_past_bar_text()
	if _past_left <= 0.0:
		_radio("Завод кончился. Часы тянут назад.")
		_return_from_past()


func _return_from_past() -> void:
	_past_done_at = -1.0
	if shade.visible:
		GameBus.close_station(station)
	var camp := get_node_or_null("/root/NightCampaign")
	if camp and camp.has_method("chrono_return"):
		camp.call("chrono_return")


func _build_chrono_choice() -> void:
	var veil := ColorRect.new()
	veil.name = "ChronoCard"
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.color = Color(0.05, 0.04, 0.1, 0.94)
	veil.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(veil)
	var card := _card_panel(veil, Vector2(700, 0), Color("#f0bd80"))
	var col := VBoxContainer.new()
	col.name = "Stack"
	col.add_theme_constant_override("separation", 10)
	card.add_child(col)
	col.add_child(_card_label("Chrono-Review · 22:14", 28, Color("#f0bd80")))
	var picks := {
		"door": "Мара оставила вторую дверь на щеколде.",
		"ticket": "Талон Оуэна лежал в архиве до Эллиота.",
		"log": "Журнал: Эллиота в 22:14 нет.",
	}
	var any := false
	for ev in picks:
		if bool(FlagStore.get_flag("chrono_ev_" + str(ev), false)):
			col.add_child(_card_label("·  " + str(picks[ev]), 17, Color("#e6e5ce")))
			any = true
	if not any:
		col.add_child(_card_label("Ты вернулся с пустыми руками. Только чувство: Эллиот ни при чём.", 17, Color("#e6e5ce")))
	col.add_child(_card_label("Что CLS прочитает утром?", 16, Color("#a8cdc4")))
	_chrono_choice(col, veil, "intervene", "Внести в дело · %d / 3 следа" % camp_evidence())
	_chrono_choice(col, veil, "frame", "Оставить кадр · против Эллиота")
	_chrono_choice(col, veil, "leave", "Промолчать · только видел")


func _chrono_choice(col: VBoxContainer, veil: Control, choice: String, label: String) -> void:
	var b := Button.new()
	b.name = "chrono_" + choice
	b.text = label
	b.custom_minimum_size = Vector2(0, 46)
	b.add_theme_font_size_override("font_size", 17)
	b.pressed.connect(func() -> void:
		var camp := get_node_or_null("/root/NightCampaign")
		if camp and camp.has_method("finish_chrono"):
			camp.call("finish_chrono", choice)
		_hit("CHRONO", Color("#f0bd80"))
		for c in col.get_children():
			col.remove_child(c)
			c.queue_free()
		col.add_child(_card_label("Записано.", 28, Color("#f0bd80")))
		col.add_child(_card_label(str(FlagStore.get_flag("night_summary", "")), 18, Color("#e6e5ce")))
		var home := Button.new()
		home.name = "HomeBtn"
		home.text = "Уйти домой"
		home.custom_minimum_size = Vector2(0, 50)
		home.add_theme_font_size_override("font_size", 18)
		home.pressed.connect(_go_home)
		col.add_child(home)
		var stay := Button.new()
		stay.name = "StayBtn"
		stay.text = "Ещё пройтись по крылу"
		stay.custom_minimum_size = Vector2(0, 44)
		stay.add_theme_font_size_override("font_size", 16)
		stay.pressed.connect(func() -> void:
			if is_instance_valid(veil):
				veil.queue_free())
		col.add_child(stay)
		home.grab_focus())
	col.add_child(b)
	if choice == "intervene":
		b.grab_focus()


func _go_home() -> void:
	if not bool(FlagStore.get_flag("chrono_seen", false)):
		open_chrono_dial()
		return
	FlagStore.set_flag("at_home", true)
	get_tree().change_scene_to_file("res://scenes/home/home.tscn")


func _size_panel() -> void:
	# World pixels follow the project's game scale. Paper stays legible when
	# the player narrows the desktop window, independently of camera zoom.
	var viewport_size := get_viewport().get_visible_rect().size
	var physical := Vector2(get_window().size)
	var factor := maxf(1.0,viewport_size.x/maxf(1.0,physical.x))
	root.scale = Vector2(factor,factor)
	root.size = viewport_size/factor
	var w := minf(850,root.size.x-16)
	var h := minf(680,root.size.y-16)
	panel.offset_left = -w*0.5
	panel.offset_right = w*0.5
	panel.offset_top = -h*0.5
	panel.offset_bottom = h*0.5
	radio.offset_right = minf(root.size.x-12,750)
	_place_journal()
	_status()

func _place_journal() -> void:
	if journal == null:
		return
	var narrow := root.size.x < 720
	journal.compact = narrow
	journal.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	journal.offset_right = -8
	# Wide enough for "БАДЖ  глагол" on one line; grows downward only.
	journal.offset_left = (-236 if narrow else -300)
	journal.offset_top = 8
	journal.offset_bottom = 8
	journal.refresh()

func _refresh_journal() -> void:
	if journal:
		journal.refresh()

func _radio(line: String) -> void:
	last_radio = line
	radio.text = line
	radio.modulate.a = 1.0
	if _radio_fade and _radio_fade.is_valid():
		_radio_fade.kill()
	_radio_fade = create_tween()
	_radio_fade.tween_interval(2.2)
	_radio_fade.tween_property(radio, "modulate:a", 0.0, 1.1)
	_status()

func _clear_page() -> void:
	for page in scroll.get_children():
		scroll.remove_child(page)
		page.queue_free()

func _open(id: String) -> void:
	_clear_page()
	$Root/Shade/StationPanel/Stack/Notice.hide()
	station = id
	# Ch1 = word desks only. Stale CaseState.receipt must not hijack into CLS.
	if _chapter() == 1 and CaseState and not CaseState.receipt.is_empty():
		CaseState.receipt.clear()
	var scene: PackedScene = DIALOGUE if _chapter() >= 2 else PAGES.get(id, DIALOGUE)
	var page := scene.instantiate()
	shade.show()
	var past_bar := root.get_node_or_null("PastBar")
	if past_bar:
		past_bar.hide()
	$Root/ShiftLabel.hide()
	radio.hide()
	if journal:
		journal.hide()
	scroll.add_child(page)
	scroll.scroll_vertical = 0
	page.setup(id)
	_status()
	panel.modulate.a = 0.0
	panel.position.y = 12.0
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(panel, "modulate:a", 1.0, 0.2)
	tw.tween_property(panel, "position:y", 0.0, 0.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _close() -> void:
	if shade.visible:
		GameBus.close_station(station)

func _closed(_id: String) -> void:
	shade.hide()
	_clear_page()
	station = ""
	var past_bar := root.get_node_or_null("PastBar")
	if past_bar:
		past_bar.show()
	$Root/ShiftLabel.show()
	radio.show()
	if journal:
		journal.show()
	_status()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and not shade.visible:
		if event.keycode == KEY_T and root.get_node_or_null("ChronoDial") == null and _chrono_ready():
			open_chrono_dial()
			get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_R and bool(FlagStore.get_flag("chrono_past", false)):
			_return_from_past()
			get_viewport().set_input_as_handled()
			return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_J:
		if journal and not journal.compact:
			journal.expanded = not journal.expanded
			journal.refresh()
			get_viewport().set_input_as_handled()
		return
	if shade.visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()
		return
	if not shade.visible or not (event is InputEventKey) or not event.pressed:
		return
	var step := maxi(40,int(scroll.size.y)-42)
	match event.keycode:
		KEY_PAGEUP: scroll.scroll_vertical -= step
		KEY_PAGEDOWN: scroll.scroll_vertical += step
		_: return
	get_viewport().set_input_as_handled()
