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
const COMBAT_CUES := ["swing", "dash", "enemy_swing", "hit_armor", "hit_heavy", "hit",
	"rite_cut", "rite_backhand", "rite_finish", "rite_dash", "rite_guard",
	"rite_clash", "rite_bash", "rite_crush", "grunt_knate_a", "grunt_knate_b"]


# The first forest evening has one continuous weather mix across scene changes.
var nature_only := false
var arrival_score: Node
var _roll: AudioStreamPlayer
var _wind_surge: AudioStreamPlayer
var _next_gust := 0.0
var _gust_clock := 5.0
var _thunder_hit := 0.0
var _weather_rng := RandomNumberGenerator.new()
var gust_strength := 0.0
var _next_roll := 0.0
var _holding_thunder := false
var _sheltered := false
var _shelter_mix := 0.0
var _wall_filter: AudioEffectLowPassFilter
var lightning := 0.0
var _peak := -1.0


var _downpour: AudioStreamPlayer


const RAIN_DB := -3.0


func start_downpour(gain := RAIN_DB) -> AudioStreamPlayer:
	if not is_instance_valid(_downpour):
		_downpour = _make_player("Ambience")
		var rain := preload("res://assets/audio/sfx/heartwood_canopy_rain.wav").duplicate() as AudioStreamWAV
		rain.loop_mode = AudioStreamWAV.LOOP_FORWARD
		rain.loop_end = roundi(rain.get_length() * rain.mix_rate)
		_downpour.stream = rain
		_downpour.play()
	_downpour.volume_db = gain
	return _downpour


# Keep the weather players running while the wooden door cuts the high end.
func _weather_bus(inside: bool) -> void:
	var channel := &"RainOutside" if inside else &"Ambience"
	if inside:
		var index := AudioServer.get_bus_index(channel)
		if index < 0:
			AudioServer.add_bus()
			index = AudioServer.bus_count - 1
			AudioServer.set_bus_name(index,channel)
			AudioServer.set_bus_send(index,&"Ambience")
			_wall_filter = AudioEffectLowPassFilter.new()
			AudioServer.add_bus_effect(index,_wall_filter)
		else:
			_wall_filter = AudioServer.get_bus_effect(index,0) as AudioEffectLowPassFilter
		_wall_filter.cutoff_hz = 2100.0 if _sheltered else 20000.0
	for player in [_roll,_wind_surge,_downpour]:
		if is_instance_valid(player) and player.bus != channel: player.bus = channel


func begin_door_close() -> void:
	_weather_bus(true)
	if _ambience_fade and _ambience_fade.is_valid(): _ambience_fade.kill()


func door_closed_fraction(amount: float) -> void:
	_shelter_mix = amount
	_sheltered = amount >= 1.0
	_wall_filter.cutoff_hz = 20000.0 * pow(2100.0 / 20000.0,amount)
	if is_instance_valid(_downpour): _downpour.volume_db = lerpf(RAIN_DB,-10.0,amount)
	if _current_amb == "arrival_gale": _ambience.volume_db = lerpf(-7.0,-16.0,amount)


func forest_weather(active: bool, indoors := false, sky := false) -> void:
	var supper: bool = active and indoors and Game.current_level_id in ["living_room", "kitchen"] and Game.flag("first_supper", "") in ["arrival", "cook", "rest"]
	_sheltered = indoors
	_shelter_mix = float(indoors)
	if supper:
		start_downpour(-10.0)
	_weather_bus(supper)
	if not supper and is_instance_valid(_downpour) and (not active or indoors or Game.current_level_id not in ["forest_crossroads", "forest_east", "home"]):
		var old := _downpour
		_downpour = null
		var fade := create_tween()
		fade.tween_property(old, "volume_db", -55.0, 0.8)
		fade.tween_callback(old.queue_free)
	_holding_thunder = false
	if nature_only == active and not sky:
		return
	nature_only = active
	_roll.stop()
	_wind_surge.stop()
	_gust_clock = 5.0
	gust_strength = 0.0
	_thunder_hit = 0.0
	_next_gust = 0.7 if sky else 0.35
	_peak = -1.0
	lightning = 0.0
	if not active:
		return
	_next_roll = 3.5 if sky else 2.0
	_current_music = ""
	for channel in [_music_a, _music_b]:
		_cancel_music_fade(channel)
		channel.stop()
	for pool in [_pool, _pool_2d]:
		for sound in pool:
			sound.stop()
	if sky:
		_ambience.stop()
		_current_amb = ""


