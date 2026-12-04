extends SceneTree
## Headless rules test of the murder case: every gate and all three endings.
## godot --headless --path . --script res://tests/case_test.gd

var State: GDScript
var D: GDScript
var checks := 0
var failed := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		failed += 1
		print("FAIL: ", what)


func jump(s, id: String) -> void:
	var j: Dictionary = D.JUMPS[id]
	var c: Array = State.COORDS[j.room]
	var res: Dictionary = s.attempt(c[0], c[1], c[2], j.time)
	ok(res.ok and s.past == id, "jump " + id)
	s.finish_jump(true)


func look(s, spot: String) -> void:
	var d: Dictionary = D.SPOTS[spot]
	var need := str(d.get("need", ""))
	ok(need == "" or s.has(need), "spot %s open" % spot)
	for ev in d.give:
		s.give(str(ev))


func investigate() -> RefCounted:
	var s = State.new()
	ok(s.act() == 1 and s.objective().spot == "body", "starts at the body")
	ok(not s.jump_unlocked("j1"), "watch locked before body")
	ok(not s.attempt(45, 22, 111, "22:17").ok, "no jump without the watch")
	for spot in ["body", "cup", "shelf"]:
		look(s, spot)
	ok(not s.attempt(1, 2, 3, "22:17").ok, "wrong place")
	ok(not s.attempt(45, 22, 111, "nonsense").ok, "wrong time format")
	ok("45 · 22 · 111" in str(s.attempt(45, 22, 111, "21:00").line), "third miss gives the hint")
	var g: Dictionary = s.jump_guide()
	ok(g.get("time", "") == "22:17" and g.get("z", 0) == 111, "guide points at the first jump")
	jump(s, "j1")
	ok(s.jump_guide().is_empty(), "nowhere to go until the next clue")
	ok(s.act() == 2, "act two")
	var before: int = s.mistakes
	ok(not s.present("clara", 0, "past_dead"), "wrong statement refused")
	ok(not s.present("clara", 1, "cup"), "wrong evidence refused")
	ok(s.mistakes == before + 2, "mistakes counted")
	ok(s.present("clara", 1, "past_dead"), "Clara shaken")
	ok(not s.try_decode(9), "cannot decode without note")
	ok(s.present("mara", 0, "cup"), "Mara gives the note")
	ok(s.act() == 3, "act three")
	ok(not s.try_decode(9), "cannot decode without receipt")
	look(s, "till")
	ok(not s.try_decode(8), "wrong shift")
	ok(s.try_decode(9), "decoded")
	ok(not s.jump_unlocked("j2"), "no j2 without carbon")
	look(s, "copier")
	jump(s, "j2")
	ok(s.has("planted"), "past changes present")
	look(s, "logdesk")
	ok(s.act() == 4, "act four")
	look(s, "bin")
	look(s, "locker")
	look(s, "gatelog")
	ok(s.present("owen", 0, "gatelog"), "Owen")
	ok(s.submit_board([1, 1, 2, 1, 2]) == -1, "board closed early")
	ok(s.present("elliot", 0, "badge"), "Elliot")
	jump(s, "j3")
	s.give("cls")
	ok(s.board_ready(), "board ready")
	ok(s.submit_board([0, 2, 0, 0, 0]) == 5, "wrong board counted")
	ok(s.submit_board([1, 1, 2, 1, 2]) == 0 and s.has("solved"), "case holds")
	ok(not s.jump_unlocked("j4"), "j4 locked before confession")
	ok(not s.final_present("cup"), "wrong final evidence")
	for item in D.FINAL:
		ok(s.final_present(str(item.need)), "final " + str(item.need))
	ok(s.jump_unlocked("j4"), "last jump open")
	return s


func _init() -> void:
	State = load("res://scripts/case/case_state.gd")
	D = load("res://scripts/case/case_data.gd")

	ok(State.cipher(State.ciphertext(), -State.SHIFT) == State.PLAIN, "cipher round trip")
	for id in D.JUMPS:
		ok(str(D.JUMPS[id].get("place", "")) != "" and str(D.JUMPS[id].get("clue", "")) != "", "jump %s has a hint" % id)
		ok(not str(D.JUMPS[id].time) in str(D.JUMPS[id].get("clue", "")), "jump %s clue keeps the minute hidden" % id)

	# Every evidence id referenced anywhere exists.
	for spot in D.SPOTS.values():
		for ev in spot.give:
			ok(D.EVIDENCE.has(ev), "spot gives known evidence " + str(ev))
	for item in D.FINAL:
		ok(D.EVIDENCE.has(item.need), "final needs known evidence")

	for jid in D.EXTRAS:
		ok(D.JUMPS.has(jid) and D.EVIDENCE.has(D.EXTRAS[jid].id), "extra find %s is wired" % jid)
	for clue in D.HIDDEN:
		ok(D.EVIDENCE.has(clue), "hidden clue exists " + str(clue))
		ok(not clue in D.BOARD_NEED, "hidden clue is never required: " + str(clue))
	for who in D.BARKS:
		ok(D.TALK.has(who) and str(D.BARKS[who][-1][0]) == "", "%s always has a line" % who)

	var s = investigate()
	var copy = State.new()
	copy.load_dump(JSON.parse_string(JSON.stringify(s.dump())))
	ok(copy.has("solved") and copy.final_step == 3 and copy.done_jumps.has("j3"), "save round trip")

	jump(s, "j4")
	ok(s.ending == "saved", "ending: saved")

	var filed = investigate()
	filed.end_with("filed")
	ok(filed.ending == "filed" and filed.rank() != "—", "ending: filed")
	ok(not filed.jump_unlocked("j4"), "no jump after ending")

	var machine = State.new()
	machine.end_with("machine")
	ok(machine.ending == "machine" and machine.rank() == "—", "ending: machine")

	# A failed or spotted jump never burns progress.
	var r = State.new()
	look(r, "body")
	r.attempt(45, 22, 111, "22:17")
	r.spotted()
	r.finish_jump(false)
	ok(r.past == "" and not r.has("past_dead") and r.jump_unlocked("j1") and r.caught == 1, "retry allowed")

	print("CASE TEST: %d checks, %d failed" % [checks, failed])
	quit(1 if failed else 0)
