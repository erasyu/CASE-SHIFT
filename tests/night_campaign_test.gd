extends SceneTree
## Run with --night-campaign-test. Never use the player's slot for tests.
const Campaign := preload("res://scripts/autoload/night_campaign.gd")
var c: Node
var flags: Node
var cs: Node
var checks := 0
var failed := 0
var sandbox := "user://night-shift-qa.save"

func _initialize() -> void:
	call_deferred("_run")

func verify(ok:bool,what:String) -> bool:
	checks += 1
	if not ok:
		failed += 1
		printerr("FAIL: ",what)
	return ok

func act(st:String,id:String) -> bool:
	var view:Dictionary = c.options(st)
	if not verify(view.options.any(func(x):return x.id == id),"%s missing %s: %s"%[st,id,view]):
		return false
	return verify(c.choose(id),"commit "+id+" : "+c.save_error)

func _clean_files() -> void:
	for ext in ["",".bak",".tmp",".bak.tmp"]:
		if FileAccess.file_exists(sandbox+ext): DirAccess.remove_absolute(sandbox+ext)

func _run() -> void:
	if not "--night-campaign-test" in OS.get_cmdline_user_args():
		printerr("Pass -- --night-campaign-test to use an isolated QA slot.")
		quit(2)
		return
	flags = root.get_node("FlagStore")
	cs = root.get_node_or_null("CaseState")
	if cs == null or not cs.has_method("serialize"):
		printerr("CaseState must compile and expose serialize()/restore().")
		quit(2)
		return
	c = root.get_node_or_null("NightCampaign")
	if c == null:
		c = Campaign.new()
		root.add_child(c)
	if not verify(c.slot == sandbox,"isolated save path"):
		quit(2)
		return
	_clean_files()
	cs.reset_slice()
	flags.flags = c._defaults.duplicate(true)
	c._n = c._fresh()
	c.chapter = 1
	c.player_pos = Vector2(17,23)
	cs.decisions["qa"] = "paper"
	verify(c.save_game(),"initial save")
	c.player_pos = Vector2.ZERO
	cs.decisions.clear()
	verify(c.load_game() and c.player_pos == Vector2(17,23) and cs.decisions.get("qa")=="paper","first-case position and state reload")
	var cold := Campaign.new()
	root.add_child(cold)
	verify(cold.chapter == 1 and cold.player_pos == c.player_pos and cs.decisions.get("qa")=="paper","autoload restores before first render")
	cold.free()
	# Save generations are independently readable; recovery never overwrites the only good backup.
	c.player_pos = Vector2(88,99)
	verify(c.save_game(),"backup rotation")
	var bad := FileAccess.open(sandbox,FileAccess.WRITE)
	bad.store_string("{")
	bad.close()
	verify(c.load_game() and c.player_pos == Vector2(17,23),"primary corruption recovers previous generation")
	verify(c.save_game() and not c._read(sandbox+".bak").is_empty(),"recovered primary rebuilt without losing backup")
	for result in Campaign.RESULTS:
		_path(result)
	_paperless()
	_journal_and_locker()
	_mara_and_cls_chain()
	_dual_morning_residue()
	_clean_files()
	print("NightCampaign: ",checks," checks, ",failed," failed.")
	quit(1 if failed else 0)

