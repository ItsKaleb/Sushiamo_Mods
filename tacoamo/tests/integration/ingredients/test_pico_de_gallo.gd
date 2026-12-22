extends TacoTest
## Pico de Gallo gives +10 flavour to itself and +1 hype per OTHER Vegetarian.

const ID := "INGREDIENT_PICO_DE_GALLO"


func test_per_other_vegetarian_flavour_and_hype() -> void:
	var pico := TacoFixtures.ingredient(ID)
	var cuc := TacoFixtures.ingredient("CUCUMBER")
	var radish := TacoFixtures.ingredient("RADISH")
	var score := TacoFixtures.score([pico, cuc, radish])
	assert_effect_count(score, 1, Event.Type.ADD_ING_FLAVOUR, 10, pico, cuc)
	assert_effect_count(score, 1, Event.Type.ADD_ING_FLAVOUR, 10, pico, radish)
	assert_eq(score.count(Event.Type.ADD_ING_FLAVOUR, 10.0, pico), 2, "one +10 per match, on Pico\n" + score.dump())
	assert_effect_count(score, 1, Event.Type.ADD_HYPE, 1, pico, cuc)
	assert_effect_count(score, 1, Event.Type.ADD_HYPE, 1, pico, radish)
	assert_eq(score.count(Event.Type.ADD_HYPE, 1.0, pico), 2, "one +1 hype per match, shown on Pico")
	assert_eq(score.count(Event.Type.ADD_HYPE, NAN, pico), 2, "no other hype from Pico")


func test_each_match_has_flavour_then_hype_with_the_same_cause() -> void:
	var pico := TacoFixtures.ingredient(ID)
	var cuc := TacoFixtures.ingredient("CUCUMBER")
	var score := TacoFixtures.score([pico, cuc])
	var f := score.effects(Event.Type.ADD_ING_FLAVOUR, 10.0, pico, cuc)
	var h := score.effects(Event.Type.ADD_HYPE, 1.0, pico, cuc)
	assert_eq(f.size(), 1)
	assert_eq(h.size(), 1)
	if f.size() == 1 and h.size() == 1:
		assert_lt(f[0].index, h[0].index, "flavour before hype")


func test_two_picos_each_count_the_other() -> void:
	var a := TacoFixtures.ingredient(ID)
	var b := TacoFixtures.ingredient(ID)
	var score := TacoFixtures.score([a, b])
	assert_effect_count(score, 1, Event.Type.ADD_ING_FLAVOUR, 10, a, b)
	assert_effect_count(score, 1, Event.Type.ADD_ING_FLAVOUR, 10, b, a)
	assert_effect_count(score, 2, Event.Type.ADD_HYPE, 1)


# ---------------------------------------------------------------- registration


func test_description_is_translated() -> void:
	assert_ingredient_text_translated(ID)


func test_description_wording_matches_cucumber_style() -> void:
	# "per Vegetarian ingredient in the sushi" (no "other"; the wording still excludes itself, like Cucumber).
	assert_eq(tr(ID + "_DESC"), "{f}+10{} flavour and {h}+1{} hype per {veg}Vegetarian{} ingredient in the sushi")
