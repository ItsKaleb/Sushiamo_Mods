extends TacoTest
## Lime Wedge: base flavour 150 (no bonus-flavour effect), +2 hype; destroyed after 5 makes.

const ID := "INGREDIENT_LIME_WEDGE"


func _lime(opts: Dictionary = {}) -> Ingredient:
	return TacoFixtures.ingredient(ID, opts)


func _lime_destroys(score: TacoScore, lime: Ingredient) -> int:
	return score.events_for(Event.Type.DESTROY_CARD, lime).size()


# --- scoring ---------------------------------------------------------------------------------


func test_effects_do_not_touch_other_ingredients() -> void:
	var lime := _lime()
	var rice := TacoFixtures.ingredient("RICE")
	fill_deck([lime, rice])
	var score := TacoFixtures.score([lime, rice])
	assert_eq(score.total(Event.Type.ADD_ING_FLAVOUR, rice), 0.0)
	assert_eq(score.count(Event.Type.ADD_ING_FLAVOUR), 0)
	assert_eq(score.bubble_value(lime), 150.0)


func test_no_lime_no_lime_events() -> void:
	var rice := TacoFixtures.ingredient("RICE")
	var score := TacoFixtures.score([rice])
	assert_eq(score.count(Event.Type.ADD_HYPE), 0)
	assert_eq(score.count(Event.Type.ADD_ING_FLAVOUR), 0)


# --- uses ------------------------------------------------------------------------------------

func test_uses_count_down_5_to_1_and_destroy_on_the_fifth_make_only() -> void:
	var lime := _lime()
	fill_deck([lime])
	var res: IngredientRes = lime.data
	for make in range(1, 6):
		assert_eq(res.getDescription(lime).count("Remaining uses: %d" % (6 - make)), 1,
			"make %d: description shows %d left" % [make, 6 - make])
		var score := TacoFixtures.score([lime])
		play_deferred(score)
		if make < 5:
			assert_eq(_lime_destroys(score, lime), 0, "no destroy event in make %d" % make)
			assert_eq(score.events_of(Event.Type.CARD_TEXT_SHAKE).size(), 0, "no popup in make %d" % make)
			assert_true(RunData.getMasterDeck().has(lime), "still in the pantry after make %d" % make)
			assert_eq(lime.getState("USES"), make)
		else:
			assert_eq(_lime_destroys(score, lime), 1, "destroyed exactly on the 5th make")
			assert_eq(score.events_of(Event.Type.CARD_TEXT_SHAKE).size(), 1, "one used-up popup")
			assert_false(RunData.getMasterDeck().has(lime), "removed from the pantry")
			assert_eq(lime.getState("USES"), 5)


func test_used_up_popup_uses_the_message_key() -> void:
	var lime := _lime({"state": {"USES": 4}})
	fill_deck([lime])
	var score := TacoFixtures.score([lime])
	var popups := score.events_of(Event.Type.CARD_TEXT_SHAKE)
	assert_eq(popups.size(), 1)
	assert_eq(popups[0].args["card_id"], lime.instanceId)
	var expected := TextUtil.destroy(TranslationServer.translate(ID + "_MSG_USED_UP"))
	assert_eq(popups[0].args["text"], expected)
	assert_ne(expected, "", "message is translated")
	assert_false(expected.contains("MSG_USED_UP"), "no raw key")


func test_retriggered_lime_scores_twice_but_uses_one_use() -> void:
	# A Rice Cooker retriggers each Base once; give the Lime the Base type for this test.
	var lime := _lime({"types": ["BASE"]})
	fill_deck([lime])
	var cooker := TacoFixtures.tool("RICE_COOKER")
	var score := TacoFixtures.score([lime], [cooker])
	assert_eq(score.retriggers(lime, cooker).size(), 1, "retriggered once")
	assert_eq(score.count(Event.Type.ADD_ING_FLAVOUR), 0, "no bonus-flavour event on retrigger either")
	assert_effect_count(score, 2, Event.Type.ADD_HYPE, 2, lime)
	play_deferred(score)
	assert_eq(lime.getState("USES"), 1, "only one use for the make")
	assert_eq(_lime_destroys(score, lime), 0)


func test_retriggered_lime_on_the_fifth_make_is_destroyed_once() -> void:
	var lime := _lime({"types": ["BASE"], "state": {"USES": 4}})
	fill_deck([lime])
	var cooker := TacoFixtures.tool("RICE_COOKER")
	var score := TacoFixtures.score([lime], [cooker])
	assert_eq(_lime_destroys(score, lime), 1)
	play_deferred(score)
	assert_eq(lime.getState("USES"), 5)
	assert_false(RunData.getMasterDeck().has(lime))


func test_two_limes_have_independent_counters() -> void:
	var a := _lime()
	var b := _lime({"state": {"USES": 4}})
	fill_deck([a, b])
	var score := TacoFixtures.score([a, b])
	play_deferred(score)
	assert_eq(a.getState("USES"), 1)
	assert_eq(_lime_destroys(score, b), 1)
	assert_eq(_lime_destroys(score, a), 0)
	assert_true(RunData.getMasterDeck().has(a))
	assert_false(RunData.getMasterDeck().has(b))


func test_deck_at_minimum_keeps_the_lime() -> void:
	var lime := _lime({"state": {"USES": 4}})
	fill_deck([lime], Config.MIN_PANTRY_SIZE - 2)
	assert_false(RunData.isDeckOverTheMinimumLimit(), "precondition")
	var score := TacoFixtures.score([lime])
	play_deferred(score)
	assert_eq(_lime_destroys(score, lime), 0)
	assert_true(RunData.getMasterDeck().has(lime))


# --- description -----------------------------------------------------------------------------

func test_description_has_no_raw_keys_or_placeholders() -> void:
	var lime := _lime()
	var res: IngredientRes = lime.data
	var raw := TranslationServer.translate(res.description)
	assert_ne(raw, res.description, "translation exists")
	assert_true(raw.contains("{USES_LEFT}"), "raw text carries the placeholder")
	var desc := res.getDescription(lime)
	assert_false(desc.contains("INGREDIENT_LIME_WEDGE"), "no raw key")
	assert_false(desc.contains("{USES_LEFT}"), "placeholder formatted")
	assert_true(desc.contains("Remaining uses: 5"))
	assert_false(raw.contains("flavour"), "the card no longer mentions a flavour bonus (it is the base)")
	lime.state["USES"] = 3
	assert_true(res.getDescription(lime).contains("Remaining uses: 2"))
