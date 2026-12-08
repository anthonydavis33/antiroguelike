class_name CombatStats
extends Resource
## Combat numbers for one kind of character (wiki: combat). Shared by every
## character of that kind, e.g. all skeletons use data/combat/skeleton.tres.
## All numbers are placeholders until items exist and the owner tunes them.

## Knowledge id: what the player learns about this kind is remembered under it
## (LoopState.known_stats), e.g. &"skeleton".
@export var kind: StringName = &""
## Called by name in messages ("Veronica"), not "the skeleton".
@export var named := false
## What the player sees when they look at it (inspect, L). Draft text from the wiki.
@export_multiline var description := ""
@export var max_hp := 10
## Mana for spells, before intelligence (see max_mana_total). 0 = no magic.
@export var max_mana := 0
## Flat reduction of every hit taken. Can reduce a hit to 0.
@export var defense := 0
## Base percent chance to dodge a hit entirely.
@export_range(0, 100) var dodge := 5
## Base percent chance for a hit to deal double damage.
@export_range(0, 100) var crit := 5

@export_group("Character stats")
## Adds damage to non-finesse melee weapons (and later HP).
@export var strength := 0
## Adds damage to finesse and ranged weapons, and dodge.
@export var agility := 0
## Adds spell damage (and later mana).
@export var intelligence := 0
## Adds a little crit and dodge.
@export var luck := 0

@export_group("Attack")
## What it hits with, shown in messages ("fists", "rusty sword"). Until there is an
## inventory this stands in for the equipped weapon.
@export var attack_name := "fists"
## Damage before stats and defence. 0 = it doesn't fight back.
@export var attack_damage := 1
## bludgeoning, slashing, piercing, fire, ice, lightning or acid.
@export var damage_type: StringName = &"bludgeoning"
## Finesse weapons (and bows) use agility instead of strength.
@export var finesse := false
## Spells use intelligence instead of strength or agility.
@export var magic := false

@export_group("Resistances")
## Damage types that deal double damage to it.
@export var vulnerabilities: Array[StringName] = []
## Damage types that deal no damage to it.
@export var immunities: Array[StringName] = []


## Mana per point of intelligence (GDD: intelligence adds max mana). Placeholder.
const MANA_PER_INTELLIGENCE := 2


func can_attack() -> bool:
	return attack_damage > 0


## Max mana with intelligence counted in.
func max_mana_total() -> int:
	return maxi(0, max_mana + intelligence * MANA_PER_INTELLIGENCE)
