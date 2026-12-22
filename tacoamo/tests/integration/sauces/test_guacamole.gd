extends TacoTest
## Guacamole (reusable, cooldown 1; next make adds +50 global flavour per Mexican ingredient).

const ID := "SAUCE_GUACAMOLE"


## The real instance class (`createInstance` -> ReusableSauce), unlike `TacoFixtures.sauce` which builds a plain `Sauce`.
func _make() -> Sauce:
	var res: SauceRes = GetSauces.getById(ID)
	var s: Sauce = res.createInstance()
	s.instanceId = 900
	return s


func _armed() -> Sauce:
	var sauce := _make()
	var none: Array[Ingredient] = []
	_play(sauce.executeUse(none, none))
	return sauce


## An empty hand/selection exactly as the game passes it to `Sauce.canUse`. Built by the game's own getter because a
## test-local `Array[IngredientCardV2]` resolves to a different script object than the one `canUse` was compiled
## against under the headless harness (it is `Array[Nil]` in this file), so the engine rejects it.
func _no_cards() -> Array:
	return IngredientUtils.getPotentialIngredientsForSauce()


func _play(events: Array[Event]) -> void:
	for e in events:
		if e.type == Event.Type.DEFERRED:
			e.args["callable"].call()


## Scores a make and plays its deferred events (the flag clearing is an EzChangeItem deferred on the real sauce).
func _score_and_play(ings: Array, sauce: Sauce) -> TacoScore:
	var score := TacoFixtures.score(ings, [], [sauce])
	_play(score.events)
	return score


## A Mexican ingredient: a vanilla ingredient carrying the MEXICAN type (independent of the other content scripts).
func _mex() -> Ingredient:
	var ing := TacoFixtures.ingredient("CUCUMBER", {"types": [TacoUtils.MEXICAN_TYPE_ID]})
	assert_true(TacoUtils.isMexican(ing), "fixture is Mexican")
	return ing


func test_description_is_translated() -> void:
	var res: SauceRes = GetSauces.getById(ID)
	var text: String = tr(res.description)
	assert_ne(text, ID + "_DESC", "no raw key")
	assert_string_contains(text, "50")
	assert_string_contains(tr(res.name), "Guacamole")


func test_use_arms_the_pending_flag() -> void:
	var sauce := _make()
	assert_false(sauce.hasPendingScoringEffect)
	var none: Array[Ingredient] = []
	var events: Array[Event] = sauce.data.executeUse(sauce, none, none)
	assert_true(sauce.hasPendingScoringEffect)
	assert_eq(events.size(), 1)
	assert_eq(events[0].type, Event.Type.CARD_TEXT_POP)


func test_next_make_adds_50_global_flavour_per_mexican_ingredient() -> void:
	var sauce := _armed()
	var m1 := _mex()
	var m2 := _mex()
	var veg := TacoFixtures.ingredient("CUCUMBER")
	var score := TacoFixtures.score([m1, veg, m2], [], [sauce])
	# one global addition on the sauce (like Mayo / Polished): 2 Mexican x 50, no per-ingredient bubbles
	assert_effect_count(score, 1, Event.Type.ADD_GLOBAL_FLAVOUR, 100.0, sauce)
	assert_eq(score.total(Event.Type.ADD_GLOBAL_FLAVOUR, sauce), 100.0)
	assert_eq(score.count(Event.Type.ADD_ING_FLAVOUR, NAN, null, sauce), 0, "no ingredient bubbles from Guacamole")


func test_flag_clears_after_the_make_so_the_following_make_gets_nothing() -> void:
	var sauce := _armed()
	var first := _score_and_play([_mex()], sauce)
	assert_eq(first.total(Event.Type.ADD_GLOBAL_FLAVOUR, sauce), 50.0, "first make gets the bonus")
	assert_false(sauce.hasPendingScoringEffect, "flag cleared once the make's events are played")
	var second := TacoFixtures.score([_mex()], [], [sauce])
	assert_eq(second.count(Event.Type.ADD_GLOBAL_FLAVOUR, NAN, sauce), 0, "following make")


func test_bottomless_doubled_effect_gives_twice_the_bonus() -> void:
	var sauce := _armed()
	sauce.isPendingScoringEffectDoubled = true
	var score := TacoFixtures.score([_mex(), _mex()], [], [sauce])
	# vanilla runs a doubled sauce effect twice: two additions of 100, total 200
	assert_eq(score.total(Event.Type.ADD_GLOBAL_FLAVOUR, sauce), 200.0)


func test_retriggering_a_mexican_ingredient_does_not_add_more() -> void:
	var sauce := _armed()
	var m := _mex()
	var score := TacoFixtures.score([m], [], [sauce])
	assert_eq(score.total(Event.Type.ADD_GLOBAL_FLAVOUR, sauce), 50.0, "counted per ingredient in the make, not per scoring pass")


func test_cooldown_blocks_second_use_until_the_next_day() -> void:
	RunData.setDay(5)
	var sauce := _make() as ReusableSauce
	assert_not_null(sauce, "reusable instance")
	assert_eq(sauce.getRemainingCooldown(), 0, "ready")
	var no_cards := _no_cards()
	RunData.newRound(100.0, 3, 3, [] as Array[Ingredient])
	assert_true(sauce.canUse(null, no_cards), "usable in a round while ready")
	var none: Array[Ingredient] = []
	_play(sauce.executeUse(none, none))
	assert_eq(sauce.lastUsedDay, 5)
	assert_eq(sauce.getRemainingCooldown(), 1, "on cooldown the same day")
	sauce.hasPendingScoringEffect = false
	assert_false(sauce.canUse(null, no_cards), "cannot be used again on cooldown")
	RunData.increaseDay()
	assert_eq(sauce.getRemainingCooldown(), 0, "cooldown over on the next day/service")
	assert_true(sauce.canUse(null, no_cards), "usable again next service")


func test_cannot_be_used_while_pending() -> void:
	var sauce := _armed()
	var no_cards := _no_cards()
	RunData.newRound(100.0, 3, 3, [] as Array[Ingredient])
	assert_false(sauce.canUse(null, no_cards))


func test_not_usable_outside_a_round() -> void:
	var sauce := _make()
	var no_cards := _no_cards()
	assert_false(sauce.canUse(null, no_cards), "ROUND sauce needs an active round")
