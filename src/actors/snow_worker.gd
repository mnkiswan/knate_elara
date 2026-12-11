extends "res://src/actors/enemy_isolde.gd"


func _on_death() -> void:
	target = null
	velocity = Vector2.ZERO
	FX.emote(self, "I yield!", body_height + 10.0, Color("#d4e6ed"))
	play_anim("rest", true)
