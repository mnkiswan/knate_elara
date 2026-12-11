@tool
extends Control

signal open_requested(id: String)
signal picked(id: String)
signal placed(id: String, bounds: Rect2)

signal endpoint(id: String, point: Vector2)
signal cut_requested(room: String, door: String)
var cutting := false
var connecting := false
var source := ""
var source_uv := Vector2.ZERO
var routes: Array = []
var tiles := {}
var selected := ""
var fit_pending := false
var zoom := 1.0
var offset := Vector2.ZERO
var drag := ""
var anchor := Vector2.ZERO
var original := Rect2()

func _ready() -> void:
	resized.connect(func():
		if fit_pending:
			fit.call_deferred())
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	size_flags_vertical = Control.SIZE_EXPAND_FILL

func frame(area: Rect2) -> void:
	if area.has_area() and size.x > 32 and size.y > 32:
		zoom = clampf(minf((size.x-32)/area.size.x, (size.y-32)/area.size.y), 0.04, 4)
		offset = size/2 - area.get_center()*zoom
	queue_redraw()

func fit() -> void:
	fit_pending = size.x <= 32 or size.y <= 32
	if fit_pending:
		return
	var area := Rect2()
	for tile: Dictionary in tiles.values():
		area = area.merge(tile.rect) if area.has_area() else tile.rect
	frame(area)

func screen_rect(id: String) -> Rect2:
	var r: Rect2 = tiles[id].rect
	return Rect2(r.position*zoom+offset, r.size*zoom)

func handle(r: Rect2) -> Rect2:
	return Rect2(r.end-Vector2(10,10), Vector2(12,12))

func _shown(route: Dictionary) -> bool:
	return cutting or connecting or selected in [route.a, route.b]

func route_at(point: Vector2) -> Dictionary:
	var nearest := 10.0
	var hit := {}
	for route: Dictionary in routes:
		if not _shown(route):
			continue
		var a := on_map(route.a, route.from_uv)
		var b := on_map(route.b, route.to_uv)
		var closest := a if a.is_equal_approx(b) else Geometry2D.get_closest_point_to_segment(point, a, b)
		var distance := point.distance_to(closest)
		if distance < nearest:
			nearest = distance
			hit = route
	return hit

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("#1e1e1e"))
	for id: String in tiles:
		var r := screen_rect(id)
		var texture: Texture2D = tiles[id].texture
		if tiles[id].has("pieces"):
			for part: Rect2 in tiles[id].pieces:
				var ratio := r.size / texture.get_size()
				draw_texture_rect_region(texture, Rect2(r.position+part.position*ratio,part.size*ratio),part)
		elif texture:
			draw_texture_rect(texture,r,false)
		else:
			draw_rect(r,Color("#403c49"))
			draw_string(get_theme_default_font(),r.get_center(),tiles[id].title)
	var hovered := route_at(get_local_mouse_position()) if cutting else {}
	for route: Dictionary in routes:
		if not tiles.has(route.a) or not tiles.has(route.b):
			continue
		if not _shown(route):
			continue
		var a := on_map(route.a,route.from_uv)
		var b := on_map(route.b,route.to_uv)
		var hot: bool = not hovered.is_empty() and (route == hovered or route.get("pair", "") == hovered.a + "/" + hovered.key)
		var tint := Color("#ff796d") if hot else Color("#70ded9")
		draw_line(a,b,Color("#151520"),6 if hot else 4,true)
		draw_line(a,b,tint,4 if hot else 2,true)
		var direction := (b-a).normalized()
		var tip := a.lerp(b,0.62)
		if a.distance_to(b)>2:
			draw_colored_polygon(PackedVector2Array([tip+direction*7,tip-direction*5+direction.orthogonal()*4,tip-direction*5-direction.orthogonal()*4]),tint)
		draw_circle(a,5 if hot else 4,tint)
	if connecting and tiles.has(source):
		var start := on_map(source,source_uv)
		draw_line(start,get_local_mouse_position(),Color("#ffc56a"),2,true)
		draw_circle(start,6,Color("#ffc56a"))
	if tiles.has(selected):
		var r := screen_rect(selected)
		draw_rect(r,Color("#f8c573"),false,2)
		draw_rect(handle(r),Color("#f8c573"))

func on_map(id: String, uv: Vector2) -> Vector2:
	var r := screen_rect(id)
	return r.position + r.size*uv

func hit_tile(id: String, p: Vector2) -> bool:
	var r := screen_rect(id)
	if not r.has_point(p):
		return false
	if tiles[id].has("pieces"):
		var local := (p-r.position)/r.size * Vector2(tiles[id].texture.get_size())
		for part: Rect2 in tiles[id].pieces:
			if part.has_point(local):
				return true
		return false
	return true

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var p: Vector2 = event.position
		if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			var world := (p-offset)/zoom
			zoom = clampf(zoom * (1.16 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0/1.16),0.04,10)
			offset = p-world*zoom
		elif event.button_index == MOUSE_BUTTON_MIDDLE:
			drag = "pan" if event.pressed else ""
		elif event.button_index == MOUSE_BUTTON_RIGHT or (cutting and event.button_index == MOUSE_BUTTON_LEFT):
			if event.pressed and drag.is_empty():
				var route := route_at(p)
				if not route.is_empty():
					cut_requested.emit(route.a, route.key)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if connecting:
				if event.pressed:
					var ids := tiles.keys()
					ids.reverse()
					for id: String in ids:
						if hit_tile(id,p):
							var rect := screen_rect(id)
							endpoint.emit(id,(p-rect.position)/rect.size)
							break
				accept_event()
				queue_redraw()
				return
			if event.pressed:
				anchor = (p-offset)/zoom
				if tiles.has(selected) and handle(screen_rect(selected)).has_point(p):
					drag = "resize"
				else:
					var ids := tiles.keys()
					ids.reverse()
					selected = ""
					for id: String in ids:
						if hit_tile(id,p):
							selected = id
							break
					picked.emit(selected)
					if event.double_click and selected != "":
						open_requested.emit(selected)
						drag = ""
						accept_event()
						return
					drag = "pan" if selected.is_empty() else "move"
				if tiles.has(selected):
					original = tiles[selected].rect
			else:
				var changed := drag in ["move","resize"] and tiles.has(selected) and original != Rect2(tiles[selected].rect)
				drag = ""
				if changed:
					placed.emit(selected,tiles[selected].rect)
		accept_event()
	elif event is InputEventMouseMotion:
		if drag == "pan":
			offset += event.relative
		elif drag in ["move","resize"] and tiles.has(selected):
			var delta: Vector2 = (event.position-offset)/zoom-anchor
			var r := original
			if drag == "move":
				r.position += delta
			else:
				r.size *= clampf(1.0 + delta.dot(r.size)/r.size.length_squared(),24.0/minf(r.size.x,r.size.y),10000.0/maxf(r.size.x,r.size.y))
			tiles[selected].rect = r
	queue_redraw()


func _get_tooltip(at_position: Vector2) -> String:
	var link := route_at(at_position)
	if not link.is_empty():
		var arrow := " ↔ " if link.pair != "" else " → "
		return tiles[link.a].title + " / " + link.key + arrow + tiles[link.b].title + "\n" + ("Click to cut" if cutting else "Right-click to cut")
	var ids := tiles.keys()
	ids.reverse()
	for id: String in ids:
		if hit_tile(id,at_position):
			return tiles[id].title
	return ""
