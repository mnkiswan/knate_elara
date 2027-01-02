class_name Items
extends RefCounted
## Everything Knate and Elara can carry: names, icons, prices and who
## usually carries it. The counts live in Game.inventory (story code keeps
## using Game.add_item / item_count); Game.holders says whose bag each kind
## of item is in, so the Satchel can show Knate's bag and Elara's bag.
##
##   kind      food · produce · fish · spice · remedy · seed · goods · gift · forage · loot · keepsake · story
##   price     what a merchant charges; they pay half when buying (0 = can't be sold)
##   owner     whose bag it lands in: "knate" or "elara"
##   heal      hearts restored when used (food and remedies)

const ICONS := "res://assets/props/heartwood/"

const DB := {
	"rice": {"name": "Paddy rice", "kind": "produce", "price": 3, "owner": "elara", "desc": "Milled grain from Wren's paddies."},
	"flour": {"name": "Wheat flour", "kind": "produce", "price": 4, "owner": "knate", "desc": "Stone-ground flour for a flaky pie crust."},
	"porridge": {"name": "Cinnamon rice", "kind": "food", "price": 16, "heal": 4, "owner": "elara", "desc": "Sweet, warm rice with a swirl of cinnamon."},
	"herb_trout": {"name": "Pan-seared trout", "kind": "food", "price": 24, "heal": 5, "owner": "knate", "desc": "Pan-seared trout for two."},
	"garden_omelet": {"name": "Garden omelet", "kind": "food", "price": 24, "heal": 5, "owner": "knate", "desc": "Garden omelet for two."},
	"apple_cakes": {"name": "Apple griddle cakes", "kind": "food", "price": 24, "heal": 5, "owner": "knate", "desc": "Apple griddle cakes for two."},
	"mushroom_broth": {"name": "Forest mushroom broth", "kind": "food", "price": 24, "heal": 5, "owner": "knate", "desc": "Forest mushroom broth for two."},
	"tomato_rice": {"name": "Tomato rice", "kind": "food", "price": 24, "heal": 5, "owner": "knate", "desc": "Tomato rice for two."},
	"pilaf": {"name": "Woodland pilaf", "kind": "food", "price": 24, "heal": 5, "owner": "knate", "desc": "Rice with woodland mushrooms and carrots."},
	"berry_tart": {"name": "Bramble tart", "kind": "food", "price": 24, "heal": 5, "owner": "elara", "desc": "A buttery lattice over a wild berry filling."},
	"curry": {"name": "Ember fish curry", "kind": "food", "price": 30, "heal": 7, "owner": "knate", "desc": "A fiery bowl of river fish over rice."},
	# --- produce (Pip, Poppy) --------------------------------------------
	"apple": {"name": "Red apple", "kind": "produce", "price": 3, "owner": "elara", "heal": 1,
		"desc": "Pip's reddest. Crunchy enough to wake the whole house."},
	"pear": {"name": "Pear", "kind": "produce", "price": 3, "owner": "elara", "heal": 1,
		"desc": "Soft, sweet and dribbly. Eat it over the grass."},
	"plum": {"name": "Sap-candied plum", "kind": "produce", "price": 4, "owner": "elara", "heal": 1,
		"desc": "A plum dipped in tree-sap and left to harden. Sticky fingers guaranteed."},
	"mango": {"name": "Mango", "kind": "produce", "price": 5, "owner": "elara", "heal": 1,
		"desc": "From the Lakeside grove. Gentle shake, mind your head."},
	"banana": {"name": "Banana", "kind": "produce", "price": 4, "owner": "elara", "heal": 1,
		"desc": "The Heartwood grows whatever it likes. Nobody argues with it."},
	"coconut": {"name": "Coconut", "kind": "produce", "price": 6, "owner": "knate", "heal": 1,
		"desc": "Knate insists it is the manliest fruit. It is a nut."},
	"milk": {"name":"Fresh milk","kind":"produce","price":12,"owner":"elara","desc":"From our cow. Sell at the market."},
	"wool": {"name":"Soft wool","kind":"produce","price":10,"owner":"knate","desc":"Brushed from our sheep. Sell at the market."},
	"carrot": {"name": "Carrots", "kind": "produce", "price": 3, "owner": "elara",
		"desc": "A bunch of Forest Farm carrots, still with the dirt on."},
	"cabbage": {"name": "Leaf-cabbage", "kind": "produce", "price": 3, "owner": "elara",
		"desc": "Crisp and green. The base of half of Elara's stews."},
	"tomato": {"name": "Tomatoes", "kind": "produce", "price": 3, "owner": "elara",
		"desc": "Fat and red. Hollis swears they're fruit. Wren swears they aren't."},
	"veg": {"name": "Spring vegetables", "kind": "produce", "price": 5, "owner": "elara",
		"desc": "Bramble's first carrots of spring, and a few friends."},
	"egg": {"name": "Eggs", "kind": "produce", "price": 2, "owner": "elara",
		"desc": "Fresh from Mother Moss's runaway hens."},
	# --- fish (Gill) ------------------------------------------------------
	"fish": {"name": "River fish", "kind": "fish", "price": 6, "owner": "elara",
		"desc": "Caught fair and square. Probably."},
	"trout": {"name": "River trout", "kind": "fish", "price": 8, "owner": "elara",
		"desc": "Speckled and silver. Gill caught it at dawn."},
	"perch": {"name": "Lake perch", "kind": "fish", "price": 6, "owner": "elara",
		"desc": "Small and bony, but grilled with sap-salt it's perfect."},
	# --- bakery (Hazel) ---------------------------------------------------
	"honey_bread": {"name": "Honey bread", "kind": "food", "price": 6, "owner": "elara", "heal": 2,
		"desc": "Hazel's famous loaf. Still warm, somehow, hours later."},
	"acorn_bun": {"name": "Acorn bun", "kind": "food", "price": 3, "owner": "knate", "heal": 1,
		"desc": "Two a coin. Knate can eat four."},
	"honey_cake": {"name": "Honey cake", "kind": "food", "price": 8, "owner": "elara", "heal": 2,
		"desc": "Elara's favourite thing to leave at the Statues, and to eat."},
	"sausage": {"name": "Smoked sausage", "kind": "food", "price": 7, "owner": "knate", "heal": 2,
		"desc": "From Hazel's smokehouse. Good on the road."},
	# --- spice (Tansy) ----------------------------------------------------
	"cinnamon": {"name": "Cinnamon bark", "kind": "spice", "price": 10, "owner": "elara",
		"desc": "Elara always buys the cinnamon bark. Always."},
	"ember_root": {"name": "Ember-root", "kind": "spice", "price": 12, "owner": "elara",
		"desc": "Makes grown Rootwardens cry. One pinch per pot, no more."},
	"sap_salt": {"name": "Sap-salt", "kind": "spice", "price": 6, "owner": "elara",
		"desc": "Salt from the deep roots. Sweet and sharp at once."},
	# --- remedies (Fern) --------------------------------------------------
	"willow_tea": {"name": "Willow tea", "kind": "remedy", "price": 8, "owner": "knate", "heal": 3,
		"desc": "Bitter, warm and good for what ails you. Restores 3 hearts."},
	"moss_salve": {"name": "Moss-salve", "kind": "remedy", "price": 15, "owner": "knate", "heal": 99,
		"desc": "Fern's green salve. Heals every scrape. Restores all hearts."},
	"honey_jar": {"name": "Jar of honey", "kind": "remedy", "price": 9, "owner": "elara", "heal": 2,
		"desc": "Honey for the throat, the tea and the pancakes."},
	# --- seeds (Fenwick) --------------------------------------------------
	"rice_seed": {"name": "Rice seed", "kind": "seed", "price": 3, "owner": "knate",
		"desc": "A pouch of seed rice. Hollis and Wren always need more."},
	"flower_seeds": {"name": "Flower seeds", "kind": "seed", "price": 4, "owner": "elara",
		"desc": "Mixed seeds for the glade's window boxes."},
	"sapling": {"name": "Sapling", "kind": "seed", "price": 20, "owner": "knate",
		"desc": "A little tree in a little pot. Every Tree-Folk home plants one."},
	# --- goods (Yarrow, Wynne) --------------------------------------------
	"rope": {"name": "Coil of rope", "kind": "goods", "price": 5, "owner": "knate",
		"desc": "Good for fences, swings and tying up runaway goats."},
	"lamp_oil": {"name": "Lamp-oil", "kind": "goods", "price": 6, "owner": "knate",
		"desc": "Keeps the glade lantern burning through the long nights."},
	"fishing_hook": {"name": "Fishing hooks", "kind": "goods", "price": 8, "owner": "elara",
		"desc": "Bent bone hooks. Elara says Knate needs all the help he can get."},
	"ribbon": {"name": "Silk ribbon", "kind": "gift", "price": 10, "owner": "knate",
		"desc": "Moonlit-vine thread, dyed sunset orange. Elara's colour."},
	"scarf": {"name": "Woven scarf", "kind": "gift", "price": 25, "owner": "elara",
		"desc": "Purple, of course. Wynne says it suits him."},
	# --- forest finds -----------------------------------------------------
	"mushroom": {"name": "Wild mushrooms", "kind": "forage", "price": 5, "owner": "elara",
		"desc": "Brown caps from the forest floor. Elara checks every one."},
	"berries": {"name": "Wild berries", "kind": "forage", "price": 2, "owner": "elara", "heal": 1,
		"desc": "Bramble-berries, the sweet kind."},
	"herb": {"name": "Wild herbs", "kind": "forage", "price": 4, "owner": "elara",
		"desc": "Sage, mint and something Fern will want to buy."},
	"firewood": {"name": "Firewood", "kind": "forage", "price": 2, "owner": "knate",
		"desc": "Fallen branches only. Cut a living tree and the colony stops talking to you."},
	"feather": {"name": "Bright feather", "kind": "forage", "price": 3, "owner": "knate",
		"desc": "Blue and gold. Some bird is having a bad day."},
	"snake_scale": {"name": "Snake scales", "kind": "loot", "price": 12, "owner": "knate",
		"desc": "Shed in a fight at a snake nest. Yarrow pays well for them."},
	"snake_fang": {"name": "Snake fang", "kind": "loot", "price": 18, "owner": "knate",
		"desc": "Still sharp. Fern grinds them into antidote."},
	# --- meals cooked at home (see Life at home) --------------------------
	"veg_stew": {"name": "Vegetable stew", "kind": "food", "price": 22, "owner": "elara", "heal": 4,
		"desc": "Carrots, cabbage and a pinch of sap-salt. Tastes like home."},
	"fish_pie": {"name": "Fish pie", "kind": "food", "price": 26, "owner": "elara", "heal": 5,
		"desc": "Elara's. Knate is not allowed near the oven."},
	"fruit_salad": {"name": "Fruit salad", "kind": "food", "price": 18, "owner": "elara", "heal": 3,
		"desc": "Everything from the grove in one bowl."},
	"honey_pancakes": {"name": "Honey pancakes", "kind": "food", "price": 24, "owner": "knate", "heal": 4,
		"desc": "The one dish Knate can make. He makes it every chance he gets."},
	# --- keepsakes and story items (never sold) ---------------------------
	"water": {"name": "Spring-water flask", "kind": "story", "price": 0, "owner": "knate",
		"desc": "Elara's flask. Drink to heal; it refills at rest."},
	"parcel": {"name": "Basket of honey bread", "kind": "story", "price": 0, "owner": "knate",
		"desc": "Hazel's delivery for the rice farmers. Don't eat it. Knate."},
	"flower": {"name": "Prayer flowers", "kind": "story", "price": 0, "owner": "elara",
		"desc": "Basil and Bramble grew these at River Bridge. Plant one before each statue on the East Riverbank."},
	"coin": {"name": "Burdock's lucky coin", "kind": "keepsake", "price": 0, "owner": "knate",
		"desc": "Not very lucky. But shiny."},
	"leaf_cloak": {"name": "Leaf cloak", "kind": "keepsake", "price": 0, "owner": "knate",
		"desc": "A proper Tree-Folk cloak. Elara chose the colour herself."},
	"vine_bracelet": {"name": "Vine bracelet", "kind": "keepsake", "price": 0, "owner": "knate",
		"desc": "Warm on his wrist, always."},
}

