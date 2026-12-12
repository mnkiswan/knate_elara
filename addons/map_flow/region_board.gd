@tool
extends VBoxContainer

const PortalBoard = preload("res://addons/map_flow/board.gd")
const Canvas = preload("res://addons/map_flow/terrain_canvas.gd")
const Catalog = preload("res://addons/map_flow/catalog.gd")
const DEFAULTS := {"opening":"Other World · Opening Basement", "forest":"Forest Region", "castle":"Forest Castle", "snow":"Snow Region", "endings":"Ending Screens", "legacy":"Earlier Snow Realm", "ice":"Earlier Snow Castle", "settlements":"Forest Settlements"}
const FOREST := {
	"clearing":Rect2(17,396,158,162), "falls":Rect2(175,396,161,162),
	"ref_glade":Rect2(336,383,163,163),
	"ref_south":Rect2(501,500,162,163), "ref_bank":Rect2(663,338,161,162),
	"ref_stream":Rect2(642,112,163,162), "ref_road":Rect2(997,182,371,334),
	"ref_junction":Rect2(825,298,406,162), "ref_trail":Rect2(1237,517,161,162),
	"path":Rect2(1239,679,216,163), "grounds":Rect2(1448,681,211,162)
}
const REFERENCES := {"ref_glade":"West Glade","ref_south":"Sandy Approach","ref_bank":"East Riverbank","ref_stream":"Stream Clearing","ref_road":"Eastern Road","ref_junction":"Forest Junction","ref_trail":"Winding Trail"}

const OUTDOORS := {
	"clearing":Rect2(17,396,158,162), "falls":Rect2(175,396,161,162), "maze":Rect2(336,383,163,163),
	"forest_bridge":Rect2(499,338,163,162), "forest_farm":Rect2(479,176,163,162), "forest_lake":Rect2(462,14,162,162),
	"forest_south":Rect2(500,500,162,163), "forest_bank":Rect2(662,338,162,162), "forest_crossroads":Rect2(824,298,406,162),
	"home":Rect2(642,114,162,162), "forest_east":Rect2(1000,198,319,100), "forest_bend":Rect2(1230,298,119,172),
	"village":Rect2(1220,470,162,162)
}
const KEEP := {"prison_entrance":Rect2(290, 420, 140, 180.47),"prison_hall":Rect2(150, 110, 132, 174.65),"castle_front":Rect2(544,308,156,156),"path":Rect2(458,510,110,82),"grounds":Rect2(568,510,107,82),"prison":Rect2(115,320,180,118),"vault":Rect2(295,320,104,96),
	"castle_prison_east":Rect2(399,333,100,72), "castle_training":Rect2(289,192,110,128),"castle_west":Rect2(410,189,104,70),"castle_middle":Rect2(545,189,104,70),"castle_east":Rect2(680,189,104,70),
	"castle_sword1":Rect2(420,104,82,85),"castle_sword2":Rect2(421,16,80,88),"castle_spear1":Rect2(562,259,62,116),"castle_spear2":Rect2(561,375,64,81),
	"castle_bow1":Rect2(787,90,55,161),"castle_bow2":Rect2(780,0,70,90),"throne":Rect2(681,335,110,112)}
