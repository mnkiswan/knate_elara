extends RefCounted
## Stable keys survive scene changes and save/load. Elara speaks first.
const HISTORY := "heard_check_ins"
const LINES := {
	"rain": ["Knate? What's wrong?", "For a second I thought that was the gate breaking again.", "It's thunder. We can wait here till it passes."],
	"trust": ["Something on your mind?", "I gave them the keys myself. Grandpa trusted my word.", "Did you know what they'd do?", "No. I thought I knew them."],
	"safe": ["Did you want the book back?", "No. I keep reaching for it to check it's there.", "You can check the safe whenever you like."],
	"recipe": ["Is my writing that bad?", "Does this say a pinch or a fistful?", "A pinch! Oh, I'm glad I came back."],
	"counter": ["Have we forgotten something?", "I'm trying to remember how he sealed the edges.", "Your grandfather?", "With a fork. He let me do the last one."],
	"pie": ["Was something wrong with the pie?", "I didn't think I'd be hungry tonight.", "And now?", "Is there another one?"],
	"rows": ["How's your back holding up?", "Fine. My left boot's still in the last row.", "Don't move. I'll pull.", "That's what got the right one stuck."],
	"mud": ["What are you looking at?", "Our rows. I can tell where you made me laugh.", "That little bend?", "Both of them."],
	"2": ["Sore hands?", "They still want to plant one more row.", "I'll tell Hollis you're volunteering tomorrow.", "Let's keep this between us."],
	"3": ["Did I set your place on the wrong side?", "No. I'd forgotten how nice it is to be expected.", "Same side tomorrow, then."],
	"5": ["Too many people at the market?", "I nearly said 'we' when someone asked where I live.", "You can say it, you know."],
	"7": ["Still thinking about the contest?", "I want a rematch.", "With me?", "With the fish."],
	"10": ["What did I miss?", "I've been counting. We took three baskets out.", "And came back with a thank-you basket.", "How often do you get the same basket back?"],
	"15": ["Checking your fingers?", "You said to turn the fish when it let go.", "And?", "I wish you'd told me that eight days ago."],
	"20": ["Why are you smiling?", "I was trying to hum that tune of yours.", "Go on. Let's hear it.", "I lost it the moment you turned around."],
	"30": ["Did the book bring something back?", "His hands. He could peel an apple in one long strip.", "Can you?", "I got halfway today."],
	"40": ["Still playing The Waiting Tree?", "I wanted to see how long you'd wait for me.", "I came back. Does that count?", "That's the bit I like."],
	"50": ["Thinking about the clearing?", "I remember the sound of you running.", "I thought you were out cold.", "I couldn't open my eyes. I could hear you."],
	"51": ["Second thoughts about the bench?", "I was working out which end you'd want.", "The sunny one.", "I know. That's why I picked the other end."],
	"52": ["Where did you go just then?", "Back to that first night. I barely knew your name.", "You were very polite.", "I was terrified of getting the recipe wrong."],
	"desk": ["Counting what's on the desk?", "I like seeing it all laid out. A whole day's work.", "Wait till you see how fast we eat it."],
	"market": ["Lost me in the crowd?", "No. I was listening to how you bargain.", "Any tips?", "Let them finish naming the price first."],
	"served": ["Is dinner getting cold?", "I was waiting for you to sit down too.", "All right. Together."],
	"farm": ["Need a breather before we start?", "I'm watching how the water moves across the field.", "See that little gap in the bank? That's how it gets in."],
	"pace": ["Am I walking too fast?", "A little. You've got the advantage of knowing where we're going.", "Right. I'll give you a bit more warning."],
	"quiet": ["Want to talk about it?", "Can we just stand here a minute?", "Of course."],
	"habit": ["You keep looking over your shoulder. Why?", "Old habit. I used to count everyone behind me.", "How many today?", "One. And she's usually ahead."],
	"company": ["Should I give you a little space?", "Stay, if you don't mind.", "I can do that."]
}


static func take() -> Array:
	var day := maxi(1, Life.day())
	var options := []
	if day == 1:
		if Game.flag("first_pie_served"): options.append("pie")
		elif not Game.flag("pie_counter", []).is_empty(): options.append("counter")
		if Game.flag("grimoire_in_safe"): options.append("safe")
		if Game.flag("elara_recipe_book") and not Game.flag("first_pie_served"): options.append("recipe")
		options.append_array(["rain", "trust"])
	elif day == Life.LAST_DAY:
		# The final dinner goes straight into the ending.
		if not Game.flag("life_over"): options.append("52")
	elif Game.flag("story_day_%d" % day):
		if LINES.has(str(day)): options.append(str(day))
	elif day == 2 and Game.current_level_id == "forest_farm":
		var rows := int(Game.flag("paddy_rows", 0))
		if rows >= 2: options.append("mud")
		if rows > 0: options.append("rows")
		else: options.append("farm")
	if day > 1:
		if Game.current_level_id == "village": options.append("market")
		if Game.current_level_id == "kitchen":
			if Life.plated(): options.append("served")
			elif not Life.desk().is_empty(): options.append("desk")
	options.append_array(["pace", "quiet", "habit", "company"])
	var heard: Dictionary = Game.flag(HISTORY, {})
	for key in options:
		if not heard.has(key):
			var updated := heard.duplicate()
			updated[key] = true
			Game.set_flag(HISTORY, updated)
			return LINES[key]
	# Stay beside him quietly once all relevant exchanges have played.
	return []
