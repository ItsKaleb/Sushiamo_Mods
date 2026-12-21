extends TacoTest
## Flour, Corn and Black Corn Tortilla.

const FLOUR := "INGREDIENT_FLOUR_TORTILLA"
const CORN := "INGREDIENT_CORN_TORTILLA"
const BLACK := "INGREDIENT_BLACK_CORN_TORTILLA"

const ADD := Event.Type.ADD_ING_FLAVOUR
const MULT := Event.Type.MULT_ING_FLAVOUR


## A vanilla ingredient that counts as Mexican through `additionalTypes`.
func _mex(res_id: String = "SARDINE") -> Ingredient:
	return TacoFixtures.ingredient(res_id, {"types": ["MEXICAN"]})


func _plain(res_id: String = "UNI") -> Ingredient:
	return TacoFixtures.ingredient(res_id)


# ---------------------------------------------------------------- Flour Tortilla

func test_flour_plus_10_per_other_mexican() -> void:
	var flour := TacoFixtures.ingredient(FLOUR)
	var m1 := _mex("SARDINE")
	var m2 := _mex("SALMON")
	var plain := _plain()
	var score := TacoFixtures.score([flour, m1, m2, plain])
	assert_effect_count(score, 2, ADD, 10, flour)
	assert_effect(score, ADD, 10, flour, m1)
	assert_effect(score, ADD, 10, flour, m2)
	assert_eq(score.total(ADD, flour), 20.0)
	assert_effect_count(score, 0, ADD, NAN, plain)
	assert_effect_count(score, 0, ADD, NAN, m1)
	assert_effect_count(score, 0, ADD, NAN, m2)
	assert_effect_count(score, 0, MULT, NAN, flour, flour)


func test_flour_ignores_vanilla_ingredients() -> void:
	var flour := TacoFixtures.ingredient(FLOUR)
	var score := TacoFixtures.score([flour, _plain("UNI"), _plain("UNI")])
	assert_eq(score.count(ADD, NAN, flour), 0, score.dump())


# ---------------------------------------------------------------- Corn Tortilla

func test_corn_plus_25_to_other_mexican_only() -> void:
	var corn := TacoFixtures.ingredient(CORN)
	var m1 := _mex("SARDINE")
	var m2 := _mex("SALMON")
	var plain := _plain()
	var score := TacoFixtures.score([corn, m1, m2, plain])
	assert_effect_count(score, 1, ADD, 25, m1, corn)
	assert_effect_count(score, 1, ADD, 25, m2, corn)
	assert_effect_count(score, 2, ADD, 25)
	assert_eq(score.count(ADD, NAN, plain), 0, score.dump())
	assert_eq(score.count(ADD, NAN, corn), 0, "does not buff itself")
	assert_eq(score.count(MULT, NAN, null, corn), 0)


func test_corn_bubble_values() -> void:
	var corn := TacoFixtures.ingredient(CORN)
	var m := _mex("SARDINE")
	var score := TacoFixtures.score([corn, m])
	assert_eq(score.bubble_value(m), float(m.data.baseFlavour) + 25.0, score.dump())


# ---------------------------------------------------------------- Black Corn Tortilla

func test_black_corn_x2_to_other_mexican_only() -> void:
	var black := TacoFixtures.ingredient(BLACK)
	var m1 := _mex("SARDINE")
	var m2 := _mex("SALMON")
	var plain := _plain()
	var score := TacoFixtures.score([black, m1, m2, plain])
	assert_effect_count(score, 1, MULT, 2.0, m1, black)
	assert_effect_count(score, 1, MULT, 2.0, m2, black)
	assert_eq(score.count(MULT, 2.0), 2, score.dump())
	assert_eq(score.count(MULT, NAN, plain, black), 0, score.dump())
	assert_eq(score.count(MULT, NAN, black, black), 0, "does not multiply itself")
	assert_eq(score.count(ADD, NAN, null, black), 0, "multiplier, not additive")


func test_black_corn_same_event_shape_as_vanilla_multiplier() -> void:
	# Vanilla Rice: multIngFlavour(2).becauseOf(me).to(target). A SYNERGY_EFFECT from the tortilla to the
	# target's bubble precedes the MULT_ING_FLAVOUR, exactly like the vanilla builder produces.
	var black := TacoFixtures.ingredient(BLACK)
	var m := _mex("SARDINE")
	var score := TacoFixtures.score([black, m])
	var found := score.effects(MULT, 2.0, m, black)
	assert_eq(found.size(), 1, score.dump())
	var idx: int = found[0]["index"]
	var syn: Event = score.events[idx - 1]
	assert_eq(syn.type, Event.Type.SYNERGY_EFFECT)
	assert_eq(syn.args["from_ids"], [black.instanceId])
	assert_eq(syn.args["to_id"], m.instanceId)


func test_black_corn_bubble_value_doubled() -> void:
	var black := TacoFixtures.ingredient(BLACK)
	var m := _mex("SARDINE")
	var score := TacoFixtures.score([black, m])
	var expected: float = float(m.data.baseFlavour) * 2.0
	assert_eq(score.bubble_value(m), expected, score.dump())


