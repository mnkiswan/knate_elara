class_name SledRun
extends Control
## Episode II set piece: the escape down the castle's ice chute on a supply sled
## while Isolde's avalanche chases from above.
##
##  * Left / Right switch between three lanes (keyboard, pad or touch stick).
##  * Attack: Elsin shoots an arrow down the current lane and shatters ice gates.
##  * Boulders and closed gates slow you down; the avalanche gains on you.
##  * Grain sacks on the track are picked up (and buy a little distance).
##  * Caught by the avalanche: the run restarts. You can never fail for good,
##    and after two catches the track gets easier.

signal finished(success: bool)

const T = preload("res://src/ui/theme_builder.gd")
const Layouts = preload("res://src/levels/snow_layouts.gd")
const FOLDER := "res://assets/snow_realm/"

const RUN_LENGTH := 42.0          ## seconds of riding at full speed
const LANE_GAP := 250.0
const TRACK_W := 820.0
const SCROLL := 880.0             ## px/s at full speed
const SLED_Y := 0.70              ## fraction of the screen height

var lane := 1
var progress := 0.0
var lead := 1.0                   ## avalanche distance: 1 = safe, 0 = caught
var sacks := 0
var retries := 0

var _speed := 1.0
var _x := 0.0
var _scroll := 0.0
var _objects: Array = []          ## {node, kind, lane, alive}
var _trees: Array = []
var _arrows: Array = []
var _spawn_t := 1.2
var _tree_t := 0.0
var _arrow_cd := 0.0
var _crash_t := 0.0
var _axis_prev := 0.0
var _state := "ride"              ## ride | caught | done
var _state_t := 0.0
var _rng := RandomNumberGenerator.new()

var _sled: Node2D
var _knate: AnimatedSprite2D
var _wall: Polygon2D
var _edge: Line2D
var _meter: ProgressBar
var _lead_bar: ProgressBar
var _sack_label: Label
var _banner: Label
var _tex := {}


func _ready() -> void:
	add_to_group("sled_run")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = T.get_theme()
	clip_contents = true
	_rng.randomize()
	_load_textures()
	_build_sled()
	_wall = Polygon2D.new()
	_wall.color = Color("#f8fbff")
	_wall.z_index = 30
	add_child(_wall)
	_edge = Line2D.new()
	_edge.width = 10.0
	_edge.default_color = Color("#7d94b5")
	_edge.z_index = 31
	add_child(_edge)
	_build_hud()
	_show_banner("RUN!  Steer left / right · " + UI.key_label("attack") + ": Elsin shoots the ice gates", 3.0)
	Audio.sfx("boom", -4.0)


# ------------------------------------------------------------------ setup
func _atlas(path: String, region: Rect2) -> AtlasTexture:
	var a := AtlasTexture.new()
	a.atlas = load(path)
	a.filter_clip = true
	a.region = region
	return a


func _load_textures() -> void:
	var rocks: Texture2D = load(FOLDER + "references/SnowRegionAssets1.png")
	var rs := rocks.get_size()
	_tex.boulder = _atlas(FOLDER + "references/SnowRegionAssets1.png",
		Rect2(Vector2(.026, .58) * rs, Vector2(.44, .37) * rs))
	_tex.tree = _atlas("res://assets/props/snow_trees.png", Rect2(0, 0, 329, 393))
	var props: Texture2D = load(FOLDER + "castle/props.png")
	var k := props.get_size() / Vector2(3583, 2846)
	for id in ["gate_closed", "barrel", "crates", "cask"]:
		var e: Array = Layouts.ATLAS[id]
		_tex[id] = _atlas(FOLDER + "castle/props.png",
			Rect2(Vector2(e[0], e[1]) * k, Vector2(e[2], e[3]) * k))
	_tex.arrow = load("res://assets/fx/arrow.png")


func _sprite(tex: Texture2D, width: float) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.scale = Vector2.ONE * (width / tex.get_width())
	return s


