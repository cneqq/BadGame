extends RefCounted
## Human rules, independent of arena input, rendering and enemy AI. The
## playable HumanPlayer subclass owns their actual RunModel integration.
##
## The arena owns HP, normal-form max HP (including current gear/levels), damage
## rolls, target IDs and hit detection. Apply returned HP/action once. Call tick()
## in game time only, reset() at run start, cancel_attack() on death or interruption.

const SWITCH_COOLDOWN := 20.0
const ALTERED_HP_SCALE := 0.70
const ALTERED_SPEED_SCALE := 0.80
const MANA_CAP := 300.0
const MAX_SHOT_COST := 150.0
const MAX_CHARGE_DAMAGE_SCALE := 4.0

## Explicit summon registry. Add future regular swamp archetypes here after their
## friendly template exists. Boss and temporary flags are still checked separately.
const SUMMON_DAMAGE_SOURCE := "human_summon"
const SUMMON_ARCHETYPES := [
	"creature_moth", "creature_ram", "creature_mole", "creature_bird", "creature_toad",
	"marsh_fish", "marsh_boar",
]

var altered := false
var switch_left := 0.0
var _transformed_before := false
var _mana := 0.0
var _mana_cap := MANA_CAP
var _held := -1.0
var _weak_timers := {}   # Arena combat IDs; clear when entering another room.
var _last_creep := ""  # Archetype only: never copy enemy state, loot or boss AI.

func reset() -> void:
	altered = false
	switch_left = 0.0
	_transformed_before = false
	_mana = 0.0
	_mana_cap = MANA_CAP
	cancel_attack()
	clear_room_targets()
	_last_creep = ""

func clear_room_targets() -> void:
	_weak_timers.clear()

func max_hp(normal_max_hp: float) -> float:
	return normal_max_hp * (ALTERED_HP_SCALE if altered else 1.0)

func speed(normal_speed: float) -> float:
	return normal_speed * (ALTERED_SPEED_SCALE if altered else 1.0)

func usable_mana() -> float:
	return _mana if altered else 0.0

func mana_capacity() -> float:
	return _mana_cap

## Capacity is 300 plus equipment. Preserve remaining reserve in the ordinary
## form; a larger equipment cap adds only the newly opened capacity, exactly
## as for the other heroes. Restore callers disable that one-time addition.
func configure_mana_cap(cap: float, grant_delta: bool=true) -> void:
	if not is_finite(cap) or cap < MANA_CAP: return
	var extra:=maxf(0.0,cap-_mana_cap) if grant_delta and _transformed_before else 0.0
	_mana_cap=cap
	_mana=clampf(_mana+extra,0.0,_mana_cap)

func restore_mana(amount: float) -> void:
	if altered and is_finite(amount) and amount > 0.0:
		_mana = minf(_mana_cap, _mana + amount)

## Fractions of the missing reserve, supplied by balancing rather than baked in.
## The first change and reverse direction preserve the HP percentage; optional
## partial HP and mana recovery happens only on a repeat entry to altered form.
## A dead hero cannot switch, and a full refill (fraction >= 1) is disallowed.
func switch_form(hp: float, normal_max_hp: float, reentry_mana_fraction: float,
		reentry_hp_fraction: float = 0.0) -> Dictionary:
	if not is_finite(hp) or not is_finite(normal_max_hp) or hp <= 0.0 or normal_max_hp <= 0.0:
		return {}
	if switch_left > 0.0 or not _valid_refill(reentry_mana_fraction) or not _valid_refill(reentry_hp_fraction):
		return {}
	var hp_fraction := clampf(hp / max_hp(normal_max_hp), 0.0, 1.0)
	cancel_attack()
	altered = not altered
	switch_left = SWITCH_COOLDOWN
	if altered:
		if _transformed_before:
			restore_mana((_mana_cap - _mana) * reentry_mana_fraction)
			hp_fraction += (1.0 - hp_fraction) * reentry_hp_fraction
		else:
			_mana = _mana_cap
			_transformed_before = true
	return {"hp": hp_fraction * max_hp(normal_max_hp), "max_hp": max_hp(normal_max_hp)}

static func _valid_refill(fraction: float) -> bool:
	return is_finite(fraction) and fraction >= 0.0 and fraction < 1.0

func tick(dt: float) -> void:
	if not is_finite(dt) or dt <= 0.0:
		return
	switch_left = maxf(0.0, switch_left - dt)
	if is_zero_approx(switch_left):
		switch_left = 0.0
	if _held >= 0.0:
		_held += dt
	for target_id in _weak_timers.keys():
		var remaining := float(_weak_timers[target_id]) - dt
		if remaining <= 0.0:
			_weak_timers.erase(target_id)
		else:
			_weak_timers[target_id] = remaining

