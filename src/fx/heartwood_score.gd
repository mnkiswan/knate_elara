extends Node
## Finite cues belong to this scene. Only the gameplay wind crosses level boundaries.
# The first 8.1 seconds accompany Elara. The original cue still hits at 1.75.
const FLUTE_START := 1.75 - 8.1
var _clock := -INF
var weather_live := false
const HOLD := preload("res://src/fx/skyfall.gd").HOLD
var _flute: AudioStreamPlayer
var _leaves: AudioStreamPlayer
var _roll: AudioStreamPlayer


func _cue(sound: AudioStream, bus: String, gain: float) -> AudioStreamPlayer:
	var voice := AudioStreamPlayer.new()
	add_child(voice)
	voice.bus = bus
	voice.stream = sound.duplicate()
	if voice.stream is AudioStreamOggVorbis:
		voice.stream.loop = false
	voice.volume_db = gain
	voice.play()
	return voice


func advance(t: float) -> void:
	# Keep the title melody aligned with the reveal.
	if _clock < FLUTE_START and t >= FLUTE_START:
		_flute = _cue(preload("res://assets/audio/music/heartwood_extended.ogg"), "Music", -7.0)
	if _clock < 3.2 and t >= 3.2:
		_leaves = _cue(preload("res://assets/audio/sfx/canopy_turn.ogg"), "Ambience", -25.0)
	if _leaves:
		_leaves.volume_db = lerpf(-25.0,-9.0,smoothstep(3.2,8.4,t)) - 10.0*smoothstep(11.5+HOLD,13.4+HOLD,t)
	if _flute and t > 5.1:
		_flute.volume_db = -7.0 - 35.0*smoothstep(5.1,8.5,t)
	# The thunder transient is 6.54s into this recording, just after the second flash.
	if _clock < 3.64 + HOLD and t >= 3.64 + HOLD:
		_roll = _cue(preload("res://assets/audio/sfx/storm_roll.ogg"), "Ambience", -6.0)
	if _clock < 11.55 + HOLD and t >= 11.55 + HOLD:
		_cue(preload("res://assets/audio/sfx/realm_gale.wav"), "SFX", -6.0)
		_roll.create_tween().tween_property(_roll,"volume_db",-30.0,1.8)
	if _clock < 12.8 + HOLD and t >= 12.8 + HOLD:
		_cue(preload("res://assets/audio/music/through_the_canopy.ogg"), "Music", -5.0)
	_clock = t


func waking() -> void:
	# Bring back Grandpa's piano when Knate opens his eyes.
	_cue(preload("res://assets/audio/music/aldric_promise.ogg"), "Music", -11.0)


func release() -> void:
	var fade := 2.2 if weather_live else 0.65
	for voice in get_children():
		voice.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN).tween_property(voice, "volume_db", -60.0, fade)
	create_tween().tween_interval(fade + 0.05).finished.connect(queue_free)
