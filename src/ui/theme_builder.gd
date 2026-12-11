class_name ThemeBuilder
extends RefCounted
## Journal lettering, ink washes and shared interface styles.

const GOLD := Color(0.93, 0.78, 0.45)
const GOLD_DIM := Color(0.62, 0.5, 0.3)
const PLUM := Color(0.11, 0.05, 0.17, 0.92)
const PLUM_LIGHT := Color(0.22, 0.12, 0.32, 0.95)
const INK := Color(0.97, 0.94, 0.9)
const MUTED := Color(0.75, 0.7, 0.8)
const ACCENT := Color(0.66, 0.45, 1.0)
const DANGER := Color(0.95, 0.35, 0.35)
const LEAF := Color(0.55, 0.85, 0.45)

static var _theme: Theme
static var serif: Font
static var serif_italic: Font
static var hand: Font
static var sans: Font
static var sans_bold: Font


static func fonts() -> void:
	if sans:
		return
	hand = load("res://assets/fonts/Caveat.ttf")
	sans = load("res://assets/fonts/Poppins-Regular.ttf")
	sans_bold = load("res://assets/fonts/Poppins-Bold.ttf")
	var s := FontVariation.new()
	s.base_font = load("res://assets/fonts/Lora-Variable.ttf")
	s.variation_opentype = {"wght": 700}
	serif = s
	var si := FontVariation.new()
	si.base_font = load("res://assets/fonts/Lora-Italic-Variable.ttf")
	si.variation_opentype = {"wght": 500}
	serif_italic = si


static func panel(bg := PLUM, border := GOLD_DIM, radius := 18, border_w := 2, shadow := 18) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = shadow
	sb.shadow_offset = Vector2(0, 6)
	sb.anti_aliasing = true
	sb.content_margin_left = 24
	sb.content_margin_right = 24
	sb.content_margin_top = 16
	sb.content_margin_bottom = 16
	return sb


## The game's look lives in assets/ui/theme/game_theme.tres: open it in the editor
## (Theme panel) to restyle every menu. build_theme() made it from this code.
const THEME_PATH := "res://assets/ui/theme/game_theme.tres"


static func get_theme() -> Theme:
	if _theme:
		return _theme
	fonts()
	if ResourceLoader.exists(THEME_PATH):
		_theme = load(THEME_PATH)
		return _theme
	_theme = build_theme()
	return _theme


