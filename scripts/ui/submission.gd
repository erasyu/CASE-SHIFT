extends "res://scripts/ui/station_page.gd"
const Words = preload("res://scripts/ui/word_ui.gd")
var armed := false

func render() -> void:
	var c := campaign()
	if c and int(c.get("chapter")) <= 1:
		Words.closed_post(self)
		return
	reset()
	coach("cls", "Подготовить, потом подтвердить. Это сдача.")
	if not CaseState.receipt.is_empty():
		_show_receipt()
		return
	var verdict := EVAL.evaluate(CaseState.board,int(FlagStore.get_flag("profile_flag")))
	text_line("CLS-7   /   ПРЕДВАРИТЕЛЬНАЯ СВЕРКА",23)
	for check in verdict.checks:
		text_line(("СВЕРЕНО   " if check.ok else "ВОЗВРАТ   ")+check.label,16,JADE if check.ok else AMBER)
		if not check.ok:
			text_line(check.detail,16)
	if armed:
		text_line("После подтверждения вердикт войдёт в журнал. Возврат стоит одно оставшееся деление.",17,AMBER)
		button("confirm","Подтвердить подачу в CLS-7",_submit)
		button("cancel","Отменить подачу",func(): armed = false; render())
	else:
		button("arm","Подготовить подачу…",func(): armed = true; render())
		button("board","Вернуться к доске",func(): GameBus.open_station("alibi"))

func _submit() -> void:
	if not armed or not CaseState.receipt.is_empty():
		return
	armed = false
	var verdict := EVAL.evaluate(CaseState.board,int(FlagStore.get_flag("profile_flag")))
	var result: String = verdict.result
	CaseState.receipt = verdict.duplicate(true)
	FlagStore.set_flag("cls_result",result)
	if result == "fail":
		FlagStore.spend_shift(1)
	else:
		FlagStore.set_flag("case0_done",true)
		if result == "pass_dirty":
			FlagStore.add_int("profile_flag",1,0,3)
			FlagStore.set_flag("radio_anomaly",true)
	play_sfx("reject" if result == "fail" else "pass")
	persist()
	GameBus.cls_submitted.emit(result)
	GameBus.announce_radio(R.OUTCOMES[result][2])
	render()

func _show_receipt() -> void:
	var result: String = CaseState.receipt.result
	var slip: Array = R.OUTCOMES[result]
	text_line("КВИТАНЦИЯ 01   /   CLS-7",14,JADE)
	text_line(slip[0],26,AMBER if result == "fail" else PAPER)
	text_line(slip[1])
	for note in CaseState.receipt.notes:
		text_line(note,16,AMBER)
	text_line(slip[2],17,JADE)
	if result == "fail" and int(FlagStore.get_flag("shift_ticks")) > 0:
		button("retry","Исправить доску и подать ещё раз",_retry)
	button("release","Сдать дело без решения и закончить смену" if result == "fail" else "Забрать квитанцию и закончить смену",_release)

func _retry() -> void:
	if CaseState.receipt.get("result","") != "fail" or int(FlagStore.get_flag("shift_ticks")) <= 0:
		return
	CaseState.receipt.clear()
	persist()
	GameBus.open_station("alibi")

func _release() -> void:
	if CaseState.receipt.is_empty():
		return
	var c := campaign()
	if c:
		var result: String = CaseState.receipt.result
		if c.call("advance_case",result):
			GameBus.close_station(station)
			GameBus.announce_radio("Началась вторая смена. В сменном зале вас ждёт новая папка.")
		else:
			message("Квитанция осталась на столе: записать следующую смену не удалось. Повторите сдачу.")
	else:
		message("Переход смены недоступен. Квитанция сохранена.")
