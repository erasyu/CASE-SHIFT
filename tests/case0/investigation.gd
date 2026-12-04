extends Node
const R = preload("res://data/case0/record.gd")
const E = preload("res://scripts/systems/cls_evaluator.gd")
var errors: Array[String] = []
var hud: Node
var c: Node

func test(ok: bool, why: String) -> void:
	if not ok:
		errors.append(why)
		push_error(why)

func _ready() -> void:
	call_deferred("_run")

func submit(id: String) -> void:
	test(CaseState.anchor(id),"Якорь: "+id)
	CaseState.export_to_board(id)

func base() -> void:
	FlagStore.reset_slice()
	CaseState.reset_slice()
	CaseState.unlock("rupture")
	for id in ["cam_pre","gate_clear","cam_post","gate_rupture","gate_mid","gate_late"]:
		submit(id)

func result() -> Dictionary:
	return E.evaluate(CaseState.board,int(FlagStore.get_flag("profile_flag")))

func press(id: String) -> void:
	var b := hud.find_child(id,true,false) as Button
	test(b != null and not b.disabled,"Нет доступного действия: "+id)
	if b and not b.disabled:
		b.pressed.emit()

func _run() -> void:
	if not "--night-campaign-test" in OS.get_cmdline_user_args():
		push_error("Run with -- --night-campaign-test to isolate saves.")
		get_tree().quit(2)
		return
	c = get_node_or_null("/root/NightCampaign")
	if not c:
		c = load("res://scripts/autoload/night_campaign.gd").new()
		c.name = "NightCampaign"
		get_tree().root.add_child(c)
	c.set("slot","user://night-investigation-test.save")
	c.set("chapter",1)
	var empty := E.evaluate([],0)
	test(empty.fails.size()==3 and empty.notes.size()==3,"Пустое дело: H1/H3/H5")
	base()
	CaseState.unlock("silhouette")
	submit("clara_shadow")
	test(result().fails==["COVERAGE_INCOMPLETE"],"Истинный сорокасекундный провал")
	var bad := CaseState.get_fragment("cam_gap").duplicate(true)
	bad.anchored = true
	bad.t0 -= 1
	CaseState.board.append(bad)
	test("COVERAGE_INCOMPLETE" in result().fails,"Расширенный обрыв не принимается")
	CaseState.remove_from_board("cam_gap")
	submit("cam_gap")
	test(result().result=="pass_clean","Чистый маршрут")
	CaseState.remove_from_board("clara_shadow")
	submit("gate_clear")
	CaseState.board.append(CaseState.get_fragment("gate_clear").duplicate(true))
	test("KEY_MINUTE_UNDERWEIGHT" in result().fails,"Копии журнала не независимы")
	submit("clara_shadow")
	CaseState.unlock("hard")
	submit("clara_hard")
	test("SPATIOTEMPORAL_CONFLICT" in result().fails and "лестница" in " ".join(result().notes),"Несовместимые места с указанием показаний")
	var dirty := CaseState.get_fragment("cam_fill")
	test(CaseState.mark(dirty.id,"clean").contains("защищена") and dirty.state=="dirty","Нельзя отмыть подмену")
	base()
	submit("cam_fill")
	test(result().result=="pass_dirty","Грязный маршрут")
	FlagStore.set_flag("profile_flag",2)
	test("INTEGRITY_LIMIT" in result().fails,"Лимит профиля")
	base()
	CaseState.unlock("clearance")
	for id in ["clara_b","cam_edge","cam_gap"]:
		submit(id)
	test(result().result=="pass_system","Официальный маршрут")
	var excluded := CaseState.get_fragment("gate_clear").duplicate(true)
	excluded.id = "gate_unrelated"
	excluded.body = "none"
	test("SUBJECT_UNLINKED" in E.evaluate([excluded],0).fails,"Произвольный журнал не связывает обвиняемого")
	excluded.body = "elliot"
	excluded.claim = "excluded"
	test("SUBJECT_UNLINKED" not in E.evaluate([excluded],0).fails,"Журнал исключает Эллиота")
	excluded.source = "cam"
	test("SUBJECT_UNLINKED" in E.evaluate([excluded],0).fails,"Исключение требует журнала")
	base()
	var split := CaseState.cut("cam_pre",R.START+17)
	test(split.has("id") and not CaseState.get_fragment("cam_pre").anchored,"Разрез снимает якорь")
	test(CaseState.stitch("cam_pre",split.id).has("id") and int(CaseState.get_fragment("cam_pre").t1)==R.START+180,"Склейка восстанавливает границы")
	test(not CaseState.stitch("cam_pre","gate_clear").has("id"),"Нельзя склеивать разные источники")
	hud = preload("res://scenes/ui/hud.tscn").instantiate()
	add_child(hud)
	GameBus.open_station("interview")
	press("soft")
	press("shadow")
	var snap: Dictionary = JSON.parse_string(JSON.stringify(CaseState.serialize()))
	CaseState.restore(snap)
	GameBus.open_station("interview")
	test(hud.find_child("hard",true,false)==null and hud.find_child("shadow",true,false)==null and FlagStore.get_flag("shift_ticks")==5,"Выбор и цена не повторяются после загрузки")
	GameBus.open_station("phone")
	press("call")
	test(FlagStore.get_flag("phoned_elliot"),"След телефона")
	GameBus.open_station("decrypt")
	await get_tree().process_frame
	await get_tree().process_frame
	test(get_viewport().gui_get_focus_owner() is Button,"При открытии стола фокус на кнопке")
	press("listen")
	var scroll := hud.find_child("Scroll",true,false) as ScrollContainer
	var down := InputEventKey.new()
	down.keycode = KEY_PAGEDOWN
	down.pressed = true
	get_viewport().push_input(down)
	test(scroll.scroll_vertical>0,"Ведомость прокручивается клавиатурой")
	press("anchor")
	press("export")
	GameBus.open_station("alibi")
	test(hud.find_child("select_cam_pre",true,false)!=null,"Экспорт через интерфейс")
	GameBus.open_station("cls7")
	press("arm")
	press("confirm")
	test(CaseState.receipt.result=="fail" and FlagStore.get_flag("shift_ticks")==4,"Первая квитанция и однократный штраф")
	GameBus.open_station("cls7")
	test(hud.find_child("arm",true,false)==null,"Квитанция не выставляет штраф повторно")
	press("retry")
	test(CaseState.receipt.is_empty(),"Возврат на редактирование")
	FlagStore.set_flag("shift_ticks",0)
	GameBus.open_station("cls7")
	press("arm")
	press("confirm")
	test(hud.find_child("retry",true,false)==null and hud.find_child("release",true,false)!=null,"Исчерпание бюджета: только сдача")
	if c:
		press("release")
		test(int(c.get("chapter"))==2,"Подтверждённый возврат ведёт во вторую главу")
		GameBus.open_station("terminal")
		test(hud.find_child("Dialogue",true,false)!=null,"Досье второй смены")
	for expected in ["pass_clean","pass_dirty","pass_system"]:
		c.set("chapter",1)
		base()
		match expected:
			"pass_clean":
				CaseState.unlock("silhouette")
				submit("clara_shadow")
				submit("cam_gap")
			"pass_dirty":
				submit("cam_fill")
			"pass_system":
				CaseState.unlock("clearance")
				for id in ["clara_b","cam_edge","cam_gap"]:
					submit(id)
		GameBus.open_station("cls7")
		press("arm")
		press("confirm")
		test(CaseState.receipt.result==expected and c.get("chapter")==1,"Квитанция до перехода: "+expected)
		test(c.call("load_game") and CaseState.receipt.result==expected,"Вердикт загружается с диска")
		press("release")
		test(c.get("chapter")==2 and FlagStore.get_flag("cls_result")==expected,"Следующая смена: "+expected)
		GameBus.open_station("terminal")
	if "--station-shots" in OS.get_cmdline_user_args():
		c.set("chapter",1)
		base()
		for id in ["interview","decrypt","alibi"]:
			GameBus.open_station(id)
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var path := OS.get_environment("TEMP").path_join("halden-%s-%d.png" % [id,DisplayServer.window_get_size().x])
			get_viewport().get_texture().get_image().save_png(path)
			print("КАДР: "+path)
	await get_tree().process_frame
	print("CASE0 INVESTIGATION: ", "OK" if errors.is_empty() else str(errors))
	get_tree().quit(0 if errors.is_empty() else 1)