func _journal_and_locker() -> void:
	flags.flags = c._defaults.duplicate(true)
	c._n = c._fresh()
	c.chapter = 1
	verify(not c.advance_case("pass_clean"),"later nights stay shut until the card")
	verify(str(c.word_progress().get("id", "")) == "victim","first word is the victim")
	flags.set_flag("victim_pick", "mara")
	flags.set_flag("witness_recorded", true)
	flags.set_flag("decrypt_solved", true)
	flags.set_flag("alibi_ok", true)
	verify(str(c.word_progress().get("id", "")) == "result","four words end on the answer card")
	verify(c.result_lines().size() == 4 and "Под ударом" in str(c.result_lines()[0]),"card names the pick and the real victim")
	c.close_first_night()
	verify(c.chapter == 1 and str(c.word_progress().get("id", "")) == "chrono","closing the card unlocks Chrono-Review")
	verify(bool(flags.get_flag("chrono_unlocked", false)),"chrono unlocked after card")
	verify(str(c.guide().get("spot", "")) == "chrono_mark" and str(c.guide().get("room", "")) == "archive","guide points to the archive floor mark after card")
	verify(not c.answer_due(),"answer waits until the desk is read")
	flags.set_flag("result_ready", true)
	verify(c.answer_due(),"answer opens after the desk pause")
	flags.set_flag("result_ready", false)
	# Chrono-Review: coordinates + minute must point at the archive door, 22:14.
	verify(Campaign.room_mark("archive") == "45 · 22 · 111","archive floor mark is 45 · 22 · 111")
	verify(Campaign.parse_chrono_time("2214") == "22:14" and Campaign.parse_chrono_time("22.14") == "22:14","watch accepts 2214 and 22.14")
	verify(Campaign.parse_chrono_time("25:99") == "","watch rejects impossible minutes")
	var miss: Dictionary = c.chrono_attempt(43, 22, 110, "22:14")
	verify(not bool(miss.ok) and "пусто" in str(miss.line),"right minute, wrong room is empty")
	miss = c.chrono_attempt(45, 22, 111, "22:17")
	verify(not bool(miss.ok) and "Архив" in str(miss.line),"right room, wrong minute names the room")
	miss = c.chrono_attempt(1, 2, 3, "22:14")
	verify(not bool(miss.ok) and str(miss.hint) != "","third miss gives the source hint")
	verify(not bool(flags.get_flag("chrono_past", false)),"misses never jump")
	verify(str(c.word_progress().get("id", "")) == "chrono","still on the watch word after misses")
	var hit: Dictionary = c.chrono_attempt(45, 22, 111, "22:14")
	verify(bool(hit.ok) and bool(flags.get_flag("chrono_past", false)),"archive 22:14 jumps")
	verify(str(c.word_progress().get("id", "")) == "chrono_past","word follows into the past")
	verify(str(c.guide().get("spot", "")) == "past_door","guide points at the first trace")
	verify(c.chrono_collect("door") and not c.chrono_collect("door"),"trace collects once")
	verify(not c.chrono_collect("nonsense"),"unknown trace ignored")
	verify(str(c.guide().get("spot", "")) == "past_ticket","guide moves to the next trace")
	c.chrono_return()
	verify(not bool(flags.get_flag("chrono_past", false)) and bool(flags.get_flag("chrono_returned", false)),"return leaves the past")
	verify(str(c.word_progress().get("id", "")) == "chrono_choice" and c.chrono_evidence_count() == 1,"choice waits with one trace")
	verify(not bool(c.chrono_attempt(45, 22, 111, "22:14").ok) and not bool(flags.get_flag("chrono_past", false)),"one jump per shift")
	c.finish_chrono("intervene")
	verify(bool(flags.get_flag("chrono_seen", false)) and bool(flags.get_flag("chrono_intervene", false)),"chrono intervene sticks")
	verify(str(c.guide().get("spot", "")) == "home_door","guide points home after chrono")
	verify(str(c.word_progress().get("id", "")) == "done","chrono clears the night word")
	verify(c.first_night_result() == "pass_system","a wrong victim still opens morning")
	var thoughts: PackedStringArray = c.home_thoughts()
	verify(thoughts.size() == 4,"home monologue has four lines")
	verify("Четыре" in thoughts[0] or "стекле" in thoughts[0],"home monologue opens base or replay")
	verify("22:14" in thoughts[2],"home recalls the 22:14 jump")
	flags.set_flag("at_home", true)
	flags.set_flag("home_thought", true)
	flags.set_flag("slept_home", true)
	verify(c.advance_case("pass_clean"),"journal route")
	verify(c.objectives().size() > 0,"ch2 objectives exist")
	flags.set_flag("missed_owen", true)
	flags.set_flag("window_owen", false)
	var blocked := false
	for row in c.objectives():
		if row.state == "blocked" and "не выдают" in str(row.why):
			blocked = true
	verify(blocked,"missed owen blocks the locker slip")
	verify(c.options("lockers").options.is_empty(),"locker take hidden after missed window")
	flags.set_flag("missed_owen", false)
	c.options("lockers")
	verify(c.choose("locker:take") and c._n.papers[0].has("cup"),"locker gives the spare slip once")
	verify(not c.choose("locker:take"),"locker cannot pay twice")
	c.chapter = 4
	c._n.ending = "appeal"
	verify(c.objectives().size() == 1,"dawn journal is one line")

