extends Node2D
## The painted sheets include the rod, line, bobber and fish in each frame.
## Render the rod up to its tip, then run the line to the actual water sample.
const KNATE := preload("res://assets/characters/knate_fishing/knate_fishing.png")
const ELARA := preload("res://assets/characters/elara_fishing/elara_fishing_atlas.png")
const VERTICAL := preload("res://assets/characters/fishing/vertical.png")
const LAND_TIME := 0.92
enum Phase { WAIT, BITE, REEL, LAND, MISS }

# Feet and tip in atlas pixels. Origins follow the boots through the skid.
const KNATE_POSES := [
	Vector4(270,232,464,82), Vector4(1063,233,1261,79), Vector4(1845,237,2023,94),
	Vector4(2456,242,2647,111), Vector4(3180,239,3430,156),
	Vector4(277,642,503,532), Vector4(1090,636,1322,530), Vector4(1913,644,2153,541),
	Vector4(2574,646,2800,540), Vector4(3255,645,3483,541), Vector4(344,1034,579,932),
	Vector4(1101,1044,1277,814), Vector4(1959,1039,2129,802), Vector4(2794,1038,2965,802),
	Vector4(257,1534,386,1188), Vector4(1355,1540,1405,1207),
]
const ELARA_POSES := [
	Vector4(1371,412,1529,295), Vector4(1805,412,1973,290), Vector4(70,412,246,298),
	Vector4(2566,132,2761,24), Vector4(2240,412,2443,343),
	Vector4(1598,147,1742,46), Vector4(3009,144,3178,47), Vector4(3541,150,3701,47),
	Vector4(504,424,680,324), Vector4(940,424,1116,324), Vector4(2127,147,2296,50),
	Vector4(95,245,223,62), Vector4(700,245,833,62), Vector4(1156,245,1292,62),
]
const ELARA_FISH := [Rect2(376,162,140,75), Rect2(951,134,110,89), Rect2(1410,104,102,105)]
const FISH := [Rect2(1487,934,153,97), Rect2(2278,882,144,107), Rect2(3116,861,130,125),
	Rect2(611,1247,83,145), Rect2(1632,1200,131,111)]
# Foot baselines and hand grips measured in the four rows of vertical.png.
const BASES := [292, 288, 288, 291, 605, 599, 601, 601, 918, 914, 915, 918, 1229, 1228, 1227, 1227]
const GRIPS := [Vector2(0,-66), Vector2(4,-20), Vector2(10,-99), Vector2(65,-133),
	Vector2(0,-55), Vector2(4,-27), Vector2(10,-98), Vector2(68,-137)]
var phase := Phase.WAIT
var elapsed := 0.0
var elara := false
var target: Vector2


func setup(player: Actor, water: Vector2, partner_is_elara := false) -> void:
	elara = player.character_id == "elara" if player is Player else partner_is_elara
	player.add_child(self)
	scale.x = -1.0 if water.x < player.global_position.x else 1.0
	target = to_local(water)


func change(next: Phase) -> void:
	phase = next
	elapsed = 0.0
	queue_redraw()


func _process(delta: float) -> void:
	elapsed += delta
	queue_redraw()


func _frame() -> int:
	match phase:
		Phase.WAIT:
			if elapsed < 0.32:
				return [13, 0, 1, 2][int(elapsed * 12.5)]
			return [2, 3, 2, 1, 0, 1][int((elapsed - 0.32) * 4) % 6]
		Phase.BITE:
			return [4, 5, 6, 7][mini(3, int(elapsed * 10))]
		Phase.REEL:
			return [8, 9, 10, 9, 8, 5][int(elapsed * 9) % 6]
		Phase.LAND:
			return mini(13 if elara else 15, 10 + int(elapsed * 8))
	return 3 if elapsed < 0.14 else 0


func _draw() -> void:
	if absf(target.y) >= absf(target.x):
		_draw_vertical()
	else:
		_draw_side()


func _vertical_body(cell: int, offset_y: float) -> void:
	var source := Rect2(313.5 * (cell % 4), 313.5 * (cell / 4), 313.5, 313.5)
	var pivot := Vector2(156.75, BASES[cell] - source.position.y)
	var k := 0.68 if elara else 0.71
	draw_texture_rect_region(VERTICAL, Rect2(-pivot * k + Vector2(0, offset_y), source.size * k), source)


