extends Node
## West garden. Each worker prepares and seeds their own border, then tends it.
## The four middle beds are reserved for the player's planting quest.
const ROWS := [
	[Vector2(838, 513), Vector2(887, 733), Vector2(904, 988)],
	[Vector2(195, 1035), Vector2(137, 782), Vector2(168, 506)],
]
const FLOWERS := ["flower_pink", "lavender", "flower_yellow", "flower_blue", "flower_red"]
const BLOOM_SECONDS := 48.0
const AWAY_SECONDS := 10.0
# Established plants in the painted garden. Other stems remain for the bees.
const MATURE := ["Prop57", "Prop183", "Prop246"]
var picks: Array[Interactable] = []
var level: Level
var growing := {}
var soil := {}
var check_in := 0.0


func setup(lvl: Level, basil: Resident, bramble: Resident) -> void:
	level = lvl
	name = "FlowerGarden"
	lvl.add_child(self)
	Heartwood.arrange_flowers(lvl, false)
	if not Game.flag("tour_flowers"):
		Heartwood.prayer_bouquet()
	for path in MATURE:
		var stem := lvl.world.get_node(path) as Sprite2D
		var foot := stem.position + stem.offset + Vector2(0, stem.region_rect.size.y * 0.5 - 4)
		var kind: String = stem.get_meta("bloom")
		_offer(stem, foot, path, kind, 180.0)
	_assign(basil, 0)
	_assign(bramble, 1)


func _assign(worker: Resident, row: int) -> void:
	var key := worker.folk + "_border"
	var steps: int = ROWS[row].size() * 2
	var state: Dictionary = Game.flag(key, {"step": 0, "time": Game.play_time, "day": Jobs.day()})
	var step := int(state.step)
	# Simulate missed shifts on return. Unvisited gardens always begin empty.
	var elapsed := maxf(0.0, Game.play_time - float(state.time))
	var overnight := Jobs.day() > int(state.day)
	var caught_up: int = steps if overnight else mini(steps, step + int(elapsed / AWAY_SECONDS))
	for i in range(caught_up):
		var spot: Vector2 = ROWS[row][i / 2]
		if i % 2 == 0:
			prepare(i / 2 + row * 3, spot)
		else:
			var planted_at := float(state.time) + (i - step + 1) * AWAY_SECONDS
			plant(i / 2 + row * 3, spot, planted_at, int(state.day))
	if caught_up != step:
		state.step = caught_up
		state.time = Game.play_time
		state.day = Jobs.day()
	Game.set_flag(key, state)
	var route := {"bed": (caught_up / 2) % ROWS[row].size(), "strokes": 0}
	worker.work_site = ROWS[row][route.bed]
	worker.work_stroke.connect(func() -> void:
		route.strokes += 1
		if route.strokes < (4 if int(state.step) >= steps else 3):
			return
		route.strokes = 0
		if int(state.step) < steps:
			state.step = int(state.step) + 1
			state.time = Game.play_time
			state.day = Jobs.day()
			Game.set_flag(key, state)
			if int(state.step) % 2 == 1:
				prepare(route.bed + row * 3, worker.work_site)
				return
			plant(route.bed + row * 3, worker.work_site, Game.play_time, Jobs.day())
		route.bed = (route.bed + 1) % ROWS[row].size()
		worker.work_site = ROWS[row][route.bed])


func prepare(id: int, spot: Vector2) -> void:
	# Sort the soil behind its stems while retaining the painted footprint.
	var mound := Heartwood.art(level, "mound", spot - Vector2(0, 32))
	mound.offset.y += 32
	soil[id] = mound


func plant(id: int, spot: Vector2, when: float, day: int) -> void:
	var key := "west_flower_%d" % id
	var stamp: Array = Game.flag(key, [when, day])
	Game.set_flag(key, stamp)
	var sprout := Heartwood.art(level, "seedling", spot + Vector2(0, -8), 0.7)
	growing[id] = {"spot": spot, "stamp": stamp, "sprout": sprout}
	_update_bed(id, false)
	set_process(not growing.is_empty())


func _process(delta: float) -> void:
	check_in -= delta
	if check_in > 0.0 or Director.busy:
		return
	check_in = 0.5
	for id in growing.keys():
		_update_bed(id, true)
	set_process(not growing.is_empty())


