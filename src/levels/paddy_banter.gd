extends CanvasLayer

signal spoken(code: String, seconds: float, beat: int)

# One conversation per pass, in planting order. An empty beat leaves a quiet stretch.
# E/K speak normally, e/k laugh, G is Knate trying to hide a smile.
const PASSES := [
	# Hearth
	"E Can I tell you a secret about Hollis?|E He measures the first row with a bit of string.|E Then he plants the string.|K On purpose?|e He's been hoping for a rope since I was six.||E Oh, you do smile.|G Must be the sun.|E It's behind you, Knate.",
	"E I lost a boot right here once.|E I stood on one leg and called for help.|E Wren came running with a spoon.|K A spoon?|E She'd heard me shouting about a root.|e Thought I'd found a really big turnip.||G Did you get the boot back?|E Ask me again if you feel a toe.",
	"E My first year, I gave every shoot a name.|E I got as far as the bend before lunch.|K Ran out of names?|E Worse. I had to say goodnight to them all.||E That little one's Percy.|K And his neighbour?|e You can't get me started again!|G I'll take half.",
	"E You know that little squeak when you lift your heel?|E I spent a whole morning answering it.|E Thought it was a frog looking for a mate.|K How did that go?|e We had a lot in common.||E There! Hear it?|G He's missed you.",
	"E Wren taught me a planting song.|E I know the bit about the rain.|E Then there's a very long bit about a cabbage.|K In a rice song?|E I may have joined two songs together.||E I'll hum it. You tell me where it goes wrong.|G What if I like the cabbage bit?|e Then we're singing it twice.",
	# East
	"E East field. Best place in Heartwood to see the dawn.|E I've been here for it exactly once.|K Got up early?|E Stayed up late. I was following fireflies.||E They went out all at once, just as the sun came up.|E Like somebody blew out a hundred candles.|K I'd get up early for that.|E Good. You can wake me.",
	"E Can you keep a straight face?|K Usually.|E Good. If Wren asks, I did mend that scarecrow.|E I just left it wearing my best skirt.||E Now every time the wind gets up, Hollis waves at it.|k Oh, no.|e He's been telling me how early I get here.",
	"E What's the most trouble you ever got into at dinner?|K I taught my grandfather a trick with a pea.|E Go on.|K He was a much better shot than I was.|e Knate! Who did he hit?||G I swore I'd never tell.|E I'm going to guess names until you laugh.|E Was it you?",
	"E Some people can tell the time by the sun.|E I can tell it by what the baker's making.|E Bread at six. Little honey twists at nine.|K And now?|E Now the wind's blowing the wrong way.||G Tragic.|e Finally, someone understands.",
	"E There's a duck here that thinks it owns this field.|E Once it followed me all the way to market.|E Stood behind me in the queue, very politely.|K What did it buy?|E Nothing. It put a snail on my shoe and left.||K You were paid for your work.|e Oh! I've been terribly rude.|E I'll thank her next time.",
	# High
	"E Up here you can see which chimneys are smoking.|E When I was little I thought clouds started there.|E So I tried to make a storm in our kitchen.|K How much wood did you burn?|E None. I boiled every pot we had.||e It rained indoors for a week.|G That explains the ceiling.",
	"E I like looking back from here.|E See how the little rows turn into one long ribbon?|E In a few weeks you won't see the water at all.||K How many people does this feed?|E Well, there's us. And the village.|E And Wren sends a sack to every house across the river.|E Even the ones nobody can reach till the water drops.",
	"E We can do this bit quietly if you like.|K ...What happened to the duck?|E You were listening to all that?|G I'm still waiting to hear about the snail.|e Oh, well. He had a very adventurous afternoon.||E I took him home on a cabbage leaf.|E Took him three days to eat his boat.",
	"E Let's play a game. Pick a cloud.|E I'll tell you what it looks like.|K That narrow one over the hill.|E Easy. A rabbit with a spoon.||K And that big one?|E A turnip.|k Wren's going to need a bigger spoon.|e Ha! I nearly dropped the whole bundle.",
	"E I tried to grow rice in a teacup once.|E On the windowsill. Perfect sun, plenty of water.|E It grew exactly eleven grains.|K A feast.|E I made a very small rice cake.||E I cut it in half for Wren.|G Was there room for a candle?|e Barely.",
	"E My favourite part comes just before harvest.|E One end goes gold, then the wind comes along...|E And the whole hill rolls like the sea.||K Have you seen the sea?|E Only in pictures. Was I close?|K Close enough that I could hear it.|E Tell me what it sounds like sometime.",
	# Upper terrace
	"E Short row! I bet I can finish a story before we reach the end.|K Go on, then.|E Once upon a time there was a girl who...|e Wait, I need a better beginning.",
	"E Once upon a time a girl met a very quiet boy.|G A man of excellent taste.|e Oh, so now you want a speaking part!",
	# Little spring
	"E Cold, cold, cold! Found the spring.|G I gathered.",
	"E You knew where the cold bit was!|k I was hoping you'd find it again.",
	# Brook
	"E Think Hollis can hear us over the brook?|K He can see you laughing.|e Oh, he's laughing too!",
	"E I swear that splash was an accident.|G The first one, maybe.|e You kept count?",
	# Bridge
	"E I used to race leaves under that bridge.|E I'd run across to see which came out first.|K Did you have a favourite?|E The little red ones. Always the underdogs.",
	"E I've talked your ear off today, haven't I?|K You left something out.|E What did I miss?|G How the story ends.",
	"E Well, the girl ran out of things to say.|K That's a shame.|E Really?|G I was having a good day.|e Then I'll start another on the way home.",
]
const FACES := {
	"E": preload("res://assets/portraits/elara/happy.png"),
	"e": preload("res://assets/portraits/elara/laugh.png"),
	"K": preload("res://assets/portraits/knate/default.png"),
	"G": preload("res://assets/portraits/knate/grin.png"),
	"k": preload("res://assets/portraits/knate/laugh.png"),
}