func _mara_and_cls_chain() -> void:
	flags.flags = c._defaults.duplicate(true)
	c._n = c._fresh()
	c.chapter = 1
	flags.set_flag("first_night_card", true)
	flags.set_flag("chrono_seen", true)
	verify(c.advance_case("pass_clean"),"morning opens ch2")
	var g: Dictionary = c.guide()
	verify(str(g.get("room","")) == "canteen","guide sends to canteen before mara talk")
	verify(str(g.get("who","")) == "mara","guide pins mara")
	var say := str(g.get("say",""))
	var do_line := str(g.get("do","")).to_lower()
	verify("мара" in say.to_lower() and "столовая" in say.to_lower() + do_line,"guide names mara and canteen")
	verify(c.options("canteen").options.any(func(x): return x.id == "m0:note:shame"),"canteen shame note")
	act("canteen","m0:note:shame")
	verify(bool(flags.get_flag("morning_mara_talk",false)),"shame talk flag")
	verify("Лид" in c.options("canteen").body,"shame note text")
	g = c.guide()
	verify(str(g.get("spot","")) == "alibi" or "папка" in str(g.get("say","")).to_lower(),"after mara guide to evidence")
	for row in 3:
		act("alibi","m0:row:%d"%row)
		act("alibi","m0:pick:%d:%d"%[row,Campaign.D.DOSSIERS[0].key[row]])
	act("cls7","m0:file_fast")
	act("cls7","m0:stamp:file_fast")
	verify(str(flags.get_flag("cls_chain_choice","")) == "file_fast","file_fast flag")
	verify(bool(flags.get_flag("dirty_export",false)),"file_fast dirty export")
	verify("Это сказала машина" in str(c.options("cls7").body),"file_fast notice on station")
	# Chrono AI court: intervene helps honest stamp without full picks support.
	flags.flags = c._defaults.duplicate(true)
	c._n = c._fresh()
	c.chapter = 2
	c._n.result = "pass_clean"
	c._n.stage = 0
	c._n.ticks = 3
	flags.set_flag("first_night_card", true)
	flags.set_flag("chrono_seen", true)
	flags.set_flag("chrono_intervene", true)
	flags.set_flag("chrono_ev_door", true)
	verify("Chrono" in c._cls_ai_brief() or "допуск" in c._cls_ai_brief() or "честн" in c._cls_ai_brief().to_lower(),"cls ai brief after chrono")
	verify("часы" in c.options("canteen").body.to_lower() or "смотрел" in c.options("canteen").body.to_lower(),"mara sees chrono watch")
	for row in 3:
		c._n.picks[0][row] = Campaign.D.DOSSIERS[0].key[row]
	c._station = "cls7"
	c._confirm = "file"
	verify(c.options("cls7").options.any(func(x): return x.id == "m0:stamp:file"),"legacy stamp:file listed")
	act("cls7","m0:stamp:file")
	verify(c._n.findings[0] == "ok","legacy stamp:file with chrono intervene")
	flags.flags = c._defaults.duplicate(true)
	c._n = c._fresh()
	c.chapter = 2
	c._n.result = "pass_clean"
	c._n.stage = 0
	c._n.ticks = 3
	flags.set_flag("first_night_card", true)
	flags.set_flag("morning_mara_talk", true)
	flags.set_flag("chrono_seen", true)
	for row in 3:
		c._n.picks[0][row] = Campaign.D.DOSSIERS[0].key[row]
	c._station = "cls7"
	c._confirm = "file"
	act("cls7","m0:stamp:file")
	verify(c._n.findings[0] == "ok","legacy stamp:file with mara talk")

