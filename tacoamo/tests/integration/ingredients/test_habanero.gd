extends TacoTest
## Habanero (RARE, Vegetarian + Topping + Mexican, base flavour 250; AFTER scoring changes every ADJACENT
## ingredient holding the vanilla Spicy modifier into Extra Spicy, which first scores in the next make; destroyed after
## 5 makes) and its order-dependent interaction with the Jalapeno.

const ID := "INGREDIENT_HABANERO"
const JALAPENO := "INGREDIENT_JALAPENO"
const SPICY := "SPICY"
const EXTRA := "MODIFIER_EXTRA_SPICY"


func _hab(opts: Dictionary = {}) -> Ingredient:
	return TacoFixtures.ingredient(ID, opts)


## A Jalapeno whose 1 in 2 rolls always succeed (for the rest of the test), so the order tests are deterministic.
func _jal(opts: Dictionary = {}) -> Ingredient:
	force_jalapeno_spread()
	return TacoFixtures.ingredient(JALAPENO, opts)


func _rice(opts: Dictionary = {}) -> Ingredient:
	return TacoFixtures.ingredient("RICE", opts)


func _spicy_rice() -> Ingredient:
	return _rice({"modifier": SPICY})


## Cards the source draws a card-to-card synergy line to, in order.
func _lines_from(score: TacoScore, src: Ingredient) -> Array[int]:
	var out: Array[int] = []
	for e in score.events_of(Event.Type.SYNERGY_EFFECT):
		if e.args["from_ids"].has(src.instanceId) and e.args["to_id"] != src.instanceId and not e.args["target_bubble"]:
			out.append(e.args["to_id"])
	return out


func _ids_with(ings: Array, mod_id: String) -> Array[int]:
	var out: Array[int] = []
	for ing: Ingredient in ings:
		if ing.hasModifierId(mod_id): out.append(ing.instanceId)
	return out


# --- the upgrade -----------------------------------------------------------------------------

func test_middle_position_upgrades_both_spicy_neighbours_and_extra_hype_counts_next_make() -> void:
	var l := _spicy_rice()
	var hab := _hab()
	var r := _spicy_rice()
	var far := _spicy_rice()
	var ings: Array = [l, hab, r, far]
	fill_deck(ings)
	var score := TacoFixtures.score(ings)
	assert_eq(_lines_from(score, hab), [l.instanceId, r.instanceId] as Array[int], "left neighbour first, then right")
	# The upgrade happens after scoring: every Spicy ingredient still scores its +3 in this make.
	assert_effect_count(score, 1, Event.Type.ADD_HYPE, 3, l.instanceId)
	assert_effect_count(score, 1, Event.Type.ADD_HYPE, 3, r.instanceId)
	assert_effect_count(score, 1, Event.Type.ADD_HYPE, 3, far.instanceId)
	assert_eq(score.count(Event.Type.ADD_HYPE), 3)
	for t in [l, r]:
		var popups := score.events_for(Event.Type.CARD_TEXT_SHAKE, t.instanceId)
		assert_eq(popups.size(), 1)
		assert_true(popups[0].args["text"].contains("Extra Spicy"), popups[0].args["text"])
	assert_eq(score.events_for(Event.Type.CARD_TEXT_SHAKE, far.instanceId).size(), 0)
	assert_eq(score.events_for(Event.Type.SHAKE, hab).size(), 1)
	play_deferred(score)
	assert_eq(_ids_with(ings, EXTRA), [l.instanceId, r.instanceId] as Array[int])
	assert_eq(_ids_with(ings, SPICY), [far.instanceId] as Array[int], "Spicy is replaced, not kept, on the upgraded ones")
	# Extra Spicy's +5 replaces Spicy's +3 on the two neighbours from the next make on; the far one stays Spicy (+3).
	var next := TacoFixtures.score(ings)
	assert_effect_count(next, 1, Event.Type.ADD_HYPE, 5, l.instanceId)
	assert_effect_count(next, 1, Event.Type.ADD_HYPE, 5, r.instanceId)
	assert_effect_count(next, 1, Event.Type.ADD_HYPE, 3, far.instanceId)


func test_upgrade_is_permanent_on_the_real_items_only_after_the_events_play() -> void:
	var l := _spicy_rice()
	var hab := _hab()
	var ings: Array = [l, hab]
	fill_deck(ings)
	var score := TacoFixtures.score(ings)
	assert_true(l.hasModifierId(SPICY), "real item untouched until the events are played")
	assert_false(l.hasModifierId(EXTRA))
	play_deferred(score)
	assert_true(l.hasModifierId(EXTRA))
	assert_false(l.hasModifierId(SPICY))
	assert_eq(l.modifiers.size(), 1)
	# The next make scores it as Extra Spicy straight away: +5, no further change events.
	var again := TacoFixtures.score(ings)
	assert_effect_count(again, 1, Event.Type.ADD_HYPE, 5, l.instanceId)
	assert_eq(_lines_from(again, hab).size(), 0)