# Positions are editor coordinates. Every tile retains the aspect ratio of its playable level.
const SNOW_POSITIONS := {
	"snow_valley":Vector2(0,540), "snow_mountain":Vector2(224,508),
	"snow_colony":Vector2(448,306), "snow_longhouse":Vector2(262,169),
	"snow_ruins":Vector2(254,76), "snow_flats":Vector2(478,107),
	"snow_rebel_gate":Vector2(702,76), "snow_rebel_town":Vector2(705,-17),
	"snow_assembly":Vector2(929,-17), "snow_memorial":Vector2(1153,11),
	"snow_crypt":Vector2(1290,-154), "snow_last_post":Vector2(1290,-361),
	"snow_defences":Vector2(1093,-454), "snow_castle_front":Vector2(1317,-454),
	"snow_service":Vector2(1334,-678), "snow_basement":Vector2(1110,-678),
	"snow_supply_vault":Vector2(886,-665), "snow_throne_room":Vector2(662,-665),
	"snow_assault":Vector2(929,-111)
}
var save_path := "res://addons/map_flow/region_layout.cfg"
var layout := {"names":{}, "members":{}, "bounds":{}, "pictures":{}}
var active := "forest"
var entries := {}
var history := UndoRedo.new()
var canvas := Canvas.new()
var wires := PortalBoard.new()
var tabs := TabContainer.new()
var atlas := VBoxContainer.new()
var regions := OptionButton.new()
var maps := OptionButton.new()
var notice := Label.new()
var dialog := ConfirmationDialog.new()
var field := LineEdit.new()
var choices := OptionButton.new()
var message := Label.new()
var action := ""
var camera := {}
var picker := FileDialog.new()
var focus_portal := ""
var scene_button: Button
var move_button: Button
var links_button: Button
var initialized := false
var connect_button := Button.new()
var cut_button := Button.new()
var artwork := CheckButton.new()
var hint := "Drag maps to arrange them. Right-click a line to cut it or choose Cut links to show all lines."
var source_pin := {}

func button(parent: Control, title: String, fn: Callable) -> Button:
	var b := Button.new()
	b.text = title
	parent.add_child(b)
	b.pressed.connect(fn)
	return b

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(tabs)
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	atlas.name = "Regions"
	wires.name = "Portal Links"
	tabs.add_child(atlas)
	tabs.add_child(wires)
	tabs.tab_changed.connect(_tab_changed)
	var bar := HFlowContainer.new()
	atlas.add_child(bar)
	bar.add_child(regions)
	regions.tooltip_text = "Choose a region"
	regions.item_selected.connect(func(i): switch_region(regions.get_item_metadata(i)))
	connect_button.text = "Connect levels"
	connect_button.toggle_mode = true
	bar.add_child(connect_button)
	connect_button.toggled.connect(set_connecting)
	cut_button.text = "Cut links"
	cut_button.tooltip_text = "Show all routes and click a line to disconnect it. Undo restores the link."
	cut_button.toggle_mode = true
	bar.add_child(cut_button)
	cut_button.toggled.connect(set_cutting)
	canvas.cut_requested.connect(cut_link)
	canvas.endpoint.connect(pick_endpoint)
	wires.history = history
	wires.routes_saved.connect(update_routes)
	button(bar,"New region",func(): show_form("new"))
	button(bar,"Rename region",func(): show_form("rename"))
	button(bar,"Add map…",func(): show_form("add"))
	artwork.text = "Show artwork"
	bar.add_child(artwork)
	var image_button := button(bar,"Add image…",func(): picker.popup_centered_ratio(0.65))
	image_button.hide()
	artwork.toggled.connect(func(on):
		image_button.visible = on
		refresh()
		canvas.fit())
	button(bar,"Fit region",canvas.fit)
	button(bar,"Undo",func(): history.undo())
	button(bar,"Redo",func(): history.redo())
	atlas.add_child(canvas)
	var bottom := HFlowContainer.new()
	atlas.add_child(bottom)
	bottom.add_child(maps)
	maps.item_selected.connect(func(i):
		var id: String = maps.get_item_metadata(i)
		select_tile(id)
		if canvas.tiles.has(id):
			canvas.frame(Rect2(canvas.tiles[id].rect).grow(35)))
	move_button = button(bottom,"Move to region…",func(): show_form("move"))
	scene_button = button(bottom,"Open scene",func(): EditorInterface.open_scene_from_path(entries[canvas.selected].scene))
	links_button = button(bottom,"Portal details…",func():
		focus_portal = canvas.selected
		tabs.current_tab = 1)
	atlas.add_child(notice)
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	canvas.picked.connect(select_tile)
	canvas.open_requested.connect(func(id):
		if entries.has(id) and entries[id].scene != "":
			EditorInterface.open_scene_from_path(entries[id].scene))
	canvas.placed.connect(func(id,r):
		var next := layout.duplicate(true)
		next.bounds[id] = r
		commit("Arrange "+canvas.tiles[id].title,next))
	add_child(dialog)
	var form := VBoxContainer.new()
	form.custom_minimum_size.x = 340
	dialog.add_child(form)
	form.add_child(field)
	form.add_child(choices)
	form.add_child(message)
	dialog.dialog_hide_on_ok = false
	dialog.confirmed.connect(submit)
	field.text_submitted.connect(func(_s): submit())
	add_child(picker)
	picker.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	picker.access = FileDialog.ACCESS_RESOURCES
	picker.filters = PackedStringArray(["*.png,*.webp,*.jpg,*.jpeg ; Map artwork"])
	picker.file_selected.connect(add_image)

