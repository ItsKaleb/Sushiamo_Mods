extends TacoTest
## Tests for scripts/common/taco_utils.gd (TacoUtils).

# --- helpers ---------------------------------------------------------------------------------

## Scoring clone of a real ingredient, set up exactly like ScoringCalculator does.
func _clone(real: Ingredient) -> Ingredient:
	var c: Ingredient = real.duplicate()
	c.instanceId = real.instanceId
	c.realItem = real
	c.state = real.state.duplicate(true)
	c.modifiers = real.modifiers.duplicate()
	return c


## Plays the DEFERRED events (in order), like the events processor would.
func _play(events: Array[Event]) -> void:
	for e in events:
		if e.type == Event.Type.DEFERRED:
			e.args["callable"].call()


func _count_type(events: Array[Event], type: Event.Type) -> int:
	var n := 0
	for e in events:
		if e.type == type: n += 1
	return n


## Puts `real` plus `extra` filler ingredients in the master deck.
func _fill_deck(real: Ingredient, extra: int) -> void:
	var deck := RunData.getMasterDeck()
	deck.append(real)
	for i in extra:
		deck.append(TacoFixtures.ingredient("RICE"))


## One "use": scoring clone -> tickUses -> play the deferred events. Returns the events.
func _use(real: Ingredient, max_uses: int, key: String = "USES", msg: String = "TACO_TEST_MSG") -> Array[Event]:
	var clone := _clone(real)
	var events := TacoUtils.tickUses(clone, max_uses, key, msg)
	_play(events)
	return events


# --- types -----------------------------------------------------------------------------------


func test_matches_vanilla_type_ids_for_every_ingredient() -> void:
	for res: IngredientRes in ResourcesDB.allIngredients:
		var ing := Ingredient.new(res, ResourcesDB.standardQualityRes)
		assert_eq(TacoUtils.isTopping(ing), ing.hasType(IdDB.IngredientTypeID.TOPPING), res.id)
		assert_eq(TacoUtils.isWrapper(ing), ing.hasType(IdDB.IngredientTypeID.WRAPPER), res.id)
		assert_eq(TacoUtils.isBase(ing), ing.hasType(IdDB.IngredientTypeID.BASE), res.id)
		assert_eq(TacoUtils.isVegetarian(ing), ing.hasType(IdDB.IngredientTypeID.VEGETARIAN), res.id)
		assert_eq(TacoUtils.isMeat(ing), ing.hasType(IdDB.IngredientTypeID.MEAT), res.id)


# --- buildTypes ------------------------------------------------------------------------------


func test_buildTypes_result_works_as_ingredient_res_types() -> void:
	var res := IngredientRes.new()
	res.id = "TACO_TEST_ING"
	res.types = TacoUtils.buildTypes(["BASE"], true)
	var ing := Ingredient.new(res, ResourcesDB.standardQualityRes)
	assert_true(ing.hasType("MEXICAN"))
	assert_true(TacoUtils.isMexican(ing))
	assert_true(TacoUtils.isBase(ing))
	assert_eq(res.types[0].id, "BASE", "types[0] stays the vanilla type")


# --- randomness ------------------------------------------------------------------------------

func test_randomChance_rate_is_roughly_one_in_denominator() -> void:
	TacoFixtures.reseed("RATE_SEED")
	var hits := 0
	for i in 2000:
		if TacoUtils.randomChance(4): hits += 1
	assert_between(hits, 400, 600, "about 25% of 2000")


# --- tickUses --------------------------------------------------------------------------------


func test_tickUses_counter_persists_across_makes_and_destroys_exactly_at_max() -> void:
	var real := TacoFixtures.ingredient("RICE")
	_fill_deck(real, 6)
	var deck := RunData.getMasterDeck()
	var max_uses := 3
	for use in range(1, max_uses):
		var events := _use(real, max_uses)
		assert_eq(real.getState("USES"), use, "counter after use %d" % use)
		assert_eq(_count_type(events, Event.Type.DESTROY_CARD), 0, "no destroy before max (use %d)" % use)
		assert_eq(_count_type(events, Event.Type.CARD_TEXT_SHAKE), 0, "no popup before max (use %d)" % use)
		assert_true(deck.has(real), "still in the pantry after use %d" % use)
	var last := _use(real, max_uses)
	assert_eq(real.getState("USES"), max_uses)
	assert_eq(_count_type(last, Event.Type.DESTROY_CARD), 1, "exactly one destroy at max")
	assert_eq(_count_type(last, Event.Type.CARD_TEXT_SHAKE), 1)
	assert_false(deck.has(real), "removed from the run when the deferred event is played")
	assert_eq(deck.size(), 6)


func test_tickUses_uses_the_given_state_key_only() -> void:
	var real := TacoFixtures.ingredient("RICE", {"state": {"OTHER": 7}})
	_fill_deck(real, 6)
	_use(real, 3, "MY_KEY")
	assert_eq(real.getState("MY_KEY"), 1)
	assert_eq(real.getState("OTHER"), 7, "other state untouched")
	assert_eq(real.state.size(), 2)


func test_tickUses_separate_ingredients_have_separate_counters() -> void:
	var a := TacoFixtures.ingredient("RICE")
	var b := TacoFixtures.ingredient("RICE")
	_fill_deck(a, 6)
	RunData.getMasterDeck().append(b)
	_use(a, 3)
	_use(a, 3)
	_use(b, 3)
	assert_eq(a.getState("USES"), 2)
	assert_eq(b.getState("USES"), 1)