func test_other_modifiers_mushy_and_aged_are_untouched() -> void:
	var mushy := _rice({"modifier": "MUSHY"})
	var hab := _hab()
	var other := _rice({"modifier": "SEASONED"})
	var ings: Array = [mushy, hab, other]
	fill_deck(ings)
	play_deferred(TacoFixtures.score(ings))
	assert_true(mushy.hasModifierId("MUSHY") and mushy.modifiers.size() == 1)
	assert_true(other.hasModifierId("SEASONED") and other.modifiers.size() == 1)


func test_already_extra_spicy_neighbours_are_left_alone() -> void:
	var extra := _rice({"modifier": EXTRA})
	var hab := _hab()
	var ings: Array = [extra, hab]
	fill_deck(ings)
	var score := TacoFixtures.score(ings)
	assert_eq(_lines_from(score, hab).size(), 0)
	assert_effect_count(score, 1, Event.Type.ADD_HYPE, 5, extra.instanceId)
	play_deferred(score)
	assert_eq(extra.modifiers.size(), 1)
	assert_true(extra.hasModifierId(EXTRA))


## Same vanilla indexing as the Jalapeno (Mutated): a disabled ingredient keeps its position and is a neighbour.
func test_a_disabled_spicy_neighbour_is_still_upgraded_but_does_not_score() -> void:
	var off := _rice({"modifier": SPICY, "disabled": true})
	var hab := _hab()
	var ings: Array = [off, hab]
	fill_deck(ings)
	var score := TacoFixtures.score(ings)
	assert_eq(_lines_from(score, hab), [off.instanceId] as Array[int])
	assert_eq(score.count(Event.Type.ADD_HYPE), 0, "a disabled ingredient scores nothing")
	play_deferred(score)
	assert_true(off.hasModifierId(EXTRA))


func test_a_disabled_habanero_does_nothing() -> void:
	var a := _spicy_rice()
	var hab := _hab({"disabled": true})
	var ings: Array = [a, hab]
	fill_deck(ings)
	var score := TacoFixtures.score(ings)
	assert_eq(_lines_from(score, hab).size(), 0)
	assert_effect_count(score, 1, Event.Type.ADD_HYPE, 3, a.instanceId)


## In multi-modifier decks Spicy is replaced by Extra Spicy and the other modifiers are kept.
func test_multi_modifier_deck_keeps_the_other_modifiers() -> void:
	TacoFixtures.start_run()
	RunData.getData()._config.deckId = "MEAT_PANTRY"
	assert_true(RunData.isMultiModifierEnabled(), "meat pantry supports several modifiers")
	var both := _rice({"modifiers": [SPICY, "SALTY"]})
	var hab := _hab()
	var ings: Array = [both, hab]
	fill_deck(ings)
	play_deferred(TacoFixtures.score(ings))
	assert_true(both.hasModifierId(EXTRA))
	assert_true(both.hasModifierId("SALTY"))
	assert_false(both.hasModifierId(SPICY))
	RunData.getData()._config.deckId = ""


func test_two_habaneros_upgrade_a_shared_neighbour_once() -> void:
	var h1 := _hab()
	var s := _spicy_rice()
	var h2 := _hab()
	var ings: Array = [h1, s, h2]
	fill_deck(ings)
	var score := TacoFixtures.score(ings)
	assert_eq(_lines_from(score, h1), [s.instanceId] as Array[int])
	assert_eq(_lines_from(score, h2).size(), 0, "already Extra Spicy for the second Habanero")
	play_deferred(score)
	assert_eq(s.modifiers.size(), 1)
	assert_true(s.hasModifierId(EXTRA))


# --- Jalapeno + Habanero: order dependence ---------------------------------------------------------

## The after-scoring hooks of one make run in plate order. Jalapeno LEFT of the Habanero: the shared neighbour turns Spicy
## and is upgraded to Extra Spicy in the same after-scoring phase, so it scores +5 hype from the next make (never +3).
func test_jalapeno_before_habanero_makes_extra_spicy_in_the_same_make() -> void:
	var jal := _jal()
	var rice := _rice()
	var hab := _hab()
	var ings: Array = [jal, rice, hab]
	fill_deck(ings)
	var score := TacoFixtures.score(ings)
	assert_eq(_lines_from(score, jal), [rice.instanceId] as Array[int])
	assert_eq(_lines_from(score, hab), [rice.instanceId] as Array[int])
	assert_eq(score.count(Event.Type.ADD_HYPE), 0, "not Spicy yet while scoring")
	play_deferred(score)
	assert_true(rice.hasModifierId(EXTRA))
	assert_false(rice.hasModifierId(SPICY))
	var next := TacoFixtures.score(ings)
	assert_effect_count(next, 1, Event.Type.ADD_HYPE, 5, rice.instanceId)
	assert_eq(next.count(Event.Type.ADD_HYPE, 3), 0, "never scored as plain Spicy")


