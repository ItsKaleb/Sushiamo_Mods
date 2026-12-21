extends TacoTest
## Tomatillo gives +20 flavour to itself per OTHER Vegetarian.

const ID := "INGREDIENT_TOMATILLO"


func test_per_other_vegetarian() -> void:
	var tomatillo := TacoFixtures.ingredient(ID)
	var cuc := TacoFixtures.ingredient("CUCUMBER")
	var radish := TacoFixtures.ingredient("RADISH")
	var score := TacoFixtures.score([tomatillo, cuc, radish])
	assert_effect_count(score, 1, Event.Type.ADD_ING_FLAVOUR, 20, tomatillo, cuc)
	assert_effect_count(score, 1, Event.Type.ADD_ING_FLAVOUR, 20, tomatillo, radish)
	assert_eq(score.total(Event.Type.ADD_ING_FLAVOUR, tomatillo), 40.0, score.dump())
	assert_no_effect(score, Event.Type.ADD_HYPE, NAN, null, tomatillo, "no hype from Tomatillo")


# ---------------------------------------------------------------- registration


func test_description_is_translated() -> void:
	assert_ingredient_text_translated(ID)