func begin_attack() -> bool:
	if _held >= 0.0:
		return false
	_held = 0.0
	return true

func cancel_attack() -> void:
	_held = -1.0

## Use the caller's *current* front-hit damage for the form, including level
## progression. For an ordinary fist use fist_hit_damage() on actual contact.
## Up to tap_seconds is an ordinary attack; max_seconds is full charge. Both
## are supplied by the caller so tuning never changes the resource/damage caps.
func release_attack(base_damage: float, tap_seconds: float, max_seconds: float) -> Dictionary:
	if _held < 0.0:
		return {}
	var held := _held
	cancel_attack()
	if not is_finite(base_damage) or base_damage <= 0.0 or not is_finite(tap_seconds) or not is_finite(max_seconds):
		return {}
	if tap_seconds < 0.0 or max_seconds <= tap_seconds:
		return {}
	var strength := clampf((held - tap_seconds) / (max_seconds - tap_seconds), 0.0, 1.0)
	var cost := 0.0
	if altered:
		cost = minf(_mana, MAX_SHOT_COST * strength)
		strength = cost / MAX_SHOT_COST
		_mana -= cost
	var kind := "fist" if not altered else "snap"
	if strength > 0.0:
		kind = "charged_fist" if not altered else "charged_snap"
	return {"kind": kind, "damage": base_damage * lerpf(1.0, MAX_CHARGE_DAMAGE_SCALE, strength),
		"area": kind == "charged_fist", "ranged": altered, "mana_spent": cost}

## Only a confirmed kick contact applies stun/weakness to a target; no mana
## required. Stun duration and weak-spot bonus window are independent.
func kick_hit(target_id: int, stun_seconds: float, weak_seconds: float) -> Dictionary:
	if altered or target_id < 0 or not is_finite(stun_seconds) or not is_finite(weak_seconds):
		return {}
	if stun_seconds <= 0.0 or weak_seconds <= 0.0:
		return {}
	_weak_timers[target_id] = maxf(weak_seconds, float(_weak_timers.get(target_id, 0.0)))
	return {"target_id": target_id, "stun_seconds": stun_seconds, "mana_spent": 0.0}

## Normal-form tap fist only. The enemy's facing, not the hero's facing, selects
## its weak (back) side. Standing level with the target does not count as behind.
func fist_hit_damage(base_damage: float, attacker_x: float, target_x: float, target_facing: int,
		target_id: int, back_scale: float, kicked_back_scale: float) -> float:
	if altered or not is_finite(base_damage) or base_damage <= 0.0:
		return 0.0
	if abs(target_facing) != 1 or not is_finite(attacker_x) or not is_finite(target_x):
		return base_damage
	if (attacker_x - target_x) * target_facing >= 0.0:
		return base_damage
	if not is_finite(back_scale) or not is_finite(kicked_back_scale):
		return base_damage
	var scale := maxf(1.0, back_scale)
	if _weak_timers.has(target_id):
		scale = maxf(scale, kicked_back_scale)
	return base_damage * scale

## Call ONLY on a confirmed player kill. Eligible: original regular archetype,
## without an elite modifier even when the killed foe had one. Boss/miniboss/temporary minion kills never replace the last ordinary
## creep. Requiring the actual arena's death and boss flags prevents marking a
## still-living enemy or an unknown future boss as a summon template.
func record_kill(foe: Dictionary) -> bool:
	if not foe.has("hp") or not is_finite(float(foe.hp)) or float(foe.hp) > 0.0:
		return false
	if foe.get("slain_by_kind","")==SUMMON_DAMAGE_SOURCE: return false
	if not foe.get("slain_by_hero", false) or not foe.has("is_boss") or foe.is_boss or foe.get("mini_boss", false):
		return false
	if foe.get("elite_add", false) or foe.get("hero_summon", false) or foe.get("event_enemy", false):
		return false
	var archetype := str(foe.get("sprite", ""))
	if archetype not in SUMMON_ARCHETYPES:
		return false
	_last_creep = archetype
	return true

func summon_archetype() -> String:
	return _last_creep if altered else ""

## Invoke after validating that an ally can be spawned; the caller owns the
## friendly actor/AI and any duration/cooldown. Keep HP > 0, spend only when
## both costs can be afforded. The returned archetype is never a live foe.
func cast_summon(hp: float, hp_cost: float, mana_cost: float) -> Dictionary:
	if not altered or _last_creep.is_empty() or not is_finite(hp) or not is_finite(hp_cost) or not is_finite(mana_cost):
		return {}
	if hp_cost <= 0.0 or mana_cost <= 0.0 or hp <= hp_cost or _mana < mana_cost:
		return {}
	_mana -= mana_cost
	return {"archetype": _last_creep, "hp": hp - hp_cost, "mana_spent": mana_cost}