func _dual_morning_residue() -> void:
	# Same wing, two verdicts → different residue strings and epilogue scars.
	flags.flags = c._defaults.duplicate(true)
	c._n = c._fresh()
	c.chapter = 1
	flags.set_flag("first_night_card", true)
	verify(c.advance_case("pass_clean"),"dual A enter")
	c._n.scars["teeth"] = "match"
	c._n.scars["ribbon"] = "match"
	flags.set_flag("wing_residue",";f0:ok;f1:ok")
	var clean_res:String = str(flags.get_flag("wing_residue",""))
	var clean_ledger:String = c._scar_ledger()
	flags.flags = c._defaults.duplicate(true)
	c._n = c._fresh()
	c.chapter = 1
	flags.set_flag("first_night_card", true)
	verify(c.advance_case("pass_system"),"dual B enter")
	c._n.scars["teeth"] = "dirty"
	flags.set_flag("wing_residue",";f0:wrong")
	var sys_res:String = str(flags.get_flag("wing_residue",""))
	var sys_ledger:String = c._scar_ledger()
	verify(clean_res != sys_res,"dual morning residue strings differ")
	verify(clean_ledger != sys_ledger,"dual morning scar ledgers differ")
	verify("match" in clean_ledger and "dirty" in sys_ledger,"scar grades survive into ledger")

func _paperless() -> void:
	flags.set_flag("first_night_card", true)
	verify(c.advance_case("pass_clean"),"new paper-poor route")
	# All requests spent without the gate receipt. Even a canonically true guess
	# cannot become a documented finding merely by picking the right labels.
	act("decrypt","m0:take:teeth")
	act("copy","m0:scar:teeth:dirty")
	act("interview","m0:take:carbon")
	act("owen","m0:take:cup")
	verify(c.options("gate").options.is_empty(),"no extra issue after exhausted requests")
	_submit(0,false,false)
	verify(c._n.findings[0] == "wrong","guessed chain lacks documentary support")
	_submit(1,true,false)
	_hear(0,"amend","roster","original")
	_hear(1,"transfer","find1","scope")
	verify(c._n.rulings == ["disputed","disputed"],"incorrect self-testimony and dirty scar both disputed")
	# Scar-only gate: clean finding text + dirty physical copy → disputed.
	c._n.answers[1] = "transfer"
	c._n.exhibits[1] = "find1"
	c._n.objections[1] = "scope"
	c._n.findings[0] = "ok"
	c._n.scars["teeth"] = "dirty"
	verify(c._ruling(1) == "disputed","dirty teeth scar rejects transfer")
	c._n.scars["teeth"] = "match"
	verify(c._ruling(1) == "upheld","match teeth scar upholds transfer")
	c._n.scars["teeth"] = "cut"
	verify(c._ruling(1) == "limited","cut teeth scar limits transfer")
	act("cls7","end:recuse")
	act("cls7","seal:end:recuse")
	verify(c.chapter == 4,"mixed failures still finish")

