class_name DialogueBox
extends Control
## Visual-novel style dialogue: animated portrait busts, name plate,
## typewriter text with voice blips, skip/advance, and choices.
##
## Line syntax:  "speaker/emotion: text"   e.g.  "elara/happy: Hello!"
##               "narrator: text"           (no portrait, centred italic)

signal advanced
signal choice_made(index: int)

const T = preload("res://src/ui/theme_builder.gd")

const SPEAKERS := {
	"water": {"name": "Goddess of Water", "color": Color("62d9ff"), "side": "left", "pitch": 1.2},
	"mountain": {"name": "Goddess of Land", "color": Color("ffbe58"), "side": "left", "pitch": 0.65},
	"forest": {"name": "Goddess of Forest", "color": Color("78ed99"), "side": "left", "pitch": 0.95},
	"knate": {"name": "Knate", "color": Color(0.72, 0.6, 1.0), "side": "right", "pitch": 1.0},
	"elara": {"name": "Elara", "color": Color(0.6, 0.92, 0.5), "side": "left", "pitch": 1.35},
	"king": {"name": "King Aldric", "color": Color(0.85, 0.75, 1.0), "side": "left", "pitch": 0.75},
	"elder": {"name": "Elder Willowbark", "color": Color(0.85, 0.75, 0.55), "side": "left", "pitch": 0.7},
	"thorn": {"name": "Thorn", "color": Color(0.55, 0.85, 0.55), "side": "left", "pitch": 0.9},
	"draegon": {"name": "Draegon", "color": Color(1.0, 0.45, 0.4), "side": "left", "pitch": 0.6},
	"mortis": {"name": "???", "color": Color(0.7, 0.9, 1.0), "side": "left", "pitch": 0.55},
	"swordsman": {"name": "Dead Swordsman", "color": Color(0.7, 0.6, 1.0), "side": "left", "pitch": 0.8},
	"guard": {"name": "Thornguard", "color": Color(0.9, 0.6, 0.45), "side": "left", "pitch": 0.8},
	"traitor": {"name": "Traitor Captain", "color": Color(0.95, 0.5, 0.45), "side": "left", "pitch": 0.8},
	"villager": {"name": "Villager", "color": Color(0.85, 0.85, 0.7), "side": "left", "pitch": 1.1},
	"grimoire": {"name": "The Grimoire", "color": Color(0.8, 0.55, 1.0), "side": "left", "pitch": 0.6},
}

const PANEL_HALF_WIDTH := 780.0
const PANEL_TOP := -300.0
const PORTRAIT_HEIGHT := 480.0
const PORTRAIT_CENTER := 330.0
const PORTRAIT_BLEED := 12.0