func _tab_changed(i: int) -> void:
	if i == 1:
		connect_button.button_pressed = false
		cut_button.button_pressed = false
		wires.open_board()
		if focus_portal in wires.cards:
			wires._focus.call_deferred(focus_portal)
		focus_portal = ""

func open_board() -> void:
	if initialized:
		update_routes()
		return
	var cfg := ConfigFile.new()
	if FileAccess.file_exists(save_path):
		if cfg.load(save_path) != OK:
			notice.text = "The region layout could not be opened."
			return
		for key in layout:
			layout[key] = cfg.get_value("atlas",key,{})
	var c := wires.catalog
	c.scan()
	for id: String in c.rooms:
		var group := "settlements"
		if id == "prologue":
			group = "opening"
		elif id in OUTDOORS:
			group = "forest"
		elif id in KEEP:
			group = "castle"
		elif id in ["ending","snow_ending"]:
			group = "endings"
		elif id in Catalog.Legacy.ROOMS:
			group = "ice" if id not in ["snow_pass","snow_workers","snow_cabin","snow_hamlet","snow_mill"] else "legacy"
		elif id in Catalog.Campaign.SITES:
			group = "snow"
		var title := wires._title(id)
		if id in OUTDOORS:
			title = "Scene %d · %s" % [OUTDOORS.keys().find(id)+1,title]
		elif id in Catalog.Campaign.SITES:
			title = "Scene %d · %s" % [Catalog.Campaign.SITES.keys().find(id)+1,title]
		elif id == "path" or id == "grounds":
			title = ("Scene 14 · " if id=="path" else "Scene 15 · ")+title
		entries[id] = {"title":title,"group":group,"texture":wires._tex(id),"scene":c.rooms[id],"portal":id not in ["ending","snow_ending"]}
	for id: String in REFERENCES:
		var texture := AtlasTexture.new()
		texture.atlas = load("res://addons/map_flow/forest_reference.png")
		texture.region = FOREST[id]
		entries[id] = {"title":REFERENCES[id]+" (reference)","group":"forest","texture":texture,"scene":"","portal":false}
	initialized = true
	refresh()
	canvas.fit.call_deferred()

func names() -> Dictionary:
	var result := DEFAULTS.duplicate()
	result.merge(layout.names,true)
	return result

func members() -> Dictionary:
	var result := entries.duplicate()
	for path: String in layout.pictures:
		result[path] = {"title":path.get_file().get_basename(),"group":layout.pictures[path],"texture":load(path) if ResourceLoader.exists(path) else null,"scene":"","portal":false}
	return result

func switch_region(id: String) -> void:
	camera[active] = [canvas.offset,canvas.zoom]
	active = id
	canvas.selected = ""
	refresh()
	if camera.has(id):
		canvas.offset = camera[id][0]
		canvas.zoom = camera[id][1]
		canvas.queue_redraw()
	else:
		canvas.fit()

