extends TacoTest
## Refried Beans, 1 in 2 chance to retrigger each Topping: exactly one roll per topping per make, whatever
## retriggers the beans themselves (Salty, Seasoned, tools). The retrigger is emulated from executeOnOtherIngredient
## (scripts/ingredients/refried_beans_res.gd): the replayed pass goes into the topping's single bubble.

const ID := "INGREDIENT_REFRIED_BEANS"
const SOUR_CREAM := "TOOL_SOUR_CREAM"
const SOMBRERO := "TOOL_SOMBRERO"
const DICE_TYPES: Array[int] = [Event.Type.DICE_ROLL_CHECK, Event.Type.DICE_ROLL_CHECK_FAST]


func _beans(opts: Dictionary = {}) -> Ingredient:
	return TacoFixtures.ingredient(ID, opts)


func _roe(opts: Dictionary = {}) -> Ingredient:
	return TacoFixtures.ingredient("ROE", opts)


func _dice(score: TacoScore, source: Ingredient) -> Array[Event]:
	var out: Array[Event] = []
	for t in DICE_TYPES:
		out.append_array(score.events_for(t, source))
	return out


## Successful rolls of the beans' own dice (only valid when nothing else rolls dice on the beans' card).
func _successes(score: TacoScore, source: Ingredient) -> int:
	var n: int = 0
	for d in _dice(score, source):
		if d.args["success"]: n += 1
	return n


## Rolls of the beans: they shake once before every roll (a Salty beans also gets Salty dice on its card, so count shakes).
func _rolls(score: TacoScore, beans: Ingredient) -> int:
	return score.events_for(Event.Type.SHAKE, beans).size()


## Scoring passes of `ing` (its bubble is shown once per pass).
func _passes(score: TacoScore, ing: Ingredient) -> int:
	return score.count(Event.Type.SHOW_SCORE_BUBBLE, NAN, ing)


## The final bubble value of `ing` when `ings` (without any Refried Beans) are made in a fresh run.
func _baseline(ings_ids: Array, which: int) -> float:
	TacoFixtures.start_run("BASELINE")
	var made: Array = []
	for id: String in ings_ids:
		made.append(TacoFixtures.ingredient(id))
	return TacoFixtures.score(made).bubble_value(made[which])


# ---- registration ----------------------------------------------------------------------------------------------


func test_description_is_translated() -> void:
	var res: IngredientRes = GetIngredients.getById(ID)
	var text := tr(res.description)
	assert_ne(text, res.description, "raw key leaked")
	assert_string_contains(text, "1 in 2")
	assert_string_contains(text, "Topping")
	assert_false(text.contains("Rolls again"), "no extra-roll text")
	assert_eq(tr(res.name), "Refried Beans")
	assert_eq(res.getDescription(_beans()), text)


# ---- behaviour -------------------------------------------------------------------------------------------------

func test_each_topping_rolls_once_with_a_dice_event_and_retrigger_matches_the_roll() -> void:
	# Several seeds so both outcomes are covered; in every make each topping has exactly one dice event whose
	# result equals whether the topping was retriggered.
	var saw_success := false
	var saw_failure := false
	for s in 12:
		TacoFixtures.start_run("DICE%d" % s)
		var beans := _beans()
		var a := _roe()
		var b := TacoFixtures.ingredient("AVOCADO")
		var score := TacoFixtures.score([beans, a, b])
		var dice := _dice(score, beans)
		assert_eq(dice.size(), 2, "one dice event per topping: " + score.dump())
		var successes: int = 0
		for d in dice:
			assert_eq(d.args["denominator"], 2)
			if d.args["success"]: successes += 1
		var retriggered: int = score.retriggers(null, beans).size()
		assert_eq(retriggered, successes, "retriggers == successful rolls (seed %d): %s" % [s, score.dump()])
		assert_lte(score.retriggers(a, beans).size(), 1)
		assert_lte(score.retriggers(b, beans).size(), 1)
		assert_eq(_passes(score, a), 1, "the replay goes into the one bubble, no second pass")
		saw_success = saw_success or successes > 0
		saw_failure = saw_failure or successes < 2
	assert_true(saw_success and saw_failure, "both outcomes seen over the seeds")


