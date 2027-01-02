class_name Jobs
extends RefCounted
## Daily life in Willowmere: paid gigs from the market's notice board,
## favours for the villagers, errands, and the little jobs of keeping a home
## together. Jobs appear in Tasks or Quests on the HUD and in the Satchel's
## "Jobs & Favours" tab with a giver, something to do and a reward.
##
## A job is finished by talking to whoever it's for (`to`) while carrying
## what they asked for (`need`), or by doing the thing (`flag`, set by
## ForestEvents, the snake nests or the home). Gigs come back the next day:
## a new day starts each time Knate and Elara sleep at home (Jobs.new_day()).
##
##   tag     Gig (paid) · Favour (helping someone) · Errand (buy and bring) · Home · Event
##   from    who offers it: a merchant id, a resident's first name, or "board"
##   to      who you bring it to
##   need    items to hand over {id: count}
##   give    items handed to you when you take the job (a parcel to deliver)
##   flag    finished when this Game flag is set instead of by talking
##   pay     coins;  gift: items given as thanks
##   daily   comes back the day after you finish it

const DB := {
	# --- notice board gigs (paid, every day) -----------------------------
	"gig_firewood": {"tag": "Gig", "from": "board", "to": "hazel", "title": "Firewood for the Bakehouse",
		"text": "Baker Hazel needs 3 bundles of firewood for her ovens. Fallen branches lie all over the forest roads.",
		"need": {"firewood": 3}, "pay": 15, "gift": {"acorn_bun": 2}, "daily": true,
		"done": ["villager: Oh, bless you both. The ovens were down to embers. Here — and take some buns, still warm."]},
	"gig_herbs": {"tag": "Gig", "from": "board", "to": "fern", "title": "Herbs for the Apothecary",
		"text": "Old Fern is out of wild herbs. Bring him 2 bunches from the forest.",
		"need": {"herb": 2}, "pay": 12, "gift": {"willow_tea": 1}, "daily": true,
		"done": ["villager: Sage, mint… and wild thyme! You've a good eye. Willow tea on the house."]},
	"gig_mushrooms": {"tag": "Gig", "from": "board", "to": "poppy", "title": "Mushroom Hunt",
		"text": "Grocer Poppy will pay for 3 baskets of wild mushrooms. They grow in the shade near water.",
		"need": {"mushroom": 3}, "pay": 14, "daily": true,
		"done": ["villager: Brown caps, every one. Elara taught you which ones, didn't she? *wink*"]},
	"gig_feathers": {"tag": "Gig", "from": "board", "to": "wynne", "title": "Feathers for the Loom",
		"text": "Weaver Wynne is trimming a festival cloak and needs 3 bright feathers.",
		"need": {"feather": 3}, "pay": 15, "daily": true,
		"done": ["villager: Blue and gold! The hem will sing. Here, for your trouble."]},
	"gig_bread_run": {"tag": "Gig", "from": "board", "to": "wren", "title": "Bread Run to the Farm",
		"text": "Hazel has a basket of honey bread for the rice farmers. Take it to Farmer Wren at the Forest Farm paddies.",
		"give": {"parcel": 1}, "need": {"parcel": 1}, "pay": 10, "gift": {"carrot": 2}, "daily": true,
		"done": ["villager: Hazel's bread! Hollis, LUNCH! …He can't hear me, he's up to his knees. Take some carrots, dear."]},
	"gig_bounty": {"tag": "Gig", "from": "board", "to": "yarrow", "title": "Snake Bounty",
		"text": "Trader Yarrow pays a bounty for every snake nest cleared in the Heartwood. Clear one, then tell him.",
		"flag": "bounty_nest", "pay": 30, "daily": true,
		"done": ["villager: A whole nest? Ha! The farmers will sleep easier. Bounty's yours, and I'll buy any scales you've got."]},
	# --- favours ---------------------------------------------------------
	"fav_rice_seed": {"tag": "Errand", "from": "hollis", "to": "hollis", "title": "Seed Rice for Hollis",
		"text": "Hollis has run out of seed rice for the last paddy. Buy 2 pouches from Seedsman Fenwick in the market.",
		"need": {"rice_seed": 2}, "pay": 8, "gift": {"egg": 2},
		"offer": ["villager: Blast. Out of seed rice and one paddy left bare.", "villager: Fenwick sells it at the market. Two pouches, and I'll pay you back with a little extra."],
		"done": ["villager: That's the last paddy sorted. Wren, they brought the seed! …She says thank you. And eggs."]},
	"fav_animals": {"tag": "Favour", "from": "thorn", "to": "thorn", "title": "Supper for the Animals",
		"text": "Thorn's goats ate the vegetable patch. Bring him 2 carrots or cabbages from Poppy's stall to feed the animals.",
		"need": {"carrot": 2}, "alt": {"cabbage": 2}, "gift": {"egg": 3, "feather": 1},
		"offer": ["thorn: The goats got into the greens again. Now there's nothing left for the rabbits.", "thorn: Two carrots or two cabbages from Poppy would do it. The animals will love you forever. Except the goose."],
		"done": ["thorn: Look at them go! Here — eggs from the hens, and a feather the goose dropped while trying to bite me."]},
	"fav_elder_tea": {"tag": "Favour", "from": "willowbark", "to": "willowbark", "title": "Tea for the Elder",
		"text": "Elder Willowbark's old roots ache in the damp. Bring him a cup of willow tea from Fern's Apothecary.",
		"need": {"willow_tea": 1}, "gift": {"sapling": 1},
		"offer": ["elder: Ah, the damp gets into my roots, child. A thousand years will do that.", "elder: Old Fern brews a willow tea that loosens them. If you are passing the market…"],
		"done": ["elder: Mmm. Bitter, warm, and brought with kindness. The best kind of tea.",
			"elder: Take this sapling. Every Tree-Folk home grows one. Plant it at your glade, and it will remember you."]},
	"fav_rake": {"tag": "Favour", "from": "basil", "to": "basil", "title": "Rake the Garden Beds",
		"text": "Gardener Basil's back is sore. Rake the 4 leaf piles in the west flower garden at River Bridge.",
		"flag": "rake_done", "gift": {"honey_jar": 1},
		"offer": ["villager: Oof. My back. Bramble says I rake like an old badger.", "villager: There are four piles of leaves on the beds. If you young ones raked them up, I'd owe you a jar of our honey."],
		"done": ["villager: Clean beds! Bramble, come and see. …She says it's adequate. That's high praise. Honey's yours."]},
	"fav_fish_gill": {"tag": "Favour", "from": "gill", "to": "gill", "title": "A Fish for Gill",
		"text": "Gill's best rod snapped. Catch a fish at the Whispering Falls and bring it to his stall.",
		"need": {"fish": 1}, "pay": 12, "gift": {"fishing_hook": 1},
		"offer": ["villager: My best rod snapped this morning. Snapped! On a pike the size of Thorn.", "villager: If you catch me a fish at the Falls, I'll pay you, and you can have my spare hooks."],
		"done": ["villager: A proper river fish! You'll make a fisherman yet, sky-boy. Hooks are yours."]},
	# --- home ------------------------------------------------------------
	"home_cook": {"tag": "Home", "from": "elara", "to": "", "title": "Cook Together",
		"text": "Enter Elara's home and take the left stairs to the kitchen. Cook any meal using pantry supplies or your bags.",
		"flag": "cooked_today", "daily": true},
	"home_plant": {"tag": "Home", "from": "elara", "to": "", "title": "Make the Glade a Home",
		"text": "Plant a sapling, fill the window boxes with flower seeds, and keep the lantern in oil. Each one changes the glade.",
		"flag": "home_made"},
}