# Reserve the weather channel for the Crossroads conversation. Leave the wind alive.
func balcony_weather(outside: bool) -> void:
	_sheltered = not outside
	_shelter_mix = float(_sheltered)
	_weather_bus(_sheltered)
	if is_instance_valid(_downpour):
		create_tween().tween_property(_downpour,"volume_db",RAIN_DB if outside else -10.0,0.55)
	play_ambience("arrival_gale",-7.0 if outside else -16.0)


func hold_thunder() -> void:
	_holding_thunder = true
	_peak = -1.0
	_thunder_hit = 0.0
	_roll.stop()


func crossroads_thunder() -> void:
	_holding_thunder = false
	_roll.stream = preload("res://assets/audio/sfx/storm_roll.ogg")
	_roll.pitch_scale = 1.0
	_roll.volume_db = -3.0
	_roll.play(5.24)
	_peak = 0.65
	_thunder_hit = 1.3
	_next_roll = 22.0


func _process(delta: float) -> void:
	if not nature_only or (is_instance_valid(arrival_score) and not arrival_score.weather_live):
		return
	# The rush peaks 2.55 seconds into the recording. The same envelope
	# drives the canopy, loose leaves and water across outdoor scene changes.
	var quiet := Director.busy and _holding_thunder
	var surge_db := lerpf(-12.0 if quiet else -2.0,-20.0,_shelter_mix)
	_next_gust -= delta
	if _next_gust <= 0.0:
		_wind_surge.pitch_scale = _weather_rng.randf_range(0.82, 1.08)
		_wind_surge.volume_db = surge_db
		_wind_surge.play()
		_next_gust = _weather_rng.randf_range(6.0, 10.5)
		_gust_clock = 0.0
	_gust_clock += delta * _wind_surge.pitch_scale
	gust_strength = smoothstep(0.55, 2.55, _gust_clock) * (1.0 - smoothstep(2.65, 4.4, _gust_clock))
	_wind_surge.volume_db = move_toward(_wind_surge.volume_db, surge_db, delta * 24.0)
	if not quiet:
		_next_roll -= delta
	lightning = maxf(0.0, lightning - delta * 3.3)
	if not quiet and _next_roll <= 0.0:
		_roll.stream = preload("res://assets/audio/sfx/storm_roll.ogg")
		_roll.pitch_scale = 1.0 if _peak == -1.0 else _weather_rng.randf_range(0.88, 1.12)
		_roll.volume_db = lerpf(-3.0,-16.0,_shelter_mix)
		_roll.play()
		_thunder_hit = 6.54 / _roll.pitch_scale
		_peak = _thunder_hit - _weather_rng.randf_range(0.45, 1.4)
		_next_roll = _weather_rng.randf_range(18.0, 28.0)
	if _thunder_hit > 0.0:
		_thunder_hit -= delta
		if _thunder_hit <= 0.0 and not _sheltered and not Director.busy and not Game.transitioning:
			Game.shake(0.31)
	if _peak > 0.0:
		_peak -= delta
		if _peak <= 0.0:
			lightning = 1.0
			_peak = -2.0
	_roll.volume_db = move_toward(_roll.volume_db, lerpf(-3.0,-16.0,_shelter_mix), delta * 12.0)


# Reserve a channel per reaction so a crowd cannot drown out the player.
var _guard_voices: Dictionary = {}
var _next_guard_voice := 0
var _attack_take := 0
var _knate_take := 0


func knate_effort(finisher: bool) -> void:
	if Director.busy or nature_only:
		return
	_knate_take = 1 - _knate_take
	sfx("grunt_knate_a" if _knate_take else "grunt_knate_b",
		-5.0 if finisher else -8.0, 0.045, 0.91 if finisher else 1.0)


func guard_voice(guard: Node2D, reaction: String) -> void:
	if Director.busy or nature_only:
		return
	var now := Time.get_ticks_msec()
	var channel: AudioStreamPlayer2D = _guard_voices[reaction]
	var id := guard.get_instance_id()
	# Damage interrupts this soldier's effort. A killing hit gets one final breath.
	if reaction != "attack":
		for other: AudioStreamPlayer2D in _guard_voices.values():
			if other.playing and other.get_meta("speaker", 0) == id:
				other.stop()
	if channel.playing or (now < _next_guard_voice and reaction != "death"):
		return
	var cue := "grunt_" + reaction
	if reaction == "attack":
		cue += ["_a", "_b", "_c", "_d"][_attack_take]
		_attack_take = (_attack_take + 1) % 4
	channel.stream = _load(SFX_DIR + cue)
	if not channel.stream:
		return
	channel.set_meta("speaker", id)
	channel.global_position = guard.global_position
	channel.pitch_scale = 0.91 + float(id % 11) * 0.017 + randf_range(-0.03, 0.03)
	channel.volume_db = -5.0 if reaction == "death" else -7.0
	channel.play()
	_next_guard_voice = now + 150