func test_retrigger_text_and_pop_are_the_vanilla_ones_and_the_beans_position_does_not_matter() -> void:
	for beans_first: bool in [true, false]:
		var found := false
		for s in 40:
			TacoFixtures.start_run("TEXT%d" % s)
			var beans := _beans()
			var roe := _roe()
			var score := TacoFixtures.score([beans, roe] if beans_first else [roe, beans])
			var rt := score.retriggers(roe, beans)
			if rt.is_empty():
				continue
			found = true
			assert_eq(rt.size(), 1, "retriggered exactly once")
			assert_eq(rt[0]["source"], beans.instanceId, "'Retrigger!' appears on the beans")
			break
		assert_true(found, "some seed retriggers (beans first: %s)" % beans_first)


func test_a_retrigger_repeats_the_toppings_effects() -> void:
	# Spicy gives +3 hype on every pass: once, plus once more when the beans retrigger the roe.
	var seen := {}
	for s in 30:
		TacoFixtures.start_run("SPICY%d" % s)
		var beans := _beans()
		var roe := _roe({"modifier": "SPICY"})
		var score := TacoFixtures.score([beans, roe])
		var retriggered := score.retriggers(roe, beans).size()
		assert_effect_count(score, 1 + retriggered, Event.Type.ADD_HYPE, 3, roe)
		seen[retriggered] = true
	assert_eq(seen.size(), 2, "both outcomes seen")


func test_a_retrigger_doubles_the_toppings_flavour_in_its_one_bubble() -> void:
	var base := _baseline(["ROE"], 0)
	assert_gt(base, 0.0, "premise")
	var seen := {}
	for s in 30:
		TacoFixtures.start_run("FLAV%d" % s)
		var beans := _beans()
		var roe := _roe()
		var score := TacoFixtures.score([beans, roe])
		var retriggered := score.retriggers(roe, beans).size()
		assert_eq(score.bubble_value(roe), base * (1 + retriggered), "seed %d: %s" % [s, score.dump()])
		assert_eq(score.bubble_values(roe).size(), 1, "a single bubble")
		seen[retriggered] = true
	assert_eq(seen.size(), 2, "both outcomes seen")


## Other ingredients' additive effects on the topping repeat (Pinto Beans: +25 per Topping), and multipliers
## (Brisket x2.5 to Meat) apply once to the combined bubble: the same totals as two real passes.
func test_other_ingredients_effects_on_the_topping_match_a_real_retrigger() -> void:
	var pinto_base := _baseline(["INGREDIENT_PINTO_BEANS", "ROE"], 1)
	var mince_base := _baseline(["INGREDIENT_BRISKET", "INGREDIENT_MINCE"], 1)
	var checked := {"pinto": false, "mince": false}
	for s in 40:
		TacoFixtures.start_run("OUT%d" % s)
		var beans := _beans()
		var pinto := TacoFixtures.ingredient("INGREDIENT_PINTO_BEANS")
		var roe := _roe()
		var score := TacoFixtures.score([beans, pinto, roe])
		var n := score.retriggers(roe, beans).size()
		assert_eq(score.bubble_value(roe), pinto_base * (1 + n), "pinto seed %d: %s" % [s, score.dump()])
		if n == 1: checked["pinto"] = true

		TacoFixtures.start_run("OUT%d" % s)
		var beans2 := _beans()
		var brisket := TacoFixtures.ingredient("INGREDIENT_BRISKET")
		var mince := TacoFixtures.ingredient("INGREDIENT_MINCE")
		var score2 := TacoFixtures.score([beans2, brisket, mince])
		var n2 := score2.retriggers(mince, beans2).size()
		assert_eq(score2.bubble_value(mince), mince_base * (1 + n2), "mince seed %d: %s" % [s, score2.dump()])
		if n2 == 1: checked["mince"] = true
	assert_true(checked["pinto"] and checked["mince"], "both retrigger cases seen: %s" % [checked])


