extends TacoUnit
## Unit tests for scripts/common/taco_utils.gd: every helper called directly on bare ingredients.
## (tests/integration/common/test_taco_utils.gd covers the same helpers against registered vanilla content.)

const TacoUtils := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/common/taco_utils.gd")


func _ids(items: Array) -> Array:
	var out: Array = []
	for i: Ingredient in items: out.append(i.instanceId)
	return out


# --- type checks -------------------------------------------------------------------------------------------------

func test_type_predicates_read_the_matching_type_id() -> void:
	var cases := {
		"MEXICAN": TacoUtils.isMexican,
		"TOPPING": TacoUtils.isTopping,
		"WRAPPER": TacoUtils.isWrapper,
		"BASE": TacoUtils.isBase,
		"VEGETARIAN": TacoUtils.isVegetarian,
		"MEAT": TacoUtils.isMeat,
	}
	for type_id: String in cases:
		var predicate: Callable = cases[type_id]
		assert_true(predicate.call(ing([type_id])), "%s ingredient matches" % type_id)
		assert_false(predicate.call(ing(["FISH"])), "a FISH ingredient is not %s" % type_id)
		assert_false(predicate.call(ing()), "an ingredient without types is not %s" % type_id)


func test_type_predicates_read_the_resource_types_too() -> void:
	var res := IngredientRes.new()
	res.types = TacoUtils.buildTypes(["WRAPPER"], true)
	var tortilla := ing_of(res)
	assert_true(TacoUtils.isWrapper(tortilla), "type from IngredientRes.types")
	assert_true(TacoUtils.isMexican(tortilla), "MEXICAN appended by buildTypes")
	assert_false(TacoUtils.isBase(tortilla))


# --- buildTypes ---------------------------------------------------------------------------------------------------

func test_buildTypes_order_and_mexican_last() -> void:
	var ids: Array = []
	for t: IngredientTypeRes in TacoUtils.buildTypes(["TOPPING", "VEGETARIAN"], true):
		ids.append(t.id)
	assert_eq(ids, ["TOPPING", "VEGETARIAN", "MEXICAN"])


func test_buildTypes_only_mexican() -> void:
	var types := TacoUtils.buildTypes([], true)
	assert_eq(types.size(), 1)
	assert_eq(types[0].id, TacoUtils.MEXICAN_TYPE_ID)


func test_buildTypes_skips_unknown_ids() -> void:
	var types := TacoUtils.buildTypes(["NOT_A_TYPE", "BASE"], false)
	assert_push_error("unknown ingredient type id 'NOT_A_TYPE'")
	assert_eq(types.size(), 1)
	assert_eq(types[0].id, "BASE")


# --- filterOthers / adjacent ------------------------------------------------------------------------------

func test_filterOthers_applies_the_predicate_to_the_others_only() -> void:
	var me := ing(["MEXICAN"])
	var mex := ing(["MEXICAN"])
	var plain := ing()
	assert_eq(_ids(TacoUtils.filterOthers([me, mex, plain], me, TacoUtils.isMexican)), [mex.instanceId])


func test_adjacent_positions() -> void:
	var a := ing()
	var b := ing()
	var c := ing()
	var all: Array = [a, b, c]
	assert_eq(_ids(TacoUtils.adjacent(all, a)), [b.instanceId], "first: right neighbour only")
	assert_eq(_ids(TacoUtils.adjacent(all, b)), [a.instanceId, c.instanceId], "middle: left first, then right")
	assert_eq(_ids(TacoUtils.adjacent(all, c)), [b.instanceId], "last: left neighbour only, no wrap-around")


func test_adjacent_empty_cases() -> void:
	var a := ing()
	assert_eq(TacoUtils.adjacent([a], a).size(), 0, "alone")
	assert_eq(TacoUtils.adjacent([a], ing()).size(), 0, "not in the list")
	assert_eq(TacoUtils.adjacent([], a).size(), 0, "empty list")


func test_adjacent_finds_me_by_instance_id() -> void:
	var a := ing()
	var b := ing()
	assert_eq(_ids(TacoUtils.adjacent([a, b], clone(b))), [a.instanceId])


# --- modifiers ----------------------------------------------------------------------------------------------------