static func build_theme() -> Theme:
	fonts()
	var t := Theme.new()
	t.default_font = sans
	t.default_font_size = 30
	t.set_color("font_color", "Label", INK)
	t.set_color("font_outline_color", "Label", Color(0.05, 0.0, 0.08, 0.9))
	t.set_constant("outline_size", "Label", 0)

	# Buttons — pill shaped, glow gold on focus/hover.
	var normal := panel(Color(0.16, 0.08, 0.24, 0.85), Color(0.45, 0.33, 0.55, 0.9), 30, 2, 8)
	normal.content_margin_left = 34
	normal.content_margin_right = 34
	normal.content_margin_top = 12
	normal.content_margin_bottom = 12
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.3, 0.16, 0.42, 0.95)
	hover.border_color = GOLD
	hover.shadow_color = Color(0.9, 0.7, 0.3, 0.25)
	hover.shadow_size = 16
	var pressed := hover.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.42, 0.24, 0.56, 1.0)
	var disabled := normal.duplicate() as StyleBoxFlat
	disabled.bg_color = Color(0.12, 0.08, 0.15, 0.6)
	disabled.border_color = Color(0.3, 0.25, 0.32, 0.6)
	for st in ["normal", "hover", "pressed", "disabled", "focus"]:
		pass
	t.set_stylebox("normal", "Button", normal)
	t.set_stylebox("hover", "Button", hover)
	t.set_stylebox("pressed", "Button", pressed)
	t.set_stylebox("disabled", "Button", disabled)
	t.set_stylebox("focus", "Button", hover)
	t.set_font("font", "Button", sans_bold)
	t.set_font_size("font_size", "Button", 32)
	t.set_color("font_color", "Button", INK)
	t.set_color("font_hover_color", "Button", GOLD)
	t.set_color("font_focus_color", "Button", GOLD)
	t.set_color("font_pressed_color", "Button", Color(1, 0.95, 0.8))
	t.set_color("font_disabled_color", "Button", Color(0.5, 0.45, 0.55))

	# Panels
	t.set_stylebox("panel", "PanelContainer", panel())
	t.set_stylebox("panel", "Panel", panel())

	# Sliders
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.25, 0.18, 0.3)
	track.set_corner_radius_all(8)
	track.content_margin_top = 6
	track.content_margin_bottom = 6
	var fill := track.duplicate() as StyleBoxFlat
	fill.bg_color = ACCENT
	t.set_stylebox("slider", "HSlider", track)
	t.set_stylebox("grabber_area", "HSlider", fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", fill)
	t.set_icon("grabber", "HSlider", _dot(26, GOLD))
	t.set_icon("grabber_highlight", "HSlider", _dot(30, Color(1, 0.9, 0.6)))

	# Check buttons
	t.set_font("font", "CheckButton", sans)
	t.set_font_size("font_size", "CheckButton", 30)
	t.set_color("font_color", "CheckButton", INK)
	t.set_color("font_hover_color", "CheckButton", GOLD)
	t.set_color("font_focus_color", "CheckButton", GOLD)
	var empty := StyleBoxEmpty.new()
	t.set_stylebox("focus", "CheckButton", panel(Color(1, 1, 1, 0.05), GOLD_DIM, 12, 1, 0))
	t.set_stylebox("normal", "CheckButton", empty)
	t.set_stylebox("hover", "CheckButton", panel(Color(1, 1, 1, 0.05), Color(0, 0, 0, 0), 12, 0, 0))
	t.set_stylebox("pressed", "CheckButton", empty)

	t.set_icon("checked", "CheckButton", _switch(true))
	t.set_icon("unchecked", "CheckButton", _switch(false))
	t.set_icon("checked_disabled", "CheckButton", _switch(true))
	t.set_icon("unchecked_disabled", "CheckButton", _switch(false))

	# Progress bars
	var pbg := StyleBoxFlat.new()
	pbg.bg_color = Color(0.08, 0.03, 0.1, 0.85)
	pbg.set_corner_radius_all(10)
	pbg.border_color = Color(0.0, 0.0, 0.0, 0.6)
	pbg.set_border_width_all(2)
	var pfg := StyleBoxFlat.new()
	pfg.bg_color = ACCENT
	pfg.set_corner_radius_all(10)
	t.set_stylebox("background", "ProgressBar", pbg)
	t.set_stylebox("fill", "ProgressBar", pfg)
	t.set_font_size("font_size", "ProgressBar", 1)
	t.set_color("font_color", "ProgressBar", Color(0, 0, 0, 0))
	pass
	return t


static func _switch(on: bool) -> Texture2D:
	var w := 76
	var h := 40
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var track := ACCENT if on else Color(0.3, 0.22, 0.36)
	var r := h / 2.0
	for x in w:
		for y in h:
			var cx := clampf(x + 0.5, r, w - r)
			var d := Vector2(x + 0.5 - cx, y + 0.5 - r).length()
			var a := clampf(r - d, 0.0, 1.0)
			var kx := (w - r) if on else r
			var kd := Vector2(x + 0.5 - kx, y + 0.5 - r).length()
			var c := track
			if kd < r - 5.0:
				c = GOLD if on else Color(0.75, 0.7, 0.8)
			img.set_pixel(x, y, Color(c.r, c.g, c.b, a))
	return ImageTexture.create_from_image(img)


static func _dot(size: int, color: Color) -> Texture2D:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var r := size / 2.0
	for x in size:
		for y in size:
			var d := Vector2(x - r + 0.5, y - r + 0.5).length()
			var a := clampf(r - d, 0.0, 1.0)
			var c := color if d < r - 3.0 else Color(0.2, 0.1, 0.25)
			img.set_pixel(x, y, Color(c.r, c.g, c.b, a))
	return ImageTexture.create_from_image(img)


static func label(text: String, size := 30, color := INK, font: Font = null, outline := 0) -> Label:
	fonts()
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font if font else sans)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if outline > 0:
		l.add_theme_constant_override("outline_size", outline)
		l.add_theme_color_override("font_outline_color", Color(0.04, 0.0, 0.07, 0.95))
	return l


## A small rounded "keycap" showing the binding for an action (keyboard or pad).
static func keycap(action: String, size := 24) -> Control:
	var pc := PanelContainer.new()
	var sb := panel(Color(0.95, 0.9, 0.82, 0.95), Color(0.35, 0.25, 0.2), 8, 2, 0)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 0
	sb.content_margin_bottom = 2
	pc.add_theme_stylebox_override("panel", sb)
	pc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var l := label(UI.key_label(action), size, Color(0.15, 0.08, 0.15), sans_bold)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pc.add_child(l)
	return pc

const PAPER := Color("fff4de")
const AMBER := Color("ffcc93")
const WASH := Color("112329f7")


static func journal_button(b: Button, quiet := false) -> void:
	fonts()
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", sans)
	b.add_theme_font_size_override("font_size", 27)
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var active: bool = state in ["hover", "pressed", "focus"]
		var bg := Color.TRANSPARENT if quiet else Color("20383efa")
		if active:
			bg = Color("ffcf9530") if quiet else PAPER
		var box := panel(bg, AMBER, 2, 0, 0)
		box.content_margin_left = 10
		box.content_margin_right = 10
		box.content_margin_top = 4
		box.content_margin_bottom = 4
		if active and quiet:
			box.border_width_bottom = 3
		b.add_theme_stylebox_override(state, box)
		var key: String = "font_color" if state == "normal" else "font_" + state + "_color"
		b.add_theme_color_override(key, (AMBER if quiet else WASH) if active else PAPER)