var panel := PanelContainer.new()
var face := TextureRect.new()
var who := Label.new()
var words := Label.new()
var knate: Node2D
var elara: Node2D
var speaker: Node2D
var beats: PackedStringArray
var row_base := 0
var index := 0
var remaining := 0.0
var duration := 0.0
var laughing := false

func _ready() -> void:
	layer = 6
	add_child(panel)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("fff4d9")
	style.border_color = Color("482e32")
	style.set_border_width_all(3)
	style.set_corner_radius_all(20)
	style.shadow_size = 6
	style.shadow_offset = Vector2(0,5)
	style.content_margin_left = 8
	style.content_margin_right = 20
	style.content_margin_top = 7
	style.content_margin_bottom = 7
	panel.add_theme_stylebox_override("panel",style)
	var line := HBoxContainer.new()
	panel.add_child(line)
	line.add_theme_constant_override("separation",12)
	line.add_child(face)
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.custom_minimum_size = Vector2(100,100)
	var column := VBoxContainer.new()
	line.add_child(column)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation",0)
	for label in [who,words]:
		column.add_child(label)
		label.add_theme_font_override("font",FX.ui_font())
		label.add_theme_font_size_override("font_size",23 if label == who else 28)
	words.add_theme_color_override("font_color",Color("392932"))
	for control in [panel,line,face,column,who,words]:
		control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	finish_pass()

func start_pass(row: int, player: Node2D, buddy: Node2D) -> void:
	knate = player
	elara = buddy
	beats = PASSES[row].split("|")
	row_base = row * 100
	index = maxi(0,int(Game.flag("paddy_banter_cursor",0))-row_base)
	remaining = 1.15
	set_process(true)

func finish_pass() -> void:
	panel.hide()
	set_process(false)

func _process(delta: float) -> void:
	remaining -= delta
	if remaining <= 0.0:
		if panel.visible:
			panel.hide()
			remaining = 0.36
			return
		if index >= beats.size():
			finish_pass()
			return
		var beat := beats[index]
		index += 1
		if beat.is_empty():
			remaining = 8.0
			return
		Game.set_flag("paddy_banter_cursor",row_base+index)
		var code := beat.left(1)
		var hers := code.to_upper() == "E"
		speaker = elara if hers else knate
		laughing = code == "e" or code == "k"
		face.texture = FACES[code]
		who.text = "Elara" if hers else "Knate"
		who.add_theme_color_override("font_color",Color("29643f") if hers else Color("70458c"))
		var text := beat.substr(2)
		duration = clampf(1.25 + text.length()*0.060,2.0,5.4)
		remaining = duration
		spoken.emit(code,duration,row_base+index)
		words.text = text
		if text.length() > 32:
			var middle := int(text.length()/2.0)
			var a := text.rfind(" ",middle)
			var b := text.find(" ",middle)
			var cut := a if middle-a < b-middle else b
			words.text = text.left(cut)+"\n"+text.substr(cut+1)
		panel.reset_size()
		panel.show()
	if not panel.visible: return
	var age := duration-remaining
	panel.modulate.a = smoothstep(0.0,0.18,minf(age,remaining))
	var view := get_viewport().get_visible_rect().size
	var head := Vector2(0,-180)
	var top := minf((elara.get_global_transform_with_canvas()*head).y,(knate.get_global_transform_with_canvas()*head).y)
	var x := speaker.get_global_transform_with_canvas().origin.x
	var bounce := absf(sin(age*11.0))*10.0*maxf(0.0,1.0-age) if laughing else 0.0
	panel.position = Vector2(clampf(x-panel.size.x*0.5,12,view.x-panel.size.x-12),maxf(12,top-panel.size.y-16-bounce)).round()