# ---------------------------------------------------------------- combinations

func test_flour_and_corn_affect_each_other() -> void:
	var flour := TacoFixtures.ingredient(FLOUR)
	var corn := TacoFixtures.ingredient(CORN)
	var score := TacoFixtures.score([flour, corn])
	# Corn gives the (Mexican) flour +25; flour sees one other Mexican (corn) and gives itself +10.
	assert_effect_count(score, 1, ADD, 25, flour, corn)
	assert_effect_count(score, 1, ADD, 10, flour, corn)
	assert_eq(score.total(ADD, flour), 35.0, score.dump())
	assert_eq(score.count(ADD, NAN, corn), 0, "corn is not buffed by flour")


func test_black_corn_and_corn_affect_each_other() -> void:
	var corn := TacoFixtures.ingredient(CORN)
	var black := TacoFixtures.ingredient(BLACK)
	var score := TacoFixtures.score([corn, black])
	assert_effect_count(score, 1, ADD, 25, black, corn)
	assert_effect_count(score, 1, MULT, 2.0, corn, black)
	assert_eq(score.count(ADD, NAN, corn), 0)
	assert_eq(score.count(MULT, NAN, black), 0)


func test_two_flours_buff_each_other() -> void:
	var f1 := TacoFixtures.ingredient(FLOUR)
	var f2 := TacoFixtures.ingredient(FLOUR)
	var score := TacoFixtures.score([f1, f2])
	assert_effect_count(score, 1, ADD, 10, f1, f2)
	assert_effect_count(score, 1, ADD, 10, f2, f1)
	assert_eq(score.count(ADD, NAN, f1, f1), 0)


func test_acceptance_tortilla_two_mexican_one_vanilla() -> void:
	for id in [FLOUR, CORN, BLACK]:
		TacoFixtures.start_run()
		var tort := TacoFixtures.ingredient(id)
		var m1 := _mex("SARDINE")
		var m2 := _mex("SALMON")
		var plain := _plain()
		var score := TacoFixtures.score([tort, m1, m2, plain])
		match id:
			FLOUR:
				assert_eq(score.total(ADD, tort), 20.0, id)
				assert_eq(score.count(ADD, NAN, plain), 0, id)
			CORN:
				assert_eq(score.count(ADD, 25.0), 2, id)
				assert_eq(score.count(ADD, NAN, plain), 0, id)
			BLACK:
				assert_eq(score.count(MULT, 2.0), 2, id)
				assert_eq(score.count(MULT, 2.0, plain), 0, id)


# ---------------------------------------------------------------- wording

func test_descriptions_match_vanilla_wording() -> void:
	assert_eq(tr(FLOUR + "_DESC"), "{f}+10{} flavour per {mex}Mexican{} ingredient in the sushi")
	assert_eq(tr(CORN + "_DESC"), "{f}+25{} flavour to other {mex}Mexican{} ingredients")
	assert_eq(tr(BLACK + "_DESC"), "{*f}x2{} flavour to other {mex}Mexican{} ingredients")


# ---------------------------------------------------------------- Black Corn Tortilla must not retrigger itself
# Nothing in the mod makes the Black Corn Tortilla a
# retrigger target of Refried Beans (it is a Wrapper, not a Topping) and its effect never targets itself; the
# only retriggers a plain Black Corn Tortilla can get are vanilla ones (its own Salty/Seasoned modifier, or Sour
# Cream Bowl once a Jalapeno made it Spicy). These tests pin the Tacoamo side.

func _black_retrigger_scene(seed_text: String) -> Array:
	TacoFixtures.start_run(seed_text)
	var black := TacoFixtures.ingredient(BLACK)
	var beans := TacoFixtures.ingredient("INGREDIENT_REFRIED_BEANS", {"modifier": "SALTY"})
	var tomatillo := TacoFixtures.ingredient("INGREDIENT_TOMATILLO")
	var pico := TacoFixtures.ingredient("INGREDIENT_PICO_DE_GALLO")
	var pinto := TacoFixtures.ingredient("INGREDIENT_PINTO_BEANS")
	var corn := TacoFixtures.ingredient(CORN)
	return [black, [black, beans, tomatillo, pico, pinto, corn]]


func test_black_corn_is_never_a_retrigger_target_of_refried_beans() -> void:
	for s in 60:
		var scene := _black_retrigger_scene("BCT%d" % s)
		var black: Ingredient = scene[0]
		var score := TacoFixtures.score(scene[1])
		assert_eq(score.retriggers(black).size(), 0, "seed %d: %s" % [s, score.dump()])
		assert_eq(score.count(Event.Type.SHOW_SCORE_BUBBLE, NAN, black), 1, "Black Corn is scored exactly once")
		assert_eq(score.count(MULT, NAN, black, black), 0, "never multiplies itself")


