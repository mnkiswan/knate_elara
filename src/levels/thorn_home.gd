extends Level


func _setup() -> void:
	player.face(Vector2.UP)
	for at in [Vector2(215, 466), Vector2(1690, 488), Vector2(210, 1535), Vector2(1600, 1545)]:
		var glow := Sprite2D.new()
		glow.texture = FX.soft_tex()
		glow.scale = Vector2.ONE * 330.0 / glow.texture.get_width()
		glow.modulate = Color(1, 0.64, 0.23, 0.21)
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		glow.material = mat
		glow.position = at
		$Ground.add_child(glow)
		var pulse := glow.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
		pulse.tween_property(glow, "modulate:a", 0.36, randf_range(0.5, 0.8))
		pulse.tween_property(glow, "modulate:a", 0.21, randf_range(0.6, 1.0))
	_spot(Vector2(930, 1850), "Step onto balcony", func(): Game.goto_level("forest_south", "porch", 0.4))
	_spot(Vector2(1540, 1090), "Read Thorn's checklist", func():
		await Director.say(["narrator: Clover milked. Gate latched. Count the hens twice.",
			"narrator: In smaller letters underneath, “Count the goose from a distance.”"]))
	_spot(Vector2(447, 957), "Look at the quilt", func():
		await Director.say(["narrator: A patch of green wool covers a neat row of little tooth marks. A few white rabbit hairs still cling to it."]))
	_spot(Vector2(925, 636), "Inspect the carving", func():
		await Director.say(["narrator: Tiny initials run along the bottom of the board. The newest two are Lark and Burr."]))


func _spot(at: Vector2, label: String, action: Callable) -> void:
	var spot := Interactable.new()
	spot.radius = 165
	spot.prompt = label
	spot.highlight = at.y > 1700
	spot.interacted.connect(func(_actor):
		if not Director.busy and not Game.transitioning:
			action.call())
	add_actor(spot, at)
