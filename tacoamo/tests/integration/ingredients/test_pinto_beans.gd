extends TacoTest
## Pinto Beans, +25 flavour to each Topping.

const ID := "INGREDIENT_PINTO_BEANS"


func _pinto() -> Ingredient:
	return TacoFixtures.ingredient(ID)


func test_description_is_translated() -> void:
	var res: IngredientRes = GetIngredients.getById(ID)
	var text := tr(res.description)
	assert_ne(text, res.description, "raw key leaked")
	assert_string_contains(text, "+25")
	assert_string_contains(text, "Topping")
	assert_eq(tr(res.name), "Pinto Beans")
	assert_eq(res.getDescription(_pinto()), text)


func test_every_topping_gets_25_linked_to_pinto() -> void:
	var pinto := _pinto()
	var roe := TacoFixtures.ingredient("ROE")
	var avocado := TacoFixtures.ingredient("AVOCADO")
	assert_true(roe.hasType("TOPPING") and avocado.hasType("TOPPING"), "fixture sanity: both are toppings")
	var score := TacoFixtures.score([pinto, roe, avocado])
	assert_effect(score, Event.Type.ADD_ING_FLAVOUR, 25, roe, pinto)
	assert_effect(score, Event.Type.ADD_ING_FLAVOUR, 25, avocado, pinto)
	assert_effect_count(score, 2, Event.Type.ADD_ING_FLAVOUR, 25, null, pinto)


func test_two_pintos_stack_on_a_topping() -> void:
	var a := _pinto()
	var b := _pinto()
	var roe := TacoFixtures.ingredient("ROE")
	var score := TacoFixtures.score([a, b, roe])
	assert_effect(score, Event.Type.ADD_ING_FLAVOUR, 25, roe, a)
	assert_effect(score, Event.Type.ADD_ING_FLAVOUR, 25, roe, b)


func test_bonus_is_part_of_the_bubble() -> void:
	var roe := TacoFixtures.ingredient("ROE")
	var base := TacoFixtures.score([roe]).bubble_value(roe)
	TacoFixtures.start_run()
	var roe2 := TacoFixtures.ingredient("ROE")
	var with_pinto := TacoFixtures.score([_pinto(), roe2])
	var mult: float = ResourcesDB.standardQualityRes.flavourMult
	assert_eq(with_pinto.bubble_value(roe2), base + 25.0 * mult)
