extends Node
## Global events for Case 0 stations / dialogue

signal interact_requested(target: Node)
signal station_opened(station_id: String)
signal station_closed(station_id: String)
signal radio_line(text: String)
signal cls_submitted(result: String)
signal dialogue_started(npc_id: String)
signal dialogue_ended(npc_id: String)
## Chrono-Review wristwatch: HUD opens the dial; wing plays the jump.
signal chrono_dial_requested
signal chrono_jump(entering: bool)

var station_busy: bool = false


func announce_radio(text: String) -> void:
	radio_line.emit(text)
	print("[RADIO] ", text)


func open_station(station_id: String) -> void:
	station_busy = true
	station_opened.emit(station_id)


func close_station(station_id: String = "") -> void:
	station_busy = false
	station_closed.emit(station_id)
