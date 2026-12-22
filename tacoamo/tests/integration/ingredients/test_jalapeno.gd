extends TacoTest
## Jalapeno (base flavour 150, no bonus effect; AFTER scoring each ADJACENT unmodified ingredient
## (plate order +/- 1, vanilla's indexing) has a 1 in 2 chance to get Spicy, which first scores in the next make;
## destroyed after 3 makes).
## Most tests force every roll to succeed (before_each) to pin WHO can be targeted; the "chance" section
## turns the override off and tests the rolls themselves.

const ID := "INGREDIENT_JALAPENO"
const SEEDS: Array[String] = ["A", "B", "C", "D", "E", "F", "G", "H"]
const JalapenoRes := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/ingredients/jalapeno_res.gd")


func before_each() -> void:
	super()
	force_jalapeno_spread()


## Back to the real 1 in 2 rolls for this test.
func _real_rolls() -> void:
	JalapenoRes.test_denominator_override = 0


func _dice(score: TacoScore, jal: Ingredient) -> Array[Event]:
	return score.events_for(Event.Type.DICE_ROLL_CHECK, jal)


func _jal(opts: Dictionary = {}) -> Ingredient:
	return TacoFixtures.ingredient(ID, opts)


func _rice(opts: Dictionary = {}) -> Ingredient:
	return TacoFixtures.ingredient("RICE", opts)


## Cards the Jalapeno draws a card-to-card synergy line to (= the spread targets), in order.
func _spread_targets(score: TacoScore, jal: Ingredient) -> Array[int]:
	var out: Array[int] = []
	for e in score.events_of(Event.Type.SYNERGY_EFFECT):
		if e.args["from_ids"].has(jal.instanceId) and e.args["to_id"] != jal.instanceId \
				and not e.args["target_bubble"]:
			out.append(e.args["to_id"])
	return out


# --- the Spicy spread: adjacent ingredients ---------------------------------------------------

func _spicy_ids(ings: Array) -> Array[int]:
	var out: Array[int] = []
	for ing: Ingredient in ings:
		if ing.hasModifierId("SPICY"): out.append(ing.instanceId)
	return out


func test_middle_position_makes_both_neighbours_spicy_and_their_hype_counts_next_make() -> void:
	var l := _rice()
	var jal := _jal()
	var r := _rice()
	var far := _rice()
	var ings: Array = [l, jal, r, far]
	fill_deck(ings)
	var score := TacoFixtures.score(ings)
	assert_eq(_spread_targets(score, jal), [l.instanceId, r.instanceId] as Array[int], "left neighbour first, then right")
	# The spread happens after scoring: no Spicy hype in this make, in the next one for each neighbour.
	assert_eq(score.count(Event.Type.ADD_HYPE), 0, "nothing scored as Spicy yet")
	var last_bubble := -1
	var first_spread := -1
	for i in score.events.size():
		var e: Event = score.events[i]
		if e.type == Event.Type.SHOW_SCORE_BUBBLE: last_bubble = i
		if e.type == Event.Type.DICE_ROLL_CHECK and first_spread < 0: first_spread = i
	assert_gt(first_spread, last_bubble, "the spread comes after the last ingredient bubble")
	play_deferred(score)
	var next := TacoFixtures.score(ings)
	assert_effect_count(next, 1, Event.Type.ADD_HYPE, 3, l.instanceId)
	assert_effect_count(next, 1, Event.Type.ADD_HYPE, 3, r.instanceId)
	assert_eq(next.count(Event.Type.ADD_HYPE), 2, "nothing for the far ingredient")
	# One popup per target, one shake on the Jalapeno for the whole spread.
	for t in [l, r]:
		var popups := score.events_for(Event.Type.CARD_TEXT_SHAKE, t.instanceId)
		assert_eq(popups.size(), 1)
		assert_true(popups[0].args["text"].contains("Spicy"), popups[0].args["text"])
	assert_eq(score.events_for(Event.Type.CARD_TEXT_SHAKE, far.instanceId).size(), 0)
	assert_eq(score.events_for(Event.Type.SHAKE, jal).size(), 1)


func test_spicy_is_permanent_on_the_real_neighbours_only() -> void:
	var l := _rice()
	var jal := _jal()
	var r := _rice()
	var far := _rice()
	var ings: Array = [l, jal, r, far]
	fill_deck(ings)
	var score := TacoFixtures.score(ings)
	for ing: Ingredient in ings:
		assert_false(ing.hasModifierId("SPICY"), "real items untouched until the events are played")
	play_deferred(score)
	assert_eq(_spicy_ids(ings), [l.instanceId, r.instanceId] as Array[int])
	assert_eq(l.modifiers.size(), 1)
	assert_eq(r.modifiers.size(), 1)
	assert_false(jal.hasModifierId("SPICY"), "the Jalapeno itself never gets Spicy")
	assert_false(far.hasModifierId("SPICY"))


