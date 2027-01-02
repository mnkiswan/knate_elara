extends CanvasLayer
## Location title over the live clearing. The camera drives every cue.
const GOLD := Color("ffdc8c")
var _sun := ShaderMaterial.new()
var _progress := 0.0
var _title := Control.new()


func _ready() -> void:
	layer = 60
	var veil := ColorRect.new()
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sun.shader = preload("res://shaders/heartwood_dawn.gdshader")
	veil.material = _sun
	add_child(veil)
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.set_anchors_preset(Control.PRESET_CENTER)
	add_child(_title)
	_title.draw.connect(_ornament)
	_caption("T H E    F O R E S T    R E A L M", 24, ThemeBuilder.sans_bold, GOLD, -102)
	_caption("Heartwood", 122, ThemeBuilder.serif, Color("fff5d9"), -6)
	_caption("Chapter I   ·   The Girl of the Vines", 36, ThemeBuilder.serif, GOLD, 152)
	advance(0.0)


func _caption(words: String, pixels: int, font: Font, ink: Color, y: float) -> void:
	var label := ThemeBuilder.label(words, pixels, ink, font)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_shadow_color", Color(0.01, 0.07, 0.05, 0.7))
	label.add_theme_constant_override("shadow_offset_y", 4)
	label.add_theme_constant_override("shadow_outline_size", 6)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.size = Vector2(1200, 240)
	label.position = Vector2(-600, y - label.size.y * 0.5)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.add_child(label)


func _ornament() -> void:
	for i in 42:
		var phase := i * 2.39996
		var u := smoothstep(0.07,0.37,_progress)
		var p := Vector2(cos(phase),sin(phase)) * Vector2(610,284)
		p = p.lerp(Vector2(480*sin(phase),98+12*cos(phase)),u)
		var a := (1.0-smoothstep(0.22,0.48,_progress))*(0.54+0.36*sin(phase+_progress*20))
		_title.draw_circle(p,1.8+sin(phase),Color(GOLD,a),true,-1,true)
	var origin := Vector2(0, 98)
	for side in [-1, 1]:
		var axis := Vector2(side, 0)
		_title.draw_line(origin + axis * 36, origin + axis * 244, GOLD, 2, true)
		_title.draw_circle(origin + axis * 252, 3.0, GOLD, true, -1, true)
		_title.draw_colored_polygon(PackedVector2Array([
			origin, origin + axis * 9 + Vector2.UP * 12,
			origin + axis * 27 + Vector2.UP * 15, origin + axis * 17 + Vector2.UP * 3
		]), GOLD)
	_title.draw_circle(origin + Vector2.UP * 21, 5.0, GOLD, true, -1, true)


func advance(progress: float) -> void:
	_progress = progress
	if progress < 0.55:
		_title.queue_redraw()
	_sun.set_shader_parameter("progress", progress)
	_title.modulate.a = smoothstep(0.06, 0.26, progress) * (1.0 - smoothstep(0.53, 0.76, progress))
	_title.scale = Vector2.ONE * lerpf(0.92, 1.05, progress)