func _draw_vertical() -> void:
	var up := target.y < 0
	var pose := 0
	var strain := 0.0
	var lift := 0.0
	match phase:
		Phase.WAIT:
			lift = 1.0 - smoothstep(0.0, 0.34, elapsed)
			pose = 2 if elapsed < 0.13 else 0
		Phase.BITE:
			pose = 1
			strain = smoothstep(0.0, 0.13, elapsed)
		Phase.REEL:
			strain = 0.5 + 0.5 * cos(elapsed * 9.0)
			pose = 1 if strain > 0.72 else 2
		Phase.LAND:
			pose = 2 if elapsed < 0.28 else 3
			lift = smoothstep(0.0, 0.53, elapsed)
		Phase.MISS:
			lift = smoothstep(0.0, 0.52, elapsed)
	var cell := (8 if elara else 0) + (4 if up else 0) + pose
	var bounce := -sin(lift * PI) * 8.0 if phase == Phase.LAND else 0.0
	var hand: Vector2 = GRIPS[(4 if elara else 0) + pose] * (0.68 if elara else 0.71)
	hand.y += bounce
	if up:
		hand = Vector2(44, -95) if pose != 3 else Vector2(38, -82)
	var reach := clampf(absf(target.y) * 0.44, 50, 138)
	var low := Vector2(83 + target.x * 0.18, -240 if up else reach - 44)
	var high := Vector2(160, -272 if up else -201)
	var tip := low.lerp(high, lift) + Vector2(6 * sin(elapsed * 4), strain * 31 + sin(elapsed * 6) * 4)
	var bend := hand.lerp(tip, 0.5) + Vector2(45, -39 - strain * 19)
	if not up:
		_vertical_body(cell, bounce)
	_draw_line_and_catch(tip)
	for layer in 3:
		var last := hand
		for j in range(1, 16):
			var u := j / 15.0
			var pt := hand.lerp(bend, u).lerp(bend.lerp(tip, u), u)
			var thickness := lerpf(12, 4, u)
			var ink: Color = [Color("200f1d"), Color("98485f"), Color("e59999")][layer]
			var w: float = [thickness, thickness - 3, 1.3][layer]
			draw_line(last, pt, ink, w, true)
			last = pt
	if up:
		_vertical_body(cell, bounce)


func _draw_side() -> void:
	var i := _frame()
	var data: Vector4 = ELARA_POSES[i] if elara else KNATE_POSES[i]
	var feet := Vector2(data.x, data.y)
	var tip := Vector2(data.z, data.w)
	var left := feet.x - (100 if elara else 138)
	if i == 7 or i == 10:
		left = feet.x - (166 if elara else 202)
	left = maxf(0, left)
	if elara and i == 12:
		left = 605
	if elara and i == 13:
		left = 1062
	var top: float = (280 if feet.y > 300 else 0) if elara else feet.y - (370 if i >= 14 else 250)
	var region := Rect2(Vector2(left, maxf(0, top)), Vector2.ZERO)
	region.end = Vector2(tip.x + 1, feet.y + (10 if not elara else 4))
	var factor := 1.2 if elara else 0.94
	var end := (tip - feet) * factor
	_draw_line_and_catch(end)
	var sheet := ELARA if elara else KNATE
	# The vertical rod ends inside the silhouette on Knate's final pose.
	if not elara and i == 15:
		var sleeve := Rect2(1406, 1320, 55, 230)
		draw_texture_rect_region(sheet, Rect2((sleeve.position - feet) * factor, sleeve.size * factor), sleeve)
	draw_texture_rect_region(sheet, Rect2((region.position - feet) * factor, region.size * factor), region)


func _draw_line_and_catch(end: Vector2) -> void:
	var bob := target + Vector2(0, sin(elapsed * 5.0) * 3.0)
	if phase == Phase.WAIT and elapsed < 0.44:
		var cast := clampf((elapsed - 0.08) / 0.36, 0, 1)
		bob = end.lerp(target, cast) + Vector2.UP * sin(PI * cast) * 62.0
	elif phase == Phase.BITE or phase == Phase.REEL:
		bob = target + Vector2(6 * sin(elapsed * 16), 4 + sin(elapsed * 22) * 4)
	elif phase == Phase.LAND or phase == Phase.MISS:
		var pull := minf(1, elapsed / 0.61)
		bob = target.lerp(end + Vector2(55, 12), pull) + Vector2.UP * sin(PI * pull) * 62
	var middle := end.lerp(bob, 0.5) + Vector2.DOWN * (3 if phase == Phase.REEL else 15)
	var line := PackedVector2Array()
	for j in 13:
		var u := j / 12.0
		line.append(end.lerp(middle, u).lerp(middle.lerp(bob, u), u))
	draw_polyline(line, Color(0.12, 0.07, 0.12, 0.85), 2.8, true)
	draw_polyline(line, Color(1, 0.97, 0.84, 0.9), 1.2, true)
	if phase == Phase.LAND:
		var frames := ELARA_FISH if elara else FISH
		var fish: Rect2 = frames[mini(frames.size() - 1, int(elapsed * 8))]
		draw_texture_rect_region(ELARA if elara else KNATE, Rect2(bob - Vector2(6, 14), fish.size * 0.7), fish)
	elif phase != Phase.MISS:
		draw_texture_rect_region(KNATE, Rect2(bob - Vector2(11, 13), Vector2(22, 26)), Rect2(633, 236, 24, 28))
