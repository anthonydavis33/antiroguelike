class_name Combat
extends RefCounted
## The combat rules (wiki: combat). One hit:
##   damage = weapon damage + strength (agility for finesse weapons and bows,
##            intelligence for spells) - defence, at least 0
##   x2 if the target is vulnerable to the damage type, 0 if immune
##   the target may dodge (no damage at all); otherwise a crit doubles the damage.
## There is no miss chance and no damage roll: only dodge and crit are random, rolled
## fresh on every hit (so a fight can go differently each loop).

## Per point of agility / luck. Placeholders.
const DODGE_PER_AGILITY := 1.0
const DODGE_PER_LUCK := 0.5
const CRIT_PER_LUCK := 0.5

static var rng := RandomNumberGenerator.new()


static func dodge_chance(target: CombatStats) -> float:
	return target.dodge + target.agility * DODGE_PER_AGILITY + target.luck * DODGE_PER_LUCK


static func crit_chance(attacker: CombatStats) -> float:
	return attacker.crit + attacker.luck * CRIT_PER_LUCK


## Damage of a normal (not dodged, not critical) hit, and why: "" / "vulnerable" / "immune".
static func base_damage(attacker: CombatStats, target: CombatStats) -> Dictionary:
	var bonus := attacker.intelligence if attacker.magic else (attacker.agility if attacker.finesse else attacker.strength)
	var dmg := maxi(0, attacker.attack_damage + bonus - target.defense)
	var note := ""
	if attacker.damage_type in target.immunities:
		dmg = 0
		note = "immune"
	elif attacker.damage_type in target.vulnerabilities:
		dmg *= 2
		note = "vulnerable"
	return {"damage": dmg, "note": note}


## Resolve one hit: {damage, dodged, crit, note, type}.
static func resolve(attacker: CombatStats, target: CombatStats) -> Dictionary:
	var out := base_damage(attacker, target)
	out["type"] = attacker.damage_type
	out["dodged"] = rng.randf() * 100.0 < dodge_chance(target)
	out["crit"] = false
	if out.dodged:
		out.damage = 0
	elif rng.randf() * 100.0 < crit_chance(attacker):
		out.crit = true
		out.damage *= 2
	return out