var _portraits: Control
var _portrait_tweens := {}
var _panel: PanelContainer
var _name_plate: PanelContainer
var _name_label: Label
var _text: RichTextLabel
var _arrow: Label
var _portrait_l: TextureRect
var _portrait_r: TextureRect
var _choices: VBoxContainer
var _narration: Label
var _narr_bg: TextureRect
var _dim: ColorRect
var _typing := false
var _waiting := false
var _choice_mode := false
var _cps := 80.0
var _visible_chars := 0.0
var _reveal_total := 0
var _reveal_text := ""
var _blip_acc := 0
var _speaker := ""
var _portrait_cache := {}
var _last_side := ""
var name_override := {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = T.get_theme()
	_dim = ColorRect.new()
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.color = Color(0.02, 0.0, 0.05, 0.0)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dim)
	# Both busts share the box's coordinate system, even on wide displays.
	_portraits = Control.new()
	_portraits.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_portraits.offset_left = -PANEL_HALF_WIDTH
	_portraits.offset_right = PANEL_HALF_WIDTH
	_portraits.offset_top = PANEL_TOP - PORTRAIT_HEIGHT
	_portraits.offset_bottom = PANEL_TOP + 1.0
	_portraits.clip_contents = true
	_portraits.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_portraits)
	_portrait_l = _make_portrait(false)
	_portrait_r = _make_portrait(true)
	_panel = PanelContainer.new()
	var sb := T.panel(Color(0.07, 0.025, 0.11, 0.94), T.GOLD_DIM, 26, 3, 24)
	sb.content_margin_left = 54
	sb.content_margin_right = 54
	sb.content_margin_top = 38
	sb.content_margin_bottom = 30
	_panel.add_theme_stylebox_override("panel", sb)
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_top = 1.0
	_panel.anchor_bottom = 1.0
	_panel.offset_left = -PANEL_HALF_WIDTH
	_panel.offset_right = PANEL_HALF_WIDTH
	_panel.offset_top = PANEL_TOP
	_panel.offset_bottom = -42
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.gui_input.connect(_on_panel_input)
	add_child(_panel)
	_text = RichTextLabel.new()
	_text.bbcode_enabled = true
	_text.scroll_active = false
	_text.fit_content = false
	_text.add_theme_font_override("normal_font", T.sans)
	_text.add_theme_font_override("italics_font", T.serif_italic)
	_text.add_theme_font_override("bold_font", T.sans_bold)
	_text.add_theme_font_size_override("normal_font_size", 34)
	_text.add_theme_font_size_override("italics_font_size", 36)
	_text.add_theme_font_size_override("bold_font_size", 34)
	_text.add_theme_color_override("default_color", T.INK)
	_text.add_theme_constant_override("line_separation", 8)
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_text)
	_name_plate = PanelContainer.new()
	var nsb := T.panel(Color(0.2, 0.1, 0.28, 1.0), T.GOLD, 18, 2, 8)
	nsb.content_margin_left = 28
	nsb.content_margin_right = 28
	nsb.content_margin_top = 4
	nsb.content_margin_bottom = 6
	_name_plate.add_theme_stylebox_override("panel", nsb)
	_name_label = T.label("", 32, T.GOLD, T.serif)
	_name_plate.add_child(_name_label)
	_name_plate.anchor_left = 0.5
	_name_plate.anchor_top = 1.0
	_name_plate.anchor_right = 0.5
	_name_plate.anchor_bottom = 1.0
	add_child(_name_plate)
	_arrow = T.label("•••", 26, T.GOLD, T.sans_bold)
	_arrow.anchor_left = 0.5
	_arrow.anchor_right = 0.5
	_arrow.anchor_top = 1.0
	_arrow.anchor_bottom = 1.0
	_arrow.offset_left = 730
	_arrow.offset_top = -88
	add_child(_arrow)
	var at := _arrow.create_tween().set_loops()
	at.tween_property(_arrow, "offset_top", -80.0, 0.4).set_trans(Tween.TRANS_SINE)
	at.tween_property(_arrow, "offset_top", -88.0, 0.4).set_trans(Tween.TRANS_SINE)
	_choices = VBoxContainer.new()
	_choices.anchor_left = 0.5
	_choices.anchor_right = 0.5
	_choices.anchor_top = 1.0
	_choices.anchor_bottom = 1.0
	_choices.offset_left = 260
	_choices.offset_right = 760
	_choices.offset_top = -560
	_choices.offset_bottom = -320
	_choices.alignment = BoxContainer.ALIGNMENT_END
	_choices.add_theme_constant_override("separation", 12)
	add_child(_choices)
	_narr_bg = TextureRect.new()
	var ng := Gradient.new()
	ng.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	ng.colors = PackedColorArray([Color(0.02, 0.0, 0.05, 0.0), Color(0.02, 0.0, 0.05, 0.78), Color(0.02, 0.0, 0.05, 0.0)])
	var ngt := GradientTexture2D.new()
	ngt.gradient = ng
	ngt.fill_from = Vector2(0.5, 0.0)
	ngt.fill_to = Vector2(0.5, 1.0)
	_narr_bg.texture = ngt
	_narr_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_narr_bg.anchor_left = 0.0
	_narr_bg.anchor_right = 1.0
	_narr_bg.anchor_top = 0.58
	_narr_bg.anchor_bottom = 0.94
	_narr_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_narr_bg)
	_narration = T.label("", 44, T.INK, T.serif_italic, 12)
	_narration.set_anchors_preset(Control.PRESET_CENTER)
	_narration.anchor_left = 0.1
	_narration.anchor_right = 0.9
	_narration.anchor_top = 0.62
	_narration.anchor_bottom = 0.9
	_narration.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_narration.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_narration.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_narration.gui_input.connect(_on_panel_input)
	add_child(_narration)
	_hide_all()