## Jobs posted on the notice board, in the order they appear.
const BOARD := ["gig_firewood", "gig_herbs", "gig_mushrooms", "gig_bread_run", "gig_feathers", "gig_bounty"]
## How many board gigs are posted each day.
const BOARD_SIZE := 3


# ================================================================ state
static func day() -> int:
	return int(Game.flag("hw_day", 1))


## Called whenever Knate and Elara sleep at home: gigs come back, forage
## regrows, the forest rolls new events.
static func new_day() -> void:
	if Life.ongoing():
		load("res://src/world/together.gd").overnight()
	Game.set_flag("hw_day", day() + 1)
	Game.set_flag("cooked_today", false)
	for id in DB:
		if DB[id].get("daily", false) and Game.flag("job_done_" + id):
			Game.set_flag("job_done_" + id, false)
			if DB[id].has("flag"):
				Game.set_flag(DB[id].flag, false)


static func available() -> bool:
	## Daily life is open once Knate has met the market, and pauses after the abduction.
	if Life.ongoing():
		return Life.free_time()
	return not Game.story_mode() and Game.flag("tour_market") and not Game.flag("abducted")


static func active(id: String) -> bool:
	return Quests.is_active(id)


static func done(id: String) -> bool:
	return Game.flag("job_done_" + id)


