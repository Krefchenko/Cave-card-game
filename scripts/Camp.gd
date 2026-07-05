extends Control
## The camp outside the cave. Shown between attempts: spend embers on
## permanent upgrades, buy/remove cards, then head back in.

const CARD_UI_SCENE := preload("res://scenes/CardUI.tscn")

@onready var last_result_label: Label = %LastResultLabel
@onready var stats_label: Label = %StatsLabel
@onready var buy_card_button: Button = %BuyCardButton
@onready var remove_card_button: Button = %RemoveCardButton
@onready var hp_button: Button = %HPButton
@onready var energy_button: Button = %EnergyButton
@onready var draw_button: Button = %DrawButton
@onready var enter_button: Button = %EnterButton
@onready var reset_button: Button = %ResetButton
@onready var deck_label: Label = %DeckLabel
@onready var deck_grid: GridContainer = %DeckGrid
@onready var shop_overlay: CenterContainer = %ShopOverlay
@onready var shop_row: HBoxContainer = %ShopRow
@onready var shop_cancel: Button = %ShopCancel
@onready var remove_overlay: CenterContainer = %RemoveOverlay
@onready var remove_grid: GridContainer = %RemoveGrid
@onready var remove_cancel: Button = %RemoveCancel
@onready var confirm_reset: ConfirmationDialog = %ConfirmReset


func _ready() -> void:
	buy_card_button.pressed.connect(_open_shop)
	remove_card_button.pressed.connect(_open_remove)
	hp_button.pressed.connect(_buy_hp)
	energy_button.pressed.connect(_buy_energy)
	draw_button.pressed.connect(_buy_draw)
	enter_button.pressed.connect(Game.go_to_battle)
	reset_button.pressed.connect(confirm_reset.popup_centered)
	confirm_reset.confirmed.connect(_reset)
	shop_cancel.pressed.connect(func() -> void: shop_overlay.visible = false)
	remove_cancel.pressed.connect(func() -> void: remove_overlay.visible = false)
	_show_last_result()
	_refresh()


func _show_last_result() -> void:
	var result: Dictionary = Game.last_result
	if result.is_empty():
		if Game.attempts == 0:
			last_result_label.text = (
				"A dragon sleeps in the cave. You will not beat it today.\n"
				+ "Every attempt earns embers — spend them, come back stronger."
			)
		else:
			last_result_label.text = ""
		return
	if result.get("victory", false):
		last_result_label.text = (
			"VICTORY! You slew the dragon and earned %d embers.\n"
			% int(result.get("reward", 0))
			+ "A stronger one now waits inside."
		)
	else:
		last_result_label.text = (
			"Last attempt: you dealt %d damage in %d turns and earned %d embers."
			% [
				int(result.get("damage", 0)),
				int(result.get("turns", 0)),
				int(result.get("reward", 0)),
			]
		)
	Game.last_result = {}


func _refresh() -> void:
	stats_label.text = (
		"Embers: %d\n" % Game.embers
		+ "Attempts: %d    Dragons slain: %d\n" % [Game.attempts, Game.victories]
		+ "Max HP: %d    Energy: %d    Cards drawn: %d"
		% [Game.max_hp, Game.base_energy, Game.cards_drawn]
	)
	buy_card_button.text = "Learn a new card  (%d embers)" % Game.CARD_COST
	buy_card_button.disabled = Game.embers < Game.CARD_COST
	remove_card_button.text = "Forget a card  (%d embers)" % Game.REMOVE_COST
	remove_card_button.disabled = (
		Game.embers < Game.REMOVE_COST or Game.deck.size() <= 5
	)
	hp_button.text = "+%d Max HP  (%d embers)" % [Game.HP_PER_UPGRADE, Game.hp_upgrade_cost()]
	hp_button.disabled = Game.embers < Game.hp_upgrade_cost()
	if Game.base_energy >= Game.ENERGY_MAX:
		energy_button.text = "+1 Energy  (maxed)"
		energy_button.disabled = true
	else:
		energy_button.text = "+1 Energy  (%d embers)" % Game.ENERGY_COST
		energy_button.disabled = Game.embers < Game.ENERGY_COST
	if Game.cards_drawn >= Game.DRAW_MAX:
		draw_button.text = "+1 Card drawn  (maxed)"
		draw_button.disabled = true
	else:
		draw_button.text = "+1 Card drawn  (%d embers)" % Game.DRAW_COST
		draw_button.disabled = Game.embers < Game.DRAW_COST
	_rebuild_deck_grid()


func _rebuild_deck_grid() -> void:
	deck_label.text = "Your Deck (%d)" % Game.deck.size()
	for child in deck_grid.get_children():
		child.queue_free()
	for id in Game.deck:
		var ui: CardUI = CARD_UI_SCENE.instantiate()
		deck_grid.add_child(ui)
		ui.setup(Game.get_card(id))


# --- Upgrades ----------------------------------------------------------------

func _buy_hp() -> void:
	Game.embers -= Game.hp_upgrade_cost()
	Game.hp_upgrades += 1
	Game.max_hp += Game.HP_PER_UPGRADE
	Game.save_game()
	_refresh()


func _buy_energy() -> void:
	Game.embers -= Game.ENERGY_COST
	Game.base_energy += 1
	Game.save_game()
	_refresh()


func _buy_draw() -> void:
	Game.embers -= Game.DRAW_COST
	Game.cards_drawn += 1
	Game.save_game()
	_refresh()


# --- Card shop ---------------------------------------------------------------

func _open_shop() -> void:
	for child in shop_row.get_children():
		child.queue_free()
	var pool := Game.CARD_POOL.duplicate()
	pool.shuffle()
	for i in mini(3, pool.size()):
		var ui: CardUI = CARD_UI_SCENE.instantiate()
		shop_row.add_child(ui)
		ui.setup(Game.get_card(pool[i]))
		ui.pressed.connect(_on_shop_card_pressed)
	shop_overlay.visible = true


func _on_shop_card_pressed(card_ui: CardUI) -> void:
	Game.embers -= Game.CARD_COST
	Game.deck.append(card_ui.card.id)
	Game.save_game()
	shop_overlay.visible = false
	_refresh()


# --- Removing cards ----------------------------------------------------------

func _open_remove() -> void:
	for child in remove_grid.get_children():
		child.queue_free()
	for i in Game.deck.size():
		var ui: CardUI = CARD_UI_SCENE.instantiate()
		remove_grid.add_child(ui)
		ui.setup(Game.get_card(Game.deck[i]))
		ui.set_meta("deck_index", i)
		ui.pressed.connect(_on_remove_card_pressed)
	remove_overlay.visible = true


func _on_remove_card_pressed(card_ui: CardUI) -> void:
	Game.embers -= Game.REMOVE_COST
	Game.deck.remove_at(int(card_ui.get_meta("deck_index")))
	Game.save_game()
	remove_overlay.visible = false
	_refresh()


func _reset() -> void:
	Game.reset_progress()
	_show_last_result()
	_refresh()
