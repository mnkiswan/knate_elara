extends Actor
## The rebel town's granary during the night raid. It sits on Knate's team, so
## the Queen's Collectors go for it. It doesn't move and doesn't die visually:
## when its health runs out the level restarts the raid.

@export var art: Texture2D


func _ready() -> void:
	team = Team.PLAYER
	knockback_resist = 1.0
	super._ready()
	collision_layer = 0
	collision_mask = 0
	if art:
		var s := Sprite2D.new()
		s.texture = art
		s.offset = Vector2(0, -art.get_height() * 0.5)
		s.scale = Vector2.ONE * (230.0 / art.get_width())
		add_child(s)


func _tick(_delta: float) -> void:
	pass


func _on_death() -> void:
	FX.smoke(global_position + Vector2(0, -80), Color(0.25, 0.2, 0.2, 0.9), 30, 1.4)
	Audio.sfx_at("boom", global_position, -4.0)