## Today's notice board: a few gigs, chosen by the day so they change.
static func board_today() -> Array:
	var pool := BOARD.duplicate()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("board%d" % day())
	var out := []
	while out.size() < BOARD_SIZE and not pool.is_empty():
		out.append(pool.pop_at(rng.randi() % pool.size()))
	for id in BOARD:   # anything already taken stays on the board
		if active(id) and not id in out:
			out.append(id)
	return out


static func take(id: String) -> void:
	var j: Dictionary = DB[id]
	Quests.start(id, j.title, j.text)
	for item in j.get("give", {}):
		Game.add_item(item, j.give[item])
	Audio.sfx("quest_new", -6.0)


static func _has(need: Dictionary) -> bool:
	for item in need:
		if Game.item_count(item) < int(need[item]):
			return false
	return true


static func is_ready(id: String) -> bool:
	var j: Dictionary = DB[id]
	if j.has("flag"):
		return Game.flag(j.flag)
	return _has(j.get("need", {})) or (j.has("alt") and _has(j.alt))


static func finish(id: String) -> void:
	var j: Dictionary = DB[id]
	var need: Dictionary = j.get("need", {})
	if not _has(need) and j.has("alt"):
		need = j.alt
	for item in need:
		Game.remove_item(item, int(need[item]))
	if j.get("pay", 0) > 0:
		Game.add_coins(int(j.pay))
	for item in j.get("gift", {}):
		Game.add_item(item, int(j.gift[item]))
	Quests.complete(id)
	Game.set_flag("job_done_" + id)
	Game.set_flag("jobs_finished", int(Game.flag("jobs_finished", 0)) + 1)
	var bits := []
	if j.get("pay", 0) > 0:
		bits.append("+%d coins" % int(j.pay))
	for item in j.get("gift", {}):
		bits.append("%s ×%d" % [Items.name_of(item), int(j.gift[item])])
	UI.banner(str(j.title), ", ".join(bits) if not bits.is_empty() else "Done!")
	Audio.sfx("quest_done", -4.0)


## A flag-based job's condition was met (e.g. a nest was cleared).
static func mark(flag_name: String) -> void:
	Game.set_flag(flag_name)
	for id in DB:
		if DB[id].get("flag", "") == flag_name and active(id):
			Quests.set_text(id, DB[id].text + "  (Done: go and tell them!)" if DB[id].get("to", "") != "" else DB[id].text)
			if DB[id].get("to", "") == "":
				finish(id)


static func nest_cleared(_nest_id: String) -> void:
	if active("gig_bounty"):
		mark("bounty_nest")


# ============================================================ talking
## Called when talking to someone who might give or take a job. Plays the
## job's lines and returns true if a job was handed in or offered.
static func on_talk(who: String, speaker := "") -> bool:
	if not available() or Director.busy:
		return false
	var name_ := speaker if speaker != "" else who.capitalize()
	# Hand in.
	for id in DB:
		var j: Dictionary = DB[id]
		if active(id) and j.get("to", "") == who:
			if is_ready(id):
				await _say(name_, j.get("done", []))
				finish(id)
				return true
			UI.toast(_waiting(id))
	# Offer a favour.
	for id in DB:
		var j: Dictionary = DB[id]
		if j.get("from", "") == who and j.has("offer") and not active(id) and not done(id):
			await _say(name_, j.offer)
			take(id)
			return true
	return false


