extends Node
## Persistent player settings (audio, video, accessibility).
## Stored in user://settings.cfg and applied on boot.

signal changed

const PATH := "user://settings.cfg"

var master_volume := 0.9
var music_volume := 0.75
var sfx_volume := 0.85
var fullscreen := false
var vsync := true
var screen_shake := 1.0       # 0..1 multiplier
var text_speed := 1.0         # 0.5 slow .. 2.0 fast
var show_touch_controls := false
var language := "en"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_settings()
	# Touch devices get on-screen controls by default.
	if DisplayServer.is_touchscreen_available() and not FileAccess.file_exists(PATH):
		show_touch_controls = true
	apply()


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	master_volume = cfg.get_value("audio", "master", master_volume)
	music_volume = cfg.get_value("audio", "music", music_volume)
	sfx_volume = cfg.get_value("audio", "sfx", sfx_volume)
	fullscreen = cfg.get_value("video", "fullscreen", fullscreen)
	vsync = cfg.get_value("video", "vsync", vsync)
	screen_shake = cfg.get_value("access", "screen_shake", screen_shake)
	text_speed = cfg.get_value("access", "text_speed", text_speed)
	show_touch_controls = cfg.get_value("access", "touch", show_touch_controls)


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "master", master_volume)
	cfg.set_value("audio", "music", music_volume)
	cfg.set_value("audio", "sfx", sfx_volume)
	cfg.set_value("video", "fullscreen", fullscreen)
	cfg.set_value("video", "vsync", vsync)
	cfg.set_value("access", "screen_shake", screen_shake)
	cfg.set_value("access", "text_speed", text_speed)
	cfg.set_value("access", "touch", show_touch_controls)
	cfg.save(PATH)


func apply() -> void:
	_set_bus("Master", master_volume)
	_set_bus("Music", music_volume)
	_set_bus("SFX", sfx_volume)
	_set_bus("UI", sfx_volume)
	_set_bus("Ambience", sfx_volume)
	if not OS.has_feature("web") and not OS.has_feature("mobile"):
		var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != mode:
			DisplayServer.window_set_mode(mode)
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
	changed.emit()


func set_value(key: String, value: Variant) -> void:
	set(key, value)
	apply()
	save_settings()


func _set_bus(bus_name: String, linear: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	AudioServer.set_bus_volume_db(idx, linear_to_db(clampf(linear, 0.0001, 1.0)))
	AudioServer.set_bus_mute(idx, linear <= 0.001)