## Jalapeno never overwrites another modifier. The Salty neighbour keeps Salty, the plain
## neighbour on the other side gets Spicy.
func test_does_not_overwrite_another_modifier_in_single_modifier_decks() -> void:
	assert_false(RunData.isMultiModifierEnabled(), "precondition")
	var salty := _rice({"modifier": "SALTY"})
	var jal := _jal()
	var plain := _rice()
	var ings: Array = [salty, jal, plain]
	fill_deck(ings)
	var score := TacoFixtures.score(ings)
	assert_eq(_spread_targets(score, jal), [plain.instanceId] as Array[int])
	play_deferred(score)
	assert_true(salty.hasModifierId("SALTY"))
	assert_false(salty.hasModifierId("SPICY"))
	assert_eq(salty.modifiers.size(), 1)
	assert_true(plain.hasModifierId("SPICY"))


## "unmodified": a Mushy neighbour is not a target either.
func test_mushy_neighbours_are_not_targeted_either() -> void:
	var mushy := _rice({"modifier": "MUSHY"})
	var jal := _jal()
	var plain := _rice()
	var ings: Array = [mushy, jal, plain]
	fill_deck(ings)
	var score := TacoFixtures.score(ings)
	assert_eq(_spread_targets(score, jal), [plain.instanceId] as Array[int])
	play_deferred(score)
	assert_true(mushy.hasModifierId("MUSHY"))
	assert_false(mushy.hasModifierId("SPICY"))


func test_multi_modifier_decks_may_add_spicy_alongside() -> void:
	TacoFixtures.start_run()
	RunData.getData()._config.deckId = "MEAT_PANTRY"
	assert_true(RunData.isMultiModifierEnabled(), "meat pantry supports several modifiers")
	var salty := _rice({"modifier": "SALTY"})
	var jal := _jal()
	var ings: Array = [salty, jal]
	fill_deck(ings)
	var score := TacoFixtures.score(ings)
	assert_eq(_spread_targets(score, jal), [salty.instanceId] as Array[int])
	play_deferred(score)
	assert_true(salty.hasModifierId("SALTY") and salty.hasModifierId("SPICY"))
	RunData.getData()._config.deckId = ""


## Vanilla Mutated indexes the plate array including disabled ingredients and does not skip them: a disabled ingredient
## still occupies its position and is a neighbour (it just does not score).
func test_a_disabled_neighbour_is_still_adjacent_and_gets_spicy_but_does_not_score() -> void:
	var off := _rice({"disabled": true})
	var jal := _jal()
	var plain := _rice()
	var ings: Array = [off, jal, plain]
	fill_deck(ings)
	var score := TacoFixtures.score(ings)
	assert_eq(_spread_targets(score, jal), [off.instanceId, plain.instanceId] as Array[int])
	assert_eq(score.count(Event.Type.ADD_HYPE, 3, off.instanceId), 0, "a disabled ingredient scores nothing")
	play_deferred(score)
	assert_true(off.hasModifierId("SPICY"))


func test_a_disabled_ingredient_between_does_not_make_the_next_one_adjacent() -> void:
	var jal := _jal()
	var off := _rice({"disabled": true})
	var plain := _rice()
	var ings: Array = [jal, off, plain]
	fill_deck(ings)
	var score := TacoFixtures.score(ings)
	assert_eq(_spread_targets(score, jal), [off.instanceId] as Array[int], "positions are not compacted")
	play_deferred(score)
	assert_false(plain.hasModifierId("SPICY"))


func test_a_disabled_jalapeno_does_nothing() -> void:
	var a := _rice()
	var jal := _jal({"disabled": true})
	var b := _rice()
	var ings: Array = [a, jal, b]
	fill_deck(ings)
	var score := TacoFixtures.score(ings)
	assert_eq(_spread_targets(score, jal).size(), 0)
	assert_eq(score.count(Event.Type.ADD_HYPE), 0)


# --- the 1 in 2 chance (real rolls) ---------------------------------------------------------------