func refresh() -> void:
	var labels := names()
	if not labels.has(active):
		active = "forest"
	regions.clear()
	for id: String in labels:
		regions.add_item(labels[id])
		regions.set_item_metadata(regions.item_count-1,id)
		if id == active:
			regions.select(regions.item_count-1)
	canvas.tiles.clear()
	maps.clear()
	maps.add_item("Select a map")
	maps.set_item_metadata(0,"")
	var available := members()
	var keys := available.keys()
	var i := 0
	for id: String in keys:
		if not available.has(id):
			continue
		var item: Dictionary = available[id]
		if not artwork.button_pressed and not item.portal:
			continue
		var slot := i
		if item.group == active:
			i += 1
		if layout.members.get(id,item.group) != active:
			continue
		var texture: Texture2D = item.texture
		var extent := Vector2(260,200)
		if texture:
			extent = texture.get_size() * (256.0/maxf(texture.get_width(),texture.get_height()))
		var r := Rect2(Vector2((slot%4)*270,floori(float(slot)/4)*270),extent)
		if active=="forest" and not artwork.button_pressed:
			r = OUTDOORS.get(id,r)
		elif active=="snow" and SNOW_POSITIONS.has(id):
			r = Rect2(SNOW_POSITIONS[id], extent * (224.0/256.0))
		elif active=="castle" and KEEP.has(id):
			r = KEEP[id]
		elif active=="forest" and FOREST.has(id):
			r = FOREST[id]
		canvas.tiles[id] = {"title":item.title,"texture":texture,"rect":layout.bounds.get(id,r)}
		if id == "ref_road":
			canvas.tiles[id].pieces = [Rect2(0,0,371,116),Rect2(234,116,137,218)]
		maps.add_item(item.title)
		maps.set_item_metadata(maps.item_count-1,id)
	select_tile(canvas.selected)
	update_routes()
	update_hint()
	if canvas.tiles.is_empty():
		notice.text = "This region is empty. Choose Add map to bring a level here."

func select_tile(id: String) -> void:
	canvas.selected = id if canvas.tiles.has(id) else ""
	for i in maps.item_count:
		if maps.get_item_metadata(i) == canvas.selected:
			maps.select(i)
			break
	move_button.disabled = canvas.selected.is_empty()
	scene_button.disabled = not entries.has(id) or entries.get(id,{}).get("scene","") == ""
	links_button.disabled = not entries.get(id,{}).get("portal",false)
	update_hint()
	canvas.queue_redraw()

func show_form(kind: String) -> void:
	action = kind
	field.visible = kind in ["rename","new"]
	choices.visible = not field.visible
	message.text = ""
	dialog.title = {"rename":"Rename region","new":"Create region","move":"Move selected map to region","add":"Bring a map into this region"}[kind]
	dialog.ok_button_text = {"rename":"Rename","new":"Create","move":"Move","add":"Move here"}[kind]
	field.text = names()[active] if kind == "rename" else ""
	field.placeholder_text = "Region name"
	choices.clear()
	if kind == "move":
		for id: String in names():
			if id != active:
				choices.add_item(names()[id])
				choices.set_item_metadata(choices.item_count-1,id)
	elif kind == "add":
		var available := members()
		for id: String in available:
			if not artwork.button_pressed and not available[id].portal:
				continue
			var group: String = layout.members.get(id,available[id].group)
			if group != active:
				choices.add_item(names()[group]+"  /  "+available[id].title)
				choices.set_item_metadata(choices.item_count-1,id)
	dialog.popup_centered()
	if field.visible:
		field.grab_focus()
		field.select_all()

func submit() -> void:
	var next := layout.duplicate(true)
	var target := active
	var tile := canvas.selected
	if action in ["new","rename"]:
		var title := field.text.strip_edges()
		if title.is_empty():
			message.text = "Give the region a name."
			return
		for id: String in names():
			if names()[id].nocasecmp_to(title)==0 and (action=="new" or id!=active):
				message.text = "A region already has that name."
				return
		if action == "new":
			target = "region_"+str(Time.get_ticks_usec())
		next.names[target] = title
	else:
		if choices.selected < 0:
			return
		if action == "move":
			target = choices.get_item_metadata(choices.selected)
		else:
			tile = choices.get_item_metadata(choices.selected)
		next.members[tile] = target
		place_at_edge(next,tile,target)
	dialog.hide()
	commit(dialog.title,next)
	if names().has(target):
		if target != active:
			switch_region(target)
		if action in ["move","add"]:
			select_tile(tile)
			canvas.fit()

