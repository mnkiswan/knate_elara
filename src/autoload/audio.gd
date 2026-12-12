extends Node
## Music (cross-fading, looping) + pooled one-shot SFX + ambience bed.

const MUSIC_DIR := "res://assets/audio/music/"
const SFX_DIR := "res://assets/audio/sfx/"
const POOL_SIZE := 16

var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _active: AudioStreamPlayer
var _ambience: AudioStreamPlayer
var _current_music := ""
var _music_level := 0.0
var _music_fades: Dictionary = {}
var _current_amb := ""
var _ambience_fade: Tween
var _pool: Array[AudioStreamPlayer] = []
var _pool_2d: Array[AudioStreamPlayer2D] = []
var _cache := {}
var _last_played := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_music_a = _make_player("Music")
	_music_b = _make_player("Music")
	_active = _music_a
	_ambience = _make_player("Ambience")
	for i in POOL_SIZE:
		_pool.append(_make_player("SFX"))
	for i in 12:
		var p := AudioStreamPlayer2D.new()
		p.bus = "SFX"
		p.max_distance = 2600.0
		p.attenuation = 1.4
		add_child(p)
		_pool_2d.append(p)


func _make_player(bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	add_child(p)
	return p


func _load(path: String) -> AudioStream:
	if _cache.has(path):
		return _cache[path]
	var s: AudioStream = null
	for ext in [".ogg", ".wav", ".mp3"]:
		if ResourceLoader.exists(path + ext):
			s = load(path + ext)
			break
	_cache[path] = s
	return s


# ---------------------------------------------------------------- music
func play_music(track: String, fade := 1.5, volume_db := 0.0) -> void:
	if track == _current_music:
		return
	_current_music = track
	_music_level = volume_db
	var stream := _load(MUSIC_DIR + track) if track != "" else null
	var old := _active
	var new_p := _music_b if _active == _music_a else _music_a
	_cancel_music_fade(new_p)
	if stream:
		if stream is AudioStreamOggVorbis:
			(stream as AudioStreamOggVorbis).loop = true
		elif stream is AudioStreamWAV:
			(stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
		elif stream is AudioStreamMP3:
			(stream as AudioStreamMP3).loop = true
		new_p.stream = stream
		new_p.volume_db = -40.0
		new_p.play()
		_fade_music_player(new_p, volume_db, fade)
	elif new_p.playing:
		new_p.stop()
	if old.playing:
		_fade_music_player(old, -40.0, fade, true)
	_active = new_p


## Change the intensity of an active cue without restarting it.
func set_music_level(volume_db: float, fade := 0.6) -> void:
	_music_level = volume_db
	if _active.playing:
		_fade_music_player(_active, volume_db, fade)


func stop_music(fade := 1.5) -> void:
	play_music("", fade)


func duck_music(amount_db := -10.0, time := 0.4) -> void:
	if _active.playing:
		_fade_music_player(_active, minf(_music_level, amount_db), time)


func unduck_music(time := 0.8) -> void:
	if _active.playing:
		_fade_music_player(_active, _music_level, time)


func _cancel_music_fade(player: AudioStreamPlayer) -> void:
	var fade: Tween = _music_fades.get(player)
	if fade and fade.is_valid():
		fade.kill()
	_music_fades.erase(player)


func _fade_music_player(player: AudioStreamPlayer, volume_db: float, time: float, stop_after := false) -> void:
	# A rapid music cue change may reuse a player that is still fading out.
	# Cancel its old stop callback before giving it the next track.
	_cancel_music_fade(player)
	var fade := create_tween().set_ignore_time_scale(true).set_trans(Tween.TRANS_SINE)
	_music_fades[player] = fade
	fade.tween_property(player, "volume_db", volume_db, time)
	if stop_after:
		fade.tween_callback(player.stop)


func play_ambience(track: String, volume_db := 0.0) -> void:
	if track == _current_amb:
		return
	var s := _load(MUSIC_DIR + track) if track != "" else null
	if track != "" and s == null:
		return
	_current_amb = track
	if _ambience_fade and _ambience_fade.is_valid():
		_ambience_fade.kill()
	if track == "":
		_ambience_fade = create_tween().set_ignore_time_scale(true)
		_ambience_fade.tween_property(_ambience, "volume_db", -40.0, 1.0)
		_ambience_fade.tween_callback(_ambience.stop)
		return
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = true
	_ambience.stream = s
	_ambience.volume_db = -40.0
	_ambience.play()
	_ambience_fade = create_tween().set_ignore_time_scale(true)
	_ambience_fade.tween_property(_ambience, "volume_db", volume_db, 2.0)


# ---------------------------------------------------------------- sfx
## Play a UI / global sound. `pitch_var` randomises pitch for variety.
func sfx(name: String, volume_db := 0.0, pitch_var := 0.06, pitch := 1.0) -> void:
	var now := Time.get_ticks_msec()
	if _last_played.get(name, -1000) > now - 30:
		return # avoid stacking identical sounds on the same frame
	_last_played[name] = now
	var s := _load(SFX_DIR + name)
	if s == null:
		return
	var p := _free_player()
	p.stream = s
	p.volume_db = volume_db
	p.pitch_scale = pitch * (1.0 + randf_range(-pitch_var, pitch_var))
	p.bus = "UI" if name.begins_with("ui_") else "SFX"
	p.play()


## Positional sound in the game world.
func sfx_at(name: String, pos: Vector2, volume_db := 0.0, pitch_var := 0.08) -> void:
	var s := _load(SFX_DIR + name)
	if s == null:
		return
	var p: AudioStreamPlayer2D = _pool_2d[0]
	for c in _pool_2d:
		if not c.playing:
			p = c
			break
	p.stream = s
	p.global_position = pos
	p.volume_db = volume_db
	p.pitch_scale = 1.0 + randf_range(-pitch_var, pitch_var)
	p.play()


func _free_player() -> AudioStreamPlayer:
	for p in _pool:
		if not p.playing:
			return p
	return _pool[randi() % _pool.size()]