static func _waiting(id: String) -> String:
	var j: Dictionary = DB[id]
	if j.has("flag"):
		return "%s: not done yet." % j.title
	var parts := []
	for item in j.get("need", {}):
		parts.append("%s %d/%d" % [Items.name_of(item), Game.item_count(item), int(j.need[item])])
	return "%s — %s" % [j.title, ", ".join(parts)]


static func _say(speaker: String, lines: Array) -> void:
	if lines.is_empty():
		return
	UI.dialogue.name_override["villager"] = speaker
	await Director.say(lines)
	UI.dialogue.name_override.erase("villager")


## Residents with ordinary lines: a job first, otherwise their lines.
const TRAIL_PAY := 10
const TRAIL_BONUS := 75


static func trail_reward() -> int:
	var safe := Heartwood.safe_count()
	var paid := int(Game.flag("trail_paid", 0))
	return maxi(0, safe-paid) * TRAIL_PAY + (TRAIL_BONUS if safe == Heartwood.area_count() and paid < safe else 0)


static func resident_talk(npc: NPC) -> void:
	var reward := trail_reward()
	if reward > 0 and npc is Resident and npc.role != "shop" and not Audio.nature_only:
		var safe := Heartwood.safe_count()
		Game.set_flag("trail_paid", safe)
		Game.add_coins(reward)
		var thanks := "The families here put a little aside for you both. We can take the short way home again."
		if safe == Heartwood.area_count():
			thanks = "From the falls to the market, every path is safe. We’re taking the little ones berry picking tomorrow. You two made that possible."
		UI.toast("Willowmere • +%d coins" % reward, ThemeBuilder.LEAF)
		await _say(npc.display_name, ["villager: " + thanks])
	var who := str(npc.display_name).split(" ")[-1].to_lower()
	if Life.free_time() and int(Game.flag("visited_"+who,0)) != day():
		Game.set_flag("visited_"+who,day())
		var friendship := int(Game.flag("friend_"+who,0))+1
		Game.set_flag("friend_"+who,friendship)
		if friendship in [3,7,14]:
			var gift := "honey_bread" if friendship == 3 else ("honey_jar" if friendship == 7 else "honey_cake")
			Game.add_item(gift)
			await _say(npc.display_name,["villager: I saved this for you two. Share it on the walk home!"])
			UI.toast("%s • %s" % [npc.display_name,Items.name_of(gift)])
		else:
			UI.toast("%s • Friendship %d" % [npc.display_name,friendship])
	if await on_talk(who, npc.display_name):
		return
	await _say(npc.display_name, preload("res://src/world/colony.gd").story(npc.display_name, Array(npc.lines)))


# ============================================================ listing
## For the Satchel's Jobs tab: active jobs first, then the ones finished today.
static func listing() -> Array:
	var out := []
	if Game.flag("knate_joined"):
		var reward := trail_reward()
		var safe := Heartwood.safe_count()
		out.append({"title": "Safe Paths of Heartwood", "category": "Favour", "tag": "%d/%d" % [safe,Heartwood.area_count()],
			"text": Heartwood.trail_report(), "done": safe == Heartwood.area_count() and reward == 0,
			"reward": "Talk to a resident for %d coins." % reward if reward else ("Paid in full" if safe == Heartwood.area_count() else "10 coins per area, plus 75 for all paths.")})
	for id in DB:
		var j: Dictionary = DB[id]
		if active(id):
			out.append({"title": j.title, "category": Quests.category(id), "tag": j.tag, "text": Quests.quests[id].text if Quests.quests.has(id) else j.text,
				"reward": _reward_text(j), "done": false})
	for id in DB:
		if done(id) and not active(id):
			var j: Dictionary = DB[id]
			out.append({"title": j.title, "category": Quests.category(id), "tag": j.tag + (" · back tomorrow" if j.get("daily", false) else " · done"),
				"text": j.text, "reward": "", "done": true})
	return out