func test_tickUses_deck_at_minimum_does_not_destroy_and_retries_next_time() -> void:
	var real := TacoFixtures.ingredient("RICE")
	_fill_deck(real, Config.MIN_PANTRY_SIZE - 1)
	assert_false(RunData.isDeckOverTheMinimumLimit(), "precondition: deck at its minimum")
	var events := _use(real, 1)
	assert_eq(_count_type(events, Event.Type.DESTROY_CARD), 0, "protected by the minimum pantry size")
	assert_eq(_count_type(events, Event.Type.CARD_TEXT_SHAKE), 1, "shows the pantry-too-small text")
	assert_true(RunData.getMasterDeck().has(real))
	assert_eq(real.getState("USES"), 1, "the use was still counted")
	RunData.getMasterDeck().append(TacoFixtures.ingredient("RICE"))
	var again := _use(real, 1)
	assert_eq(_count_type(again, Event.Type.DESTROY_CARD), 1, "destroyed once the pantry is big enough")
	assert_false(RunData.getMasterDeck().has(real))


func test_tickUses_returns_typed_event_array() -> void:
	var real := TacoFixtures.ingredient("RICE")
	_fill_deck(real, 6)
	assert_true(TacoUtils.tickUses(_clone(real), 3, "USES", "MSG").is_typed())


# --- adjacent ---------------------------------------------------------------------------------------------

func _adj_ids(list: Array) -> Array[int]:
	var out: Array[int] = []
	for i: Ingredient in list: out.append(i.instanceId)
	return out


func test_adjacent_matches_clones_by_instance_id_and_keeps_disabled_neighbours() -> void:
	var a := TacoFixtures.ingredient("RICE", {"disabled": true})
	var b := TacoFixtures.ingredient("RICE")
	var c := TacoFixtures.ingredient("RICE")
	var clone_b := _clone(b)
	assert_eq(_adj_ids(TacoUtils.adjacent([a, clone_b, c], b)), [a.instanceId, c.instanceId] as Array[int])


# --- colorize / loadColorizedImage ------------------------------------------------------------------

## 3x1 image: dark, mid and light grey (luminance 0.2 / 0.5 / 0.8, average 0.5), plus a transparent 4th pixel.
func _greys() -> Image:
	var img := Image.create(4, 1, false, Image.FORMAT_RGBAF)
	img.set_pixel(0, 0, Color(0.2, 0.2, 0.2, 1.0))
	img.set_pixel(1, 0, Color(0.5, 0.5, 0.5, 1.0))
	img.set_pixel(2, 0, Color(0.8, 0.8, 0.8, 0.5))
	img.set_pixel(3, 0, Color(0.9, 0.1, 0.1, 0.0))
	return img


func _assert_color_eq(got: Color, want: Color, what: String) -> void:
	assert_true(got.is_equal_approx(want), "%s: got %s, want %s" % [what, got, want])


func test_colorize_keeps_shading_and_alpha() -> void:
	var img := _greys()
	var tint := Color(0.4, 0.2, 0.6)
	TacoUtils.colorize(img, tint)
	# Average luminance (alpha-weighted): (0.2 + 0.5 + 0.8 * 0.5) / 2.5 = 0.44.
	var dark := img.get_pixel(0, 0)
	var light := img.get_pixel(2, 0)
	assert_lt(dark.get_luminance(), img.get_pixel(1, 0).get_luminance(), "darker stays darker")
	assert_gt(light.get_luminance(), img.get_pixel(1, 0).get_luminance(), "lighter stays lighter")
	_assert_color_eq(dark, Color.BLACK.lerp(tint, 0.2 / 0.44), "dark pixel blends towards black")
	assert_almost_eq(light.a, 0.5, 0.001, "alpha kept")
	_assert_color_eq(img.get_pixel(3, 0), Color(0.9, 0.1, 0.1, 0.0), "transparent pixel untouched")


func test_loadColorizedIcon_turns_clockwise() -> void:
	var path := "res://mods-unpacked/ItsKaleb-Tacoamo/assets/ingredients/flour_tortilla.png"
	var flat := TacoUtils.loadColorizedIcon(path, Color.YELLOW, 0).get_image()
	var w := flat.get_width()
	var h := flat.get_height()
	for turns in [1, 2, 3, 4, -1]:
		var turned := TacoUtils.loadColorizedIcon(path, Color.YELLOW, turns).get_image()
		var expected := flat.duplicate() as Image
		for i in posmod(turns, 4): expected.rotate_90(CLOCKWISE)
		assert_eq(turned.get_size(), expected.get_size(), "%d turns: size" % turns)
		assert_eq(turned.get_data(), expected.get_data(), "%d turns: pixels" % turns)
	# One clockwise quarter turn moves the pixel at (x, y) to (h - 1 - y, x).
	var once := TacoUtils.loadColorizedIcon(path, Color.YELLOW, 1).get_image()
	for p in [Vector2i(0, 0), Vector2i(w / 3, h / 5), Vector2i(w - 1, h / 2)]:
		_assert_color_eq(once.get_pixel(h - 1 - p.y, p.x), flat.get_pixel(p.x, p.y), "pixel %s" % p)
