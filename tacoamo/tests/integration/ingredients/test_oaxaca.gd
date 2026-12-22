extends TacoTest
## Oaxaca gives +50 flavour to each other Meat.

const ID := "INGREDIENT_OAXACA"


func test_meat_targets_get_50() -> void:
	var oaxaca := TacoFixtures.ingredient(ID)
	var beef := TacoFixtures.ingredient("BEEF")
	var chicken := TacoFixtures.ingredient("CHICKEN")
	var score := TacoFixtures.score([oaxaca, beef, chicken])
	assert_effect_count(score, 1, Event.Type.ADD_ING_FLAVOUR, 50, beef, oaxaca)
	assert_effect_count(score, 1, Event.Type.ADD_ING_FLAVOUR, 50, chicken, oaxaca)
	assert_no_effect(score, Event.Type.ADD_ING_FLAVOUR, NAN, oaxaca, oaxaca)


func test_meat_mexican_topping_is_a_target_too() -> void:
	var oaxaca := TacoFixtures.ingredient(ID)
	var mince := TacoFixtures.ingredient("INGREDIENT_MINCE")
	var score := TacoFixtures.score([oaxaca, mince])
	assert_effect_count(score, 1, Event.Type.ADD_ING_FLAVOUR, 50, mince, oaxaca)


func test_two_oaxacas_are_not_meat_targets_of_each_other() -> void:
	var a := TacoFixtures.ingredient(ID)
	var b := TacoFixtures.ingredient(ID)
	var score := TacoFixtures.score([a, b])
	assert_no_effect(score, Event.Type.ADD_ING_FLAVOUR, 50.0)


# ---------------------------------------------------------------- registration


func test_description_is_translated() -> void:
	assert_ingredient_text_translated(ID)
