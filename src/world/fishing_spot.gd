class_name FishingSpot
extends Node2D
## A rippling fishing spot. Interact to start the reel-in minigame.
## Elara swaps to her painted fishing animation while the minigame runs.

signal caught

@export var fish_left := 1
@export var face_left := false
@export var quest_id := "fish"

var _inter: Interactable
var _ripples: CPUParticles2D
const FISH_FRAMES := preload("res://assets/characters/elara_fishing/elara_fishing_frames.tres")


func _ready() -> void:
	_inter = Interactable.new()
	_inter.prompt = "Fish"
	_inter.prompt_height = 120.0
	_inter.radius = 170.0
	add_child(_inter)
	_inter.interacted.connect(_on_fish)
	_ripples = CPUParticles2D.new()
	_ripples.texture = FX.ring_tex()
	_ripples.amount = 3
	_ripples.lifetime = 1.8
	_ripples.scale_amount_min = 0.3
	_ripples.scale_amount_max = 0.3
	var sc := Curve.new()
	sc.add_point(Vector2(0, 0.2))
	sc.add_point(Vector2(1, 1.2))
	_ripples.scale_amount_curve = sc
	_ripples.gravity = Vector2.ZERO
	_ripples.initial_velocity_min = 0
	_ripples.initial_velocity_max = 0
	_ripples.color_ramp = FX._fade_ramp(Color(0.9, 1.0, 1.0, 0.7))
	_ripples.position = Vector2(-350 if face_left else 350, 6)
	_ripples.scale = Vector2(1.0, 0.45)
	_ripples.z_index = -20
	add_child(_ripples)
	_ripples.emitting = true


func _on_fish(by: Node) -> void:
	if fish_left <= 0 or by != Game.player:
		return
	var p: Player = by
	p.set_controls(false)
	Director.busy = true
	# Swap to fishing animation
	var old_frames := p.sprite.sprite_frames
	var old_offset := p.sprite.offset
	var old_flip := p.sprite.flip_h
	p.global_position = global_position
	p.sprite.sprite_frames = FISH_FRAMES
	p.sprite.offset = Vector2(-549, -278)
	p.sprite.flip_h = face_left
	p.sprite.play("fish_wait")
	Audio.sfx("cast", -2.0)
	var game := FishingGame.new()
	game.anim = p.sprite
	UI.open_modal(game)
	var ok: bool = await game.finished
	if ok:
		p.sprite.play("fish_reel")
		await get_tree().create_timer(0.9).timeout
	p.sprite.sprite_frames = old_frames
	p.sprite.offset = old_offset
	p.sprite.flip_h = old_flip
	p.play_anim("idle", true)
	Director.busy = false
	p.set_controls(true)
	if ok:
		fish_left -= 1
		Game.add_item("fish")
		Quests.progress(quest_id)
		FX.hit_spark(global_position + Vector2(0, -80), Color(0.7, 0.95, 1.0), true)
		Audio.sfx("splash")
		if fish_left <= 0:
			_inter.set_enabled(false)
			_ripples.emitting = false
		caught.emit()
	else:
		UI.toast("It got away… try again!")
