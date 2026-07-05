extends Node
## Autoload singleton ("Game"). Holds everything that survives between
## attempts (the meta-progression), saves/loads it, and switches scenes.
##
## If you add a new upgrade or stat, add it here, put it in save_game() /
## load_game(), and give the Camp scene a button for it.

const SAVE_PATH := "user://save.json"

## Cards every new profile starts with (ids match res://cards/<id>.tres).
const STARTING_DECK: Array[String] = [
	"strike", "strike", "strike", "strike", "strike",
	"defend", "defend", "defend", "defend",
	"bash",
]

## Cards that can show up in the camp card shop.
## Add the id of any new card .tres here to make it purchasable.
const CARD_POOL: Array[String] = [
	"heavy_blow",
	"ember_blade",
	"shield_wall",
	"adrenaline",
	"war_cry",
	"riposte",
	"second_wind",
	"flurry",
]

# --- Upgrade costs / caps (tweak freely) ---
const CARD_COST := 25
const REMOVE_COST := 15
const HP_COST_BASE := 30
const HP_COST_STEP := 15
const HP_PER_UPGRADE := 10
const ENERGY_COST := 100
const ENERGY_MAX := 5
const DRAW_COST := 80
const DRAW_MAX := 7

# --- Meta progression (persists between attempts) ---
var embers := 0
var attempts := 0
var victories := 0
var max_hp := 40
var base_energy := 3
var cards_drawn := 5
var hp_upgrades := 0
var deck: Array[String] = []

## Filled in by the Battle scene when a fight ends; read by the Camp scene.
var last_result := {}

var _card_cache := {}


func _ready() -> void:
	load_game()
	if deck.is_empty():
		deck = STARTING_DECK.duplicate()


## Loads (and caches) a card resource by id.
func get_card(id: String) -> CardData:
	if not _card_cache.has(id):
		_card_cache[id] = load("res://cards/%s.tres" % id)
	return _card_cache[id]


func hp_upgrade_cost() -> int:
	return HP_COST_BASE + HP_COST_STEP * hp_upgrades


func go_to_battle() -> void:
	get_tree().change_scene_to_file("res://scenes/Battle.tscn")


func go_to_camp() -> void:
	get_tree().change_scene_to_file("res://scenes/Camp.tscn")


func reset_progress() -> void:
	embers = 0
	attempts = 0
	victories = 0
	max_hp = 40
	base_energy = 3
	cards_drawn = 5
	hp_upgrades = 0
	deck = STARTING_DECK.duplicate()
	last_result = {}
	save_game()


func save_game() -> void:
	var data := {
		"embers": embers,
		"attempts": attempts,
		"victories": victories,
		"max_hp": max_hp,
		"base_energy": base_energy,
		"cards_drawn": cards_drawn,
		"hp_upgrades": hp_upgrades,
		"deck": deck,
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data, "\t"))


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return
	var data: Variant = JSON.parse_string(file.get_as_text())
	if typeof(data) != TYPE_DICTIONARY:
		return
	embers = int(data.get("embers", embers))
	attempts = int(data.get("attempts", attempts))
	victories = int(data.get("victories", victories))
	max_hp = int(data.get("max_hp", max_hp))
	base_energy = int(data.get("base_energy", base_energy))
	cards_drawn = int(data.get("cards_drawn", cards_drawn))
	hp_upgrades = int(data.get("hp_upgrades", hp_upgrades))
	var saved_deck: Variant = data.get("deck", [])
	if typeof(saved_deck) == TYPE_ARRAY and not (saved_deck as Array).is_empty():
		deck.clear()
		for id in saved_deck:
			deck.append(String(id))
