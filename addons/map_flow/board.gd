@tool
extends VBoxContainer

signal routes_saved

const Catalog = preload("res://addons/map_flow/catalog.gd")
const WireGraph = preload("res://addons/map_flow/wires.gd")
const DATA_PATH := "res://data/world/map_connections.tres"
const BLUE := Color("#88c8ea")
const GOLD := Color("#efc982")
const STORY := Color("#9891a5")

var catalog := Catalog.new()
var data = preload(DATA_PATH)
var graph := WireGraph.new()
var picker := OptionButton.new()
var all_markers := CheckButton.new()
var status := Label.new()
var selected := ""
var outputs := {}
var inputs := {}
var history := UndoRedo.new()
var cards := {}
var built := false
var dialog := ConfirmationDialog.new()
var door_list := OptionButton.new()
var door_name := LineEdit.new()
var preview := TextureRect.new()
var pin := Vector2(-1,-1)
var form_error := Label.new()
var remove_button: Button
var editing_room := ""

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var bar := HBoxContainer.new()
	add_child(bar)
	bar.add_child(picker)
	picker.tooltip_text = "Jump to a map"
	picker.item_selected.connect(func(i: int): _focus(picker.get_item_metadata(i)))
	_button(bar,"Fit all",_fit_all)
	_button(bar,"Open scene",func(): EditorInterface.open_scene_from_path(catalog.rooms[selected]))
	_button(bar,"Portals…",_edit_doors)
	all_markers.text = "All arrival markers"
	bar.add_child(all_markers)
	all_markers.toggled.connect(func(_v): _rebuild())
	_button(bar,"Undo",func(): history.undo())
	_button(bar,"Redo",func(): history.redo())
	_button(bar,"Refresh",open_board)
	add_child(graph)
	graph.size_flags_vertical = Control.SIZE_EXPAND_FILL
	graph.right_disconnects = true
	graph.gui_input.connect(_wire_input)
	graph.show_arrange_button = false
	graph.zoom_min = 0.18
	graph.connection_request.connect(_connect_ports)
	graph.disconnection_request.connect(_disconnect_ports)
	graph.end_node_move.connect(_save_positions)
	graph.node_selected.connect(func(n): _select(n.name))
	status.text = "Drag a gold door to a blue arrival. Right-click a wire or door label to cut one direction. Grey story links are locked."
	add_child(status)
	_setup_dialog()

