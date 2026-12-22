extends TacoUnit
## Unit tests for scripts/ingredients/refried_beans_res.gd: executeOnOtherIngredient (the roll and the replayed
## scoring pass), _withoutFlavourMultipliers, _toolClones and _toppingCount called directly.

const RefriedBeansRes := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/ingredients/refried_beans_res.gd")

## A topping res with a mix of effects: +5 flavour, x3 flavour (with a synergy line to the bubble) and +4 hype.
class EffectRes extends IngredientRes:
	func executeOnIngredient(me: Ingredient, _all: Array[Ingredient]) -> Array[Event]:
		var events: Array[Event] = []
		events.append_array(EzCardEvent.addIngFlavour(5).to(me).becauseOf(me).build())
		events.append_array(EzCardEvent.multIngFlavour(3).to(me).becauseOf(me).build())
		events.append_array(EzCardEvent.addGlobalHype(4).to(me).build())
		return events


## An ingredient that gives every other ingredient +7 flavour and x2 flavour (an outbound effect, like Pinto Beans/Brisket).
class OutboundRes extends IngredientRes:
	func executeOnOtherIngredient(me: Ingredient, target: Ingredient, _all: Array[Ingredient]) -> Array[Event]:
		var events: Array[Event] = []
		events.append_array(EzCardEvent.addIngFlavour(7).to(target).becauseOf(me).build())
		events.append_array(EzCardEvent.multIngFlavour(2).to(target).becauseOf(me).build())
		return events


## A modifier that adds +2 global hype to its ingredient.
class HypeModifier extends Modifier:
	func executeOnIngredient(ingredient: Ingredient, _hand: Array[Ingredient]) -> Array[Event]:
		return EzCardEvent.addGlobalHype(2).to(ingredient).build()


## A tool with a +6 hype effect on every scored ingredient, a +1 hype reaction to a retrigger, and a record of the
## tool instances it was asked on.
class ReactingToolRes extends ToolRes:
	var asked_on: Array = []

	func executeOnIngredientScoring(me: Tool, ingredient: Ingredient, _all: Array[Ingredient]) -> Array[Event]:
		asked_on.append(me)
		return EzCardEvent.addGlobalHype(6).to(me).becauseOf(ingredient).build()

	func executeOnIngredientRetriggered(me: Tool, retriggered: Ingredient) -> Array[Event]:
		return EzCardEvent.addGlobalHype(1).to(me).becauseOf(retriggered).build()


var _res: RefriedBeansRes
var _me: Ingredient


func before_each() -> void:
	super()
	_res = RefriedBeansRes.new()
	_me = ing_of(_res, ["BASE", "MEXICAN"])


func _topping(res: IngredientRes = null) -> Ingredient:
	return ing_of(res if res != null else IngredientRes.new(), ["TOPPING"])


func _ask(target: Ingredient, all: Array = []) -> Array[Event]:
	return _res.executeOnOtherIngredient(_me, target, arr(all if not all.is_empty() else [_me, target]))


## A seed whose first 1 in 2 roll of the ingredient-modifier bucket has the outcome `want`.
func _seed_for(want: bool) -> String:
	for i in 100:
		var seed_name := "RFB%d" % i
		TacoFixtures.reseed(seed_name)
		if SushiRand.chance(RandBucket.Type.INGREDIENT_MODIFIER_EFFECT, 0.5) == want:
			return seed_name
	fail_test("no seed with outcome %s" % want)
	return ""


## Asks with the roll forced to `want`.
func _ask_forced(want: bool, target: Ingredient, all: Array = []) -> Array[Event]:
	TacoFixtures.reseed(_seed_for(want))
	return _ask(target, all)


# --- the "nothing" cases (no roll, no events, no marker) -----------------------------------------------------------

func test_nothing_for_a_non_topping() -> void:
	var base := ing(["BASE"])
	assert_eq(_ask(base).size(), 0, "no dice for a non-topping")
	assert_eq(base.state.size(), 0, "no marker")


