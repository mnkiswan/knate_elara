class_name Resident
extends NPC
## A Tree-Folk villager going about their day: farmers hoe, shopkeepers call
## out their wares, Rootwardens patrol, children chase each other, elders sit.
## Built in code so any map can be populated:
##   Resident.make("work", 0, "Hollis", ["Rain's coming."]).with_folk("farmer_hollis")
## `folk` names an animated character in assets/characters/folk/ (farmers,
## gardeners, children, the Elder). The nine painted portraits on the villager
## sheet (`look`) are the market merchants: only Merchant uses them.
## Talking to them plays `lines`; walking near them makes them speak a short
## bark over their head now and then.

signal work_stroke
var work_site := Vector2.INF

const SHEET := preload("res://assets/characters/villagers/villagers.png")
## The nine painted villagers on the sheet: region, scale.
const LOOKS := [
	[Rect2(154, 214, 162, 283), 0.601],
	[Rect2(476, 203, 240, 298), 0.57],
	[Rect2(914, 184, 190, 323), 0.526],
	[Rect2(1359, 191, 197, 306), 0.556],
	[Rect2(124, 605, 215, 296), 0.574],
	[Rect2(431, 561, 169, 344), 0.494],
	[Rect2(805, 554, 266, 346), 0.491],
	[Rect2(1350, 555, 212, 340), 0.5],
	[Rect2(158, 994, 197, 327), 0.52],
]

@export_enum("idle", "wander", "work", "patrol", "play", "shop", "sit") var role := "idle"
@export var look := 0
@export var look_tint := Color.WHITE
@export var size := 1.0
@export var radius := 220.0
@export var barks: PackedStringArray = []
@export var tool := ""   ## "hoe" | "spear" | "basket" | "broom" | ""
## Animated folk character (assets/characters/folk/<folk>/); overrides `look`.
@export var folk := ""
## A scene with an AnimatedSprite2D root to use as the body (e.g. the Rootwarden armour).
@export var sprite_scene := ""
@export var sprite_scale := 1.0
var patrol: Array = []   ## world points for "patrol"

var home := Vector2.ZERO
var _goal := Vector2.ZERO
var _wait := 0.0
var _work := 0.0
var _bark_t := 0.0
var _waddle := 0.0
var _bubble: Label
var _tool_node: Node2D
var _patrol_i := 0
var _stuck := 0.0
var _base_scale := Vector2.ONE


const FOLK_DIR := "res://assets/characters/folk/"


func with_folk(id: String) -> Resident:
	folk = id
	return self


static func make(role_: String, look_: int, name_: String, lines_: Array = [], barks_: Array = []) -> Resident:
	var r := Resident.new()
	r.role = role_
	r.look = look_
	r.display_name = name_
	r.lines = PackedStringArray(lines_)
	r.barks = PackedStringArray(barks_)
	return r


func _init() -> void:
	body_height = 170.0
	move_speed = 120.0
	shadow_size = Vector2(70, 22)


func _ready() -> void:
	if (folk != "" or sprite_scene != "") and get_node_or_null("Sprite") == null:
		var path := sprite_scene if sprite_scene != "" else FOLK_DIR + folk + "/" + folk + "_sprite.tscn"
		var spr := (load(path) as PackedScene).instantiate() as AnimatedSprite2D
		spr.name = "Sprite"
		spr.scale = Vector2.ONE * size * sprite_scale
		spr.modulate = look_tint
		add_child(spr)
		var feet := CollisionShape2D.new()
		var c := CircleShape2D.new()
		c.radius = 22.0 * size
		feet.shape = c
		feet.position = Vector2(0, -6)
		add_child(feet)
		var fr := spr.sprite_frames.get_frame_texture("idle_down", 0) if spr.sprite_frames.has_animation("idle_down") else null
		if fr:
			body_height = fr.get_height() * 0.92 * size * sprite_scale
	elif get_node_or_null("Body") == null and get_node_or_null("Sprite") == null:
		var l: Array = LOOKS[clampi(look, 0, LOOKS.size() - 1)]
		var body := Sprite2D.new()
		body.name = "Body"
		body.texture = SHEET
		body.region_enabled = true
		body.region_rect = l[0]
		var s: float = l[1] * size
		body.scale = Vector2(s, s)
		body.offset = Vector2(0, -(l[0] as Rect2).size.y * 0.5)
		body.modulate = look_tint
		add_child(body)
		var feet := CollisionShape2D.new()
		var c := CircleShape2D.new()
		c.radius = 22.0 * size
		feet.shape = c
		feet.position = Vector2(0, -6)
		add_child(feet)
		body_height = (l[0] as Rect2).size.y * s
	if role == "play":
		move_speed = 210.0
	super._ready()
	_base_scale = _body.scale if _body else Vector2.ONE
	home = global_position
	_goal = home
	_wait = randf_range(0.5, 3.0)
	_bark_t = randf_range(3.0, 12.0)
	add_to_group("residents")
	if tool != "":
		_make_tool()
	if role in ["wander", "play", "patrol"]:
		# Roaming villagers should not block the path; the player walks around them.
		collision_mask = Combat.LAYER_WORLD