func _path(result:String) -> void:
	var sealed:bool = result in ["pass_dirty","fail"]
	var hard := result == "pass_dirty"
	flags.set_flag("phoned_elliot",result == "pass_clean")
	flags.set_flag("clara_hard",hard)
	flags.set_flag("first_night_card", true)
	if not verify(c.advance_case(result),"enter investigation from "+result): return
	verify(not c.advance_case(result),"second transition ignored")
	verify(c.chapter == 2 and c._n.result == result,"first verdict carried")
	var profile:Dictionary = flags.flags.duplicate(true)
	verify(c.load_game() and flags.flags == profile,"flag restore "+result)
	verify(c.options("decrypt").options.is_empty() == sealed,"archive branch "+result)
	verify(c.options("interview").options.is_empty() == hard,"Clara recorder branch")
	act("gate","m0:take:stub")
	act("copy","m0:scar:stub:match")
	c.options("gate")
	verify(not c.choose("m0:take:stub") and c._n.ticks==2,"no duplicate charge")
	verify(c.load_game() and c._n.ticks == 2 and c._n.papers[0].has("stub"),"document survives restart")
	var old:String = c.slot
	c.slot = "user://no-such-night-campaign-folder/blocked.save"
	var second_station := "canteen" if sealed else "decrypt"
	var second_id := "m0:take:carbon" if sealed else "m0:take:teeth"
	c.options(second_station)
	verify(not c.choose(second_id) and c._n.ticks == 2,"failed writes roll back spend")
	c.slot = old
	act(second_station,second_id)
	if second_id.ends_with("teeth"):
		act("copy","m0:scar:teeth:match")
	elif second_id.ends_with("carbon"):
		act("copy","m0:scar:carbon:match")
	act("owen","m0:take:cup")
	verify(c._n.ticks == 0,"exhaustion")
	verify(c._n.scars.has("stub"),"scar ledger keeps stub mark")
	# Schedule gates: missed window removes cup forever.
	flags.set_flag("missed_owen",true)
	flags.set_flag("window_owen",false)
	verify(not c._window_allows("cup"),"missed owen window blocks cup")
	flags.set_flag("missed_owen",false)
	flags.set_flag("window_owen",true)
	act("terminal","m0:read:stub")
	verify("22:19" in c.options("terminal").body,"read file after exhaustion")
	var open := result == "fail"
	var wrong := result == "pass_system"
	_submit(0,open,wrong)
	verify(c._n.findings[0] == ("open" if open else ("wrong" if wrong else "ok")),"first finding")
	act("phone","m1:take:call")
	act("canteen","m1:take:invoice")
	if not open: act("gate","m1:take:click")
	_submit(1,open,false)
	verify(c.chapter == 3 and c._n.findings[1] == ("open" if open else "ok"),"second case finding")
	var own := {"pass_clean":"audit","pass_dirty":"amend","pass_system":"accuse","fail":"withdraw"}
	_hear(0,own[result],"receipt","initials" if wrong else "original")
	verify(c._n.rulings[0] == ("disputed" if wrong else "upheld"),"cross-examination is binding")
	var witnesses:Dictionary = c._available_witnesses()
	verify(witnesses.has("clara") != hard and witnesses.has("elliot") == (result == "pass_clean"),"testimony follows first case")
	if result == "pass_clean": act("phone","h1:call:elliot")
	if hard: act("canteen","h1:call:mara")
	_hear(1,"limit" if open else "order","limits" if open else "find2","scope")
	verify(c._n.rulings[1] == ("limited" if open else "upheld"),"second hearing")
	var ending := "expose" if result=="pass_clean" else ("protect" if hard else ("recuse" if open else "ratify"))
	var docket:Dictionary = c.options("cls7")
	verify(docket.options.any(func(x):return x.id == "end:appeal") == (result in ["pass_clean","pass_dirty"]),"appeal gate")
	verify(docket.options.any(func(x):return x.id == "end:expose") == (result=="pass_clean"),"external audit gate")
	if result == "pass_clean":
		act("cls7","end:appeal")
		act("cls7","seal:end:appeal")
		verify(c.chapter == 4 and c._n.ending == "appeal","appeal epilogue")
		# Branch from the independent previous generation to verify the sibling ending.
		var before:Dictionary = c._read(sandbox+".bak")
		c._restore(before)
	act("cls7","end:"+ending)
	act("cls7","seal:end:"+ending)
	verify(c.chapter == 4 and c._n.ending == ending,"ending "+ending)
	verify(c.load_game() and c._n.ending == ending and c.chapter == 4,"persistent ending")
	for st in Campaign.D.STATIONS:
		var p:Dictionary = c.options(st)
		verify(not p.title.is_empty() and not p.body.is_empty(),"epilogue "+st)
	act("terminal","new:ask")
	act("terminal","new:no")
	verify(c.chapter == 4,"cancel preserves campaign")
	act("terminal","new:ask")
	act("terminal","new:yes")
	verify(c.load_game() and c.chapter == 1 and c.player_pos == Vector2.INF and cs.decisions.is_empty() and flags.flags == c._defaults,"clean replay")

func _submit(i:int,open:bool,wrong:bool) -> void:
	var pre := "m%d:"%i
	if not open:
		for row in 3:
			act("alibi",pre+"row:%d"%row)
			var j:int = Campaign.D.DOSSIERS[i].key[row]
			act("alibi",pre+"pick:%d:%d"%[row,(j+1)%3 if wrong and row==0 else j])
	var chain := "open" if open else "file_honest"
	act("cls7",pre+chain)
	act("cls7",pre+"stamp:"+chain)
	verify(not c.choose(pre+"stamp:file_honest"),"stale stamp rejected")

func _hear(i:int,answer:String,exhibit:String,counter:String) -> void:
	var pre := "h%d:"%i
	act("interview",pre+"say:"+answer)
	act("alibi",pre+"cite:"+exhibit)
	act("cls7",pre+"object:"+counter)
	verify(c.load_game() and c._n.answers[i]==answer and c._n.objections[i]==counter,"deposition reload")
	act("cls7",pre+"swear")
	act("cls7",pre+"sign")