## One dice per eligible neighbour (left first), on the Jalapeno, showing 1 in 2; a neighbour turns Spicy exactly when its
## roll succeeds.
func test_each_eligible_neighbour_gets_its_own_roll_and_spicy_matches_it() -> void:
	_real_rolls()
	var saw_success := false
	var saw_failure := false
	for s in 40:
		TacoFixtures.start_run("JR%d" % s)
		var l := _rice()
		var jal := _jal()
		var r := _rice()
		var ings: Array = [l, jal, r]
		fill_deck(ings)
		var score := TacoFixtures.score(ings)
		var dice := _dice(score, jal)
		assert_eq(dice.size(), 2, "one roll per neighbour, seed %d: %s" % [s, score.dump()])
		var expected: Array[int] = []
		for i in 2:
			assert_eq(dice[i].args["denominator"], 2)
			if dice[i].args["success"]:
				expected.append([l, r][i].instanceId)
				saw_success = true
			else:
				saw_failure = true
		assert_eq(_spread_targets(score, jal), expected, "seed %d: %s" % [s, score.dump()])
		play_deferred(score)
		assert_eq(_spicy_ids(ings), expected, "seed %d" % s)
	assert_true(saw_success and saw_failure, "both outcomes seen over the seeds")


func test_roughly_half_of_the_neighbours_turn_spicy() -> void:
	_real_rolls()
	var spicy := 0
	var rolls := 0
	for s in 200:
		TacoFixtures.start_run("JH%d" % s)
		var l := _rice()
		var jal := _jal()
		var r := _rice()
		var ings: Array = [l, jal, r]
		fill_deck(ings)
		var score := TacoFixtures.score(ings)
		rolls += 2
		spicy += _spread_targets(score, jal).size()
	var ratio := float(spicy) / float(rolls)
	assert_between(ratio, 0.4, 0.6, "%d of %d" % [spicy, rolls])


func test_same_seed_same_result() -> void:
	_real_rolls()
	var results := []
	for _i in 2:
		TacoFixtures.start_run("JSAME")
		var l := _rice()
		var jal := _jal()
		var r := _rice()
		var ings: Array = [l, jal, r]
		fill_deck(ings)
		results.append(_dice(TacoFixtures.score(ings), jal).map(func(e: Event) -> bool: return e.args["success"]))
	assert_eq(results[0], results[1])


## A failed roll this make does not stop a later make from rolling again for the same (still unmodified) neighbour.
func test_a_failed_neighbour_is_rolled_for_again_next_make() -> void:
	_real_rolls()
	var found := false
	for s in 40:
		TacoFixtures.start_run("JF%d" % s)
		var jal := _jal()
		var a := _rice()
		var ings: Array = [jal, a]
		fill_deck(ings)
		var first := TacoFixtures.score(ings)
		if _dice(first, jal)[0].args["success"]:
			continue
		play_deferred(first)
		assert_false(a.hasModifierId("SPICY"))
		assert_eq(_dice(TacoFixtures.score(ings), jal).size(), 1, "rolled again in make 2")
		found = true
		break
	assert_true(found, "some seed fails the first roll")


func test_failed_rolls_still_use_a_use() -> void:
	_real_rolls()
	for s in 40:
		TacoFixtures.start_run("JU%d" % s)
		var jal := _jal()
		var a := _rice()
		var ings: Array = [jal, a]
		fill_deck(ings)
		var score := TacoFixtures.score(ings)
		play_deferred(score)
		assert_eq(jal.getState("USES"), 1, "seed %d" % s)


func test_two_jalapenos_cover_their_own_neighbours() -> void:
	var a := _rice()
	var j1 := _jal()
	var b := _rice()
	var j2 := _jal()
	var c := _rice()
	var ings: Array = [a, j1, b, j2, c]
	fill_deck(ings)
	var score := TacoFixtures.score(ings)
	assert_eq(_spread_targets(score, j1), [a.instanceId, b.instanceId] as Array[int])
	assert_eq(_spread_targets(score, j2), [c.instanceId] as Array[int], "b is already Spicy for the second Jalapeno")
	assert_eq(score.count(Event.Type.ADD_HYPE), 0, "the new Spicy first scores next make")
	play_deferred(score)
	assert_effect_count(TacoFixtures.score(ings), 3, Event.Type.ADD_HYPE, 3)


func test_two_adjacent_jalapenos_make_each_other_spicy() -> void:
	# An unmodified Jalapeno is a legal target (it is an ingredient like any other).
	var j1 := _jal()
	var j2 := _jal()
	var ings: Array = [j1, j2]
	fill_deck(ings)
	var score := TacoFixtures.score(ings)
	assert_eq(_spread_targets(score, j1), [j2.instanceId] as Array[int])
	assert_eq(_spread_targets(score, j1).size() + _spread_targets(score, j2).size(), 2, "each one targets the other")
	assert_eq(_spread_targets(score, j2), [j1.instanceId] as Array[int])