func _make_tool() -> void:
	_tool_node = Node2D.new()
	_tool_node.position = Vector2(26 * size, -body_height * 0.42)
	_tool_node.z_index = 1
	add_child(_tool_node)
	_tool_node.draw.connect(func() -> void:
		var ink := Color(0.16, 0.09, 0.13)
		match tool:
			"hoe":
				_tool_node.draw_line(Vector2(0, 40), Vector2(0, -60), ink, 7.0)
				_tool_node.draw_line(Vector2(0, 40), Vector2(0, -60), Color("9a6a3e"), 4.0)
				_tool_node.draw_colored_polygon(PackedVector2Array([Vector2(-3, -62), Vector2(-22, -56), Vector2(-22, -48), Vector2(-3, -52)]), Color("8c97a3"))
			"spear":
				_tool_node.draw_line(Vector2(0, 50), Vector2(0, -100), ink, 7.0)
				_tool_node.draw_line(Vector2(0, 50), Vector2(0, -100), Color("8a5d36"), 4.0)
				_tool_node.draw_colored_polygon(PackedVector2Array([Vector2(0, -128), Vector2(9, -100), Vector2(0, -94), Vector2(-9, -100)]), Color("5fae4b"))
				_tool_node.draw_polyline(PackedVector2Array([Vector2(0, -128), Vector2(9, -100), Vector2(0, -94), Vector2(-9, -100), Vector2(0, -128)]), ink, 2.5)
			"basket":
				_tool_node.draw_circle(Vector2(0, 14), 18.0, ink)
				_tool_node.draw_circle(Vector2(0, 14), 15.0, Color("c8914f"))
				for i in 3:
					_tool_node.draw_circle(Vector2(-8 + i * 8, 2), 6.0, [Color("e4513c"), Color("f2b33d"), Color("7fbf4a")][i])
			"broom":
				_tool_node.draw_line(Vector2(0, 30), Vector2(0, -70), ink, 6.0)
				_tool_node.draw_line(Vector2(0, 30), Vector2(0, -70), Color("a47744"), 3.5)
				_tool_node.draw_colored_polygon(PackedVector2Array([Vector2(-10, 30), Vector2(10, 30), Vector2(16, 60), Vector2(-16, 60)]), Color("d9b25c"))
	)
	_tool_node.queue_redraw()


func _tick(delta: float) -> void:
	move_input = Vector2.ZERO
	match role:
		"wander", "play":
			_roam(delta)
		"patrol":
			_patrol(delta)
		"work":
			_working(delta)
		"shop", "idle", "sit":
			_wait -= delta
			if _wait <= 0.0:
				_wait = randf_range(2.0, 6.0)
				if Game.player and global_position.distance_to((Game.player as Node2D).global_position) < 260.0:
					_face_x(Game.player.global_position.x - global_position.x)
				else:
					_face_x(randf_range(-1, 1))
	_apply_movement(delta, move_speed)
	_animate(delta)
	_barks(delta)


func _roam(delta: float) -> void:
	if Director.busy:
		return
	var to := _goal - global_position
	if to.length() < 14.0 or _stuck > 0.9:
		_stuck = 0.0
		_wait -= delta
		if _wait <= 0.0:
			var r := radius
			_goal = home + Vector2(randf_range(-r, r), randf_range(-r * 0.6, r * 0.6))
			_wait = randf_range(0.2, 0.8) if role == "play" else randf_range(1.5, 5.0)
		else:
			_goal = global_position
		return
	move_input = to.normalized()
	_face_x(to.x)
	# Stuck against a wall: give up on this goal after a moment.
	if get_real_velocity().length() < 8.0:
		_stuck += delta
	else:
		_stuck = 0.0


func _patrol(delta: float) -> void:
	if patrol.is_empty() or Director.busy:
		return
	var target: Vector2 = patrol[_patrol_i]
	var to := target - global_position
	if to.length() < 16.0:
		_wait -= delta
		if _wait <= 0.0:
			_wait = randf_range(1.5, 3.5)
			_patrol_i = (_patrol_i + 1) % patrol.size()
		return
	move_input = to.normalized() * 0.8
	_face_x(to.x)


