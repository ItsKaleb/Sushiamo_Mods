extends TacoUnit
## Unit tests for scripts/ingredients/habanero_res.gd: state, description, the after-scoring Spicy -> Extra Spicy upgrade
## (upgradeSpicy) and _upgrade, called directly.

const HabaneroRes := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/ingredients/habanero_res.gd")
const SPICY := "SPICY"
const EXTRA_SPICY := "MODIFIER_EXTRA_SPICY"

var _res: HabaneroRes
var _me: Ingredient


func before_each() -> void:
	super()
	_res = HabaneroRes.new()
	_res.description = "{USES_LEFT} left"
	_me = ing_of(_res, ["VEGETARIAN", "TOPPING", "MEXICAN"])


func _spicy() -> Ingredient:
	var i := ing()
	i.modifiers.append(GetModifiers.getById(SPICY))
	return i


func test_state_and_description() -> void:
	assert_eq(_res.getDescription(_me), "5 left")
	_me.state[HabaneroRes.STATE_USES] = 4
	assert_eq(_res.getDescription(_me), "1 left")
	_me.state[HabaneroRes.STATE_USES] = 7
	assert_eq(_res.getDescription(_me), "0 left")


func test_after_scoring_ticks_a_use() -> void:
	var c := clone(_me)
	_res.executeIngredientAfterScoring(c, arr([c]))
	assert_eq(c.state[HabaneroRes.STATE_USES], 1)


func test_after_scoring_upgrades_then_ticks_a_use() -> void:
	var target := _spicy()
	var c := clone(_me)
	var events: Array[Event] = _res.executeIngredientAfterScoring(c, arr([c, target]))
	assert_true(target.hasModifierId(EXTRA_SPICY), "the upgrade runs after scoring")
	assert_eq(types_of(events), [Event.Type.SYNERGY_EFFECT, Event.Type.DEFERRED, Event.Type.CARD_TEXT_SHAKE,
		Event.Type.SHAKE, Event.Type.PAUSE, Event.Type.DEFERRED], "upgrade first, then the use")
	assert_eq(c.state[HabaneroRes.STATE_USES], 1)


func test_the_last_use_still_upgrades_and_its_text_comes_after_the_upgrade() -> void:
	var target := _spicy()
	var c := clone(_me)
	c.state[HabaneroRes.STATE_USES] = HabaneroRes.MAX_USES - 1
	var events: Array[Event] = _res.executeIngredientAfterScoring(c, arr([c, target]))
	assert_true(target.hasModifierId(EXTRA_SPICY))
	var upgrade_at := events.find(one(events, Event.Type.SYNERGY_EFFECT))
	var last := events[events.size() - 1]
	assert_eq(last.type, Event.Type.CARD_TEXT_SHAKE, "the last-use text (destroy, or pantry too small) closes the events")
	assert_eq(last.args["card_id"], c.instanceId)
	assert_lt(upgrade_at, events.size() - 1, "the upgrade comes before it")


# --- _upgrade ------------------------------------------------------------------------------------------------------

func test_upgrade_replaces_spicy_with_extra_spicy() -> void:
	var target := _spicy()
	HabaneroRes._upgrade(target, GetModifiers.getById(EXTRA_SPICY))
	assert_false(target.hasModifierId(SPICY))
	assert_true(target.hasModifierId(EXTRA_SPICY))
	assert_eq(target.modifiers.size(), 1)


func test_upgrade_removes_every_spicy_entry() -> void:
	var target := _spicy()
	target.modifiers.append(modifier(SPICY))   # a second, distinct Spicy object with the same id
	HabaneroRes._upgrade(target, GetModifiers.getById(EXTRA_SPICY))
	assert_false(target.hasModifierId(SPICY), "no Spicy left")
	assert_true(target.hasModifierId(EXTRA_SPICY))


func test_upgrade_follows_the_single_modifier_rule() -> void:
	# Without multi-modifier the game's addModifier replaces the whole list, so Extra Spicy is the only modifier left.
	assert_false(RunData.isMultiModifierEnabled(), "premise")
	var target := _spicy()
	HabaneroRes._upgrade(target, GetModifiers.getById(EXTRA_SPICY))
	assert_eq(target.getModifierIds(), [EXTRA_SPICY] as Array[String])


# --- upgradeSpicy ---------------------------------------------------------------------------------------------

func test_upgrades_a_spicy_neighbour() -> void:
	var target := _spicy()
	var events: Array[Event] = _res.upgradeSpicy(_me, arr([_me, target]))
	assert_eq(types_of(events), [Event.Type.SYNERGY_EFFECT, Event.Type.DEFERRED, Event.Type.CARD_TEXT_SHAKE,
		Event.Type.SHAKE, Event.Type.PAUSE])
	var syn := one(events, Event.Type.SYNERGY_EFFECT)
	assert_eq(syn.args["from_ids"], [_me.instanceId])
	assert_eq(syn.args["to_id"], target.instanceId)
	assert_eq(one(events, Event.Type.SHAKE).args["card_id"], _me.instanceId)
	assert_true(target.hasModifierId(EXTRA_SPICY), "the clone is upgraded at once")
	assert_false(target.hasModifierId(SPICY))


func test_the_real_ingredient_is_upgraded_when_played() -> void:
	var real := _spicy()
	var c := clone(real)
	var events: Array[Event] = _res.upgradeSpicy(_me, arr([c, _me]))
	assert_true(real.hasModifierId(SPICY), "not before playback")
	play_deferred(events)
	assert_true(real.hasModifierId(EXTRA_SPICY))
	assert_false(real.hasModifierId(SPICY))


func test_both_spicy_neighbours_are_upgraded() -> void:
	var left := _spicy()
	var right := _spicy()
	var events: Array[Event] = _res.upgradeSpicy(_me, arr([left, _me, right]))
	assert_eq(of_type(events, Event.Type.SYNERGY_EFFECT).size(), 2)
	assert_eq(of_type(events, Event.Type.SHAKE).size(), 1, "one shake of the Habanero in total")
	assert_true(left.hasModifierId(EXTRA_SPICY))
	assert_true(right.hasModifierId(EXTRA_SPICY))


func test_ignores_non_spicy_and_far_ingredients() -> void:
	var far := _spicy()
	var events: Array[Event] = _res.upgradeSpicy(_me, arr([far, ing(), _me, ing([], [EXTRA_SPICY]), ing(["MEXICAN"])]))
	assert_eq(events.size(), 0, "no Spicy neighbour: no events at all")
	assert_true(far.hasModifierId(SPICY), "two places away: untouched")


func test_alone_does_nothing() -> void:
	assert_eq(_res.upgradeSpicy(_me, arr([_me])).size(), 0)
