class_name Combatant
extends RefCounted
## Pure game state for one fighter (the player or the dragon).
## No UI in here — the Battle scene reads this to draw health bars etc.,
## which keeps the rules independent from whatever visuals (2D or 3D)
## end up on screen.

var display_name := ""
var max_hp := 1
var hp := 1
var block := 0
## Status name -> stacks. Used: "strength", "weak", "vulnerable", "burn".
var statuses := {}


func _init(p_name := "", p_max_hp := 1) -> void:
	display_name = p_name
	max_hp = p_max_hp
	hp = p_max_hp


func get_status(status: String) -> int:
	return int(statuses.get(status, 0))


func add_status(status: String, amount: int) -> void:
	var new_value := get_status(status) + amount
	if new_value <= 0:
		statuses.erase(status)
	else:
		statuses[status] = new_value


## Damage that respects block. Returns actual HP lost.
func take_damage(amount: int) -> int:
	var absorbed := mini(block, amount)
	block -= absorbed
	var lost := mini(hp, amount - absorbed)
	hp -= lost
	return lost


## Damage that ignores block (burn). Returns actual HP lost.
func lose_hp(amount: int) -> int:
	var lost := mini(hp, amount)
	hp -= lost
	return lost


func heal(amount: int) -> void:
	hp = mini(max_hp, hp + amount)


func gain_block(amount: int) -> void:
	block += amount


func is_dead() -> bool:
	return hp <= 0


## Weak and Vulnerable wear off by 1 at the end of this fighter's own turn.
func tick_turn_end() -> void:
	add_status("weak", -1)
	add_status("vulnerable", -1)
