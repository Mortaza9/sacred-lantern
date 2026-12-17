class_name UpgradeRules
extends RefCounted
## Pure upgrade maths: the tuning a keeper's bought upgrades give.


## A copy of base with every bought level added. The base is never changed.
static func apply(base: Balance, upgrades: Array[Upgrade], levels: Dictionary) -> Balance:
	var result: Balance = base.duplicate() as Balance
	for u: Upgrade in upgrades:
		var level: int = clampi(int(levels.get(u.id, 0)), 0, u.max_level)
		if level > 0 and u.stat in result:
			result.set(u.stat, stat_value(u, base, level))
		elif level > 0:
			push_warning("UpgradeRules: %s changes unknown stat %s" % [u.id, u.stat])
	return result


## The upgrade's stat at this level, from the base value.
static func stat_value(u: Upgrade, base: Balance, level: int) -> float:
	return float(base.get(u.stat)) + u.value_per_level * level