func stop_combat_cues() -> void:
	for voice in _guard_voices.values():
		voice.stop()
	_next_guard_voice = 0
	for pool in [_pool, _pool_2d]:
		for sound in pool:
			if sound.playing and sound.stream and sound.stream.resource_path.get_file().get_basename() in COMBAT_CUES:
				sound.stop()



func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_music_a = _make_player("Music")
	_music_b = _make_player("Music")
	_active = _music_a
	_ambience = _make_player("Ambience")
	_roll = _make_player("Ambience")
	_wind_surge = _make_player("Ambience")
	_wind_surge.stream = preload("res://assets/audio/sfx/forest_crosswind.ogg")
	for i in POOL_SIZE:
		_pool.append(_make_player("SFX"))
	for reaction in ["attack", "hurt", "death"]:
		var voice := AudioStreamPlayer2D.new()
		voice.bus = "SFX"
		voice.max_distance = 1850.0
		voice.attenuation = 1.3
		add_child(voice)
		_guard_voices[reaction] = voice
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
func play_music(track: String, fade := 1.5, volume_db := 0.0, repeat := true) -> void:
	# The glade loads halfway through the wake-up cue.
	if _current_music == "glade_wakeup" and track == "hearth" and _active.playing:
		return
	if nature_only or track == _current_music:
		return
	_current_music = track
	_music_level = volume_db
	var stream := _load(MUSIC_DIR + track) if track != "" else null
	if stream and not repeat:
		stream = stream.duplicate()
	var old := _active
	var new_p := _music_b if _active == _music_a else _music_a
	_cancel_music_fade(new_p)
	if stream:
		if stream is AudioStreamOggVorbis:
			(stream as AudioStreamOggVorbis).loop = repeat
		elif stream is AudioStreamWAV:
			(stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD if repeat else AudioStreamWAV.LOOP_DISABLED
		elif stream is AudioStreamMP3:
			(stream as AudioStreamMP3).loop = repeat
		new_p.stream = stream
		new_p.volume_db = -40.0
		new_p.play()
		if track == "glade_wakeup":
			get_tree().create_timer(12.0,false).timeout.connect(func():
				if _current_music == "glade_wakeup" and _active == new_p and Game.current_level_id in ["living_room","home"]:
					_current_music = ""
					play_music("hearth",1.75)
			)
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
	if nature_only and track not in ["", "arrival_gale"]:
		return
	if track == _current_amb:
		if track == "arrival_gale":
			if _ambience_fade and _ambience_fade.is_valid():
				_ambience_fade.kill()
			_ambience_fade = create_tween().set_ignore_time_scale(true)
			_ambience_fade.tween_property(_ambience, "volume_db", volume_db, 0.85)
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
# Only dialogue, walking and player combat sit under the arrival storm.
func _storm_gain(cue: String) -> float:
	if _sheltered and cue in ["sizzle", "book", "rustle"] and Game.flag("first_supper", "") != "":
		return -2.0
	if Game.current_level_id == "home" and cue == "thud" and _sheltered: return -3.0
	if Game.current_level_id in ["home","living_room","kitchen"] and cue == "gate_open":
		return -4.0
	if Game.current_level_id == "forest_bank" and cue in ["chime", "splash", "rustle", "stone_drag"]:
		return -3.0
	if is_instance_valid(arrival_score) and Director.busy:
		if cue in ["heartbeat", "thud", "rustle", "book", "meadow_brush"]:
			return -3.0
		if cue.begins_with("step_grass_"):
			return -5.0
	if cue == "rustle" and Game.current_level_id == "maze":
		return -2.0
	if cue == "snake_hiss":
		return -6.0
	if cue == "blip":
		return -9.0
	if cue.begins_with("step"):
		return -2.0 if not Director.busy else -INF
	if cue in ["swing", "hit", "hit_heavy", "hit_armor", "hit_flesh"] and not Director.busy:
		return -13.0
	return -INF


func sfx(name: String, volume_db := 0.0, pitch_var := 0.06, pitch := 1.0) -> void:
	if nature_only:
		var gain := _storm_gain(name)
		if not is_finite(gain):
			return
		volume_db += gain
	if Director.busy and name in COMBAT_CUES:
		return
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
	if nature_only:
		var gain := _storm_gain(name)
		if not is_finite(gain):
			return
		volume_db += gain
	if Director.busy and name in COMBAT_CUES:
		return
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