## Icons for items whose picture has a different file name.
const ICON_FILE := {"milk":"flask", "wool":"bundle", "flower": "flower_pink", "water": "flask", "fish": "trout", "parcel": "honey_bread"}


static func info(id: String) -> Dictionary:
	if DB.has(id):
		return DB[id]
	return {"name": id.capitalize(), "kind": "story", "price": 0, "owner": "knate", "desc": ""}


static func name_of(id: String) -> String:
	return str(info(id).name)


const HOUSE_ICONS := ["rice", "flour", "porridge", "pilaf", "berry_tart", "curry"]


static func house_icon(index: int) -> AtlasTexture:
	var tex := AtlasTexture.new()
	tex.atlas = preload("res://assets/levels/tree_home/house_goods.png")
	var row := floori(index / 4.0)
	var x := [0, 315, 623, 934, 1254]
	var y := [0, 311, 621, 943, 1254]
	var col := index % 4
	tex.region = Rect2(x[col], y[row], x[col+1]-x[col], y[row+1]-y[row])
	tex.filter_clip = true
	return tex


static func icon(id: String) -> Texture2D:
	id = {"herb_trout": "fish_pie", "garden_omelet": "honey_pancakes", "apple_cakes": "honey_pancakes", "mushroom_broth": "veg_stew", "tomato_rice": "pilaf"}.get(id,id)
	if id in HOUSE_ICONS:
		return house_icon(HOUSE_ICONS.find(id))
	var f: String = ICON_FILE.get(id, id)
	var p := ICONS + f + ".png"
	if ResourceLoader.exists(p):
		return load(p)
	return load(ICONS + "bundle.png")


static func price(id: String) -> int:
	return int(info(id).get("price", 0))


## What a merchant pays for one.
static func sell_price(id: String) -> int:
	return maxi(1, price(id) / 2) if price(id) > 0 else 0


static func can_sell(id: String) -> bool:
	return price(id) > 0


static func heal(id: String) -> int:
	return int(info(id).get("heal", 0))


static func default_owner(id: String) -> String:
	return str(info(id).get("owner", "knate"))
