extends Node
## Case 0 flag memory — see docs/CASE0_DIALOGUE_FLAG_MATRIX.md

signal flags_changed(key: String, value: Variant)

const DEFAULTS := {
	"shift_ticks": 6,
	"profile_flag": 0,
	"elliot_trust": 0,
	"clara_fear": 0,
	"clara_hard": false,
	"owen_view": "neutral",
	"cam_gap_known": false,
	"silhouette_known": false,
	"gate_rupture_known": false,
	"dirty_export": false,
	"phoned_elliot": false,
	"tipped_owen": false,
	"cls_result": "none",
	"access_archive": true,
	"access_interview": true,
	"radio_anomaly": false,
	"case0_done": false,
	"hud_briefed": false,
	"window_owen": true,
	"window_mara": true,
	"window_elliot": true,
	"missed_owen": false,
	"missed_mara": false,
	"missed_elliot": false,
	"wing_residue": "",
	"locker_taken": false,
	"copy_alarm": false,
	"seen_how": false,
	"cls_echo_seen": false,
	"cls_echo_open": false,
	"morning_mara_talk": false,
	"cls_chain_choice": "",
	"victim_pick": "",
	"witness_recorded": false,
	"witness_reasked": false,
	"decrypt_solved": false,
	"alibi_witness": "",
	"alibi_code": "",
	"alibi_ok": false,
	"result_ready": false,
	"first_night_card": false,
	"word_toast": "",
	"at_home": false,
	"home_thought": false,
	"slept_home": false,
	"clear_count": 0,
	"wire_seed": 0,
	"player_room": "shift",
	"corridor_open": false,
	"agent_last_radio": "",
	"night_summary": "",
	"chrono_unlocked": false,
	"chrono_seen": false,
	"chrono_intervene": false,
	"chrono_frame_elliot": false,
	"chrono_leave": false,
	"chrono_tries": 0,
	"chrono_past": false,
	"chrono_returned": false,
	"chrono_ev_door": false,
	"chrono_ev_ticket": false,
	"chrono_ev_log": false,
	"chrono_evidence": 0,
	"chrono_line": "",
}
var flags: Dictionary = DEFAULTS.duplicate(true)

func reset_slice() -> void:
	restore({})

func restore(data: Dictionary) -> void:
	flags = DEFAULTS.duplicate(true)
	flags.merge(data,true)
	for key in flags:
		flags_changed.emit(key,flags[key])

func get_flag(key: String, default: Variant = null) -> Variant:
	return flags.get(key, default)

func set_flag(key: String, value: Variant) -> void:
	if flags.has(key) and flags[key] == value:
		return
	flags[key] = value
	flags_changed.emit(key, value)

func add_int(key: String, delta: int, lo: int = -999, hi: int = 999) -> void:
	var v: int = int(get_flag(key, 0)) + delta
	set_flag(key, clampi(v, lo, hi))

func spend_shift(cost: int = 1) -> bool:
	var ticks: int = int(get_flag("shift_ticks", 0))
	if cost < 0 or ticks < cost:
		return false
	set_flag("shift_ticks", ticks - cost)
	return true

func dump() -> Dictionary:
	return flags.duplicate(true)