func _working(delta: float) -> void:
	if work_site.is_finite():
		if Director.busy:
			return
		var travel := work_site + Vector2(46, -29) - global_position
		if travel.length() > 10.0:
			move_input = travel.normalized() * 0.72
			set_facing(move_input)
			_work = 0.0
			return
		set_facing(Vector2.DOWN)
		_work += delta
		if _work >= 1.3:
			_work = 0.0
			if Game.player and global_position.distance_to(Game.player.global_position) < 700.0:
				FX.dust(work_site, Color(0.55, 0.4, 0.25, 0.55), 4)
				Audio.sfx_at("hoe_thunk", work_site, -17.0)
			work_stroke.emit()
		return
	_work += delta
	if _work > 1.3:
		_work = 0.0
		if tool == "hoe" or folk.begins_with("gardener"):
			FX.dust(global_position + Vector2(40 * (-1.0 if facing.x < 0.0 else 1.0), 0), Color(0.55, 0.4, 0.25, 0.7))
			if Game.player and global_position.distance_to((Game.player as Node2D).global_position) < 700.0:
				Audio.sfx_at("hoe_thunk", global_position, -14.0)
		if randf() < 0.12:
			_goal = home + Vector2(randf_range(-radius, radius), randf_range(-radius * 0.4, radius * 0.4))
	var to := _goal - global_position
	if to.length() > 14.0:
		move_input = to.normalized() * 0.6
		_face_x(to.x)


func _face_x(dx: float) -> void:
	if absf(dx) < 1.0:
		return
	if sprite:
		if move_input.length() > 0.1:
			set_facing(move_input)
		else:
			set_facing(Vector2(signf(dx), 0.4))
		return
	if _body == null:
		return
	_body.flip_h = dx < 0.0
	if _tool_node:
		_tool_node.position.x = absf(_tool_node.position.x) * (-1.0 if dx < 0.0 else 1.0)
		_tool_node.scale.x = -1.0 if dx < 0.0 else 1.0


func _animate(delta: float) -> void:
	var moving := velocity.length() > 20.0
	if sprite:
		if moving:
			play_anim("run", false, 1.4 if role == "play" else 1.0)
		elif role == "work" and has_anim("work_down"):
			play_anim("work")
		else:
			play_anim("idle")
		return
	if _body == null:
		return
	if moving:
		_waddle += delta * (16.0 if role == "play" else 10.0)
		_body.rotation = sin(_waddle) * 0.07
		_body.position.y = -absf(sin(_waddle)) * 6.0
	else:
		_body.rotation = lerpf(_body.rotation, 0.0, delta * 8.0)
		_body.position.y = lerpf(_body.position.y, 0.0, delta * 8.0)
	if role == "work" and not moving and _tool_node:
		var swing := sin(clampf(_work / 0.35, 0.0, 1.0) * PI)
		_tool_node.rotation = -swing * 0.9 * _tool_node.scale.x
		_body.rotation = swing * 0.08 * (-1.0 if _body.flip_h else 1.0)
	elif _tool_node:
		_tool_node.rotation = sin(_waddle) * 0.1 if moving else 0.0


func _barks(delta: float) -> void:
	if Audio.nature_only:
		return
	if barks.is_empty() or Director.busy:
		return
	_bark_t -= delta
	if _bark_t > 0.0:
		return
	_bark_t = randf_range(7.0, 16.0) if role != "shop" else randf_range(5.0, 10.0)
	if Game.player == null or global_position.distance_to((Game.player as Node2D).global_position) > 650.0:
		return
	say_bubble(barks[randi() % barks.size()])


## Short floating line over the head (not a dialogue box).
func say_bubble(text: String, hold := 2.6) -> void:
	if is_instance_valid(_bubble):
		_bubble.queue_free()
	_bubble = Label.new()
	_bubble.text = text
	_bubble.add_theme_font_override("font", FX.ui_font())
	_bubble.add_theme_font_size_override("font_size", 26)
	_bubble.add_theme_color_override("font_color", Color("fff6e2"))
	_bubble.add_theme_color_override("font_outline_color", Color(0.12, 0.05, 0.12))
	_bubble.add_theme_constant_override("outline_size", 10)
	_bubble.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bubble.size = Vector2(460, 40)
	_bubble.position = Vector2(-230, -body_height - 64)
	_bubble.z_index = 90
	_bubble.z_as_relative = false
	_bubble.modulate.a = 0.0
	add_child(_bubble)
	var b := _bubble
	var t := b.create_tween()
	t.tween_property(b, "modulate:a", 1.0, 0.25)
	t.parallel().tween_property(b, "position:y", b.position.y - 10.0, 0.25)
	t.tween_interval(hold)
	t.tween_property(b, "modulate:a", 0.0, 0.4)
	t.tween_callback(b.queue_free)
