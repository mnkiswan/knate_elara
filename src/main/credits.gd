class_name Credits
extends RefCounted
## Credits text shared by the title screen and the ending roll.
## ["h", text] = heading, ["", text] = entry.

const LINES := [
	["h", "Knate & Elara"],
	["", "Episode I: Fate of the Fight · Episode II: Frostveil Peaks"],
	["", "Original story, characters, world & hand-painted art"],
	["", "The Knate & Elara team"],
	["h", "Game Design & Programming"],
	["", "Rebuilt from the ground up in Godot 4.7.2"],
	["h", "Music & Sound"],
	["", "Original score & sound effects composed for this demo"],
	["", "Footsteps from the Kenney audio collection (CC0)"],
	["h", "Licensed Music"],
	["", "\"Soliloquy\", \"Dream Raid\", \"Woodland Fantasy\","],
	["", "\"Colossal Boss Battle Theme\", \"Snowland Town\""],
	["", "by Matthew Pablo — matthewpablo.com (CC-BY 3.0)"],
	["", "\"Cold Sanctuary\" composed by Jonathan Shaw — www.jshaw.co.uk (CC-BY 3.0)"],
	["", "\"The Wraiths of Winter\" by HitCtrl (CC-BY 3.0)"],
	["", "\"Something is Near\" by Marcelo Fernandez — marcelofernandezmusic.com (CC-BY)"],
	["", "\"Battle Theme A\", \"Icy Realm\" by The Cynic Project — cynicmusic.com (CC0)"],
	["", "\"The Bard's Tale\", \"Lament for a Warrior's Soul\" by RandomMind (CC0)"],
	["", "\"Apple Cider\" by Zane Little Music (CC0)"],
	["", "\"Mirror Lake\" by Joth (CC0)"],
	["", "Found on OpenGameArt.org. Tracks trimmed and level-matched for the game."],
	["", "CC-BY 3.0: creativecommons.org/licenses/by/3.0"],
	["h", "Fonts"],
	["", "Lora & Poppins — SIL Open Font License"],
	["h", "Engine"],
	["", "Godot Engine — godotengine.org (MIT)"],
	["h", "Thank you for playing!"],
]


static func show_pages(previous: Control) -> void:
	var modal := Menus.make_modal("Credits", 1080)
	var root: Control = modal[0]
	var container: VBoxContainer = modal[1]
	var pages := TabContainer.new()
	pages.tabs_visible = false
	pages.custom_minimum_size = Vector2(940,510)
	pages.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	container.add_child(pages)
	for start in [0,9,18]:
		var page := VBoxContainer.new()
		page.alignment = BoxContainer.ALIGNMENT_CENTER
		page.add_theme_constant_override("separation",10)
		pages.add_child(page)
		var stop: int = start+9 if start < 18 else LINES.size()
		for i in range(start,stop):
			var header: bool = LINES[i][0] == "h"
			var label := ThemeBuilder.label(LINES[i][1], 26 if header else 23, ThemeBuilder.GOLD if header else ThemeBuilder.INK, ThemeBuilder.serif if header else ThemeBuilder.sans)
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			page.add_child(label)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation",18)
	container.add_child(row)
	row.add_child(Menus.button("Previous",func(): pages.current_tab = (pages.current_tab+2)%3))
	var next := Menus.button("Next",func(): pages.current_tab = (pages.current_tab+1)%3)
	row.add_child(next)
	row.add_child(Menus.button("Close",func():
		root.queue_free()
		if is_instance_valid(previous):
			previous.grab_focus()))
	UI.open_modal(root)
	next.grab_focus()
