@tool
class_name EpisodeCard
extends Button
## Editable episode text with a sketched focus marker.

@export var chapter := "":
	set(v):
		chapter = v
		_apply()
@export var title := "Episode":
	set(v):
		title = v
		_apply()
@export_multiline var subtitle := "":
	set(v):
		subtitle = v
		_apply()
var selected := false:
	set(value):
		selected = value
		_apply()


func _ready() -> void:
	for state in ["normal", "hover", "focus", "pressed", "disabled"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	%Chapter.add_theme_font_override("font", preload("res://assets/fonts/Poppins-Bold.ttf"))
	%Title.add_theme_font_override("font", preload("res://assets/fonts/Caveat.ttf"))
	%Subtitle.add_theme_font_override("font", preload("res://assets/fonts/Poppins-Regular.ttf"))
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	_apply()


func _apply() -> void:
	if not is_node_ready():
		return
	%Chapter.text = chapter
	%Title.text = title
	%Subtitle.text = subtitle
	%Chapter.add_theme_color_override("font_color", Color("ffcc93") if selected else Color("bbc8c7"))
	%Title.add_theme_color_override("font_color", Color("fff5df") if selected else Color("dae2df"))
	%Subtitle.add_theme_color_override("font_color", Color("f2ede1") if selected else Color("bdcac9"))
	queue_redraw()


func _draw() -> void:
	if not selected or not is_node_ready():
		return
	var ink := Color("ffcc93")
	var w := minf(size.x, %Title.get_theme_font("font").get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 59).x + 21)
	var y := size.y * 0.70
	draw_polyline(PackedVector2Array([Vector2(-3,y), Vector2(w*0.32,y-3), Vector2(w*0.8,y-1),Vector2(w,y+2),Vector2(w*0.66,y+1)]),ink,2.3,true)
	if has_focus():
		draw_polyline(PackedVector2Array([Vector2(-62,84),Vector2(-18,80),Vector2(-37,68),Vector2(-18,80),Vector2(-37,96)]),ink,3.7,true)