func test_no_jalapeno_no_spread() -> void:
	var score := TacoFixtures.score([_rice(), _rice()])
	assert_eq(score.count(Event.Type.ADD_HYPE), 0)
	assert_eq(score.events_of(Event.Type.SYNERGY_EFFECT).size(), 0)


func test_spicy_persists_across_makes_and_the_next_make_adds_nothing_new_for_the_same_neighbours() -> void:
	var l := _rice()
	var jal := _jal()
	var r := _rice()
	var ings: Array = [l, jal, r]
	fill_deck(ings)
	play_deferred(TacoFixtures.score(ings))
	# Make 2: both neighbours are Spicy already: no new synergy line, but both give +3 hype.
	var score := TacoFixtures.score(ings)
	assert_eq(_spread_targets(score, jal).size(), 0)
	assert_effect_count(score, 2, Event.Type.ADD_HYPE, 3)
	play_deferred(score)
	assert_eq(l.modifiers.size(), 1)
	assert_eq(r.modifiers.size(), 1)


# --- uses ------------------------------------------------------------------------------------

func test_destroyed_after_exactly_three_makes() -> void:
	var jal := _jal()
	var ings: Array = [jal, _rice(), _rice(), _rice(), _rice()]
	fill_deck(ings)
	var res: IngredientRes = jal.data
	for make in range(1, 4):
		assert_true(res.getDescription(jal).contains("Remaining uses: %d" % (4 - make)), "make %d" % make)
		var score := TacoFixtures.score(ings)
		play_deferred(score)
		var destroys := score.events_for(Event.Type.DESTROY_CARD, jal).size()
		if make < 3:
			assert_eq(destroys, 0, "no destroy in make %d" % make)
			assert_true(RunData.getMasterDeck().has(jal))
			assert_eq(jal.getState("USES"), make)
		else:
			assert_eq(destroys, 1, "destroyed on the 3rd make")
			assert_eq(score.events_for(Event.Type.CARD_TEXT_SHAKE, jal).size(), 1, "used-up popup on the Jalapeno")
			assert_false(RunData.getMasterDeck().has(jal))


func test_used_up_message() -> void:
	var jal := _jal({"state": {"USES": 2}})
	fill_deck([jal])
	var score := TacoFixtures.score([jal])
	var popups := score.events_for(Event.Type.CARD_TEXT_SHAKE, jal)
	assert_eq(popups.size(), 1)
	var expected := TextUtil.destroy(TranslationServer.translate(ID + "_MSG_USED_UP"))
	assert_eq(popups[0].args["text"], expected)
	assert_false(expected.contains("MSG_USED_UP"), "no raw key")


func test_retriggered_jalapeno_spreads_once_and_uses_one_use() -> void:
	# A Rice Cooker retriggers each Base once; give the Jalapeno the Base type for this test.
	var jal := _jal({"types": ["BASE"]})
	var ings: Array = [jal, _rice(), _rice()]
	fill_deck(ings)
	var cooker := TacoFixtures.tool("RICE_COOKER")
	var score := TacoFixtures.score(ings, [cooker])
	assert_eq(score.retriggers(jal, cooker).size(), 1)
	assert_eq(_spread_targets(score, jal).size(), 1, "spread once per make")
	assert_eq(score.bubble_values(jal), [150.0, 150.0] as Array[float], "scored twice at base 150")
	play_deferred(score)
	assert_eq(jal.getState("USES"), 1)


# --- description -----------------------------------------------------------------------------

func test_description_has_no_raw_keys_or_placeholders() -> void:
	var jal := _jal()
	var res: IngredientRes = jal.data
	var raw := TranslationServer.translate(res.description)
	assert_ne(raw, res.description, "translation exists")
	assert_true(raw.contains("{USES_LEFT}"))
	var desc := res.getDescription(jal)
	assert_false(desc.contains("INGREDIENT_JALAPENO"), "no raw key")
	assert_false(desc.contains("{USES_LEFT}"), "placeholder formatted")
	assert_true(desc.contains("Remaining uses: 3"))
	assert_true(desc.contains("{l}1 in 2{} chance to make each {u}unmodified{} adjacent ingredient {st:SPICY}Spicy{} after scoring"),
			"wording: " + desc)
	assert_false(desc.contains("+150"), "the 150 is the base flavour, not part of the text")
	jal.state["USES"] = 2
	assert_true(res.getDescription(jal).contains("Remaining uses: 1"))