func test_black_corn_is_not_a_topping_so_refried_beans_does_not_roll_for_it() -> void:
	TacoFixtures.start_run("BCT-DICE")
	var black := TacoFixtures.ingredient(BLACK)
	var beans := TacoFixtures.ingredient("INGREDIENT_REFRIED_BEANS")
	var score := TacoFixtures.score([black, beans])
	assert_false(TacoUtils.isTopping(black))
	assert_eq(score.count(Event.Type.DICE_ROLL_CHECK, NAN, beans) + score.count(Event.Type.DICE_ROLL_CHECK_FAST, NAN, beans), 0, score.dump())
	assert_eq(score.retriggers().size(), 0, score.dump())


func test_black_corn_effect_applies_to_the_retriggered_toppings_bubble_not_to_itself() -> void:
	# When Refried Beans retrigger a Mexican topping, Black Corn's x2 applies to THAT topping's one bubble, which holds both
	# passes (same total as a x2 on each pass), and never to the Black Corn Tortilla.
	var checked := false
	for s in 40:
		TacoFixtures.start_run("BCP%d" % s)
		var black := TacoFixtures.ingredient(BLACK)
		var beans := TacoFixtures.ingredient("INGREDIENT_REFRIED_BEANS")
		var tomatillo := TacoFixtures.ingredient("INGREDIENT_TOMATILLO")
		var score := TacoFixtures.score([black, beans, tomatillo])
		var retriggered: int = score.retriggers(tomatillo, beans).size()
		assert_eq(score.count(MULT, 2.0, tomatillo, black), 1, "one x2 on the combined bubble: " + score.dump())
		assert_eq(score.count(MULT, NAN, black), 0, "Black Corn Tortilla is never multiplied by itself")
		assert_eq(score.retriggers(black).size(), 0)
		if retriggered == 1: checked = true
	assert_true(checked, "at least one seed retriggered the tomatillo")


# ---------------------------------------------------------------- icons: one PNG, colourized and turned

const FLOUR_PNG := "res://mods-unpacked/ItsKaleb-Tacoamo/assets/ingredients/flour_tortilla.png"
const CornRes := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/ingredients/corn_tortilla_res.gd")
const BlackRes := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/ingredients/black_corn_tortilla_res.gd")


## Alpha-weighted average colour of the opaque pixels.
func _average(img: Image) -> Color:
	var sum := Color(0, 0, 0, 0)
	var weight := 0.0
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			sum += Color(c.r * c.a, c.g * c.a, c.b * c.a, 0)
			weight += c.a
	return Color(sum.r / weight, sum.g / weight, sum.b / weight)


func test_all_three_tortillas_use_the_flour_png() -> void:
	assert_eq(CornRes.ICON_PATH, FLOUR_PNG)
	assert_eq(BlackRes.ICON_PATH, FLOUR_PNG)
	assert_eq(CornRes.ICON_QUARTER_TURNS, 1, "corn: 90 degrees")
	assert_eq(BlackRes.ICON_QUARTER_TURNS, 2, "black corn: 180 degrees")
	var flour_size := TacoUtils.loadImage(FLOUR_PNG).get_size()
	for id in [FLOUR, CORN, BLACK]:
		var icon := GetIngredients.getById(id).icon
		assert_not_null(icon, id)
		assert_eq(Vector2i(icon.get_size()), flour_size, "%s icon is the flour PNG's size" % id)


func test_icons_take_the_hue_of_their_tint() -> void:
	# Pixels of average brightness become exactly the tint and highlights blend towards white, so the whole icon
	# averages to the tint's hue, lighter than the tint (by more for a dark tint: its highlights span a longer way
	# to white). The near-black purple must still read clearly darker than the yellow corn.
	var lum := {}
	for res: GDScript in [CornRes, BlackRes]:
		var img := TacoUtils.loadColorizedIcon(FLOUR_PNG, res.ICON_TINT, res.ICON_QUARTER_TURNS).get_image()
		var avg := _average(img)
		var tint: Color = res.ICON_TINT
		assert_almost_eq(avg.h, tint.h, 0.02, "%s hue (%s vs tint %s)" % [res.ID, avg, tint])
		assert_gt(avg.get_luminance(), tint.get_luminance() - 0.01, "%s is not darker than its tint" % res.ID)
		lum[res] = avg.get_luminance()
	assert_lt(lum[BlackRes] + 0.3, lum[CornRes], "black corn icon is much darker than corn (%s)" % lum)


func test_turning_changes_the_picture() -> void:
	# The disguise only works if the drawing is not symmetric: the turned icons must differ from the unturned one.
	for res: GDScript in [CornRes, BlackRes]:
		var turned := TacoUtils.loadColorizedIcon(FLOUR_PNG, res.ICON_TINT, res.ICON_QUARTER_TURNS).get_image()
		var flat := TacoUtils.loadColorizedIcon(FLOUR_PNG, res.ICON_TINT, 0).get_image()
		assert_ne(turned.get_data(), flat.get_data(), "%s icon is turned" % res.ID)