func test_isSpicyOrExtraSpicy() -> void:
	assert_true(TacoUtils.isSpicyOrExtraSpicy(ing([], [TacoUtils.SPICY_MODIFIER_ID])))
	assert_true(TacoUtils.isSpicyOrExtraSpicy(ing([], [TacoUtils.EXTRA_SPICY_MODIFIER_ID])))
	assert_true(TacoUtils.isSpicyOrExtraSpicy(ing([], ["SALTY", TacoUtils.SPICY_MODIFIER_ID])))
	assert_false(TacoUtils.isSpicyOrExtraSpicy(ing([], ["SALTY"])))
	assert_false(TacoUtils.isSpicyOrExtraSpicy(ing()))


# --- randomChance -------------------------------------------------------------------------------------------------

func test_randomChance_denominator_one_or_less_is_always_true_and_rolls_nothing() -> void:
	TacoFixtures.reseed("UNIT")
	var first := SushiRand.chance(RandBucket.Type.INGREDIENT_MODIFIER_EFFECT, 0.5)
	TacoFixtures.reseed("UNIT")
	for d: int in [1, 0, -3]:
		assert_true(TacoUtils.randomChance(d), "denominator %d" % d)
	assert_eq(SushiRand.chance(RandBucket.Type.INGREDIENT_MODIFIER_EFFECT, 0.5), first, "no number of the stream was used")


func test_randomChance_follows_the_seeded_stream() -> void:
	TacoFixtures.reseed("UNIT")
	var expected: Array = []
	for i in 20: expected.append(SushiRand.chance(RandBucket.Type.INGREDIENT_MODIFIER_EFFECT, 0.25))
	TacoFixtures.reseed("UNIT")
	var got: Array = []
	for i in 20: got.append(TacoUtils.randomChance(4))
	assert_eq(got, expected, "randomChance(4) == SushiRand.chance(INGREDIENT_MODIFIER_EFFECT, 1/4)")


# --- tickUses -----------------------------------------------------------------------------------------------------

func _deck_over_minimum(real: Ingredient) -> void:
	var deck := RunData.getMasterDeck()
	deck.append(real)
	for i in 30: deck.append(ing())


func test_tickUses_below_max_only_counts() -> void:
	var real := ing()
	var me := clone(real)
	var events := TacoUtils.tickUses(me, 3, "USES", "")
	assert_eq(types_of(events), [Event.Type.DEFERRED], "only the persistent counter change")
	assert_eq(me.state["USES"], 1, "clone counted now")
	assert_false(real.state.has("USES"), "real item untouched until the event is played")
	play_deferred(events)
	assert_eq(real.state["USES"], 1, "real item counted when played")


func test_tickUses_at_max_destroys() -> void:
	var real := ing()
	real.state["USES"] = 2
	_deck_over_minimum(real)
	var me := clone(real)
	var events := TacoUtils.tickUses(me, 3, "USES", "")
	assert_eq(types_of(events), [Event.Type.DEFERRED, Event.Type.CARD_TEXT_SHAKE, Event.Type.DESTROY_CARD, Event.Type.DEFERRED])
	assert_eq(one(events, Event.Type.DESTROY_CARD).args["card_id"], real.instanceId)
	play_deferred(events)
	assert_false(RunData.getMasterDeck().has(real), "removed from the run")
	assert_eq(real.state["USES"], 3)


func test_tickUses_wraps_the_message_once() -> void:
	var real := ing()
	_deck_over_minimum(real)
	var events := TacoUtils.tickUses(clone(real), 1, "USES", "TACO_UNIT_MSG")
	assert_eq(one(events, Event.Type.CARD_TEXT_SHAKE).args["text"], TextUtil.destroy("TACO_UNIT_MSG"))


## The used-up strings are plain text: tickUses adds the {destroy} effect, so a key that carried it too would show
## the tag twice.
func test_used_up_strings_carry_no_destroy_tag() -> void:
	for key: String in ["INGREDIENT_LIME_WEDGE_MSG_USED_UP", "INGREDIENT_JALAPENO_MSG_USED_UP", "INGREDIENT_HABANERO_MSG_USED_UP"]:
		var text := String(TranslationServer.translate(key))
		assert_ne(text, key, "%s is translated" % key)
		assert_false(text.contains("{destroy}"), "%s: %s" % [key, text])


