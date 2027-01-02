extends RefCounted
## Ordered workstation, gesture, instruction. Minutes are compressed into
## short playable beats. Pantry staples are supplied by the household.
const BOARD := 0
const STOVE := 1
const TABLE := 2
const CUT := 0
const STIR := 1
const POUR := 2
const TURN := 3
const ADD := 4
const COOK := 5
const REST := 6
const PLANS := {
	"pilaf": [
		[BOARD, STIR, "Rinse and drain 150 g rice"],
		[BOARD, CUT, "Slice the mushrooms"],
		[BOARD, CUT, "Dice the carrot"],
		[STOVE, POUR, "Add 1 tbsp oil to the wide pan"],
		[STOVE, COOK, "Brown the mushrooms for 6 min"],
		[STOVE, ADD, "Set half the mushrooms aside"],
		[STOVE, ADD, "Add the remaining oil and carrot"],
		[STOVE, STIR, "Soften for 3 min, then toast the rice for 1 min"],
		[STOVE, POUR, "Add 270 ml boiling water and half a tsp salt"],
		[STOVE, COOK, "Cover and cook on low for 13 min"],
		[STOVE, TURN, "Raise the heat for 1 min until the base crackles"],
		[STOVE, REST, "Rest covered off the heat for 8 min"],
		[STOVE, ADD, "Top with the reserved mushrooms"]],
	"porridge": [
		[BOARD, CUT, "Grate one apple"], [BOARD, CUT, "Dice the second apple"],
		[STOVE, ADD, "Combine 110 g rice, grated apple and salt"],
		[STOVE, POUR, "Add 650 ml water and bring to a simmer"],
		[STOVE, STIR, "Stir gently until soft, 28 to 32 min"],
		[STOVE, COOK, "Brown the diced apple in butter for 5 min"],
		[STOVE, ADD, "Add 1 tsp cinnamon and 2 tbsp water"],
		[STOVE, POUR, "Swirl the spiced juices over both bowls"]],
	"fruit_salad": [
		[BOARD, CUT, "Cut the orchard fruit into matchsticks"],
		[BOARD, CUT, "Peel and cube the soft fruit, saving the juice"],
		[BOARD, ADD, "Tear ten mint leaves into a bowl"],
		[BOARD, ADD, "Add two fruit cubes, salt and 1 tbsp honey"],
		[BOARD, POUR, "Add 1 tbsp juice or water"],
		[BOARD, STIR, "Mash the dressing until smooth"],
		[BOARD, STIR, "Gently fold the dressing through the fruit"]],
	"herb_trout": [
		[BOARD, ADD, "Pat the fillets dry and salt both sides"],
		[BOARD, CUT, "Chop 2 tbsp dill"], [BOARD, STIR, "Mash dill into softened butter"],
		[STOVE, POUR, "Warm 1 tbsp oil over medium heat"],
		[STOVE, ADD, "Lay both fillets skin down"],
		[STOVE, COOK, "Press flat for 20 seconds, crisp for 4 to 6 min"],
		[STOVE, TURN, "Turn the fish when the skin crisps"],
		[STOVE, COOK, "Cook through to 63 C, about 1 to 3 min"],
		[STOVE, ADD, "Melt dill butter over the fish and serve skin up"]],
	"garden_omelet": [
		[BOARD, CUT, "Dice one tomato"], [BOARD, ADD, "Tear eight basil leaves"],
		[STOVE, COOK, "Thicken the tomato in half the oil for 4 min"],
		[STOVE, ADD, "Set the tomato aside"],
		[BOARD, ADD, "Crack four eggs into the bowl", 4],
		[BOARD, STIR, "Beat with a pinch of salt and 1 tbsp water"],
		[STOVE, POUR, "Oil the pan and pour in the eggs on medium low"],
		[STOVE, STIR, "Draw the edges toward the middle"],
		[STOVE, ADD, "Place tomato and basil on one half"],
		[STOVE, TURN, "Fold while the top is still soft"],
		[STOVE, COOK, "Cover and cook through to 71 C"], [STOVE, CUT, "Divide in two", 1]],
	"curry": [
		[STOVE, COOK, "Cook 130 g rice according to the packet"],
		[BOARD, CUT, "Cut boneless fish into 3 cm pieces"],
		[STOVE, POUR, "Warm 1 tbsp oil on medium low"],
		[STOVE, STIR, "Bloom ginger, curry powder and chili for 30 sec"],
		[STOVE, POUR, "Add 200 ml coconut milk and 60 ml water"],
		[STOVE, COOK, "Salt and simmer for 5 min"],
		[STOVE, ADD, "Slip the fish gently into the sauce"],
		[STOVE, COOK, "Poach to 63 C, about 5 to 8 min"],
		[STOVE, POUR, "Ladle the curry over rice"]],
	"berry_tart": [
		[BOARD, STIR, "Rub 75 g butter into 150 g flour and salt"],
		[BOARD, POUR, "Bind with 2 to 3 tbsp cold water"],
		[BOARD, REST, "Chill the pastry for 20 min"],
		[STOVE, COOK, "Heat the oven to 190 C"],
		[BOARD, STIR, "Roll the pastry thin"],
		[BOARD, ADD, "Line the tin with two thirds of the pastry"],
		[BOARD, STIR, "Toss fruit with 2 tbsp honey and 1 tbsp flour"],
		[BOARD, ADD, "Fill the tart shell"], [BOARD, CUT, "Cut strips from the spare dough"],
		[BOARD, ADD, "Weave the strips over the fruit", 4],
		[STOVE, COOK, "Bake for 30 to 35 min until bubbling"],
		[STOVE, TURN, "Lift out the golden tart"],
		[BOARD, REST, "Cool for 10 min"], [BOARD, CUT, "Slice the tart"]],
	"apple_cakes": [
		[BOARD, CUT, "Core two apples and cut 5 mm rings"], [BOARD, ADD, "Pat the rings dry"],
		[BOARD, ADD, "Mix 90 g flour, cinnamon, salt and an egg"],
		[BOARD, POUR, "Add 100 ml water"], [BOARD, STIR, "Whisk until smooth"],
		[BOARD, ADD, "Dip the rings and let the batter drain", 3],
		[STOVE, POUR, "Warm a thin film of oil on medium low"],
		[STOVE, COOK, "Fry the first side for 2 to 3 min"],
		[STOVE, TURN, "Turn the golden rings"],
		[STOVE, COOK, "Fry another 2 to 3 min until tender"]],
	"honey_pancakes": [
		[BOARD, STIR, "Mash half the banana"], [BOARD, CUT, "Slice the other half"],
		[BOARD, ADD, "Crack one egg into the mashed fruit"],
		[BOARD, POUR, "Beat in 110 ml water"], [BOARD, STIR, "Fold in 100 g flour and salt"],
		[BOARD, REST, "Let the batter stand for 5 min"],
		[STOVE, POUR, "Lightly oil the skillet on medium low"],
		[STOVE, ADD, "Spoon six small pancakes into the skillet", 6],
		[STOVE, COOK, "Cook until the edges set, about 2 min"],
		[STOVE, TURN, "Flip when bubbles break"],
		[STOVE, COOK, "Cook through for another 2 min"],
		[STOVE, ADD, "Top with banana slices and honey"]],
	"mushroom_broth": [
		[BOARD, POUR, "Add 60 ml water to 120 g flour and salt"],
		[BOARD, STIR, "Knead for 4 min"], [BOARD, REST, "Cover and rest for 15 min"],
		[BOARD, CUT, "Thinly slice 300 g mushrooms"],
		[STOVE, COOK, "Brown in oil for 8 min"],
		[STOVE, POUR, "Add 750 ml water and remaining salt"],
		[STOVE, STIR, "Scrape up the browned bits"], [STOVE, COOK, "Simmer for 12 min"],
		[BOARD, STIR, "Roll the dough to 1 mm thick"],
		[STOVE, ADD, "Tear strips into the boiling broth", 5],
		[STOVE, COOK, "Cook through for 4 to 6 min"], [STOVE, ADD, "Finish with parsley"]],
	"tomato_rice": [
		[STOVE, COOK, "Cook 150 g rice according to the packet"],
		[BOARD, CUT, "Cut two tomatoes into wedges"],
		[STOVE, POUR, "Heat 1 tbsp oil on medium high"],
		[STOVE, COOK, "Sear the cut sides for 3 min"],
		[STOVE, STIR, "Season and crush half the tomatoes"],
		[STOVE, STIR, "Fold in hot rice and spread it thin"],
		[BOARD, STIR, "Beat one egg"], [STOVE, POUR, "Drizzle the egg over the rice"],
		[STOVE, STIR, "Stir until the egg is set throughout at 71 C"],
		[STOVE, ADD, "Share the browned edges equally"]],
	"veg_stew": [
		[BOARD, CUT, "Slice two carrots"], [BOARD, CUT, "Chop the remaining vegetables"],
		[STOVE, COOK, "Soften in 1 tbsp oil for 6 min"],
		[STOVE, POUR, "Add 700 ml water and most of the salt"],
		[STOVE, COOK, "Simmer for 12 min"],
		[BOARD, ADD, "Combine flour with the remaining salt and oil"],
		[BOARD, POUR, "Pour in 75 ml water"], [BOARD, STIR, "Mix a soft dumpling dough"],
		[STOVE, ADD, "Drop level teaspoons into the simmering stew", 5],
		[STOVE, COOK, "Cover and simmer for 12 to 15 min"],
		[STOVE, CUT, "Split the largest dumpling to check the center", 1]]
}