static func _reward_text(j: Dictionary) -> String:
	var bits := []
	if j.get("pay", 0) > 0:
		bits.append("%d coins" % int(j.pay))
	for item in j.get("gift", {}):
		bits.append(Items.name_of(item))
	return ", ".join(bits)


# ============================================================ notice board
## The notice board by the empty poultry stall in Willowmere Market.
static func notice_board(lvl: Level, pos: Vector2) -> void:
	var holder := Node2D.new()
	holder.position = Heartwood.snap(lvl, pos, 40.0)
	lvl.world.add_child(holder)
	holder.draw.connect(func() -> void:
		var ink := Color(0.16, 0.09, 0.13)
		holder.draw_rect(Rect2(-64, -150, 10, 150), ink)
		holder.draw_rect(Rect2(54, -150, 10, 150), ink)
		holder.draw_rect(Rect2(-62, -150, 6, 150), Color(0.5, 0.33, 0.2))
		holder.draw_rect(Rect2(56, -150, 6, 150), Color(0.5, 0.33, 0.2))
		holder.draw_rect(Rect2(-84, -196, 168, 104), ink)
		holder.draw_rect(Rect2(-80, -192, 160, 96), Color(0.62, 0.43, 0.26))
		var papers := [[Rect2(-70, -184, 44, 54), Color(0.98, 0.95, 0.85)], [Rect2(-20, -180, 40, 48), Color(0.95, 0.9, 0.75)],
			[Rect2(26, -186, 44, 56), Color(0.98, 0.93, 0.8)], [Rect2(-44, -128, 40, 28), Color(0.93, 0.88, 0.72)]]
		for p in papers:
			holder.draw_rect(p[0], p[1])
			holder.draw_rect(p[0], ink, false, 2.0)
			for k in 3:
				var r: Rect2 = p[0]
				holder.draw_line(r.position + Vector2(6, 10 + k * 10), r.position + Vector2(r.size.x - 6, 10 + k * 10), Color(0.4, 0.3, 0.3), 1.5))
	holder.queue_redraw()
	Market.shop_sign(lvl, "Notice Board", holder.position + Vector2(0, -226))
	var it := Interactable.new()
	it.prompt = "Read the notice board"
	it.prompt_height = 240.0
	it.radius = 170.0
	holder.add_child(it)
	it.interacted.connect(func(_by: Node) -> void: open_board())
	lvl.set_meta("notice_board", holder)


static func open_board() -> void:
	if Director.busy:
		return
	if not available():
		UI.toast("The board is bare today.")
		return
	var m := Menus.make_modal("Notice Board", 1100)
	var root: Control = m[0]
	var v: VBoxContainer = m[1]
	var sub := ThemeBuilder.label("Day %d in Willowmere. Paid work, pinned up by the merchants." % day(), 26, ThemeBuilder.MUTED, ThemeBuilder.serif_italic)
	v.add_child(sub)
	var first: Button = null
	for id in board_today():
		var j: Dictionary = DB[id]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		v.add_child(row)
		var tv := VBoxContainer.new()
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(tv)
		tv.add_child(ThemeBuilder.label("%s  ·  %d coins" % [j.title, int(j.get("pay", 0))], 30, ThemeBuilder.GOLD, ThemeBuilder.serif))
		var t := ThemeBuilder.label(str(j.text), 22, ThemeBuilder.INK)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.custom_minimum_size = Vector2(700, 0)
		tv.add_child(t)
		var state := "Taken" if active(id) else ("Done for today" if done(id) else "Take the job")
		var b := Menus.button(state, func() -> void:
			take(id)
			root.queue_free()
			root.get_tree().paused = false)
		b.custom_minimum_size = Vector2(240, 64)
		b.disabled = active(id) or done(id)
		row.add_child(b)
		if first == null and not b.disabled:
			first = b
	var close := Menus.button("Back", func() -> void:
		root.queue_free()
		root.get_tree().paused = false)
	v.add_child(close)
	UI.open_modal(root)
	root.get_tree().paused = true
	(first if first else close).grab_focus.call_deferred()
