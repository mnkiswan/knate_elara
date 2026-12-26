class_name FishingSpot
extends Node2D
## A rippling fishing spot. Interact to start the reel-in minigame.
## Both heroes share the same cast, bite and catch timing.

signal caught

@export var fish_left := 1
@export var face_left := false
@export var quest_id := "fish"

var _inter: Interactable
var roaming := false
var casting := false
var _time := 0.0
const FishingArt := preload("res://src/world/fishing_animation.gd")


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


func _on_fish(by: Node) -> void:
	if casting or Director.busy or by != Game.player:
		return
	var p: Player = by
	casting = true
	Director.busy = true
	p.set_controls(false)
	p.scripted = true
	p.velocity = Vector2.ZERO
	p.knock = Vector2.ZERO
	p._update_focus()
	var dir := global_position - p.global_position
	p.face(dir)
	var art := FishingArt.new()
	art.setup(p, global_position)
	var old_color := p.sprite.self_modulate
	p.sprite.self_modulate.a = 0.0
	var game := FishingGame.new()
	var partner: Companion = Game.level.buddy if Life.ongoing() else null
	var other: FishingArt
	if partner:
		partner.face(global_position-partner.global_position)
		other = FishingArt.new()
		other.setup(partner,global_position+Vector2(46,12),p.character_id=="knate")
		partner.sprite.hide()
		game.bite.connect(other.change.bind(FishingArt.Phase.BITE))
		game.reeling.connect(other.change.bind(FishingArt.Phase.REEL))
		game.resolved.connect(func(won: bool):
			other.change(FishingArt.Phase.LAND if won else FishingArt.Phase.MISS))
	game.bite.connect(art.change.bind(FishingArt.Phase.BITE))
	game.reeling.connect(art.change.bind(FishingArt.Phase.REEL))
	game.resolved.connect(func(won: bool) -> void:
		art.change(FishingArt.Phase.LAND if won else FishingArt.Phase.MISS)
		if won:
			Audio.sfx("splash")
			FX.hit_spark(global_position, Color(0.7, 0.95, 1.0), true))
	Audio.sfx("cast", -2.0)
	UI.open_modal(game)
	var ok: bool = await game.finished
	var delay := game.hook_delay
	if ok and art.elapsed < FishingArt.LAND_TIME:
		await get_tree().create_timer(FishingArt.LAND_TIME - art.elapsed).timeout
	art.queue_free()
	if partner:
		other.queue_free()
		partner.sprite.show()
	p.sprite.self_modulate = old_color
	p.play_anim("idle", true)
	p.scripted = false
	p.set_controls(true)
	Director.busy = false
	casting = false
	if not ok:
		UI.toast("It got away… try again!")
		return
	Game.add_item("fish")
	if Life.free_time():
		var extra := "perch" if Game.current_level_id == "forest_lake" else "trout"
		Game.add_item(extra)
		UI.toast("Two catches • Fish and "+Items.name_of(extra))
	if Game.current_level_id == "falls":
		for key in ["Spot1", "Spot2", "Spot3"]:
			var marker := p.get_parent().get_node_or_null(key) as FishingSpot
			if marker and marker.fish_left > 0 and Quests.is_active(marker.quest_id):
				marker.fish_left = 0
				if marker.quest_id == "life_fish":
					Life.contest_catch(delay)
				marker.caught.emit()
				Quests.progress(marker.quest_id)
				break
