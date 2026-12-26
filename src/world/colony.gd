extends RefCounted
const Stories := preload("res://src/world/colony_stories.gd")
const Child := preload("res://src/actors/colony_child.gd")
const MarketNeighbor := preload("res://src/actors/market_villager.gd")
const NEIGHBORS := ["Mabli", "Ollo", "Perrin"]
const QUEST_KIDS := ["Daisy", "Burdock"]


static func child(who: String, role: String, lines: Array, calls: Array) -> Resident:
	var kid := Child.new()
	kid.look = Stories.RESIDENTS.find(who)
	kid.display_name = who
	kid.role = "wander" if role == "play" and who not in Stories.CHILDREN else role
	kid.lines = PackedStringArray(lines)
	kid.barks = PackedStringArray(calls)
	kid.custom_talk = true
	kid.talked.connect(func(n: NPC) -> void:
		if not n.has_meta("story"):
			Jobs.resident_talk(n))
	return kid


static func story(who: String, original: Array, speaker := "villager") -> Array:
	if not Stories.PEOPLE.has(who):
		return original
	var profile: Array = Stories.PEOPLE[who]
	var key := "colony_met_" + who
	var met := bool(Game.flag(key))
	Game.set_flag(key)
	var lines := original.duplicate()
	if lines.is_empty():
		lines.append(speaker + ": " + profile[4])
	var reply := "colony_reply_" + who
	if not met:
		lines.append(speaker + ": " + profile[2])
	elif Game.flag("colony_met_" + profile[1]) and not Game.flag(reply):
		Game.set_flag(reply)
		lines = [speaker + ": " + profile[3]]
	elif not Game.flag(reply):
		lines.append(speaker + ": " + profile[2])
	elif Game.flag("colony_home_" + profile[0]) and not Game.flag("colony_guest_" + who):
		Game.set_flag("colony_guest_" + who)
		lines = [speaker + ": " + profile[5]]
	return lines


# Pick the day's locations once on map entry. Nobody vanishes during a conversation.
# One of three groups takes a break at home. Quest givers stay at their posts.
static func resting(who: String) -> bool:
	var index := Stories.RESIDENTS.find(who)
	if index < 0 and who in NEIGHBORS:
		index = 21 + NEIGHBORS.find(who)
	if index < 0 or who in QUEST_KIDS:
		return false
	var shift := ((int(Game.flag("farm_minutes", 420) / 240.0) if Life.free_time() else int(Game.play_time / 240.0)) + Jobs.day() - 1) % 4
	return shift > 0 and (index + int(index / 3.0)) % 3 == shift - 1


static func missing(who: String) -> bool:
	var trip: Array = Game.flag("colony_away_" + who, [])
	return ForestEvents.on() and trip.size() == 2 and int(trip[0]) == Jobs.day() and not Game.flag(trip[1])


static func populate(lvl: Level) -> void:
	for n in lvl.world.get_children():
		if n is Resident and Stories.PEOPLE.has(n.display_name):
			if resting(n.display_name) or missing(n.display_name):
				n.free()
			elif not Game.flag("abducted"):
				n.barks.append(Stories.PEOPLE[n.display_name][4])
	for house in Stories.HOMES:
		var entry: Array = Stories.HOMES[house]
		if entry[0] != lvl.level_id:
			continue
		var door := Heartwood.snap(lvl, entry[1], 36)
		var plaque := Interactable.new()
		plaque.prompt = house
		plaque.prompt_height = 86
		plaque.radius = 145
		plaque.interacted.connect(_visit.bind(house))
		lvl.add_actor(plaque, door)
		var seat := 0
		for who in Stories.PEOPLE:
			if Stories.PEOPLE[who][0] != house or not resting(who) or missing(who):
				continue
			var local: Resident
			if who in NEIGHBORS:
				local = MarketNeighbor.new()
				local.look = NEIGHBORS.find(who)
				local.display_name = who
				local.custom_talk = true
				local.talked.connect(Jobs.resident_talk)
			else:
				local = child(who, "wander", [], [])
			local.role = "wander"
			local.set_meta("at_home", true)
			local.radius = 72
			local.move_speed = 68 + seat * 7
			local.lines = PackedStringArray(["villager: " + Stories.PEOPLE[who][4]])
			local.barks = PackedStringArray([Stories.PEOPLE[who][4]])
			var side := -1 if seat % 2 == 0 else 1
			var pos := door + Vector2(side * 184, 74 + 135 * floori(seat / 2.0))
			lvl.add_actor(local, Heartwood.snap(lvl, pos, 40))
			seat += 1


static func _visit(_actor: Node, house: String) -> void:
	if Director.busy:
		return
	var names := PackedStringArray()
	var here := PackedStringArray()
	for who in Stories.PEOPLE:
		if Stories.PEOPLE[who][0] == house:
			names.append(who)
			for resident in Game.level.world.get_children():
				if resident is Resident and resident.display_name == who and resident.has_meta("at_home"):
					here.append(who)
	Game.set_flag("colony_home_" + house)
	var lines := ["narrator: " + house + "  •  " + ", ".join(names), "narrator: " + Stories.HOMES[house][2]]
	if not here.is_empty():
		lines.append("narrator: Out on the doorstep today — " + ", ".join(here) + ".")
	await Director.say(lines)