func _make_portrait(right: bool) -> TextureRect:
	var tr := TextureRect.new()
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.flip_h = right
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portraits.add_child(tr)
	return tr


func _hide_all() -> void:
	_portraits.hide()
	_panel.visible = false
	_name_plate.visible = false
	_arrow.visible = false
	_portrait_l.modulate.a = 0.0
	_portrait_r.modulate.a = 0.0
	_narration.visible = false
	_narration.anchor_top = 0.62
	_narration.anchor_bottom = 0.9
	_narration.add_theme_font_override("font", T.serif_italic)
	_narration.add_theme_font_size_override("font_size", 44)
	_narr_bg.visible = false
	_dim.color.a = 0.0
	_last_side = ""
	for c in _choices.get_children():
		c.queue_free()


func close() -> void:
	for anim in _portrait_tweens.values():
		anim.kill()
	_portrait_tweens.clear()
	var t := create_tween().set_parallel()
	t.tween_property(_portrait_l, "modulate:a", 0.0, 0.2)
	t.tween_property(_portrait_r, "modulate:a", 0.0, 0.2)
	t.tween_property(_dim, "color:a", 0.0, 0.25)
	await t.finished
	_hide_all()


## Shows one line and waits for the player to advance.
func show_line(raw: String, subtitles := false) -> void:
	var parsed := _parse(raw)
	var who: String = parsed[0]
	var emo: String = parsed[1]
	var text: String = parsed[2]
	_speaker = who
	if subtitles and who != "narrator":
		var title: String = SPEAKERS.get(who, {}).get("name", who.capitalize())
		_narration.anchor_top = 0.84
		_narration.anchor_bottom = 1.0
		_narration.add_theme_font_override("font", T.sans_bold)
		_narration.add_theme_font_size_override("font_size", 32)
		_narration.mouse_filter = Control.MOUSE_FILTER_STOP
		await _show_narration(title + "   ·   " + text, true)
		return
	if who == "narrator":
		await _show_narration(text)
		return
	_narration.visible = false
	_narr_bg.visible = false
	_portraits.show()
	_panel.visible = true
	_dim.color.a = 0.25
	var info: Dictionary = SPEAKERS.get(who, {"name": who.capitalize(), "color": T.INK, "side": "left", "pitch": 1.0})
	_name_label.text = name_override.get(who, info.name)
	_name_label.add_theme_color_override("font_color", info.color)
	_name_plate.visible = true
	var w := _name_plate.get_combined_minimum_size().x
	var side: String = info.side
	var center := (PANEL_HALF_WIDTH - PORTRAIT_CENTER) * (-1 if side == "left" else 1)
	_name_plate.offset_left = center - w * 0.5
	_name_plate.offset_right = _name_plate.offset_left + w
	_name_plate.offset_top = PANEL_TOP - 26.0
	_name_plate.offset_bottom = PANEL_TOP - 26.0 + _name_plate.get_combined_minimum_size().y
	_set_portrait(who, emo, side)
	_text.text = text
	_text.visible_characters = 0
	_begin_reveal(_text.get_parsed_text(), _text.get_total_character_count(), 0.55)
	_arrow.visible = false
	await advanced


func _show_narration(text: String, subtitle := false) -> void:
	_portraits.hide()
	_panel.visible = false
	_name_plate.visible = false
	_arrow.visible = false
	_narration.visible = true
	_narr_bg.visible = not subtitle
	_narration.text = text
	_narration.visible_ratio = 0.0
	_dim.color.a = 0.0
	_begin_reveal(text, text.length(), 0.8)
	await advanced


