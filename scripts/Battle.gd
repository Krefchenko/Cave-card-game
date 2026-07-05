extends Control
## Runs one battle: you versus the dragon.
##
## All the combat *rules* live here and in Combatant.gd / CardEffects.gd.
## All the *visuals* are plain Control nodes updated in _refresh(), so the
## presentation can later be swapped for fancier 2D or a 3D viewport
## without touching the rules.

const CARD_UI_SCENE := preload("res://scenes/CardUI.tscn")

## The dragon's moves, used in order, looping. Edit or reorder freely.
## Supported keys: name, attack (damage per hit), times, weak (stacks
## applied to you), strength (dragon buffs itself), intent (shown to you).
const DRAGON_MOVES: Array[Dictionary] = [
	{"name": "Claw", "attack": 12, "intent": "Claw"},
	{"name": "Tail Swipe", "attack": 5, "times": 2, "weak": 1, "intent": "Tail Swipe"},
	{"name": "Smolder", "strength": 3, "intent": "Smolder (powers up)"},
	{"name": "Claw", "attack": 12, "intent": "Claw"},
	{"name": "Inferno", "attack": 18, "intent": "INFERNO"},
]

const DRAGON_BASE_HP := 90
## Beating the dragon makes the next one meaner (New Game+).
const DRAGON_HP_PER_VICTORY := 40
const DRAGON_STR_PER_VICTORY := 2

var player: Combatant
var dragon: Combatant

var draw_pile: Array[CardData] = []
var hand: Array[CardData] = []
var discard_pile: Array[CardData] = []

var energy := 0
var turn := 0
var move_index := 0
var damage_dealt := 0
var input_locked := true
var battle_over := false

@onready var attempt_label: Label = %AttemptLabel
@onready var turn_label: Label = %TurnLabel
@onready var player_hp_bar: ProgressBar = %PlayerHPBar
@onready var player_hp_label: Label = %PlayerHPLabel
@onready var player_block_label: Label = %PlayerBlockLabel
@onready var player_status_label: Label = %PlayerStatusLabel
@onready var dragon_hp_bar: ProgressBar = %DragonHPBar
@onready var dragon_hp_label: Label = %DragonHPLabel
@onready var dragon_status_label: Label = %DragonStatusLabel
@onready var intent_label: Label = %IntentLabel
@onready var energy_label: Label = %EnergyLabel
@onready var piles_label: Label = %PilesLabel
@onready var hand_box: HBoxContainer = %HandBox
@onready var end_turn_button: Button = %EndTurnButton
@onready var flee_button: Button = %FleeButton
@onready var overlay: CenterContainer = %Overlay
@onready var result_title: Label = %ResultTitle
@onready var result_body: Label = %ResultBody
@onready var continue_button: Button = %ContinueButton


func _ready() -> void:
	end_turn_button.pressed.connect(_on_end_turn_pressed)
	flee_button.pressed.connect(_on_flee_pressed)
	continue_button.pressed.connect(Game.go_to_camp)

	player = Combatant.new("You", Game.max_hp)
	dragon = Combatant.new(
		"The Dragon", DRAGON_BASE_HP + DRAGON_HP_PER_VICTORY * Game.victories
	)
	if Game.victories > 0:
		dragon.add_status("strength", DRAGON_STR_PER_VICTORY * Game.victories)

	for id in Game.deck:
		draw_pile.append(Game.get_card(id))
	draw_pile.shuffle()

	Game.attempts += 1
	Game.save_game()
	attempt_label.text = "Attempt %d" % Game.attempts

	_set_intent()
	_start_player_turn()


# --- Player turn -----------------------------------------------------------

func _start_player_turn() -> void:
	turn += 1
	player.block = 0
	energy = Game.base_energy
	draw_cards(Game.cards_drawn)
	input_locked = false
	_refresh()


func _on_card_pressed(card_ui: CardUI) -> void:
	if input_locked or battle_over:
		return
	var card := card_ui.card
	if card.cost > energy:
		return
	energy -= card.cost
	hand.erase(card)
	card_ui.queue_free()
	for effect in card.effects:
		CardEffects.apply(effect, self)
	discard_pile.append(card)
	_refresh()
	if dragon.is_dead():
		_finish_battle(true)


func _on_end_turn_pressed() -> void:
	if input_locked or battle_over:
		return
	input_locked = true
	discard_pile.append_array(hand)
	hand.clear()
	for child in hand_box.get_children():
		child.queue_free()
	player.tick_turn_end()
	_refresh()
	await _dragon_turn()
	if not battle_over:
		_start_player_turn()


func _on_flee_pressed() -> void:
	if battle_over:
		return
	_finish_battle(false, true)


# --- Dragon turn ------------------------------------------------------------