func test_nothing_for_itself_even_as_a_topping() -> void:
	_me.additionalTypes.append("TOPPING")
	assert_eq(_res.executeOnOtherIngredient(_me, _me, arr([_me])).size(), 0)
	assert_eq(_me.state.size(), 0)


# --- the roll ------------------------------------------------------------------------------------------------------

func test_a_failed_roll_is_a_shake_and_a_dice_on_the_beans() -> void:
	var topping := _topping()
	var events := _ask_forced(false, topping)
	assert_eq(types_of(events), [Event.Type.SHAKE, Event.Type.DICE_ROLL_CHECK])
	assert_eq(events[0].args["card_id"], _me.instanceId, "the beans shake")
	assert_eq(events[1].args["card_id"], _me.instanceId, "dice on the beans")
	assert_eq(events[1].args["denominator"], 2)
	assert_false(events[1].args["success"])


func test_rolls_follow_the_seeded_rng() -> void:
	var yes := 0
	for i in 40:
		TacoFixtures.reseed("BEANS%d" % i)
		var expected := SushiRand.chance(RandBucket.Type.INGREDIENT_MODIFIER_EFFECT, 0.5)
		TacoFixtures.reseed("BEANS%d" % i)
		var events := _ask(_topping())
		assert_eq(one(events, Event.Type.DICE_ROLL_CHECK).args["success"], expected, "seed BEANS%d" % i)
		assert_eq(of_type(events, Event.Type.POP).size(), 1 if expected else 0, "a pop (the retrigger) exactly on a success")
		if expected: yes += 1
	assert_between(yes, 5, 35, "about half")


func test_fast_dice_above_three_toppings() -> void:
	var toppings: Array = [_topping(), _topping(), _topping()]
	var events := _ask(toppings[0], [_me] + toppings)
	assert_eq(events[1].type, Event.Type.DICE_ROLL_CHECK, "3 toppings: normal dice")
	toppings.append(_topping())
	events = _ask(toppings[1], [_me] + toppings)
	assert_eq(events[1].type, Event.Type.DICE_ROLL_CHECK_FAST, "4 toppings: fast dice")


# --- one roll per topping per make ---------------------------------------------------------------------------------

func test_a_topping_is_only_rolled_for_once() -> void:
	var topping := _topping()
	assert_gt(_ask_forced(true, topping).size(), 0)
	assert_true(topping.state.get(RefriedBeansRes.STATE_ROLLED_PREFIX + str(_me.instanceId), false), "marker on the topping")
	for want: bool in [true, false, true]:
		assert_eq(_ask_forced(want, topping).size(), 0, "later passes and retriggers of the beans roll nothing")


func test_a_failed_roll_also_uses_up_the_topping() -> void:
	var topping := _topping()
	assert_gt(_ask_forced(false, topping).size(), 0)
	assert_eq(_ask_forced(true, topping).size(), 0, "no second chance in the same make")


func test_each_beans_rolls_for_its_own() -> void:
	var other := ing_of(RefriedBeansRes.new(), ["BASE"])
	var topping := _topping()
	assert_gt(_res.executeOnOtherIngredient(_me, topping, arr([_me, other, topping])).size(), 0)
	assert_gt(other.data.executeOnOtherIngredient(other, topping, arr([_me, other, topping])).size(), 0, "the second beans still rolls")


func test_the_marker_is_only_on_the_scoring_clone() -> void:
	var real := _topping()
	var c := clone(real)
	_ask(c)
	assert_eq(real.state.size(), 0, "the real topping is untouched")
	assert_eq(clone(real).state.size(), 0, "so the next make starts fresh")


# --- the replayed pass ---------------------------------------------------------------------------------------------

func test_a_success_retriggers_with_the_vanilla_text_and_pop() -> void:
	var topping := _topping()
	var events := _ask_forced(true, topping)
	assert_eq(types_of(events).slice(0, 5), [Event.Type.SHAKE, Event.Type.DICE_ROLL_CHECK, Event.Type.CARD_TEXT_SHAKE,
		Event.Type.POP, Event.Type.PAUSE])
	assert_true(events[1].args["success"])
	assert_eq(events[2].args["card_id"], _me.instanceId, "'Retrigger!' on the beans")
	assert_eq(events[2].args["text"], Tr.tra(T.COMMON_RETRIGGER))
	assert_eq(events[3].args["card_id"], topping.instanceId, "the topping pops")
	assert_eq(events[events.size() - 1].type, Event.Type.PAUSE)


