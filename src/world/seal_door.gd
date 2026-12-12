extends Node2D

@export var door_size: Vector2
@export var region: Rect2
@export var destination: String
var blocker: StaticBody2D
var notice: Interactable
var leaves: Array[Sprite2D] = []

func _ready() -> void:
	var w := door_size.x / 2
	var h := door_size.y / 2
	var cut := h * 0.52
	var opening := Polygon2D.new()
	opening.polygon = PackedVector2Array([Vector2(-w,h),Vector2(-w,-h+cut),
		Vector2(-w+cut,-h),Vector2(w-cut,-h),Vector2(w,-h+cut),Vector2(w,h)])
	opening.color = Color("100b19")
	add_child(opening)
	for side in [-1,1]:
		var leaf := Sprite2D.new()
		leaf.texture = preload("res://assets/levels/castle_puzzles/doors.png")
		leaf.region_enabled = true
		leaf.region_rect = Rect2(region.position.x + (region.size.x/2 if side == 1 else 0),
				region.position.y, region.size.x/2, region.size.y)
		leaf.scale = door_size / region.size
		leaf.position.x = side * w
		leaf.offset.x = -side * region.size.x / 4
		add_child(leaf)
		leaves.append(leaf)
	if Game.flag(Game.PASSAGE_SEALS[destination]):
		_open(false)
	else:
		blocker = StaticBody2D.new()
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(door_size.x + 24, 24)
		shape.position.y = h - 12
		if destination == "castle_spear1":
			shape.position.y = -h + 12
		elif destination == "castle_bow1":
			# Keep both map portals behind the recessed arch.
			rect.size = Vector2(320, 100)
			notice = Interactable.new()
			notice.position.y = h + 36
			notice.prompt = "Sealed door"
			notice.interacted.connect(func(_actor: Node): UI.toast(Game.seal_message(get_parent().level_id)))
			add_child(notice)
		shape.shape = rect
		blocker.add_child(shape)
		add_child(blocker)
		Game.flag_changed.connect(_flag_changed)

func _flag_changed(key: String, value: Variant) -> void:
	if key == Game.PASSAGE_SEALS[destination] and value:
		Game.flag_changed.disconnect(_flag_changed)
		_open(true)

func _open(animate: bool) -> void:
	if blocker:
		blocker.queue_free()
	if notice:
		notice.set_enabled(false)
	for leaf in leaves:
		if animate:
			create_tween().tween_property(leaf, "scale:x", leaf.scale.x * 0.08, 0.55)
		else:
			leaf.scale.x *= 0.08
	for item in get_parent().get_node("World").get_children():
		if item is Interactable:
			var room: String = get_parent().level_id
			var route: Array = Game.map_connections.route(room, str(item.name), "", "")
			if route.size() == 2 and route[0] == destination:
				item.prompt = Game.door_prompt(room, str(item.name), "", "")
