class_name CardEffects
extends RefCounted
## Turns a card's `effects` dictionaries into things happening in a battle.
##
## HOW TO ADD A NEW EFFECT:
##  1. Add a branch to the match statement below.
##  2. Use it from any card's `effects` array in its .tres file,
##     e.g. { "type": "lifesteal", "amount": 4 }.
## The `battle` argument is the Battle scene; it exposes the player and
## dragon Combatants plus helpers like draw_cards() and gain_energy().

static func apply(effect: Dictionary, battle) -> void:
	var amount := int(effect.get("amount", 0))
	var times := int(effect.get("times", 1))
	match String(effect.get("type", "")):
		"damage":
			# Hits the dragon `times` times for `amount`, modified by
			# Strength / Weak / Vulnerable.
			for i in times:
				battle.player_attack_dragon(amount)
		"block":
			battle.player.gain_block(amount)
		"draw":
			battle.draw_cards(amount)
		"energy":
			battle.gain_energy(amount)
		"heal":
			battle.player.heal(amount)
		"strength":
			battle.player.add_status("strength", amount)
		"vulnerable":
			battle.dragon.add_status("vulnerable", amount)
		"weak":
			battle.dragon.add_status("weak", amount)
		"burn":
			# Burn deals damage (ignoring block) at the start of the
			# dragon's turn, then ticks down by 1.
			battle.dragon.add_status("burn", amount)
		var unknown:
			push_warning("Unknown card effect type: %s" % unknown)