func test_the_replay_adds_the_base_flavour_again_to_the_same_bubble() -> void:
	var res := IngredientRes.new()
	res.baseFlavour = 12
	var topping := _topping(res)
	topping.bonusScore = 3
	var events := _ask_forced(true, topping)
	assert_eq(of_type(events, Event.Type.SHOW_SCORE_BUBBLE).size(), 0, "no second bubble")
	assert_eq(of_type(events, Event.Type.SHIFT_BUBBLES).size(), 0, "the first bubble stays")
	var add := one(events, Event.Type.ADD_ING_FLAVOUR)
	assert_eq(add.args["card_id"], topping.instanceId)
	assert_eq(add.args["amount"], 15.0, "base flavour plus its bonus")
	var syn := one(events, Event.Type.SYNERGY_EFFECT)
	assert_eq(syn.args["from_ids"], [_me.instanceId], "the line comes from the beans")
	assert_eq(syn.args["to_id"], topping.instanceId)


func test_the_replay_repeats_additive_effects_and_leaves_out_flavour_multipliers() -> void:
	var topping := _topping(EffectRes.new())
	var events := _ask_forced(true, topping)
	var adds := of_type(events, Event.Type.ADD_ING_FLAVOUR)
	assert_eq(adds.map(func(e: Event) -> float: return e.args["amount"]), [0.0, 5.0], "base flavour (0 here), then its +5")
	assert_eq(of_type(events, Event.Type.MULT_ING_FLAVOUR).size(), 0, "the x3 stays with the original pass")
	assert_eq(of_type(events, Event.Type.ADD_HYPE).size(), 1)
	assert_eq(of_type(events, Event.Type.ADD_HYPE)[0].args["amount"], 4.0)
	# The synergy line of the dropped multiplier goes with it: the beans' own line and the +5's line remain.
	assert_eq(of_type(events, Event.Type.SYNERGY_EFFECT).size(), 2)


func test_the_replay_repeats_modifier_effects() -> void:
	var topping := _topping()
	var mod := HypeModifier.new()
	mod.id = "HYPE_MOD"
	topping.modifiers.append(mod)
	var events := _ask_forced(true, topping)
	assert_eq(of_type(events, Event.Type.ADD_HYPE).map(func(e: Event) -> float: return e.args["amount"]), [2.0])


func test_the_replay_repeats_what_other_ingredients_do_to_the_topping_but_not_other_beans() -> void:
	var topping := _topping()
	var giver := ing_of(OutboundRes.new())
	var off := ing_of(OutboundRes.new())
	off.isDisabled = true
	var other_beans := ing_of(RefriedBeansRes.new(), ["BASE"])
	var events := _ask_forced(true, topping, [_me, giver, off, other_beans, topping])
	assert_eq(of_type(events, Event.Type.ADD_ING_FLAVOUR).map(func(e: Event) -> float: return e.args["amount"]), [0.0, 7.0],
		"base flavour, then the giver's +7 (not the disabled one's)")
	assert_eq(of_type(events, Event.Type.MULT_ING_FLAVOUR).size(), 0, "its x2 stays with the original pass")
	assert_eq(of_type(events, Event.Type.DICE_ROLL_CHECK).size(), 1, "the other beans did not roll inside the replay")
	assert_false(topping.state.has(RefriedBeansRes.STATE_ROLLED_PREFIX + str(other_beans.instanceId)), "nor mark the topping")