func _build_sled() -> void:
	_sled = Node2D.new()
	_sled.z_index = 20
	add_child(_sled)
	var shadow := Polygon2D.new()
	shadow.color = Color(0.1, 0.12, 0.25, 0.25)
	shadow.polygon = _ellipse(Vector2(0, 40), 120, 26)
	_sled.add_child(shadow)
	var runners := Polygon2D.new()
	runners.color = Color("#5b3a24")
	runners.polygon = PackedVector2Array([Vector2(-95, -30), Vector2(95, -30), Vector2(110, 20),
		Vector2(95, 40), Vector2(-95, 40), Vector2(-110, 20)])
	_sled.add_child(runners)
	var deck := Polygon2D.new()
	deck.color = Color("#8a5a35")
	deck.polygon = PackedVector2Array([Vector2(-88, -24), Vector2(88, -24), Vector2(88, 22), Vector2(-88, 22)])
	_sled.add_child(deck)
	var load_ := _sprite(_tex.cask, 100)
	load_.position = Vector2(-45, -35)
	_sled.add_child(load_)
	var box := _sprite(_tex.crates, 70)
	box.position = Vector2(55, -30)
	_sled.add_child(box)
	_knate = load("res://assets/characters/knate/knate_sprite.tscn").instantiate()
	_knate.scale = Vector2(0.78, 0.78)
	_knate.position = Vector2(0, 10)
	_knate.play("idle_down")
	_sled.add_child(_knate)


func _build_hud() -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", T.panel(Color(0.07, 0.03, 0.11, 0.88), T.GOLD_DIM, 18, 2, 18))
	panel.position = Vector2(36, 28)
	panel.z_index = 40
	add_child(panel)
	var top := VBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	panel.add_child(top)
	top.add_child(T.label("The Ice Chute", 34, T.GOLD, T.serif))
	top.add_child(T.label("Distance to the gate", 20, T.INK))
	_meter = _bar(Color(0.55, 0.85, 1.0))
	top.add_child(_meter)
	top.add_child(T.label("Avalanche gap", 20, T.INK))
	_lead_bar = _bar(Color(1.0, 0.55, 0.45))
	top.add_child(_lead_bar)
	_sack_label = T.label("Supplies saved: 0", 22, T.INK)
	top.add_child(_sack_label)
	_banner = T.label("", 40, Color("#2a1b40"), T.serif)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.z_index = 45
	add_child(_banner)


func _bar(c: Color) -> ProgressBar:
	var b := ProgressBar.new()
	b.custom_minimum_size = Vector2(360, 18)
	b.show_percentage = false
	b.max_value = 1.0
	var fill := StyleBoxFlat.new()
	fill.bg_color = c
	fill.set_corner_radius_all(8)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.05, 0.05, 0.12, 0.7)
	bg.set_corner_radius_all(8)
	b.add_theme_stylebox_override("fill", fill)
	b.add_theme_stylebox_override("background", bg)
	return b


func _show_banner(text: String, time := 1.6) -> void:
	_banner.text = text
	_banner.modulate.a = 1.0
	var t := create_tween()
	t.tween_interval(time)
	t.tween_property(_banner, "modulate:a", 0.0, 0.5)


