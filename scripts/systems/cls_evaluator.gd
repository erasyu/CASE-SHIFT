extends RefCounted
class_name ClsEvaluator

const R = preload("res://data/case0/record.gd")

static func _accepted(e: Dictionary) -> bool:
	if not e.get("anchored", false) or e.get("burned", false) or not R.WEIGHTS.has(e.get("source","")):
		return false
	if int(e.get("t1",0)) <= int(e.get("t0",0)) or int(e.t1) <= R.START or int(e.t0) >= R.END:
		return false
	if e.get("state","") == "gap":
		return e.source == "cam" and e.get("origin",e.get("id","")) == "cam_gap" and e.t0 >= R.GAP.x and e.t1 <= R.GAP.y
	return R.WEIGHTS[e.source].has(e.get("state",""))

static func _weight_at(events: Array, t: int) -> float:
	var weights := {}
	for e in events:
		if int(e.t0) <= t and t < int(e.t1) and e.state != "gap":
			# One recorder cannot independently corroborate a duplicate of itself.
			weights[e.source] = maxf(weights.get(e.source,0.0), R.WEIGHTS[e.source][e.state])
	var total := 0.0
	for w in weights.values():
		total += float(w)
	return total

static func _key_weight(events: Array, key: int) -> float:
	var weight := _weight_at(events,key)
	for e in events:
		if int(e.t0) > key and int(e.t0) < key+60:
			weight = maxf(weight,_weight_at(events,int(e.t0)))
	return weight

static func evaluate(board: Array, profile_flag: int) -> Dictionary:
	var events: Array = board.filter(_accepted)
	events.sort_custom(func(a,b): return int(a.t0) < int(b.t0))
	var fails := []
	var notes := []
	var checks := []
	var gaps := []
	var cursor := R.START
	var conflicts := []
	var linked := false
	var alone := false
	var second := false
	var dirty := 0
	for i in events.size():
		var e: Dictionary = events[i]
		if int(e.t0) > cursor:
			gaps.append("%s–%s" % [R.clock(cursor),R.clock(int(e.t0))])
		cursor = maxi(cursor,int(e.t1))
		if e.state == "gap":
			continue
		dirty += int(e.state == "dirty")
		var body: String = e.get("body","none")
		var claim: String = e.get("claim","present")
		if body == "elliot" and (claim in ["present","alone"] or (claim == "excluded" and e.source == "gate")):
			linked = true
		if int(e.t0) < R.KEYS[0]+60 and int(e.t1) > R.KEYS[0]:
			alone = alone or (body == "elliot" and claim == "alone")
			second = second or (body == "unknown_silhouette" and claim == "present")
		if body == "none" or claim not in ["present","alone"]:
			continue
		for j in range(i):
			var other: Dictionary = events[j]
			if int(other.t1) <= int(e.t0) or other.state == "gap" or other.get("body","") != body or other.get("claim","present") not in ["present","alone"]:
				continue
			if e.get("place","") != other.get("place",""):
				conflicts.append("%s: «%s» / «%s» — %s и %s." % [R.clock(maxi(R.START,e.t0)),other.get("label","Запись"),e.get("label","Запись"),R.PLACES.get(other.get("place",""),"другое место"),R.PLACES.get(e.get("place",""),"другое место")])
	if cursor < R.END:
		gaps.append("%s–%s" % [R.clock(cursor),R.clock(R.END)])
	var weak := []
	var weights := []
	for key in R.KEYS:
		var weight := _key_weight(events,key)
		weights.append("%.1f" % weight)
		if weight < 2.0:
			weak.append("%s — %.1f из 2.0" % [R.clock(key).left(5),weight])
	var limit := 0 if profile_flag >= 2 else 1
	var rows := [
		["COVERAGE_INCOMPLETE","Непрерывность",gaps.is_empty(), "Нет записи: "+"; ".join(gaps)],
		["SPATIOTEMPORAL_CONFLICT","Место и лицо",conflicts.is_empty(),"; ".join(conflicts)],
		["KEY_MINUTE_UNDERWEIGHT","Два независимых подтверждения",weak.is_empty(),"Недостаточный вес: "+"; ".join(weak)],
		["INTEGRITY_LIMIT","Подлинность",dirty <= limit,"Подмен: %d. Допустимо: %d." % [dirty,limit]],
		["SUBJECT_UNLINKED","Связь с Эллиотом",linked,"Нужна запись о присутствии Эллиота или его исключение по журналу Б."],
	]
	for row in rows:
		checks.append({"label":row[1],"ok":row[2],"detail":row[3] if not row[2] else ""})
		if not row[2]:
			fails.append(row[0])
			notes.append(row[3])
	var result := "fail"
	if fails.is_empty():
		result = "pass_system" if alone and not second else ("pass_dirty" if dirty > 0 else "pass_clean")
	return {"result":result,"fails":fails,"notes":notes,"checks":checks,"weights":weights}