func _update_bed(id: int, animate: bool) -> void:
	var bed: Dictionary = growing[id]
	var age := Game.play_time - float(bed.stamp[0])
	if Jobs.day() <= int(bed.stamp[1]) and age < BLOOM_SECONDS:
		bed.sprout.scale = Vector2.ONE * lerpf(0.65, 1.15, clampf(age / BLOOM_SECONDS, 0.0, 1.0))
		return
	bed.sprout.queue_free()
	soil[id].scale = Vector2(0.88, 0.85)
	growing.erase(id)
	if id < 6:
		var kind: String = Heartwood.PRAYER_BLOOMS[0] # Both gardeners tend the west (blue) border.
		var foot: Vector2 = bed.spot + Vector2.UP * 10
		var stem := Heartwood.decor(level, kind, foot, 0.68, true)
		_offer(stem, foot, "border_%d" % id, kind, 140.0)
		return
	for i in 3:
		var offset := Vector2((i-1) * 29, -23 if i == 1 else -12)
		var size := 1.1 if i == 1 else 0.78
		var blossom := Heartwood.decor(level, FLOWERS[(id+i) % FLOWERS.size()], bed.spot + offset, size, true)
		if animate:
			blossom.scale *= 0.25
			blossom.create_tween().set_trans(Tween.TRANS_SINE).tween_property(blossom, "scale", Vector2.ONE * size, 0.8).set_delay(i * 0.15)


func _regrow(stem: Sprite2D, foot: Vector2, source: String) -> void:
	var stamp: Array = Game.flag("picked_" + source)
	var young := Heartwood.art(level, "seedling", foot, 0.85)
	stem.hide()
	if Jobs.day() == int(stamp[1]):
		var left := BLOOM_SECONDS - (Game.play_time - float(stamp[0]))
		if left > 0:
			var regrow := stem.create_tween()
			regrow.tween_interval(left)
			regrow.tween_callback(young.queue_free)
			regrow.tween_callback(stem.show)
			return
	young.queue_free()
	stem.show()
	return


func _offer(stem: Sprite2D, foot: Vector2, source: String, kind: String, height: float) -> void:
	if source in Game.flag("prayer_sources", []) and (Game.flag("tour_flowers") or kind in Game.flag("prayer_bouquet", [])):
		_regrow(stem, foot, source)
		return
	if level.arrival_wind() or not Game.flag("tour_started") or Game.flag("tour_flowers") or Game.item_count("flower") >= 3:
		return
	var it := Interactable.new()
	if kind in Game.flag("prayer_bouquet", []):
		it.free()
		return
	it.set_meta("bloom", kind)
	it.prompt = "Pick %s flower" % Heartwood.PRAYER_COLORS[Heartwood.PRAYER_BLOOMS.find(kind)]
	it.add_to_group("prayer_picks")
	it.radius = 175.0
	it.position = foot
	it.prompt_height = height
	level.world.add_child(it)
	picks.append(it)
	if picks.size() == 1:
		level.set_meta("poi_tour_flowers", it)
	it.interacted.connect(func(_by: Node) -> void:
		if not Quests.is_active("flowers") or Game.item_count("flower") >= 3:
			return
		var sources: Array = Game.flag("prayer_sources", [])
		sources.append(source)
		Game.set_flag("prayer_sources", sources)
		Game.set_flag("picked_" + source, [Game.play_time, Jobs.day()])
		var bouquet: Array = Game.flag("prayer_bouquet", [])
		bouquet.append(kind)
		Game.set_flag("prayer_bouquet", bouquet)
		Game.add_item("flower")
		Audio.sfx("rustle", -5.0)
		FX.hit_spark(foot + Vector2.UP * (height - 35), Color(1, 0.9, 0.6))
		for other in picks.duplicate():
			if other.get_meta("bloom") == kind:
				other.set_enabled(false)
				picks.erase(other)
		_regrow(stem, foot, source)
		if Game.item_count("flower") >= 3:
			for other in picks:
				other.set_enabled(false)
		elif not picks.is_empty():
			level.set_meta("poi_tour_flowers", picks[0])
			Heartwood.guide(level)
		Quests.progress("flowers"))