func test_tools_react_to_the_retrigger_like_to_a_real_one() -> void:
	# Sombrero: +3 hype per Mexican ingredient scored, "also on each retrigger of one".
	var seen := {}
	for s in 30:
		TacoFixtures.start_run("SOMB%d" % s)
		var beans := _beans()
		var tomatillo := TacoFixtures.ingredient("INGREDIENT_TOMATILLO")
		var sombrero := TacoFixtures.tool(SOMBRERO)
		var score := TacoFixtures.score([beans, tomatillo], [sombrero])
		var retriggered := score.retriggers(tomatillo, beans).size()
		assert_effect_count(score, 2 + retriggered, Event.Type.ADD_HYPE, 3, sombrero)
		seen[retriggered] = true
	assert_eq(seen.size(), 2, "both outcomes seen")


func test_the_rolls_and_the_retrigger_come_after_the_toppings_bubble_and_before_the_tally() -> void:
	var found := false
	for s in 40:
		TacoFixtures.start_run("ORDER%d" % s)
		var beans := _beans()
		var roe := _roe()
		var score := TacoFixtures.score([beans, roe])
		var rt := score.retriggers(roe, beans)
		if rt.is_empty():
			continue
		found = true
		var bubble := score.first_index(Event.Type.SHOW_SCORE_BUBBLE, NAN, roe)
		var tally := -1
		for i in score.events.size():
			if score.events[i].type == Event.Type.TALLY_SCORE_BUBBLE and score.events[i].args["card_id"] == roe.instanceId:
				tally = i
				break
		assert_gt(tally, 0, "premise: the topping's bubble is tallied")
		var dice_idx := score.events.find(_dice(score, beans)[0])
		assert_lt(bubble, dice_idx, "after the topping's bubble is shown")
		assert_lt(dice_idx, rt[0]["index"], "dice, then 'Retrigger!'")
		assert_lt(rt[0]["index"], tally, "before the tally")
		break
	assert_true(found, "some seed retriggers")


func test_taiko_retriggering_the_beans_adds_no_rolls() -> void:
	# Taiko retriggers every ingredient once, the beans included; the toppings still get one roll each.
	for s in 15:
		TacoFixtures.start_run("TAIKO%d" % s)
		var beans := _beans()
		var a := _roe()
		var b := TacoFixtures.ingredient("AVOCADO")
		var taiko := TacoFixtures.tool("TAIKO")
		var score := TacoFixtures.score([beans, a, b], [taiko])
		assert_eq(score.retriggers(beans, taiko).size(), 1, "Taiko retriggers the beans once: " + score.dump())
		assert_eq(_dice(score, beans).size(), 2, "one roll per topping, seed %d: %s" % [s, score.dump()])
		assert_lte(score.retriggers(a, beans).size(), 1)
		assert_lte(score.retriggers(b, beans).size(), 1)
		assert_eq(score.retriggers(a, taiko).size(), 1)
		assert_eq(_passes(score, a), 2, "Taiko's real retrigger is a second pass; the beans' replay is not: " + score.dump())
		assert_eq(_successes(score, beans), score.retriggers(a, beans).size() + score.retriggers(b, beans).size(), "each success is one retrigger: " + score.dump())


func test_beans_rolls_are_not_added_by_retriggers_of_the_topping() -> void:
	# A topping retriggered by something else is not rolled for again.
	for s in 10:
		TacoFixtures.start_run("TOPRT%d" % s)
		var beans := _beans()
		var roe := TacoFixtures.ingredient("ROE", {"modifier": "SEASONED"})   # Seasoned roe: retriggered once itself
		var score := TacoFixtures.score([beans, roe])
		assert_eq(_dice(score, beans).size(), 1, "one roll per topping: " + score.dump())
		assert_eq(_passes(score, roe), 2, "the Seasoned retrigger is the only second pass")


