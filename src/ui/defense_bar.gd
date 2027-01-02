extends Control
## Owned by the basement encounter, drawn above the action in the existing HUD.
const T := preload("res://src/ui/theme_builder.gd")
var sacrifice := false
var hp := 0
var maximum := 1
var direction := Vector2.ZERO
var reset_fraction := 0.0
var hits := 0
var threshold := 3
var recovery := 0.0
var progress := 0.0
var _trail := 0.0
var _impact := 0.0
var _panel := T.panel(Color("190f25ef"), T.GOLD_DIM, 16, 2, 9)


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	anchor_left = 0.5
	anchor_right = 0.5
	offset_left = -350
	offset_right = 350
	offset_top = 20
	offset_bottom = 144


func health(value: int, total: int) -> void:
	if value < hp:
		_impact = 0.52
	else:
		_trail = value
	hp = value
	maximum = total
	queue_redraw()


func _process(delta: float) -> void:
	_impact = maxf(0.0, _impact - delta)
	if _impact < 0.25:
		_trail = move_toward(_trail, hp, delta * maximum * 0.45)
	queue_redraw()


func _draw() -> void:
	var danger := sacrifice or recovery > 0.0 or hits > 0
	var accent := Color("ffac89") if danger else Color("d4bcff")
	_panel.border_color = T.GOLD_DIM.lerp(T.DANGER, _impact * 1.8)
	draw_style_box(_panel, Rect2(Vector2.ZERO, size))
	draw_string(T.serif, Vector2(22,34), "Grandpa’s last strength" if sacrifice else "Protect Grandpa", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, T.GOLD)
	draw_string(T.sans_bold, Vector2(20,34), "%d / %d HP" % [hp, maximum], HORIZONTAL_ALIGNMENT_RIGHT, 658, 21, T.INK)
	var bar := Rect2(22,46,656,20)
	draw_rect(bar.grow(2), T.GOLD_DIM)
	draw_rect(bar, Color("391824"))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * _trail / maximum,20)), Color("ffcb80"))
	var fill := Color("db4359").lerp(Color("ffcec0"), _impact)
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * hp / maximum,20)), fill)
	for i in range(1, maximum):
		var x := bar.position.x + bar.size.x * i / maximum
		draw_line(Vector2(x,46), Vector2(x,66), Color("41142699"), 2)
	var stage := mini(3, int(progress * 4.0))
	var status := "Lighting circle %d of 4   •   %s" % [stage + 1, ["North", "East", "South", "West"][stage]]
	if progress >= 1.0:
		status = "All four circles lit"
	if sacrifice:
		status = "The portal is drawing on his life"
		if hp == 1:
			draw_rect(Rect2(bar.position, Vector2(bar.size.x / maximum,20)), Color(1,0.75,0.62,0.3+0.25*sin(Time.get_ticks_msec()*0.009)))
	elif recovery > 0:
		status = "Ritual interrupted  •  Protect Grandpa for %.1f s" % (ceilf(recovery * 10.0) / 10.0)
	elif hits > 0:
		status = "Circle %d of 4  •  %d of %d hits before interruption" % [stage + 1, hits, threshold]
	draw_string(T.sans_bold, Vector2(22,94), status, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, accent)
	draw_string(T.sans_bold, Vector2(22,94), "%d%%" % int(progress * 100), HORIZONTAL_ALIGNMENT_RIGHT, 656, 19, accent)
	for i in 4:
		var x := 22 + 166 * i
		var amount := clampf(progress * 4.0 - i, 0.0, 1.0)
		draw_rect(Rect2(x,104,158,7), Color("493652"))
		draw_rect(Rect2(x,104,158 * amount,7), Color("8aefff") if amount >= 1.0 else accent)

	if sacrifice:
		return
	if hits > 0:
		for i in threshold:
			draw_circle(Vector2(510+24*i,87),7,accent if i < hits else Color("63445b"))
		draw_rect(Rect2(502,98,65 * reset_fraction,3),accent)
	if direction != Vector2.ZERO:
		var center := get_viewport_rect().size * 0.5
		var tip := center - global_position + direction * (center.y - 174.0)
		var wing := direction.orthogonal() * 14.0
		var tail := tip - direction * 24.0
		draw_polyline(PackedVector2Array([tail+wing,tip,tail-wing]),Color("30192a"),12,true)
		draw_polyline(PackedVector2Array([tail+wing,tip,tail-wing]),Color("ffd077"),6,true)