func test_tickUses_at_max_with_a_small_deck_does_not_destroy() -> void:
	var real := ing()
	real.state["USES"] = 4
	RunData.getMasterDeck().append(real)
	var me := clone(real)
	var events := TacoUtils.tickUses(me, 5, "USES", "")
	assert_eq(types_of(events), [Event.Type.DEFERRED, Event.Type.CARD_TEXT_SHAKE], "error text, no destroy")
	assert_eq(of_type(events, Event.Type.DESTROY_CARD).size(), 0)


func test_tickUses_without_real_item_removes_me() -> void:
	var me := ing()
	me.state["USES"] = 0
	_deck_over_minimum(me)
	var events := TacoUtils.tickUses(me, 1, "USES", "")
	play_deferred(events)
	assert_false(RunData.getMasterDeck().has(me))


func test_tickUses_missing_state_counts_from_zero() -> void:
	var me := ing()
	me.state.erase("COUNT")
	TacoUtils.tickUses(me, 10, "COUNT", "")
	assert_eq(me.state["COUNT"], 1)


# --- colorize / images ----------------------------------------------------------------------------------------------

func test_colorize_single_opaque_pixel_becomes_the_tint() -> void:
	var img := Image.create(1, 1, false, Image.FORMAT_RGBA8)
	img.set_pixel(0, 0, Color(0.2, 0.5, 0.9, 1.0))
	var tint := Color(0.8, 0.4, 0.1)
	TacoUtils.colorize(img, tint)
	var c := img.get_pixel(0, 0)
	assert_almost_eq(c.r, tint.r, 0.01)
	assert_almost_eq(c.g, tint.g, 0.01)
	assert_almost_eq(c.b, tint.b, 0.01)
	assert_almost_eq(c.a, 1.0, 0.01)


func test_colorize_leaves_transparent_pixels_alone() -> void:
	var img := Image.create(2, 1, false, Image.FORMAT_RGBA8)
	img.set_pixel(0, 0, Color(1, 0, 0, 0))
	img.set_pixel(1, 0, Color(0.5, 0.5, 0.5, 1))
	TacoUtils.colorize(img, Color.BLUE)
	assert_eq(img.get_pixel(0, 0), Color(1, 0, 0, 0))


func test_colorize_keeps_brightness_order() -> void:
	var img := Image.create(3, 1, false, Image.FORMAT_RGBA8)
	img.set_pixel(0, 0, Color(0.1, 0.1, 0.1, 1))
	img.set_pixel(1, 0, Color(0.5, 0.5, 0.5, 1))
	img.set_pixel(2, 0, Color(0.9, 0.9, 0.9, 1))
	TacoUtils.colorize(img, Color(0.2, 0.6, 0.3))
	var dark := img.get_pixel(0, 0).get_luminance()
	var mid := img.get_pixel(1, 0).get_luminance()
	var light := img.get_pixel(2, 0).get_luminance()
	assert_lt(dark, mid)
	assert_lt(mid, light)


func test_loadImage_reads_a_mod_png() -> void:
	var img := TacoUtils.loadImage("res://mods-unpacked/ItsKaleb-Tacoamo/assets/ingredients/flour_tortilla.png")
	assert_gt(img.get_width(), 0)
	assert_gt(img.get_height(), 0)


func test_loadImage_missing_file_pushes_an_error() -> void:
	TacoUtils.loadImage("res://mods-unpacked/ItsKaleb-Tacoamo/assets/does_not_exist.png")
	assert_engine_error("buffer_size == 0")   # Image.load_png_from_buffer on the empty byte array
	assert_push_error("could not load")


func test_loadColorizedIcon_quarter_turns_wrap_around() -> void:
	const PATH := "res://mods-unpacked/ItsKaleb-Tacoamo/assets/ingredients/flour_tortilla.png"
	var zero := TacoUtils.loadColorizedIcon(PATH, Color.RED, 0).get_image()
	var four := TacoUtils.loadColorizedIcon(PATH, Color.RED, 4).get_image()
	var minus_three := TacoUtils.loadColorizedIcon(PATH, Color.RED, -3).get_image()
	var one_turn := TacoUtils.loadColorizedIcon(PATH, Color.RED, 1).get_image()
	assert_eq(four.get_data(), zero.get_data(), "4 turns == 0 turns")
	assert_eq(minus_three.get_data(), one_turn.get_data(), "-3 turns == 1 turn")
	assert_eq(zero.get_format(), Image.FORMAT_RGBA8)
