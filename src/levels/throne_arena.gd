extends Level
## Throne of the Forest King — boss fight against Draegon.

var boss: BossDraegon


func _setup() -> void:
	boss = spawn("draegon", marker("boss")) as BossDraegon
	boss.face(Vector2.UP)


func _start() -> void:
	if Game.flag("boss_intro_seen"):
		await Director.begin()
		await Director.walk(player, marker("enter"))
		await Director.say(["draegon: Back again, grave-whisperer? This time, stay down!"])
		await Director.end()
		Audio.play_music("colossus", 0.3)
		Quests.start("boss", "The Forest King", "Defeat Draegon.")
		boss.start_fight(marker("center"))
		boss.defeated.connect(_on_defeated)
		boss.phase_changed.connect(_on_phase)
		return
	Game.set_flag("boss_intro_seen")
	await Director.begin()
	await Director.walk(player, marker("enter"))
	await Director.pan(marker("boss") + Vector2(0, -150), 1.6)
	Audio.play_music("", 1.0)
	await Director.say([
		"draegon: So. The little grave-whisperer crawls out of my dungeon.",
		"knate/angry: Where is Elara?!",
		"draegon: Mortis's prize? Gone east — past the snows, past the sea, into the Dead Lands. Beyond your reach.",
		"draegon: The Forest once bowed to me alone. Now the Dead King pays well for every stray who wanders through my woods.",
		"knate/determined: Then you're the first thing standing between me and her. Move.",
		"draegon: Ha! I'll pluck that book from your corpse and sell it to Mortis myself!",
	])
	Audio.sfx("boss_roar")
	Director.shake(0.7)
	await Director.zoom(0.82, 0.6)
	await Director.end()
	Audio.play_music("colossus", 0.3)
	Quests.start("boss", "The Forest King", "Defeat Draegon.")
	boss.start_fight(marker("center"))
	boss.defeated.connect(_on_defeated)
	boss.phase_changed.connect(_on_phase)


## At half health Draegon's bark cracks and the rot shows — the reason he
## serves Mortis. Shown as a toast so the fight keeps its pace.
func _on_phase(p: int) -> void:
	if p != 2:
		return
	FX.smoke(boss.global_position + Vector2(0, -120), Color(0.12, 0.1, 0.08, 0.9), 30, 1.2)
	UI.toast("Draegon's bark splits — black rot pours out beneath it.", Color(0.75, 0.55, 0.45))
	await get_tree().create_timer(2.6, false).timeout
	if is_instance_valid(boss) and not boss.dead:
		UI.toast("Draegon: \"He promised me spring again! One more season — that's all I wanted!\"", Color(1.0, 0.45, 0.4))


func _on_defeated() -> void:
	Quests.complete("boss")
	Quests.complete("rescue")
	await get_tree().create_timer(0.6).timeout
	await Director.begin()
	Audio.play_music("grimoire", 1.5)
	await Director.say([
		"draegon: Impossible… beaten by a child… and a skeleton…",
		"draegon: He said… the rot would stop… if I sent him enough of you…",
		"draegon: Mortis… will… devour you…",
		"knate/determined: Let him try.",
		"narrator: As Draegon falls, the Grimoire flips open on its own. A towering winged shape begins to form on a new page—",
		"narrator: —and then thorns crawl over the ink and choke it. The page seals itself shut.",
		"knate/thinking: …He won't come. Not willingly. [i]Never take what isn't given.[/i]",
		"narrator: Knate closes the book. The thorned page stays locked.",
		"narrator: Out on the eastern road, something small and pink lies in the snow-dusted grass — another of Elara's blossoms.",
		"knate/determined: Hold on, Elara. Through the snow, across the sea — I'm coming.",
	])
	await Director.end()
	Game.set_flag("episode1_complete")
	Game.save_game()
	Game.goto_level("ending", "start", 1.5)