func place_at_edge(next: Dictionary,id: String,target: String) -> void:
	var previous := active
	var selection := canvas.selected
	active = target
	refresh()
	var right := 0.0
	for t: Dictionary in canvas.tiles.values():
		right = maxf(right, Rect2(t.rect).end.x)
	var tex: Texture2D = members().get(id,{}).get("texture")
	var extent := Vector2(220,160)
	if tex:
		extent = tex.get_size()*(220.0/maxf(tex.get_width(),tex.get_height()))
	next.bounds[id] = Rect2(Vector2(right+8,0),extent)
	active = previous
	refresh()
	select_tile(selection)

func add_image(path: String) -> void:
	var next := layout.duplicate(true)
	if next.pictures.has(path):
		switch_region(next.members.get(path,next.pictures[path]))
		select_tile(path)
		canvas.fit()
		return
	next.pictures[path] = active
	place_at_edge(next,path,active)
	var tex := load(path) as Texture2D
	if tex:
		next.bounds[path].size = tex.get_size()*(220.0/maxf(tex.get_width(),tex.get_height()))
	commit("Add map image",next)
	select_tile(path)
	canvas.fit()

func commit(label: String,next: Dictionary) -> void:
	if layout == next:
		return
	history.create_action(label)
	history.add_do_method(apply_layout.bind(next))
	history.add_undo_method(apply_layout.bind(layout.duplicate(true)))
	history.commit_action()

func apply_layout(next: Dictionary) -> void:
	var cfg := ConfigFile.new()
	for key in next:
		cfg.set_value("atlas",key,next[key])
	var err := cfg.save(save_path)
	if err == OK:
		layout = next.duplicate(true)
	refresh()
	if err != OK:
		notice.text = "Could not save region layout: "+error_string(err)




func set_cutting(on: bool) -> void:
	if on:
		connect_button.button_pressed = false
	canvas.cutting = on
	canvas.drag = ""
	canvas.mouse_default_cursor_shape = Control.CURSOR_CROSS if on else Control.CURSOR_ARROW
	update_hint()
	canvas.queue_redraw()

func cut_link(room: String, door: String) -> void:
	connect_button.button_pressed = false
	wires.cut_route(room, door, true)
	notice.text = wires.status.text

func set_connecting(on: bool) -> void:
	if on:
		cut_button.button_pressed = false
	canvas.connecting = on
	canvas.source = ""
	source_pin.clear()
	canvas.drag = ""
	canvas.mouse_default_cursor_shape = Control.CURSOR_CROSS if on else Control.CURSOR_ARROW
	update_hint()
	canvas.queue_redraw()

func update_hint() -> void:
	if canvas.cutting:
		notice.text = "Click a highlighted line to cut it. Paired portals disconnect both ways. Click Cut links again to finish."
	elif not canvas.connecting:
		notice.text = hint
		if canvas.selected in wires.catalog.exits:
			var destinations := PackedStringArray()
			var room := canvas.selected
			var doors: Dictionary = wires.catalog.exits[room].duplicate()
			for k in wires.data.doors.get(room,{}):
				doors[k] = ["",""]
			for k in doors:
				var dest: Array = wires.data.route(room,k,doors[k][0],doors[k][1])
				if dest.size()==2 and entries.has(dest[0]) and entries[dest[0]].title not in destinations:
					destinations.append(entries[dest[0]].title)
			for beat in wires.catalog.story[room]:
				var target: String = wires.catalog.story[room][beat][0]
				if entries.has(target):
					destinations.append(entries[target].title+" ("+str(beat)+")")
			if not destinations.is_empty():
				notice.text = entries[room].title+"  →  "+", ".join(destinations)
	elif canvas.source.is_empty():
		notice.text = "Click the walkable exit on the first level."
	else:
		notice.text = "From "+entries[canvas.source].title+" · Click the connecting path on another level. You can switch regions."