## Jalapeno RIGHT of the Habanero: the Habanero acts first and finds nothing to upgrade; the neighbour only turns Spicy
## after make 1, scores as Spicy (+3) in make 2 and is upgraded after it, so it scores as Extra Spicy (+5) in make 3.
func test_jalapeno_after_habanero_needs_a_second_make() -> void:
	var hab := _hab()
	var rice := _rice()
	var jal := _jal()
	var ings: Array = [hab, rice, jal]
	fill_deck(ings)
	var first := TacoFixtures.score(ings)
	assert_eq(_lines_from(first, hab).size(), 0, "nothing Spicy yet when the Habanero acts")
	assert_eq(_lines_from(first, jal), [rice.instanceId] as Array[int])
	assert_eq(first.count(Event.Type.ADD_HYPE), 0, "not Spicy while scoring make 1")
	play_deferred(first)
	assert_true(rice.hasModifierId(SPICY))
	var second := TacoFixtures.score(ings)
	assert_eq(_lines_from(second, hab), [rice.instanceId] as Array[int])
	assert_effect_count(second, 1, Event.Type.ADD_HYPE, 3, rice.instanceId)
	play_deferred(second)
	assert_true(rice.hasModifierId(EXTRA))
	assert_effect_count(TacoFixtures.score(ings), 1, Event.Type.ADD_HYPE, 5, rice.instanceId)


## Jalapeno and Habanero next to each other: the Habanero is itself an unmodified neighbour and turns Spicy; it only
## upgrades Spicy neighbours, and the Jalapeno is not Spicy, so nothing is upgraded.
func test_jalapeno_directly_beside_habanero_makes_it_spicy_and_upgrades_nothing() -> void:
	var jal := _jal()
	var hab := _hab()
	var ings: Array = [jal, hab]
	fill_deck(ings)
	var score := TacoFixtures.score(ings)
	assert_eq(_lines_from(score, jal), [hab.instanceId] as Array[int])
	assert_eq(_lines_from(score, hab).size(), 0)
	play_deferred(score)
	assert_true(hab.hasModifierId(SPICY))
	assert_false(hab.hasModifierId(EXTRA))


# --- uses ------------------------------------------------------------------------------------

func test_destroyed_after_exactly_five_makes() -> void:
	var hab := _hab()
	var ings: Array = [hab, _rice(), _rice()]
	fill_deck(ings)
	var res: IngredientRes = hab.data
	for make in range(1, 6):
		assert_true(res.getDescription(hab).contains("Remaining uses: %d" % (6 - make)), "make %d" % make)
		var score := TacoFixtures.score(ings)
		play_deferred(score)
		var destroys := score.events_for(Event.Type.DESTROY_CARD, hab).size()
		if make < 5:
			assert_eq(destroys, 0, "no destroy in make %d" % make)
			assert_true(RunData.getMasterDeck().has(hab))
			assert_eq(hab.getState("USES"), make)
		else:
			assert_eq(destroys, 1, "destroyed on the 5th make")
			assert_eq(score.events_for(Event.Type.CARD_TEXT_SHAKE, hab).size(), 1, "used-up popup on the Habanero")
			assert_false(RunData.getMasterDeck().has(hab))


func test_used_up_message() -> void:
	var hab := _hab({"state": {"USES": 4}})
	fill_deck([hab])
	var score := TacoFixtures.score([hab])
	var popups := score.events_for(Event.Type.CARD_TEXT_SHAKE, hab)
	assert_eq(popups.size(), 1)
	var expected := TextUtil.destroy(TranslationServer.translate(ID + "_MSG_USED_UP"))
	assert_eq(popups[0].args["text"], expected)
	assert_false(expected.contains("MSG_USED_UP"), "no raw key")


func test_retriggered_habanero_upgrades_once_and_uses_one_use() -> void:
	# A Rice Cooker retriggers each Base once; give the Habanero the Base type for this test.
	var hab := _hab({"types": ["BASE"]})
	var s := _spicy_rice()
	var ings: Array = [hab, s]
	fill_deck(ings)
	var cooker := TacoFixtures.tool("RICE_COOKER")
	var score := TacoFixtures.score(ings, [cooker])
	assert_eq(score.retriggers(hab, cooker).size(), 1)
	assert_eq(_lines_from(score, hab).size(), 1, "upgrade once per make")
	assert_eq(score.bubble_values(hab), [250.0, 250.0] as Array[float], "scored twice at base 250")
	play_deferred(score)
	assert_eq(hab.getState("USES"), 1)


# --- description -----------------------------------------------------------------------------

func test_description_has_no_raw_keys_or_placeholders() -> void:
	var hab := _hab()
	var res: IngredientRes = hab.data
	var raw := TranslationServer.translate(res.description)
	assert_ne(raw, res.description, "translation exists")
	assert_true(raw.contains("{USES_LEFT}"))
	var desc := res.getDescription(hab)
	assert_false(desc.contains("INGREDIENT_HABANERO"), "no raw key")
	assert_false(desc.contains("{USES_LEFT}"), "placeholder formatted")
	assert_true(desc.contains("Remaining uses: 5"))
	assert_true(desc.contains("Makes adjacent {st:SPICY}Spicy{} ingredients {c:SPICY}Extra Spicy{} after scoring"), desc)
	assert_true(desc.contains("Destroys{} itself after 5 uses"))
	hab.state["USES"] = 4
	assert_true(res.getDescription(hab).contains("Remaining uses: 1"))
