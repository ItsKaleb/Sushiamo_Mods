extends TacoTest
## Brisket multiplies the flavour of every OTHER Meat by 2.5.

const ID := "INGREDIENT_BRISKET"


func test_other_meat_is_multiplied() -> void:
	var brisket := TacoFixtures.ingredient(ID)
	# Effect-free vanilla ingredients made Meat, so no vanilla synergy is credited to Brisket.
	var beef := TacoFixtures.ingredient("SALMON", {"types": ["MEAT"]})
	var chicken := TacoFixtures.ingredient("SARDINE", {"types": ["MEAT"]})
	var score := TacoFixtures.score([brisket, beef, chicken])
	assert_effect_count(score, 1, Event.Type.MULT_ING_FLAVOUR, 2.5, beef, brisket)
	assert_effect_count(score, 1, Event.Type.MULT_ING_FLAVOUR, 2.5, chicken, brisket)
	assert_no_effect(score, Event.Type.MULT_ING_FLAVOUR, NAN, brisket, null, "Brisket does not multiply itself")
	# No blanket "no ADD_ING_FLAVOUR caused by Brisket" check: vanilla Topping synergies (e.g. Sardine)
	# legitimately fire "because of" Brisket. Brisket's own effect is the MULT checked above.


func test_alone_has_no_effect_and_two_briskets_multiply_each_other_only() -> void:
	var solo := TacoFixtures.score([TacoFixtures.ingredient(ID)])
	assert_no_effect(solo, Event.Type.MULT_ING_FLAVOUR, 2.5)
	# Another Brisket is a Meat, so it IS "another Meat": each multiplies the other, never itself.
	var a := TacoFixtures.ingredient(ID)
	var b := TacoFixtures.ingredient(ID)
	var both := TacoFixtures.score([a, b])
	assert_effect_count(both, 1, Event.Type.MULT_ING_FLAVOUR, 2.5, a, b)
	assert_effect_count(both, 1, Event.Type.MULT_ING_FLAVOUR, 2.5, b, a)
	assert_effect_count(both, 2, Event.Type.MULT_ING_FLAVOUR)


func test_bubble_value_is_multiplied() -> void:
	var brisket := TacoFixtures.ingredient(ID)
	var beef := TacoFixtures.ingredient("BEEF")
	var score := TacoFixtures.score([brisket, beef])
	var start: float = beef.getActualFlavour()
	assert_almost_eq(score.bubble_value(beef), start * 2.5, 0.01, score.dump())


# ---------------------------------------------------------------- registration


func test_description_is_translated() -> void:
	assert_ingredient_text_translated(ID)
