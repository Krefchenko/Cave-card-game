class_name CardData
extends Resource
## Data for a single card. Cards live as .tres files in res://cards/.
##
## To create a new card: duplicate any .tres in res://cards/, change the
## fields (the editor Inspector edits them nicely), and add its id to
## Game.CARD_POOL if it should appear in the camp card shop.
##
## `effects` is a list of dictionaries executed in order when the card is
## played, e.g. [{ "type": "damage", "amount": 6 }]. The available effect
## types (and how to add new ones) live in scripts/CardEffects.gd.

@export var id := ""
@export var title := ""
@export var cost := 1
@export_enum("Attack", "Skill") var kind := 0
@export_multiline var description := ""
@export var art: Texture2D
@export var effects: Array = []