func test_the_replay_repeats_tool_effects_on_clones_of_the_tools() -> void:
	var tool_res := ReactingToolRes.new()
	var real_tool := tool_of(tool_res)
	RunData.getData()._tools.assign([real_tool])
	var events := _ask_forced(true, _topping())
	assert_eq(of_type(events, Event.Type.ADD_HYPE).map(func(e: Event) -> float: return e.args["amount"]), [1.0, 6.0],
		"the tool's retrigger reaction first, then its effect on the topping")
	assert_eq(tool_res.asked_on.size(), 1)
	var asked: Tool = tool_res.asked_on[0]
	assert_ne(asked, real_tool, "asked on a clone")
	assert_eq(asked.realItem, real_tool)
	assert_eq(asked.instanceId, real_tool.instanceId)


func test_a_disabled_tool_adds_nothing_to_the_replay() -> void:
	var real_tool := tool_of(ReactingToolRes.new())
	real_tool.isDisabled = true
	RunData.getData()._tools.assign([real_tool])
	var events := _ask_forced(true, _topping())
	assert_eq(of_type(events, Event.Type.ADD_HYPE).size(), 0)


func test_a_failed_roll_replays_nothing() -> void:
	RunData.getData()._tools.assign([tool_of(ReactingToolRes.new())])
	var events := _ask_forced(false, _topping(EffectRes.new()))
	assert_eq(types_of(events), [Event.Type.SHAKE, Event.Type.DICE_ROLL_CHECK])


# --- _withoutFlavourMultipliers ------------------------------------------------------------------------------------

func test_without_flavour_multipliers_drops_multiply_set_and_their_synergy_line() -> void:
	var t := ing()
	var events: Array[Event] = []
	events.append_array(EzCardEvent.multIngFlavour(2).to(t).becauseOf(_me).build())
	events.append_array(EzCardEvent.overrideIngFlavour(9).to(t).becauseOf(_me).build())
	events.append_array(EzCardEvent.addIngFlavour(4).to(t).becauseOf(_me).build())
	events.append_array(EzCardEvent.multGlobalHype(2).to(t).becauseOf(_me).build())
	var kept := RefriedBeansRes._withoutFlavourMultipliers(events)
	assert_eq(types_of(kept), [Event.Type.SYNERGY_EFFECT, Event.Type.ADD_ING_FLAVOUR, Event.Type.SYNERGY_EFFECT, Event.Type.MULT_HYPE])


func test_without_flavour_multipliers_keeps_a_multiplier_without_a_line_out_and_other_lines() -> void:
	var t := ing()
	var events: Array[Event] = [Event.shake(t.instanceId)]
	events.append_array(EzCardEvent.multIngFlavour(2).to(t).build())
	events.append_array(EzCardEvent.addGlobalHype(1).to(t).becauseOf(_me).build())
	assert_eq(types_of(RefriedBeansRes._withoutFlavourMultipliers(events)), [Event.Type.SHAKE, Event.Type.SYNERGY_EFFECT, Event.Type.ADD_HYPE])


# --- _toolClones ---------------------------------------------------------------------------------------------------

func test_tool_clones_are_independent_copies_made_like_the_calculator_does() -> void:
	var real_tool := tool_of(ReactingToolRes.new())
	real_tool.state["n"] = 1
	RunData.getData()._tools.assign([real_tool])
	var clones := RefriedBeansRes._toolClones()
	assert_eq(clones.size(), 1)
	assert_ne(clones[0], real_tool)
	assert_eq(clones[0].realItem, real_tool)
	assert_eq(clones[0].instanceId, real_tool.instanceId)
	clones[0].state["n"] = 2
	assert_eq(real_tool.state["n"], 1, "state is copied, not shared")


func test_no_tools_no_clones() -> void:
	assert_eq(RefriedBeansRes._toolClones().size(), 0)


# --- _toppingCount -------------------------------------------------------------------------------------------------

func test_topping_count_skips_disabled_and_non_toppings() -> void:
	var disabled := ing(["TOPPING"])
	disabled.isDisabled = true
	var all := arr([_me, ing(["TOPPING"]), ing(["TOPPING", "MEXICAN"]), disabled, ing(["BASE"])])
	assert_eq(_res._toppingCount(all), 2)
	assert_eq(_res._toppingCount(arr([])), 0)
