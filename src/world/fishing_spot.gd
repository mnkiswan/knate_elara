class_name FishingSpot
extends Node2D
## A rippling fishing spot. Interact to start the reel-in minigame.
## Elara swaps to her painted fishing animation while the minigame runs.

signal caught

@export var fish_left := 1
@export var face_left := false
@export var quest_id := "fish"

var _inter: Interactable
var roaming := false
var casting := false
var _painted := false
var _time := 0.0
var _cast_start := 0.0
const FISH_FRAMES := preload("res://assets/characters/elara_fishing/elara_fishing_frames.tres")


func _ready() -> void:
	# The three original Falls markers still guide the story objective.
	set_process(false)
	if not roaming:
		return
	z_index = 5
	_inter = Interactable.new()
	_inter.prompt = "Fish"
	_inter.prompt_height = 78.0
	_inter.radius = 390.0
	_inter.highlight = false
	_inter.enabled = false
	add_child(_inter)
	_inter.add_to_group("bank_fishing")
	_inter.interacted.connect(_on_fish)


func offer(point: Vector2) -> void:
	if casting:
		return
	visible = point.is_finite()
	if visible:
		global_position = point
	_inter.set_enabled(visible)
	set_process(visible)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	if not roaming:
		return
	draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.43))
	for i in 2:
		var phase := fmod(_time * 0.54 + i * 0.5, 1.0)
		draw_arc(Vector2.ZERO, 9 + phase * 44, 0, TAU, 48, Color(0.84,1,1,0.85*(1-phase)), 2.6, true)
	draw_set_transform(Vector2.ZERO)
	if not casting or _painted:
		return
	var feet := to_local(Game.player.global_position)
	var dir := -feet.normalized()
	var hand := feet + Vector2(36 if dir.x >= -0.1 else -36, -58)
	var tip := hand + dir * minf(108, feet.length() * 0.53) + Vector2(0, -59)
	var release := clampf((_time - _cast_start) * 2.6, 0, 1)
	var bob := tip.lerp(Vector2(0, sin(_time * 5) * 3), release)
	bob.y -= 48 * sin(release * PI)
	draw_line(hand, tip, Color("#321c28"), 7, true)
	draw_line(hand, tip, Color("#e2ab61"), 3, true)
	draw_line(tip, bob, Color(1,1,0.95,0.8), 1.5, true)
	draw_circle(bob, 7, Color("#38283d"))
	draw_circle(bob, 5, Color("#e64a45"))
	draw_circle(bob + Vector2.UP * 3, 3, Color.WHITE)


func _on_fish(by: Node) -> void:
	if casting or Director.busy or by != Game.player:
		return
	var p: Player = by
	casting = true
	_cast_start = _time
	Director.busy = true
	p.set_controls(false)
	p.scripted = true
	p.velocity = Vector2.ZERO
	p.knock = Vector2.ZERO
	p._update_focus()
	var dir := global_position - p.global_position
	p.face(dir)
	var old_frames := p.sprite.sprite_frames
	var old_offset := p.sprite.offset
	var old_flip := p.sprite.flip_h
	var game := FishingGame.new()
	_painted = p.character_id == "elara" and absf(dir.y) < 20 and absf(dir.x) >= 320
	if _painted:
		p.sprite.sprite_frames = FISH_FRAMES
		p.sprite.offset = Vector2(-549, -278)
		p.sprite.flip_h = dir.x < 0
		p.sprite.play("fish_wait")
		game.anim = p.sprite
	Audio.sfx("cast", -2.0)
	UI.open_modal(game)
	var ok: bool = await game.finished
	if _painted:
		if ok:
			p.sprite.play("fish_reel")
			await get_tree().create_timer(0.9).timeout
		p.sprite.sprite_frames = old_frames
		p.sprite.offset = old_offset
		p.sprite.flip_h = old_flip
	p.play_anim("idle", true)
	p.scripted = false
	p.set_controls(true)
	Director.busy = false
	casting = false
	if not ok:
		UI.toast("It got away… try again!")
		return
	Game.add_item("fish")
	FX.hit_spark(global_position, Color(0.7, 0.95, 1.0), true)
	Audio.sfx("splash")
	if Game.current_level_id == "falls":
		for key in ["Spot1", "Spot2", "Spot3"]:
			var marker := p.get_parent().get_node_or_null(key) as FishingSpot
			if marker and marker.fish_left > 0 and Quests.is_active(marker.quest_id):
				marker.fish_left = 0
				marker.caught.emit()
				Quests.progress(marker.quest_id)
				break
