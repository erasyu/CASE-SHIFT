extends Node
## Persist volumes and display. Apply via AudioServer buses.

signal settings_changed

const PATH := "user://case_shift_settings.cfg"
var master := 0.85
var music := 0.6
var sfx := 0.8
var fullscreen := false

func _ready() -> void:
	load_settings()
	apply()

func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	master = clampf(float(cfg.get_value("audio", "master", master)), 0.0, 1.0)
	music = clampf(float(cfg.get_value("audio", "music", music)), 0.0, 1.0)
	sfx = clampf(float(cfg.get_value("audio", "sfx", sfx)), 0.0, 1.0)
	fullscreen = bool(cfg.get_value("display", "fullscreen", fullscreen))

func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "master", master)
	cfg.set_value("audio", "music", music)
	cfg.set_value("audio", "sfx", sfx)
	cfg.set_value("display", "fullscreen", fullscreen)
	cfg.save(PATH)

func apply() -> void:
	_bus_vol("Master", master)
	_bus_vol("Music", music)
	_bus_vol("SFX", sfx)
	if fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	settings_changed.emit()

func set_master(v: float) -> void:
	master = clampf(v, 0.0, 1.0)
	_bus_vol("Master", master)

func set_music(v: float) -> void:
	music = clampf(v, 0.0, 1.0)
	_bus_vol("Music", music)

func set_sfx(v: float) -> void:
	sfx = clampf(v, 0.0, 1.0)
	_bus_vol("SFX", sfx)

func set_fullscreen(on: bool) -> void:
	fullscreen = on
	apply()
	save_settings()

func commit() -> void:
	apply()
	save_settings()

func _bus_vol(bus: String, linear: float) -> void:
	var idx := AudioServer.get_bus_index(bus)
	if idx < 0:
		return
	if linear <= 0.001:
		AudioServer.set_bus_mute(idx, true)
		AudioServer.set_bus_volume_db(idx, -80.0)
	else:
		AudioServer.set_bus_mute(idx, false)
		AudioServer.set_bus_volume_db(idx, linear_to_db(linear))