func _button(parent: Control, label: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = label
	button.pressed.connect(action)
	parent.add_child(button)
	return button

func open_board() -> void:
	catalog.scan()
	picker.clear()
	for id: String in catalog.rooms:
		picker.add_item(_title(id))
		picker.set_item_metadata(picker.item_count-1,id)
	if selected not in catalog.rooms:
		selected = "prologue"
	_rebuild()
	_select(selected)
	if not built:
		graph.zoom = 0.72
		built = true

func _title(id: String) -> String:
	return Catalog.GameState.LEVEL_NAMES.get(id,id.capitalize())

func _select(id: String) -> void:
	selected = id
	for i in picker.item_count:
		if picker.get_item_metadata(i) == id:
			picker.select(i)
			break

func _fit_all() -> void:
	if cards.is_empty():
		return
	var area := Rect2()
	for card: GraphNode in cards.values():
		var rect := Rect2(card.position_offset,card.size)
		area = area.merge(rect) if area.has_area() else rect
	area = area.grow(40)
	graph.zoom = clampf(minf(graph.size.x/area.size.x,graph.size.y/area.size.y),graph.zoom_min,1.0)
	graph.scroll_offset = area.get_center()*graph.zoom - graph.size/2


func _focus(id: String) -> void:
	_select(id)
	var card: GraphNode = cards[id]
	graph.zoom = maxf(graph.zoom,0.72)
	graph.set_selected(card)
	graph.scroll_offset = (card.position_offset + card.size/2)*graph.zoom - graph.size/2

func _tex(id: String) -> Texture2D:
	var path := "res://addons/map_flow/previews/"+id+".webp"
	return load(path) if ResourceLoader.exists(path) else null

func _effective(id: String, key: String) -> Array:
	if catalog.story[id].has(key):
		return catalog.story[id][key]
	var base: Array = catalog.exits[id].get(key,["",""])
	return data.route(id,key,base[0],base[1])

func _rebuild() -> void:
	graph.clear_connections()
	for card in cards.values():
		graph.remove_child(card)
		card.free()
	cards.clear()
	inputs.clear()
	outputs.clear()
	var needed := {}
	for id: String in catalog.rooms:
		needed[id] = ["start"]
		var keys: Array = catalog.exits[id].keys()
		keys.append_array(data.doors.get(id,{}).keys())
		keys.append_array(catalog.story[id].keys())
		outputs[id] = keys
	for id: String in outputs:
		for key: String in outputs[id]:
			var dest := _effective(id,key)
			if dest.size()==2 and needed.has(dest[0]) and dest[1] not in needed[dest[0]]:
				needed[dest[0]].append(dest[1])
	var y := 40.0
	var col := 0
	var row_height := 0.0
	for id: String in catalog.rooms:
		if col == 5 or (col > 0 and id in ["snow_pass","snow_valley"]):
			y += row_height + 130
			col = 0
			row_height = 0
		inputs[id] = catalog.starts[id].duplicate() if all_markers.button_pressed else needed[id]
		for door: String in data.doors.get(id,{}):
			var arrival := "door_"+door
			if arrival not in inputs[id]:
				inputs[id].append(arrival)
		var card := GraphNode.new()
		card.name = id
		card.title = _title(id)
		card.custom_minimum_size.x = 265
		graph.add_child(card)
		cards[id] = card
		card.position_offset = data.positions.get(id,Vector2(40+col*450,y))
		var thumb := TextureRect.new()
		thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		thumb.custom_minimum_size = Vector2(240,100)
		thumb.texture = _tex(id)
		thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(thumb)
		for i in maxi(inputs[id].size(),outputs[id].size()):
			var row := HBoxContainer.new()
			row.mouse_filter = Control.MOUSE_FILTER_IGNORE
			card.add_child(row)
			var left: bool = i < inputs[id].size()
			var right: bool = i < outputs[id].size()
			var key: String = outputs[id][i] if right else ""
			var readonly: bool = catalog.story[id].has(key)
			_label(row,inputs[id][i] if left else "",BLUE,false)
			var door_label := _label(row,key,STORY if readonly else GOLD,true)
			if right and not readonly:
				door_label.mouse_filter = Control.MOUSE_FILTER_STOP
				door_label.tooltip_text = "Right-click to disconnect"
				door_label.gui_input.connect(func(event: InputEvent):
					if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
						cut_route(id,key)
						door_label.accept_event())
			card.set_slot(i+1,left,0,BLUE,right,0,STORY if readonly else GOLD)
		row_height = maxf(row_height,card.get_combined_minimum_size().y)
		col += 1
	for id: String in outputs:
		for i in outputs[id].size():
			var dest := _effective(id,outputs[id][i])
			if dest.size()!=2 or not inputs.has(dest[0]):
				continue
			var port: int = inputs[dest[0]].find(dest[1])
			if port >= 0:
				graph.connect_node(id,i,dest[0],port)

func _label(row: Control, value: String, tint: Color, align_right: bool) -> Label:
	var label := Label.new()
	label.text = value.replace("_"," ")
	label.modulate = tint
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if align_right:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(label)
	return label

func _wire_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		var wire := graph.get_closest_connection_at_point(event.position, 10.0)
		if not wire.is_empty():
			var room := str(wire.from_node)
			cut_route(room, outputs[room][wire.from_port])
			graph.accept_event()

# Only pair the exact door markers created together by Connect levels.
# Other routes between the same maps remain independent.
func paired_route(room: String, door: String, dest: Array) -> String:
	if dest.size() != 2 or not str(dest[1]).begins_with("door_"):
		return ""
	var other: String = dest[0]
	var marker := str(dest[1]).trim_prefix("door_")
	var reverse := marker
	if marker.begins_with("Arrival_") and catalog.exits[other].has(marker.trim_prefix("Arrival_")):
		reverse = marker.trim_prefix("Arrival_")
	var key := other + "/" + reverse
	var own := "Arrival_" + door if catalog.exits[room].has(door) else door
	if data.links.get(key, []) == [room, "door_" + own]:
		return key
	return ""

func cut_route(room: String, door: String, both := false) -> void:
	if catalog.story[room].has(door):
		status.text = "Story transitions are locked. Select a travel door instead."
		return
	var dest := _effective(room, door)
	if dest.size() != 2 or dest[0] == "":
		return
	var next := _snapshot()
	var reverse := paired_route(room, door, dest) if both else ""
	# An explicit empty route overrides built-in destinations on reload.
	next.links[room + "/" + door] = []
	if reverse != "":
		next.links[reverse] = []
	var arrow := " ↔ " if reverse != "" else " → "
	_commit("Cut " + _title(room) + arrow + _title(dest[0]), next)

func _connect_ports(from: StringName, out_port: int, to: StringName, in_port: int) -> void:
	_change_link(from,outputs[from][out_port],[str(to),inputs[to][in_port]])

func _disconnect_ports(from: StringName, out_port: int, _to: StringName, _in_port: int) -> void:
	cut_route(from,outputs[from][out_port])

func _change_link(id: String, key: String, route: Array) -> void:
	if catalog.story[id].has(key):
		status.text = "This transition is controlled by the story. Use Portals… to add a separate door."
		return
	var next := _snapshot()
	next.links[id+"/"+key] = route
	_commit("Change "+_title(id)+" / "+key,next)

func _snapshot() -> Dictionary:
	return {"positions":data.positions.duplicate(true),"links":data.links.duplicate(true),"doors":data.doors.duplicate(true)}

func _commit(label: String, next: Dictionary) -> void:
	var old := _snapshot()
	if old == next:
		return
	history.create_action(label)
	history.add_do_method(_apply.bind(next,label))
	history.add_undo_method(_apply.bind(old,"Undo "+label))
	history.commit_action()

func _apply(state: Dictionary, label: String) -> void:
	var before := _snapshot()
	data.positions = state.positions.duplicate(true)
	data.links = state.links.duplicate(true)
	data.doors = state.doors.duplicate(true)
	var err := ResourceSaver.save(data,data.resource_path)
	if err != OK:
		data.positions = before.positions
		data.links = before.links
		data.doors = before.doors
		status.text = "Save failed: "+error_string(err)
	else:
		status.text = label+" · Saved"
		routes_saved.emit()
	if built:
		_rebuild.call_deferred()

func _save_positions() -> void:
	var next := _snapshot()
	for id: String in cards:
		next.positions[id] = cards[id].position_offset
	_commit("Arrange maps",next)

func _setup_dialog() -> void:
	dialog.title = "Map portals"
	dialog.ok_button_text = "Save portal"
	add_child(dialog)
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 460
	dialog.add_child(box)
	box.add_child(door_list)
	door_list.item_selected.connect(_load_door)
	door_name.placeholder_text = "Door name, e.g. WestGate"
	box.add_child(door_name)
	var hint := Label.new()
	hint.text = "Click the walkable side of a doorway to place its interaction and arrival."
	box.add_child(hint)
	preview.custom_minimum_size = Vector2(460,300)
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.mouse_default_cursor_shape = Control.CURSOR_CROSS
	box.add_child(preview)
	preview.gui_input.connect(_pick_point)
	preview.draw.connect(_draw_pin)
	box.add_child(form_error)
	remove_button = _button(box,"Remove this portal and its links",_remove_door)
	dialog.dialog_hide_on_ok = false
	dialog.confirmed.connect(_store_door)

func _edit_doors() -> void:
	if selected in ["ending","snow_ending"]:
		status.text = "This is an ending screen. Choose a playable map for a portal."
		return
	editing_room = selected
	dialog.title = "Portals · "+_title(selected)
	door_list.clear()
	door_list.add_item("Add a portal")
	for key: String in data.doors.get(selected,{}):
		door_list.add_item(key)
	preview.texture = _tex(selected)
	_load_door(0)
	dialog.popup_centered()

func _load_door(i: int) -> void:
	door_name.editable = i==0
	door_name.text = "" if i==0 else door_list.get_item_text(i)
	pin = Vector2(-1,-1) if i==0 else data.doors[editing_room][door_name.text]
	remove_button.visible = i!=0
	form_error.text = ""
	preview.queue_redraw()

func _image_rect() -> Rect2:
	var size_px := preview.size
	if preview.texture:
		var tex := preview.texture.get_size()
		size_px = tex * minf(preview.size.x/tex.x,preview.size.y/tex.y)
	return Rect2((preview.size-size_px)*0.5,size_px)

func _pick_point(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		var rect := _image_rect()
		if rect.has_point(event.position):
			pin = (event.position-rect.position)/rect.size
			preview.queue_redraw()

func _draw_pin() -> void:
	if pin.x>=0:
		var rect := _image_rect()
		var at := rect.position+rect.size*pin
		preview.draw_circle(at,8,Color.BLACK)
		preview.draw_circle(at,5,GOLD)

func _store_door() -> void:
	var key := door_name.text.strip_edges()
	if key.is_empty() or not key.is_valid_ascii_identifier() or pin.x<0:
		form_error.text = "Enter a name using letters, digits or underscores, then click the map."
		return
	if door_list.selected==0 and (key in outputs[editing_room] or "door_"+key in catalog.starts[editing_room]):
		form_error.text = "This name is already in use."
		return
	var next := _snapshot()
	if not next.doors.has(editing_room):
		next.doors[editing_room] = {}
	next.doors[editing_room][key] = pin
	_commit("Place "+key,next)
	dialog.hide()

func _remove_door() -> void:
	var key := door_name.text
	var next := _snapshot()
	next.doors[editing_room].erase(key)
	next.links.erase(editing_room+"/"+key)
	for source in next.links.keys():
		if next.links[source]==[editing_room,"door_"+key]:
			next.links[source] = []
	_commit("Remove "+key,next)
	dialog.hide()