func _begin_reveal(text: String, total: int, max_seconds: float) -> void:
	_reveal_text = text
	_reveal_total = total
	_visible_chars = 0.0
	_cps = maxf(80.0, total / max_seconds) * clampf(Settings.text_speed, 0.5, 2.0)
	_blip_acc = 0
	_typing = total > 0
	_waiting = true


func _parse(raw: String) -> Array:
	var who := "narrator"
	var emo := "default"
	var text := raw
	var idx := raw.find(":")
	if idx > 0 and idx < 24 and not raw.substr(0, idx).contains(" "):
		var head := raw.substr(0, idx)
		text = raw.substr(idx + 1).strip_edges()
		var parts := head.split("/")
		who = parts[0].to_lower()
		if parts.size() > 1:
			emo = parts[1].to_lower()
	return [who, emo, text]


func _set_portrait(who: String, emo: String, side: String) -> void:
	var tex := _portrait(who, emo)
	var active := _portrait_l if side == "left" else _portrait_r
	var other := _portrait_r if side == "left" else _portrait_l
	for anim in _portrait_tweens.values():
		anim.kill()
	_portrait_tweens.clear()
	if tex == null:
		active.modulate.a = 0.0
	else:
		var changed := active.texture != tex or active.modulate.a < 0.5
		active.flip_h = (side == "right") != (who == "traitor")
		active.texture = tex
		var art := tex.get_size()
		var factor := minf(PORTRAIT_HEIGHT / art.y, (PORTRAIT_CENTER * 2.0 - 60.0) / art.x)
		active.size = art * factor
		var x := PORTRAIT_CENTER if side == "left" else PANEL_HALF_WIDTH * 2.0 - PORTRAIT_CENTER
		active.pivot_offset = Vector2(active.size.x * 0.5, active.size.y - PORTRAIT_BLEED)
		active.position = Vector2(x, PORTRAIT_HEIGHT) - active.pivot_offset
		active.scale = Vector2.ONE * (0.97 if changed else 1.0)
		var t := active.create_tween().set_parallel()
		_portrait_tweens[active] = t
		t.tween_property(active, "modulate", Color.WHITE, 0.18)
		t.tween_property(active, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_SINE)
	if other.modulate.a > 0.01:
		other.scale = Vector2.ONE
		var dim := other.create_tween()
		_portrait_tweens[other] = dim
		dim.tween_property(other, "modulate", Color(0.42, 0.38, 0.5, 1.0), 0.18)
	_last_side = side


# Ignore isolated hair tips, expression marks and transparent margins below
# the bust. Scan once per cached texture and leave the source PNG untouched.
func _trim_portrait(tex: Texture2D) -> Texture2D:
	var image := tex.get_image()
	if image == null or (image.is_compressed() and image.decompress() != OK):
		return tex
	var width := image.get_width()
	# Several expressions also have a quarter canvas of headroom.
	var top := 0
	for y in image.get_height():
		var hits := 0
		for x in range(0, width, 4):
			if image.get_pixel(x, y).a > 0.35:
				hits += 1
		if hits >= 3:
			top = maxi(0, y - 5)
			break
	for y in range(image.get_height() - 1, 0, -1):
		var opaque := 0
		for x in range(0, width, 4):
			if image.get_pixel(x, y).a > 0.35:
				opaque += 4
		if opaque >= width * 0.18:
			var crop := AtlasTexture.new()
			crop.atlas = tex
			crop.region = Rect2(0, top, width, y + 1 - top)
			return crop
	return tex