func update_routes() -> void:
	canvas.routes.clear()
	for a: String in canvas.tiles:
		if not wires.catalog.exits.has(a):
			continue
		var exits: Dictionary = wires.catalog.exits[a].duplicate()
		for key: String in wires.data.doors.get(a,{}):
			exits[key] = ["",""]
		for key: String in exits:
			var base: Array = exits[key]
			var dest: Array = wires.data.route(a,key,base[0],base[1])
			if dest.size()!=2 or not canvas.tiles.has(dest[0]):
				continue
			var a_uv: Vector2 = wires.data.doors.get(a,{}).get(key,wires.catalog.exit_points[a].get(key,Vector2(0.5,0.5)))
			var b_uv: Vector2 = wires.catalog.arrivals[dest[0]].get(dest[1],Vector2(0.5,0.5))
			if str(dest[1]).begins_with("door_"):
				b_uv = wires.data.doors.get(dest[0],{}).get(str(dest[1]).trim_prefix("door_"),b_uv)
			canvas.routes.append({"a":a,"key":key,"b":dest[0],"from_uv":a_uv,"to_uv":b_uv,"pair":wires.paired_route(a,key,dest)})
	update_hint()
	canvas.queue_redraw()

func pick_endpoint(id: String, uv: Vector2) -> void:
	if not entries.get(id,{}).get("portal",false):
		notice.text = "Choose a playable travel level."
		return
	if canvas.source == id:
		notice.text = "Choose a different level for the other end."
		return
	var pin := endpoint_at(id,uv)
	if canvas.source.is_empty():
		canvas.source = id
		canvas.source_uv = pin.uv
		source_pin = pin
		update_hint()
	else:
		var start := canvas.source
		var next := wires._snapshot()
		for endpoint in [source_pin,pin]:
			if not next.doors.has(endpoint.id):
				next.doors[endpoint.id] = {}
			next.doors[endpoint.id][endpoint.marker] = endpoint.arrival
		next.links[start+"/"+source_pin.exit] = [id,"door_"+pin.marker]
		next.links[id+"/"+pin.exit] = [start,"door_"+source_pin.marker]
		var label := entries[start].title as String
		label += " ↔ "+entries[id].title
		wires._commit(label,next)
		connect_button.button_pressed = false
		select_tile(id)
		notice.text = wires.status.text
	canvas.queue_redraw()

func endpoint_at(id: String,uv: Vector2) -> Dictionary:
	var existing: Dictionary = wires.data.doors.get(id,{})
	var native: Dictionary = wires.catalog.exit_points[id]
	var key := ""
	var point := uv
	var nearest := 9.0
	for options: Dictionary in [native,existing]:
		for candidate: String in options:
			if options == existing and candidate.begins_with("Arrival_") and native.has(candidate.trim_prefix("Arrival_")):
				continue
			if options == native and not wires.catalog.exits[id].has(candidate):
				continue
			var distance := ((Vector2(options[candidate])-uv)*canvas.screen_rect(id).size).length()
			if distance < nearest:
				key = candidate
				point = options[candidate]
				nearest = distance
	var arrival := point
	if native.has(key) and not Catalog.Campaign.SITES.has(id):
		# Native doors fire on contact. Spawn on their walkable side for the return journey.
		var from_center := point-Vector2(0.5,0.5)
		var inward := Vector2(-signf(from_center.x),0) if absf(from_center.x)>absf(from_center.y) else Vector2(0,-signf(from_center.y))
		arrival = (point+inward*0.065).clamp(Vector2(0.02,0.02),Vector2(0.98,0.98))
	var marker := key
	if key.is_empty() or not existing.has(key):
		var suffix := 1
		marker = "Passage1" if key.is_empty() else "Arrival_"+key
		while (existing.has(marker) and existing[marker]!=arrival) or wires.catalog.exits[id].has(marker) or ("door_"+marker) in wires.catalog.starts[id]:
			suffix += 1
			marker = ("Passage" if key.is_empty() else "Arrival_"+key+"_")+str(suffix)
	if key.is_empty():
		key = marker
	return {"id":id,"exit":key,"marker":marker,"uv":point,"arrival":arrival}
