extends TacoTest
## Mince gives +25 flavour to each other Vegetarian (base flavour 14).

const ID := "INGREDIENT_MINCE"


func test_vegetarian_targets_get_25() -> void:
	var mince := TacoFixtures.ingredient(ID)
	var cuc := TacoFixtures.ingredient("CUCUMBER")
	var radish := TacoFixtures.ingredient("RADISH")
	var score := TacoFixtures.score([mince, cuc, radish])
	assert_effect_count(score, 1, Event.Type.ADD_ING_FLAVOUR, 25, cuc, mince)
	assert_effect_count(score, 1, Event.Type.ADD_ING_FLAVOUR, 25, radish, mince)
	assert_no_effect(score, Event.Type.ADD_ING_FLAVOUR, NAN, mince, mince, "nothing to itself")


func test_two_minces_and_a_vegetarian_mexican_topping() -> void:
	# Mince is MEAT (not Vegetarian), so Minces never target each other.
	var mince := TacoFixtures.ingredient(ID)
	var mince2 := TacoFixtures.ingredient(ID)
	var tomatillo := TacoFixtures.ingredient("INGREDIENT_TOMATILLO")
	var score := TacoFixtures.score([mince, mince2, tomatillo])
	assert_effect_count(score, 1, Event.Type.ADD_ING_FLAVOUR, 25, tomatillo, mince)
	assert_effect_count(score, 1, Event.Type.ADD_ING_FLAVOUR, 25, tomatillo, mince2)
	assert_no_effect(score, Event.Type.ADD_ING_FLAVOUR, 25.0, mince, mince2)


# ---------------------------------------------------------------- registration


func test_description_is_translated() -> void:
	assert_ingredient_text_translated(ID)


func test_description_says_plus_25() -> void:
	assert_eq(tr(ID + "_DESC"), "{f}+25{} flavour to each {veg}Vegetarian{} ingredient")


func test_bubble_value_of_mince_and_target() -> void:
	var mince := TacoFixtures.ingredient(ID)
	var cuc := TacoFixtures.ingredient("CUCUMBER")
	var score := TacoFixtures.score([mince, cuc])
	assert_eq(score.bubble_value(mince), 14.0, "base flavour 14")
	assert_eq(score.bubble_value(cuc), float(cuc.data.baseFlavour) + 25.0, score.dump())
