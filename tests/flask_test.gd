extends Node
## Elara's Flasks: slot cap, extra slots, refills and old-save migration.
##   godot --headless --path . res://tests/flask_test.tscn

var fails := 0


func _check(ok: bool, what: String) -> void:
	printerr(("PASS " if ok else "FAIL ") + what)
	if not ok:
		fails += 1


func _ready() -> void:
	Game.flags.clear()
	Game.inventory.clear()
	_check(not Game.has_flasks() and Game.refill_flasks() == 0, "no slots and no refill before the first flask")
	_check(Game.add_item("water") == 1, "Elara's first flask is added")
	_check(Game.flask_slots() == Game.FLASK_BASE_SLOTS, "first flask opens the base slots")
	_check(Game.add_item("water", 5) == 1 and Game.item_count("water") == 2, "flasks stop at the slot cap")
	_check(Game.add_flask_slot() and Game.flask_slots() == 3, "Thorn's gift opens a third slot")
	_check(not Game.add_flask_slot() and Game.flask_slots() == Game.FLASK_MAX_SLOTS, "slots stop at the maximum")
	Game.remove_item("water", 3)
	_check(Game.refill_flasks() == 3 and Game.item_count("water") == 3, "refill tops every slot back up")
	_check(Game.refill_flasks() == 0, "refill with full flasks does nothing")
	_check(Game.add_item("fish", 4) == 4 and Game.item_count("fish") == 4, "other items are not capped")
	# A save from before the cap: 4 flasks and no slot flag.
	Game.flags.clear()
	Game.inventory = {"water": 4}
	Game._migrate_flasks()
	_check(Game.flask_slots() == 3 and Game.item_count("water") == 3, "old saves get slots and are trimmed to the cap")
	Game.flags.clear()
	Game.inventory = {"water": 1}
	Game._migrate_flasks()
	_check(Game.flask_slots() == 2 and Game.item_count("water") == 1, "old saves with one flask get the base slots")
	_check("home" in Game.FLASK_REFILL_LEVELS and "throne" not in Game.FLASK_REFILL_LEVELS, "refills happen at rest points only")
	printerr("flask_test: %d failure(s)" % fails)
	get_tree().quit(1 if fails > 0 else 0)