static func _ellipse(c: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


# ------------------------------------------------------------------- loop
func _cx() -> float:
	return size.x * 0.5


func _lane_x(l: int) -> float:
	return _cx() + (l - 1) * LANE_GAP


func _process(delta: float) -> void:
	_state_t -= delta
	match _state:
		"caught":
			if _state_t <= 0.0:
				_restart()
			_layout()
			return
		"done":
			return
	_read_input()
	_crash_t = maxf(0.0, _crash_t - delta)
	_arrow_cd = maxf(0.0, _arrow_cd - delta)
	_speed = move_toward(_speed, 1.0, delta * 0.55)
	var px := _speed * SCROLL * delta
	_scroll += px
	progress += _speed * delta
	lead = clampf(lead + (_speed - 0.9) * 0.22 * delta, 0.0, 1.0)
	_x = lerpf(_x, _lane_x(lane), minf(1.0, delta * 14.0))
	_spawn(delta)
	_move_objects(px, delta)
	_move_arrows(delta)
	_layout()
	queue_redraw()
	if lead <= 0.0:
		_caught()
	elif progress >= RUN_LENGTH:
		_win()


func _read_input() -> void:
	var axis := Input.get_axis("move_left", "move_right")
	if (Input.is_action_just_pressed("move_left") or (axis < -0.5 and _axis_prev >= -0.5)) and lane > 0:
		lane -= 1
		Audio.sfx("dash", -10.0)
	elif (Input.is_action_just_pressed("move_right") or (axis > 0.5 and _axis_prev <= 0.5)) and lane < 2:
		lane += 1
		Audio.sfx("dash", -10.0)
	_axis_prev = axis
	if Input.is_action_just_pressed("attack") and _arrow_cd <= 0.0:
		_shoot()


func _spawn(delta: float) -> void:
	_tree_t -= delta
	if _tree_t <= 0.0:
		_tree_t = _rng.randf_range(0.18, 0.4)
		var t := _sprite(_tex.tree, _rng.randf_range(120, 190))
		var side := -1.0 if _rng.randf() < 0.5 else 1.0
		t.position = Vector2(_cx() + side * (TRACK_W * 0.5 + _rng.randf_range(60, 380)), size.y + 200)
		t.z_index = 10
		add_child(t)
		_trees.append(t)
	if progress > RUN_LENGTH - 2.5:
		return
	_spawn_t -= delta * _speed
	if _spawn_t > 0.0:
		return
	var easy := retries >= 2
	_spawn_t = _rng.randf_range(1.05, 1.45) if not easy else _rng.randf_range(1.4, 1.8)
	var open_lane := _rng.randi_range(0, 2)
	var roll := _rng.randf()
	if roll < (0.22 if easy else 0.38) and progress > 4.0:
		# Gate row: a closed ice gate in one lane, rocks in the others. Shoot it!
		for l in 3:
			_add_object("gate" if l == open_lane else "boulder", l)
	else:
		var blocks := 1 if (easy or _rng.randf() < 0.55) else 2
		var lanes := [0, 1, 2]
		lanes.erase(open_lane)
		lanes.shuffle()
		for i in blocks:
			_add_object("boulder", lanes[i])
		if _rng.randf() < 0.6:
			_add_object("sack", open_lane)


func _add_object(kind: String, l: int) -> void:
	var tex: Texture2D = {"boulder": _tex.boulder, "gate": _tex.gate_closed, "sack": _tex.barrel}[kind]
	var width: float = {"boulder": 170.0, "gate": 200.0, "sack": 70.0}[kind]
	var s := _sprite(tex, width)
	if kind == "gate":
		s.modulate = Color(0.75, 0.9, 1.2)
	s.position = Vector2(_lane_x(l), size.y + 140)
	s.z_index = 15
	add_child(s)
	_objects.append({"node": s, "kind": kind, "lane": l})


func _move_objects(px: float, _delta: float) -> void:
	var sy := size.y * SLED_Y
	for t in _trees.duplicate():
		t.position.y -= px
		if t.position.y < -250:
			_trees.erase(t)
			t.queue_free()
	for o in _objects.duplicate():
		var n: Sprite2D = o.node
		n.position.x = _lane_x(o.lane)
		n.position.y -= px
		if absf(n.position.y - sy) < 55.0 and o.lane == lane and absf(_x - _lane_x(lane)) < 120.0:
			_hit(o)
			continue
		if n.position.y < -200:
			_objects.erase(o)
			n.queue_free()


func _hit(o: Dictionary) -> void:
	_objects.erase(o)
	var n: Sprite2D = o.node
	if o.kind == "sack":
		sacks += 1
		lead = minf(1.0, lead + 0.03)
		_sack_label.text = "Supplies saved: %d" % sacks
		Audio.sfx("pickup", -4.0)
		n.queue_free()
		return
	# Boulder or closed gate: crash.
	_speed = 0.3
	_crash_t = 0.6
	lead -= 0.24 if retries < 2 else 0.16
	Audio.sfx("hit_heavy", -2.0)
	Game.shake(0.4)
	var t := create_tween()
	t.tween_property(n, "modulate:a", 0.0, 0.25)
	t.tween_callback(n.queue_free)


func _shoot() -> void:
	_arrow_cd = 0.45
	var a := _sprite(_tex.arrow, 26)
	a.rotation = 0.0   # the arrow art points down
	a.position = Vector2(_lane_x(lane), size.y * SLED_Y + 30)
	a.modulate = Color(0.85, 0.95, 1.2)
	a.z_index = 25
	add_child(a)
	_arrows.append({"node": a, "lane": lane})
	Audio.sfx("swing", -6.0)


func _move_arrows(delta: float) -> void:
	for ar in _arrows.duplicate():
		var n: Sprite2D = ar.node
		n.position.y += 1900.0 * delta
		var hit := false
		for o in _objects:
			if o.kind == "gate" and o.lane == ar.lane and absf(o.node.position.y - n.position.y) < 70.0:
				_objects.erase(o)
				var g: Sprite2D = o.node
				Audio.sfx("metal_break", -4.0)
				var t := create_tween().set_parallel()
				t.tween_property(g, "scale", g.scale * 1.4, 0.25)
				t.tween_property(g, "modulate:a", 0.0, 0.25)
				t.chain().tween_callback(g.queue_free)
				hit = true
				break
		if hit or n.position.y > size.y + 60:
			_arrows.erase(ar)
			n.queue_free()


func _layout() -> void:
	var sy := size.y * SLED_Y
	var jitter := Vector2(_rng.randf_range(-6, 6), _rng.randf_range(-3, 3)) if _crash_t > 0.0 else Vector2.ZERO
	_sled.position = Vector2(_x, sy) + jitter
	_sled.rotation = clampf((_lane_x(lane) - _x) / 600.0, -0.25, 0.25)
	# The avalanche's lower edge: near the top when safe, at the sled when caught.
	var edge := lerpf(sy - 60.0, 70.0, lead)
	var pts := PackedVector2Array([Vector2(-20, -20), Vector2(size.x + 20, -20)])
	var steps := 24
	for i in range(steps, -1, -1):
		var x := size.x * i / float(steps)
		var wave := sin(x * 0.012 + _scroll * 0.004) * 26.0 + sin(x * 0.031 + _scroll * 0.009) * 12.0
		pts.append(Vector2(x, edge + wave))
	_wall.polygon = pts
	_edge.points = pts.slice(2)
	_meter.value = clampf(progress / RUN_LENGTH, 0.0, 1.0)
	_lead_bar.value = lead
	_banner.position = Vector2(_cx() - 700, size.y * 0.42)
	_banner.size = Vector2(1400, 60)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#aebfd6"))
	var left := _cx() - TRACK_W * 0.5
	draw_rect(Rect2(left, 0, TRACK_W, size.y), Color("#dde8f5"))
	draw_rect(Rect2(left - 14, 0, 14, size.y), Color("#9fb3cc"))
	draw_rect(Rect2(left + TRACK_W, 0, 14, size.y), Color("#9fb3cc"))
	# Scrolling lane marks and speed streaks.
	var off := fmod(_scroll, 140.0)
	for side in [-0.5, 0.5]:
		var x: float = _cx() + LANE_GAP * side
		var y := -off
		while y < size.y:
			draw_line(Vector2(x, y), Vector2(x, y + 60), Color(0.62, 0.72, 0.86, 0.6), 4.0)
			y += 140.0
	var off2 := fmod(_scroll * 1.6, 90.0)
	for i in 9:
		var sx := left + 40 + i * (TRACK_W - 80) / 8.0
		var sy := fmod(i * 233.0 - off2 * (1.0 + i % 3), size.y + 90)
		if sy < 0:
			sy += size.y + 90
		draw_line(Vector2(sx, sy), Vector2(sx, sy + 34), Color(1, 1, 1, 0.65), 2.0)


# ---------------------------------------------------------------- outcomes
func _caught() -> void:
	_state = "caught"
	_state_t = 1.6
	retries += 1
	Audio.sfx("boom", -2.0)
	Game.shake(0.8)
	_show_banner("The avalanche caught you! Again…" if retries < 2 else "Again! (The chute gets a little kinder.)", 1.2)


func _restart() -> void:
	_state = "ride"
	progress = 0.0
	lead = 1.0
	_speed = 1.0
	sacks = 0
	_sack_label.text = "Supplies saved: 0"
	_spawn_t = 1.4
	for o in _objects:
		o.node.queue_free()
	_objects.clear()
	for ar in _arrows:
		ar.node.queue_free()
	_arrows.clear()


func _win() -> void:
	_state = "done"
	Audio.sfx("quest_done")
	_show_banner("Out of the chute!  Supplies saved: %d" % sacks, 1.6)
	await get_tree().create_timer(2.0).timeout
	finished.emit(true)
	queue_free()


## Test / skip hook: finish the run at once.
func win() -> void:
	if _state == "done":
		return
	progress = RUN_LENGTH
	_win()
