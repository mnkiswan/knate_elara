extends "res://src/levels/paddy_banter.gd"
## Use the farm's bubble and portraits, but follow kitchen actions instead
## of the planting timer. No cursor, save flags, or farm reactions here.
const ELARA := preload("res://assets/portraits/elara/default.png")
const KNATE := preload("res://assets/portraits/knate/thinking.png")
const LINES := {
	"preheat": "E Oven first. It takes a while to warm up.",
	"measure": "E Make a well in the flour. The oil goes in there.",
	"knead": "E Push with your palms, then fold it back.",
	"spring": "K Why does it keep shrinking?",
	"rest": "E Give it ten minutes. It'll roll out easier.",
	"roll": "E Start in the middle and roll out to the edges.",
	"slice": "K How small do you cut the fish?",
	"size": "E About the size of a pea. It'll cook evenly.",
	"season": "E Just a pinch. There's salt in the dough too.",
	"fill": "E Keep the rim clean or it won't seal.",
	"fold": "K Like this? Pinch all the way around?",
	"egg": "E Yes, all the way round. Then beat one egg.",
	"wash": "E A thin coat gives them that shine.",
	"load": "E Slide the trays onto the middle shelf.",
	"bake": "K How do you tell when they're ready?",
	"gold": "E See the edges? Wait until they're golden.",
	"sauce": "E A splash of water keeps the berries from sticking.",
	"honey": "E Stir the honey in while it's warm.",
	"sharp": "E Mash a few. Leave the rest whole.",
	"plate": "E Sauce on the side. Keeps the crust crisp.",
	"carry": "K Where should I put these?",
	"places": "E By the window, please. One at each place.",
}

var kitchen: Node
var honey := false
var last_cue := ""
var stage_name := ""
var stage_time := 0.0


func teach(prep: Node, sweet: bool) -> void:
	kitchen = prep
	honey = sweet
	layer = 85
	face.custom_minimum_size = Vector2(84,84)
	remaining = 0
	set_process(true)


func _cue() -> String:
	match stage_name:
		"knead":
			if kitchen.strokes >= 2: return "spring"
		"slice":
			if stage_time >= 1.95: return "size"
		"bake":
			if stage_time >= 1.75: return "gold"
		"sauce":
			if kitchen.strokes >= 3: return "honey" if honey else "sharp"
		"carry":
			if kitchen.work_time >= 0.44: return "places"
	return stage_name


func _speak(cue: String) -> void:
	last_cue = cue
	var line: String = LINES[cue]
	var hers := line.begins_with("E")
	who.text = "Elara" if hers else "Knate"
	face.texture = ELARA if hers else KNATE
	who.add_theme_color_override("font_color",Color("29643f") if hers else Color("70458c"))
	var phrase := line.substr(2)
	words.text = phrase
	if phrase.length() > 30:
		var half := int(phrase.length()/2.0)
		var left := phrase.rfind(" ",half)
		var right := phrase.find(" ",half)
		var at := left if half-left < right-half else right
		words.text = phrase.left(at)+"\n"+phrase.substr(at+1)
	duration = clampf(1.0 + phrase.length()*0.048, 2.0, 3.6)
	remaining = duration
	panel.reset_size()
	panel.show()


func _process(delta: float) -> void:
	if not kitchen: return
	if kitchen.stage != stage_name:
		# Drop the old lesson before a new dish action starts.
		remaining = 0.0
		stage_name = kitchen.stage
		stage_time = 0
	stage_time += delta
	remaining = maxf(0, remaining-delta)
	var cue := _cue()
	# Only the current cue can play. Never queue stale instructions on fast runs.
	if cue != last_cue and LINES.has(cue) and (remaining <= 0 or duration-remaining >= 1.7):
		_speak(cue)
	if remaining <= 0 or stage_name == "done":
		panel.hide()
		return
	var age := duration-remaining
	panel.modulate.a = smoothstep(0,0.14,minf(age,remaining))
	var view := get_viewport().get_visible_rect().size
	var x := view.x-panel.size.x-44 if who.text == "Elara" else 44.0
	panel.position = Vector2(maxf(12,x),44).round()