func _dragon_turn() -> void:
	await _pause(0.5)
	# Burn ticks at the start of the dragon's turn and ignores block.
	var burn := dragon.get_status("burn")
	if burn > 0:
		damage_dealt += dragon.lose_hp(burn)
		dragon.add_status("burn", -1)
		_refresh()
		await _pause(0.4)
		if dragon.is_dead():
			_finish_battle(true)
			return

	var move: Dictionary = DRAGON_MOVES[move_index % DRAGON_MOVES.size()]
	move_index += 1
	if move.has("attack"):
		var times := int(move.get("times", 1))
		for i in times:
			player.take_damage(_attack_damage(dragon, player, int(move["attack"])))
			_refresh()
			await _pause(0.35)
	if move.has("weak"):
		player.add_status("weak", int(move["weak"]))
	if move.has("strength"):
		dragon.add_status("strength", int(move["strength"]))
	dragon.tick_turn_end()
	_set_intent()
	_refresh()
	await _pause(0.4)

	if player.is_dead():
		_finish_battle(false)


func _set_intent() -> void:
	var move: Dictionary = DRAGON_MOVES[move_index % DRAGON_MOVES.size()]
	if move.has("attack"):
		var dmg := _attack_damage(dragon, player, int(move["attack"]))
		var times := int(move.get("times", 1))
		var hits := "%d x %d" % [dmg, times] if times > 1 else str(dmg)
		intent_label.text = "Intent: %s  (%s damage)" % [move["intent"], hits]
	else:
		intent_label.text = "Intent: %s" % move["intent"]


# --- Shared combat helpers (also used by CardEffects) -----------------------

func player_attack_dragon(base: int) -> void:
	damage_dealt += dragon.take_damage(_attack_damage(player, dragon, base))


func _attack_damage(attacker: Combatant, target: Combatant, base: int) -> int:
	var dmg := base + attacker.get_status("strength")
	if attacker.get_status("weak") > 0:
		dmg = int(dmg * 0.75)
	if target.get_status("vulnerable") > 0:
		dmg = int(dmg * 1.5)
	return maxi(dmg, 0)


func draw_cards(count: int) -> void:
	for i in count:
		if draw_pile.is_empty():
			if discard_pile.is_empty():
				return
			draw_pile = discard_pile
			discard_pile = []
			draw_pile.shuffle()
		var card: CardData = draw_pile.pop_back()
		hand.append(card)
		var ui: CardUI = CARD_UI_SCENE.instantiate()
		hand_box.add_child(ui)
		ui.setup(card)
		ui.pressed.connect(_on_card_pressed)


func gain_energy(amount: int) -> void:
	energy += amount


# --- Ending the battle -------------------------------------------------------

func _finish_battle(victory: bool, fled := false) -> void:
	battle_over = true
	input_locked = true
	var reward := 10 + damage_dealt + (50 if victory else 0)
	Game.embers += reward
	if victory:
		Game.victories += 1
	Game.last_result = {
		"victory": victory,
		"fled": fled,
		"damage": damage_dealt,
		"reward": reward,
		"turns": turn,
	}
	Game.save_game()

	if victory:
		result_title.text = "THE DRAGON FALLS"
		result_body.text = (
			"After %d attempts, the cave is silent.\n\n" % Game.attempts
			+ "You dealt %d damage and earned %d embers.\n" % [damage_dealt, reward]
			+ "A stronger dragon stirs deeper in the cave..."
		)
	else:
		result_title.text = "You fled." if fled else "You died."
		result_body.text = (
			"You dealt %d damage over %d turns.\n\n" % [damage_dealt, turn]
			+ "The embers of your effort remain: +%d embers.\n" % reward
			+ "Spend them at camp and try again."
		)
	overlay.visible = true


func _pause(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


# --- Drawing state onto the UI ----------------------------------------------

func _refresh() -> void:
	_set_intent()
	turn_label.text = "Turn %d" % turn
	player_hp_bar.max_value = player.max_hp
	player_hp_bar.value = player.hp
	player_hp_label.text = "HP %d / %d" % [player.hp, player.max_hp]
	player_block_label.text = "Block: %d" % player.block
	player_status_label.text = _status_text(player)
	dragon_hp_bar.max_value = dragon.max_hp
	dragon_hp_bar.value = dragon.hp
	dragon_hp_label.text = "HP %d / %d" % [dragon.hp, dragon.max_hp]
	dragon_status_label.text = _status_text(dragon)
	energy_label.text = "Energy  %d / %d" % [energy, Game.base_energy]
	piles_label.text = "Draw %d   Discard %d" % [draw_pile.size(), discard_pile.size()]
	end_turn_button.disabled = input_locked
	for child in hand_box.get_children():
		if child is CardUI and is_instance_valid(child.card):
			child.set_affordable(child.card.cost <= energy)


func _status_text(who: Combatant) -> String:
	var parts: Array[String] = []
	for status in who.statuses:
		parts.append("%s %d" % [status.capitalize(), who.statuses[status]])
	return " · ".join(parts)
