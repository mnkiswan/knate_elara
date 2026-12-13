extends "res://src/actors/market_villager.gd"
## Named residents on the forest routes and at home.
func _ready() -> void:
	super._ready()
	if role == "play":
		move_speed = 148 + (look * 19) % 82
