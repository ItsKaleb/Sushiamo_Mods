extends TacoUnit
## Unit tests for scripts/ingredients/jalapeno_res.gd: state, description, the after-scoring Spicy spread (spreadSpicy)
## and _canReceiveSpicy, called directly.

const JalapenoRes := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/ingredients/jalapeno_res.gd")
const SPICY := "SPICY"
const EXTRA_SPICY := "MODIFIER_EXTRA_SPICY"

var _res: JalapenoRes
var _me: Ingredient


func before_each() -> void:
	super()
	JalapenoRes.test_denominator_override = 1   # every roll succeeds unless a test turns it off
	_res = JalapenoRes.new()
	_res.description = "{USES_LEFT} left"
	_me = ing_of(_res, ["VEGETARIAN", "TOPPING", "MEXICAN"])


func after_each() -> void:
	JalapenoRes.test_denominator_override = 0
	super()


## Ids the spread targets (synergy lines from the Jalapeno), in order.
func _targets(events: Array) -> Array:
	var out: Array = []
	for e: Event in of_type(events, Event.Type.SYNERGY_EFFECT): out.append(e.args["to_id"])
	return out


func test_state_and_description() -> void:
	assert_eq(_res.getDescription(_me), "3 left")
	_me.state[JalapenoRes.STATE_USES] = 2
	assert_eq(_res.getDescription(_me), "1 left")
	_me.state[JalapenoRes.STATE_USES] = 5
	assert_eq(_res.getDescription(_me), "0 left")


func test_after_scoring_ticks_a_use() -> void:
	var c := clone(_me)
	_res.executeIngredientAfterScoring(c, arr([c]))
	assert_eq(c.state[JalapenoRes.STATE_USES], 1)


func test_after_scoring_spreads_then_ticks_a_use() -> void:
	var target := ing()
	var c := clone(_me)
	var events: Array[Event] = _res.executeIngredientAfterScoring(c, arr([c, target]))
	assert_true(target.hasModifierId(SPICY), "the spread runs after scoring")
	assert_eq(types_of(events), [Event.Type.SHAKE, Event.Type.DICE_ROLL_CHECK, Event.Type.SYNERGY_EFFECT,
		Event.Type.DEFERRED, Event.Type.CARD_TEXT_SHAKE, Event.Type.PAUSE, Event.Type.DEFERRED], "spread first, then the use")
	assert_eq(c.state[JalapenoRes.STATE_USES], 1)


func test_the_last_use_still_spreads_and_its_text_comes_after_the_spread() -> void:
	var target := ing()
	var c := clone(_me)
	c.state[JalapenoRes.STATE_USES] = JalapenoRes.MAX_USES - 1
	var events: Array[Event] = _res.executeIngredientAfterScoring(c, arr([c, target]))
	assert_eq(_targets(events), [target.instanceId])
	var spread_at := events.find(one(events, Event.Type.SYNERGY_EFFECT))
	var last := events[events.size() - 1]
	assert_eq(last.type, Event.Type.CARD_TEXT_SHAKE, "the last-use text (destroy, or pantry too small) closes the events")
	assert_eq(last.args["card_id"], c.instanceId)
	assert_lt(spread_at, events.size() - 1, "the spread comes before it")


# --- _canReceiveSpicy ----------------------------------------------------------------------------------------------

func test_can_receive_spicy() -> void:
	assert_true(JalapenoRes._canReceiveSpicy(ing()), "unmodified")
	assert_false(JalapenoRes._canReceiveSpicy(ing([], [SPICY])), "already Spicy")
	assert_false(JalapenoRes._canReceiveSpicy(ing([], [EXTRA_SPICY])), "already Extra Spicy")
	assert_false(RunData.isMultiModifierEnabled(), "premise: one modifier per ingredient in this run")
	assert_false(JalapenoRes._canReceiveSpicy(ing([], ["SALTY"])), "another modifier blocks it without multi-modifier")


# --- spreadSpicy ---------------------------------------------------------------------------------------------

func test_spreads_to_both_neighbours() -> void:
	var left := ing()
	var right := ing()
	var all := arr([left, _me, right])
	var events: Array[Event] = _res.spreadSpicy(_me, all)
	assert_eq(_targets(events), [left.instanceId, right.instanceId])
	assert_true(left.hasModifierId(SPICY), "the clone gets Spicy at once (EzChangeItem)")
	assert_true(right.hasModifierId(SPICY))
	assert_eq(events[0].type, Event.Type.SHAKE, "starts with a shake of the Jalapeno")
	assert_eq(events[0].args["card_id"], _me.instanceId)
	assert_eq(events[events.size() - 1].type, Event.Type.PAUSE, "ends with a pause")


func test_event_sequence_per_target() -> void:
	var target := ing()
	var events: Array[Event] = _res.spreadSpicy(_me, arr([_me, target]))
	assert_eq(types_of(events), [Event.Type.SHAKE, Event.Type.DICE_ROLL_CHECK, Event.Type.SYNERGY_EFFECT,
		Event.Type.DEFERRED, Event.Type.CARD_TEXT_SHAKE, Event.Type.PAUSE])
	var dice := one(events, Event.Type.DICE_ROLL_CHECK)
	assert_eq(dice.args["card_id"], _me.instanceId, "dice on the Jalapeno")
	assert_eq(one(events, Event.Type.CARD_TEXT_SHAKE).args["card_id"], target.instanceId, "text on the target")


func test_the_real_ingredient_gets_spicy_when_played() -> void:
	var real := ing()
	var c := clone(real)
	var events: Array[Event] = _res.spreadSpicy(_me, arr([_me, c]))
	assert_false(real.hasModifierId(SPICY), "not before playback")
	play_deferred(events)
	assert_true(real.hasModifierId(SPICY))


func test_only_direct_neighbours() -> void:
	var far := ing()
	var near := ing()
	var events: Array[Event] = _res.spreadSpicy(_me, arr([far, near, _me]))
	assert_eq(_targets(events), [near.instanceId])
	assert_false(far.hasModifierId(SPICY))


func test_no_eligible_neighbour_returns_nothing() -> void:
	assert_eq(_res.spreadSpicy(_me, arr([_me])).size(), 0, "alone")
	var events: Array[Event] = _res.spreadSpicy(_me, arr([ing([], [SPICY]), _me, ing([], [EXTRA_SPICY])]))
	assert_eq(events.size(), 0, "no shake, no dice when nobody can receive it")


func test_skips_ineligible_neighbours_but_rolls_for_the_others() -> void:
	var spicy := ing([], [SPICY])
	var plain := ing()
	var events: Array[Event] = _res.spreadSpicy(_me, arr([spicy, _me, plain]))
	assert_eq(of_type(events, Event.Type.DICE_ROLL_CHECK).size(), 1, "one roll, for the plain neighbour")
	assert_eq(_targets(events), [plain.instanceId])


func test_real_rolls_use_one_in_two_and_match_the_dice() -> void:
	JalapenoRes.test_denominator_override = 0
	var successes := 0
	for i in 40:
		TacoFixtures.reseed("JAL%d" % i)
		var target := ing()
		var events: Array[Event] = _res.spreadSpicy(_me, arr([_me, target]))
		var dice := one(events, Event.Type.DICE_ROLL_CHECK)
		assert_eq(dice.args["denominator"], 2)
		var success: bool = dice.args["success"]
		assert_eq(target.hasModifierId(SPICY), success, "Spicy only on a successful roll")
		assert_eq(_targets(events).size(), 1 if success else 0)
		if success: successes += 1
	assert_between(successes, 5, 35, "about half of 40 rolls succeed")
