extends RefCounted
## Writes assets/ui/theme/game_theme.tres from ThemeBuilder plus the named styles the
## menu scenes use (pick them in a node's Theme > Type Variation).
##   godot --headless --path . res://tests/tools/run.tscn -- tool=gen_theme

const T = preload("res://src/ui/theme_builder.gd")


func run() -> void:
	T.fonts()
	var t := T.build_theme()
	_label(t, "TitleLabel", T.serif, T.GOLD, 44, 8)
	_label(t, "HeadingLabel", T.serif, T.GOLD, 30, 6)
	_label(t, "TaglineLabel", T.serif_italic, T.INK, 24, 8)
	_label(t, "BodyLabel", T.sans, T.INK, 22, 4)
	_label(t, "BoldLabel", T.sans_bold, T.INK, 24, 4)
	_label(t, "MutedLabel", T.sans, T.MUTED, 18, 3)
	_label(t, "GoldLabel", T.sans_bold, T.GOLD, 24, 6)
	# big picture cards on the main menu
	t.set_type_variation("CardButton", "Button")
	t.set_stylebox("normal", "CardButton", T.panel(Color(0.12, 0.06, 0.2, 0.95), T.GOLD_DIM, 22, 2, 14))
	t.set_stylebox("hover", "CardButton", T.panel(Color(0.22, 0.12, 0.34, 0.97), T.GOLD, 22, 3, 14))
	t.set_stylebox("focus", "CardButton", T.panel(Color(0.22, 0.12, 0.34, 0.97), T.GOLD, 22, 3, 14))
	t.set_stylebox("pressed", "CardButton", T.panel(Color(0.3, 0.16, 0.45, 0.97), T.GOLD, 22, 3, 14))
	DirAccess.make_dir_recursive_absolute("res://assets/ui/theme")
	print("theme err=", ResourceSaver.save(t, T.THEME_PATH))


func _label(t: Theme, name: String, font: Font, color: Color, size: int, outline: int) -> void:
	t.set_type_variation(name, "Label")
	t.set_font("font", name, font)
	t.set_font_size("font_size", name, size)
	t.set_color("font_color", name, color)
	t.set_constant("outline_size", name, outline)
	t.set_color("font_outline_color", name, Color(0.04, 0.0, 0.07, 0.95))
