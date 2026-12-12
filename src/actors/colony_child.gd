extends "res://src/actors/market_villager.gd"
const SHEETS := [
	preload("res://assets/characters/villagers/colony_children_0.png"),
	preload("res://assets/characters/villagers/colony_children_1.png"),
	preload("res://assets/characters/villagers/colony_children_2.png")
]
const CENTERS := [[130,350,560,764,980,1194,1414], [123,343,554,760,976,1195,1412], [131,348,557,768,978,1190,1411]]
const BASES := [[248,500,754,1007], [253,505,757,1007], [251,498,749,1000]]


func _setup_art(body: Sprite2D) -> void:
	body.region_enabled = true
	body.texture = SHEETS[floori(look / 7.0)]
	body_height = 119 + (look * 7) % 18
	body.scale = Vector2.ONE * body_height / 233.0


func _ready() -> void:
	super._ready()
	if role == "play":
		move_speed = 148 + (look * 19) % 82


func _turn(direction: Vector2) -> void:
	var row := 0 if direction.y >= 0 else 2
	if absf(direction.x) > absf(direction.y):
		row = 1 if direction.x < 0 else 3
	var sheet := floori(look / 7.0)
	var x: int = CENTERS[sheet][look % 7]
	var y: int = BASES[sheet][row]
	_body.flip_h = false
	_body.region_rect = Rect2(x - 102, y - 245, 204, 250)
	_body.offset.y = -120