func _portrait(who: String, emo: String) -> Texture2D:
	var key := who + "/" + emo
	if _portrait_cache.has(key):
		return _portrait_cache[key]
	if who == "traitor":
		var bust := AtlasTexture.new()
		bust.atlas = preload("res://assets/levels/prologue/cast/traitor_captain.png")
		bust.region = Rect2(652,649,564,561)
		_portrait_cache[key] = bust
		return bust
	var tex: Texture2D = null
	for p in ["res://assets/portraits/%s/%s.png" % [who, emo], "res://assets/portraits/%s/default.png" % who]:
		if ResourceLoader.exists(p):
			tex = _trim_portrait(load(p))
			break
	_portrait_cache[key] = tex
	return tex


func _process(delta: float) -> void:
	if _typing:
		# Advance monotonically: rewinding at punctuation could hit the same
		# character over and over. Keep the UI independent of combat hitstop.
		_visible_chars += _cps * delta / maxf(0.001, Engine.time_scale)
		var shown := mini(int(_visible_chars), _reveal_total)
		if _panel.visible and shown != _text.visible_characters:
			_text.visible_characters = shown
			_blip_acc += 1
			var ch := _reveal_text.substr(maxi(0, shown - 1), 1)
			if _blip_acc % 4 == 0 and ch.strip_edges() != "":
				var info: Dictionary = SPEAKERS.get(_speaker, {"pitch": 1.0})
				Audio.sfx("blip", -14.0, 0.08, info.pitch)
		elif _narration.visible:
			_narration.visible_characters = shown
		if shown >= _reveal_total:
			_finish_reveal()
	_arrow.visible = _panel.visible and not _typing and _waiting and not _choice_mode


func _input(event: InputEvent) -> void:
	if _waiting and not _choice_mode and not get_tree().paused and event is InputEventScreenTouch and event.pressed and not event.canceled:
		get_viewport().set_input_as_handled()
		_advance()
		return
	# One fresh key press per basement line, including narration and subtitles.
	if Game.current_level_id != "prologue" or not _waiting or _choice_mode or get_tree().paused:
		return
	if event is InputEventKey and event.pressed:
		get_viewport().set_input_as_handled()
		if not event.echo:
			if _typing:
				_finish_reveal()
			_advance()


func _unhandled_input(event: InputEvent) -> void:
	if _choice_mode:
		if event is InputEventMouseButton:
			return   # taps/clicks pick the button under the finger, never the focused one
		if event.is_action_pressed("advance") or event.is_action_pressed("interact"):
			var f := get_viewport().gui_get_focus_owner()
			if f is Button and f.get_parent() == _choices:
				get_viewport().set_input_as_handled()
				(f as Button).pressed.emit()
		return
	if not _waiting:
		return
	if event.is_action_pressed("advance") or event.is_action_pressed("skip"):
		get_viewport().set_input_as_handled()
		_advance()


func _on_panel_input(event: InputEvent) -> void:
	if event.device == InputEvent.DEVICE_ID_EMULATION and UI.touch_mode(): return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_advance()
	elif event is InputEventScreenTouch and event.pressed:
		_advance()


func _advance() -> void:
	if _typing:
		_finish_reveal()
		return
	if _waiting:
		_waiting = false
		if Game.current_level_id != "prologue":
			Audio.sfx("ui_tick", -10.0)
		advanced.emit()


func _finish_reveal() -> void:
	_typing = false
	_text.visible_characters = -1
	_narration.visible_ratio = 1.0


## Presents options; returns the chosen index.
func choose(options: Array) -> int:
	_choice_mode = true
	for c in _choices.get_children():
		c.queue_free()
	var first: Button = null
	for i in options.size():
		var b := Button.new()
		b.text = str(options[i])
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		if Settings.show_touch_controls:
			b.custom_minimum_size = Vector2(0, 88)
		b.pressed.connect(func() -> void: choice_made.emit(i))
		b.focus_entered.connect(func() -> void: Audio.sfx("ui_move", -8.0))
		_choices.add_child(b)
		if first == null:
			first = b
	await get_tree().process_frame
	if first:
		first.grab_focus()
	var idx: int = await choice_made
	Audio.sfx("ui_confirm", -6.0)
	for c in _choices.get_children():
		c.queue_free()
	_choice_mode = false
	return idx
