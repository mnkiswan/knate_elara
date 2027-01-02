extends Node
## Persistent player settings (audio, video, accessibility).
## Stored in user://settings.cfg and applied on boot.

signal changed

const PATH := "user://settings.cfg"

var master_volume := 0.9
var music_volume := 0.75
var sfx_volume := 0.85
var fullscreen := not OS.has_feature("web") and not OS.has_feature("mobile")
var vsync := true
var flash_strength := 1.0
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
	flash_strength = cfg.get_value("access","flash_strength",flash_strength)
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
	cfg.set_value("access","flash_strength",flash_strength)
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
		# Exclusive fullscreen lets Windows flip frames straight to the screen
		# (no compositor), which gives the steadiest frame pacing.
		var mode := DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		var now := DisplayServer.window_get_mode()
		var now_full := now == DisplayServer.WINDOW_MODE_FULLSCREEN or now == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
		if now_full != fullscreen:
			DisplayServer.window_set_mode(mode)
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
	changed.emit()


## Alt+Enter or F11 flips fullscreen anywhere.
func _input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k and k.pressed and not k.echo and (k.physical_keycode == KEY_F11 or (k.physical_keycode == KEY_ENTER and k.alt_pressed)):
		if not OS.has_feature("web") and not OS.has_feature("mobile"):
			set_value("fullscreen", not fullscreen)
			get_viewport().set_input_as_handled()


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
