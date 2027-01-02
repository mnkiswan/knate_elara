extends Node
## Cutscene director. Level scripts write cinematics as plain async code:
##
##   await Director.begin()
##   await Director.walk(elara, Vector2(1200, 900))
##   await Director.say(["elara/worried: Hey… are you alright?"])
##   await Director.end()
##
## While `busy` is true the player can't act and enemies hold still.

signal cutscene_started
signal cutscene_ended

var busy := false:
	set(value):
		if value and not busy:
			Audio.stop_combat_cues()
			if is_instance_valid(Game.player) and Game.player is Player:
				Game.player.cancel_combat()
		busy = value
var _depth := 0
var skipping := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func reset() -> void:
	busy = false
	_depth = 0
	skipping = false
	UI.letterbox(false, 0.01)


func begin(bars := true) -> void:
	_depth += 1
	if _depth == 1:
		busy = true
		cutscene_started.emit()
		if Game.player:
			Game.player.set("velocity", Vector2.ZERO)
		UI.set_prompt(null)
		if bars:
			UI.letterbox(true)
			await get_tree().create_timer(0.35).timeout


func end() -> void:
	_depth = maxi(0, _depth - 1)
	if _depth == 0:
		UI.letterbox(false)
		if Game.camera and not Game.camera.follow:
			await Game.camera.resume_follow(0.6)
		busy = false
		cutscene_ended.emit()


## Show dialogue lines. If the last element is an Array, it is treated as a
## list of choices and the chosen index is returned.
func say(lines: Array, subtitles := false) -> int:
	var owned := not busy
	if owned:
		busy = true
		UI.set_prompt(null)
	Audio.duck_music(-6.0, 0.3)
	var result := -1
	for i in lines.size():
		if skipping:
			break
		var line = lines[i]
		if line is Array:
			result = await UI.dialogue.choose(line)
		else:
			await UI.dialogue.show_line(str(line), subtitles)
	await UI.dialogue.close()
	Audio.unduck_music(0.5)
	if owned:
		busy = false
	return result


func wait(t: float) -> void:
	await get_tree().create_timer(t, false).timeout


func walk(actor: Node, pos: Vector2, speed := -1.0) -> void:
	if actor and is_instance_valid(actor):
		await actor.walk_to(pos, speed)


func walk_path(actor: Node, points: Array, speed := -1.0) -> void:
	if actor and is_instance_valid(actor):
		await actor.walk_path(points, speed)


## Walk several actors at once and wait for all of them.
func walk_all(pairs: Array, speed := -1.0) -> void:
	var pending := [pairs.size()]
	for p in pairs:
		var a: Node = p[0]
		var pts: Array = p[1] if p[1] is Array else [p[1]]
		var cb := func() -> void:
			await a.walk_path(pts, speed)
			pending[0] -= 1
		cb.call()
	while pending[0] > 0:
		await get_tree().process_frame


func pan(pos: Vector2, time := 1.5, zoom := -1.0) -> void:
	if Game.camera:
		await Game.camera.pan_to(pos, time, zoom)


func zoom(z: float, time := 1.0) -> void:
	if Game.camera:
		await Game.camera.zoom_to(z, time)


func camera_follow(time := 0.8) -> void:
	if Game.camera:
		await Game.camera.resume_follow(time)


func shake(amount := 0.4) -> void:
	Game.shake(amount)


func flash(color := Color(1, 1, 1), time := 0.6) -> void:
	UI.flash(color, time)


func emote(actor: Node2D, symbol := "!") -> void:
	var h := 170.0
	if actor.get("body_height"):
		h = float(actor.get("body_height")) + 20.0
	FX.emote(actor, symbol, h)
	Audio.sfx("emote", -6.0)


func fade_out(t := 0.6) -> void:
	await UI.fade_out(t)


func fade_in(t := 0.8) -> void:
	await UI.fade_in(t)
