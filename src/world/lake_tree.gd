extends StaticBody2D
## Each pair in Plants.png shares the same silhouette. Keep the painted roots
## pinned to the collision circle when swapping to the picked version.
const SPRITES := {
	"mango": [Rect2(20, 1010, 428, 575), Vector2(856, 8), Vector2(221, 510)],
	"banana": [Rect2(403, 470, 366, 491), Vector2(-377, 0), Vector2(199, 447)],
	"coconut": [Rect2(840, 440, 302, 528), Vector2(-318, 604), Vector2(136, 493)],
}

var fruit: String
var state_key: String
var tree := Sprite2D.new()
var level: Level


func setup(lvl: Level, kind: String, index: int, spot: Vector2) -> void:
	level = lvl
	fruit = kind
	state_key = "lake_tree_%s_%d" % [kind, index]
	position = Heartwood.snap(lvl, spot, 62)
	collision_layer = Combat.LAYER_WORLD
	var collider := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 34.0
	collider.shape = circle
	collider.position.y = -10.2
	add_child(collider)
	lvl.world.add_child(self)
	var entry: Array = SPRITES[kind]
	tree.texture = Heartwood.PLANTS
	tree.region_enabled = true
	tree.region_rect = entry[0]
	tree.region_filter_clip_enabled = true
	tree.offset = tree.region_rect.size * 0.5 - entry[2]
	tree.scale = Vector2.ONE * [0.66, 0.57, 0.74, 0.62, 0.70, 0.60][index % 6]
	add_child(tree)
	tree.add_to_group("grove_trees")
	Foliage.sway(tree, 5.0)
	# A negative day means the fruit is still on the ground.
	var stamp := int(Game.flag(state_key, 0))
	if absi(stamp) == Jobs.day():
		_strip()
		if stamp < 0:
			_drop(false)
		return
	var it := Interactable.new()
	it.prompt = "Shake tree"
	it.prompt_height = -tree.get_rect().position.y * tree.scale.y + 6.0
	it.radius = 170.0
	it.one_shot = true
	it.position = Vector2(0, 30)
	add_child(it)
	it.interacted.connect(_shake)


func _strip() -> void:
	var rect := tree.region_rect
	rect.position += SPRITES[fruit][1]
	tree.region_rect = rect


func _shake(_by: Node) -> void:
	Game.set_flag(state_key, -Jobs.day())
	_strip()
	Audio.sfx("rustle")
	var shake := tree.create_tween().set_trans(Tween.TRANS_SINE)
	for angle in [-0.055, 0.05, -0.025, 0.0]:
		shake.tween_property(tree, "rotation", angle, 0.085)
	_drop(true)


func _drop(animate: bool) -> void:
	var at := position + Vector2(36 if int(position.x) % 3 else -36, 90)
	var pickup := Heartwood.glow_item(level, fruit, at, "", fruit, "Pick up " + fruit)
	pickup.interacted.connect(_collect)
	if animate:
		var holder := pickup.get_parent() as Node2D
		var landing := holder.position
		holder.position = position + Vector2.UP * tree.region_rect.size.y * tree.scale.y * 0.53
		holder.create_tween().set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT).tween_property(holder, "position", landing, 0.58)


func _collect(_by: Node) -> void:
	Game.set_flag(state_key, Jobs.day())
	if Game.story_mode() and Life.pending() and Life.day() == 40 and int(Game.flag("activity_40",0)) == 1 and not Game.flag("festival_fruit"):
		Game.set_flag("festival_fruit",fruit)
		Game.set_objective(null)
		Game.goto_level("village","start",0.75)
		return
	var basket: Dictionary = Game.flag("lake_basket", {})
	if int(basket.get("day", 0)) != Jobs.day():
		basket = {"day": Jobs.day(), "kinds": []}
	if fruit not in basket.kinds:
		basket.kinds.append(fruit)
		Game.set_flag("lake_basket", basket)
		if basket.kinds.size() == 3:
			Game.add_item("honey_bread")
			Audio.sfx("chime", -6.0)
			UI.toast("Minnow’s picnic · Honey bread +1")
		else:
			UI.toast("Minnow’s picnic · %d/3 fruit kinds" % basket.kinds.size())
	if Quests.is_active("fruit") and not Game.flag("fruit_" + fruit):
		Game.set_flag("fruit_" + fruit)
		Quests.progress("fruit")
