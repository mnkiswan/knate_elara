extends RefCounted

# Ordered travel route and the objective that opens each onward exit.
const SITES := {
	"snow_valley": "valley_clue",
	"snow_mountain": "mountain_clear",
	"snow_colony": "colony_clear",
	"snow_longhouse": "longhouse_guide",
	"snow_ruins": "ruins_writ",
	"snow_flats": "flats_clear",
	"snow_rebel_gate": "town_admitted",
	"snow_rebel_town": "town_scout",
	"snow_assembly": "raid_plan",
	"snow_memorial": "archer_marks",
	"snow_crypt": "crypt_open",
	"snow_last_post": "archer_released",
	"snow_defences": "defences_clear",
	"snow_castle_front": "castle_entered",
	"snow_service": "scout_freed",
	"snow_basement": "basement_open",
	"snow_supply_vault": "supplies_loaded",
	"snow_throne_room": "throne_confronted",
	"snow_assault": "queen_defeated",
}

const PRISON_PUZZLE := ["shield", "bow", "lantern"]
const CASTLE_ROOMS := ["snow_castle_front", "snow_service", "snow_basement", "snow_supply_vault",
	"snow_throne_room"]
