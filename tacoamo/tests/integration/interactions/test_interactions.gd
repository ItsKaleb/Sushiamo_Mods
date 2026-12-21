extends TacoTest
## Cross-item interaction cases, run through the real ScoringCalculator. Observed behaviour is asserted so
## regressions show up.

const BRISKET := "INGREDIENT_BRISKET"
const MINCE := "INGREDIENT_MINCE"
const CORN := "INGREDIENT_CORN_TORTILLA"
const BEANS := "INGREDIENT_REFRIED_BEANS"
const LIME := "INGREDIENT_LIME_WEDGE"
const JALAPENO := "INGREDIENT_JALAPENO"
const SOUR_CREAM := "TOOL_SOUR_CREAM"


func _passes(score: TacoScore, ing: Ingredient) -> int:
	return score.count(Event.Type.SHOW_SCORE_BUBBLE, NAN, ing)


# --- Brisket + another Meat + Corn Tortilla --------------------------------------------------------------------------

## Observed: additive bonuses are applied before multipliers whatever the position in the make, so
## Mince (14 base) with Corn Tortilla (+25) and Brisket (x2.5) is (14 + 25) * 2.5 = 97.5 in every order.
func test_brisket_meat_corn_additive_then_multiplier_regardless_of_order() -> void:
	var orders := [[CORN, BRISKET, MINCE], [BRISKET, MINCE, CORN], [MINCE, CORN, BRISKET], [MINCE, BRISKET, CORN]]
	for order: Array in orders:
		TacoFixtures.start_run("BMC")
		var made := {}
		var ings: Array = []
		for id: String in order:
			var ing := TacoFixtures.ingredient(id)
			made[id] = ing
			ings.append(ing)
		var score := TacoFixtures.score(ings)
		assert_eq(score.bubble_value(made[MINCE]), 97.5, "mince in order %s: %s" % [order, score.dump()])
		assert_eq(score.bubble_value(made[BRISKET]), 50.0, "brisket (25) gets corn +25, is not multiplied by itself: %s" % [order])
		assert_eq(score.bubble_value(made[CORN]), 5.0, "corn keeps its own base (5): %s" % [order])


# --- Refried Beans + Sour Cream + Spicy topping -------------------------------------------------------------------

func test_refried_beans_sour_cream_spicy_topping_has_no_infinite_retrigger() -> void:
	var seen_beans_retrigger := false
	for s in 30:
		TacoFixtures.start_run("RSC%d" % s)
		var beans := TacoFixtures.ingredient(BEANS)
		var roe := TacoFixtures.ingredient("ROE", {"modifier": "SPICY"})
		var cream := TacoFixtures.tool(SOUR_CREAM)
		var score := TacoFixtures.score([beans, roe], [cream])
		assert_eq(score.retriggers(roe, cream).size(), 1, "Sour Cream retriggers the Spicy topping exactly once")
		var by_beans := score.retriggers(roe, beans).size()
		assert_lte(by_beans, 1, "Refried Beans roll once per topping")
		assert_eq(_passes(score, roe), 2, "roe has 1 pass + Sour Cream's real retrigger; the beans' replay is no pass: " + score.dump())
		assert_eq(score.retriggers().size(), 1 + by_beans, "nothing else retriggers: " + score.dump())
		assert_effect_count(score, 2 + by_beans, Event.Type.ADD_HYPE, 3, roe)
		if by_beans == 1: seen_beans_retrigger = true
	assert_true(seen_beans_retrigger, "some seed has the beans retrigger as well (Spicy hype 3 times)")


# --- Jalapeno + Sour Cream ----------------------------------------------------------------------------------------

## (The Jalapeno's 1 in 2 rolls are forced to succeed here.)
## The Jalapeno spreads AFTER scoring, so a newly Spicy ingredient is first retriggered by Sour Cream in the NEXT make.
## Only the ADJACENT ingredients get Spicy. [jal, a, b]: only `a` (b is two places away, in every make).
func test_jalapeno_with_sour_cream_retriggers_the_new_spicy_ingredient_next_make() -> void:
	TacoFixtures.start_run("JS")
	force_jalapeno_spread()
	var jal := TacoFixtures.ingredient(JALAPENO)
	var a := TacoFixtures.ingredient("RICE")
	var b := TacoFixtures.ingredient("RICE")
	fill_deck([jal, a, b])
	var cream := TacoFixtures.tool(SOUR_CREAM)
	var first := TacoFixtures.score([jal, a, b], [cream])
	assert_eq(first.retriggers(null, cream).size(), 0, "make 1: nothing is Spicy while scoring: " + first.dump())
	assert_eq(first.count(Event.Type.ADD_HYPE, 3.0), 0, "make 1: no Spicy hype yet")
	play_deferred(first)
	var second := TacoFixtures.score([jal, a, b], [cream])
	assert_eq(second.retriggers(null, cream).size(), 1, "make 2: the Spicy ingredient is retriggered once")
	assert_eq(second.count(Event.Type.ADD_HYPE, 3.0), 2, "make 2: one Spicy ingredient, twice")
	play_deferred(second)
	assert_true(a.hasModifierId("SPICY"))
	assert_false(b.hasModifierId("SPICY"), "b is not adjacent to the Jalapeno")


## [a, jal, b]: both neighbours turn Spicy after make 1 and Sour Cream retriggers both in make 2.
func test_jalapeno_in_the_middle_with_sour_cream_retriggers_both_neighbours_next_make() -> void:
	TacoFixtures.start_run("JS2")
	force_jalapeno_spread()
	var a := TacoFixtures.ingredient("RICE")
	var jal := TacoFixtures.ingredient(JALAPENO)
	var b := TacoFixtures.ingredient("RICE")
	fill_deck([a, jal, b])
	var cream := TacoFixtures.tool(SOUR_CREAM)
	var first := TacoFixtures.score([a, jal, b], [cream])
	assert_eq(first.retriggers(null, cream).size(), 0, "make 1: nothing is Spicy while scoring")
	play_deferred(first)
	assert_true(a.hasModifierId("SPICY") and b.hasModifierId("SPICY"))
	var second := TacoFixtures.score([a, jal, b], [cream])
	assert_eq(second.retriggers(null, cream).size(), 2, "make 2: both Spicy ingredients retrigger once")
	assert_eq(second.count(Event.Type.ADD_HYPE, 3.0), 4, "make 2: two Spicy ingredients, twice each")


# --- Lime Wedge retriggered by Refried Beans -------------------------------------------------------------------------

func test_lime_retriggered_by_refried_beans_loses_one_use_per_make() -> void:
	var seen := false
	for s in 40:
		TacoFixtures.start_run("LB%d" % s)
		var beans := TacoFixtures.ingredient(BEANS)
		var lime := TacoFixtures.ingredient(LIME)
		fill_deck([beans, lime])
		var score := TacoFixtures.score([beans, lime])
		if score.retriggers(lime, beans).is_empty():
			continue
		seen = true
		assert_eq(score.bubble_value(lime), 300.0, "lime's 150 base flavour twice, in its one bubble")
		assert_effect_count(score, 1, Event.Type.ADD_ING_FLAVOUR, 150, lime)   # the replayed base flavour
		assert_effect_count(score, 2, Event.Type.ADD_HYPE, 2, lime)
		play_deferred(score)
		assert_eq(lime.getState("USES"), 1, "only one use consumed by the make")
		break
	assert_true(seen, "some seed makes the beans retrigger the lime")