func test_no_infinite_loop_with_vanilla_retrigger_sources() -> void:
	# Rice Cooker (retriggers Bases once, so also the beans) and Taiko (everything once) together with a Spicy topping.
	for s in 10:
		TacoFixtures.start_run("LOOP%d" % s)
		var beans := _beans()
		var rice := TacoFixtures.ingredient("RICE")
		var roe := TacoFixtures.ingredient("ROE", {"modifier": "SPICY"})
		var score := TacoFixtures.score([beans, rice, roe], [TacoFixtures.tool("RICE_COOKER"), TacoFixtures.tool("TAIKO")])
		assert_gt(score.events.size(), 20, "scoring finished")
		assert_eq(_dice(score, beans).size(), 1, "one roll for the single topping, whatever retriggers the beans: " + score.dump())
		assert_lte(score.retriggers(roe, beans).size(), 1)
		assert_eq(_passes(score, roe), 2, "roe: its own pass + Taiko's retrigger: " + score.dump())
		assert_lte(_passes(score, beans), 3, score.dump())


func test_disabled_beans_do_not_roll() -> void:
	var beans := TacoFixtures.ingredient(ID, {"disabled": true})
	var score := TacoFixtures.score([beans, _roe()])
	assert_eq(score.retriggers().size(), 0)
	assert_eq(_dice(score, beans).size(), 0)


func test_without_beans_toppings_are_not_retriggered() -> void:
	var score := TacoFixtures.score([_roe(), TacoFixtures.ingredient("AVOCADO")])
	assert_eq(score.retriggers().size(), 0)


# ---- The beans' own retriggers do not add rolls (Salty, Seasoned, tools) ---------------------------------------

func test_seasoned_beans_still_roll_once_per_topping() -> void:
	for s in 20:
		TacoFixtures.start_run("SEAS%d" % s)
		var beans := _beans({"modifier": "SEASONED"})
		var a := _roe()
		var b := TacoFixtures.ingredient("AVOCADO")
		var score := TacoFixtures.score([beans, a, b])
		assert_eq(_rolls(score, beans), 2, "one roll for each of the 2 toppings: " + score.dump())
		assert_eq(score.retriggers(beans).size(), 1, "Seasoned still retriggers the beans themselves")
		assert_lte(score.retriggers(a, beans).size(), 1)
		assert_lte(score.retriggers(b, beans).size(), 1)


func test_salty_beans_still_roll_once_per_topping() -> void:
	for s in 30:
		TacoFixtures.start_run("SALTY%d" % s)
		var beans := _beans({"modifier": "SALTY"})
		var a := _roe()
		var b := TacoFixtures.ingredient("AVOCADO")
		var score := TacoFixtures.score([a, b, beans])
		assert_eq(_rolls(score, beans), 2, "one roll for each of the 2 toppings: " + score.dump())
		assert_lte(score.retriggers(a, beans).size(), 1)
		assert_lte(score.retriggers(b, beans).size(), 1)


func test_sour_cream_retriggering_spicy_beans_adds_no_roll() -> void:
	# Sour Cream retriggers Spicy ingredients once: the Spicy beans are retriggered, but still roll once per topping;
	# a Spicy topping is also retriggered by the cream itself, independent of the roll.
	for s in 20:
		TacoFixtures.start_run("CREAM%d" % s)
		var beans := _beans({"modifier": "SPICY"})
		var roe := _roe({"modifier": "SPICY"})
		var cream := TacoFixtures.tool(SOUR_CREAM)
		var score := TacoFixtures.score([beans, roe], [cream])
		assert_eq(score.retriggers(roe, cream).size(), 1)
		assert_eq(_rolls(score, beans), 1, "one roll: " + score.dump())
		assert_lte(score.retriggers(roe, beans).size(), 1)
		assert_eq(_passes(score, roe), 2, "the cream's real retrigger is the second pass: " + score.dump())
		assert_effect_count(score, 2 + score.retriggers(roe, beans).size(), Event.Type.ADD_HYPE, 3, roe)
