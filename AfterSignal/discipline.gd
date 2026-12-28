extends RefCounted
## Company-wide training. Each non-final chapter (zero-based 0..6) awards
## one irreversible pick. The saved chapter receipts are the source of truth:
## no XP, repeat rewards, derived totals, legacy buff or story votes to migrate.

enum { IRON, MERCY, WIND }
const PATH_NAMES := ["Iron", "Mercy", "Wind"]
const PICKS := 7
const RECEIPT := "discipline.v1.chapter.%d"
# Ranks 1..7 each improve the primary skill, by progressively smaller amounts.
const CURVE := [0, 12, 20, 26, 31, 35, 38, 40]

static func grants(flags: Dictionary, chapter: int, role: int) -> void:
	if chapter < 0 or chapter >= PICKS or role < IRON or role > WIND:
		return
	var key := RECEIPT % chapter
	if not flags.has(key):
		flags[key] = role

static func _ranks(flags: Dictionary) -> Array[int]:
	var ranks: Array[int] = [0, 0, 0]
	for chapter in PICKS:
		var role: Variant = flags.get(RECEIPT % chapter)
		# JSON may restore ints as floats. Reject booleans, strings and fractions.
		if typeof(role) in [TYPE_INT, TYPE_FLOAT] and (role == IRON or role == MERCY or role == WIND):
			ranks[int(role)] += 1
	return ranks

## damage_mult: outgoing strike multiplier (1.00..1.22).
## walk_mult: ordinary running multiplier (1.00..1.16); not dodge or lunge.
## heal_on_clear: fraction of max HP restored once per cleared fight (0..0.08).
## guard_refund: fraction of stamina actually spent blocking this hit (0..0.20).
## finisher_heal: fraction of max HP on a player's killing blow (0..0.035).
## Clamp HP and stamina to hero maxima at the event site. No per-frame procs.
static func effects(flags: Dictionary) -> Dictionary:
	return _effects_for(_ranks(flags))

static func _effects_for(ranks: Array[int]) -> Dictionary:
	var iron := ranks[IRON]
	var mercy := ranks[MERCY]
	var wind := ranks[WIND]
	var damage: float = 1.0 + CURVE[iron] * 0.005
	var walk: float = 1.0 + CURVE[wind] * 0.004
	var clear: float = CURVE[mercy] * 0.002
	var refund := 0.0
	var finisher := 0.0
	# Each pair unlocks one bonus; no selection erases another path.
	if iron > 0 and mercy > 0: finisher += 0.015
	if mercy > 0 and wind > 0: refund += 0.08
	if wind > 0 and iron > 0: damage += 0.03
	# A fourth pick commits a majority of this campaign's seven rewards.
	if iron >= 4: finisher += 0.02  # Second Breath
	if mercy >= 4: refund += 0.12  # Brace
	if wind >= 4: clear += 0.015  # Catch Breath
	return {"damage_mult":minf(damage,1.22), "walk_mult":minf(walk,1.16),
		"heal_on_clear":minf(clear,0.08), "guard_refund":minf(refund,0.20),
		"finisher_heal":minf(finisher,0.035)}

const CAPSTONES := ["Second Breath", "Brace", "Catch Breath"]
const LABELS := {
	"damage_mult":"damage", "walk_mult":"run speed", "heal_on_clear":"HP per fight cleared",
	"guard_refund":"block cost returned", "finisher_heal":"HP per kill"
}

## Button text describes the incremental gain (percentage points, not compounding).
## Previewing, cancelling or reopening a panel never grants or consumes a pick.
static func describe(flags: Dictionary, role: int) -> String:
	if role < IRON or role > WIND: return ""
	var ranks := _ranks(flags)
	if ranks[IRON] + ranks[MERCY] + ranks[WIND] >= PICKS:
		return "Training complete"
	var before := _effects_for(ranks)
	ranks[role] += 1
	var after := _effects_for(ranks)
	var title := "%s %d" % [PATH_NAMES[role], ranks[role]]
	if ranks[role] == 4: title += " · " + str(CAPSTONES[role])
	var changes := PackedStringArray()
	for stat in LABELS:
		var gain := (float(after[stat]) - float(before[stat])) * 100.0
		if gain > 0.00001:
			var amount := str(roundi(gain)) if is_equal_approx(gain, roundf(gain)) else "%.1f" % gain
			changes.append("+%s%% %s" % [amount, LABELS[stat]])
	return title + " · " + ", ".join(changes)
