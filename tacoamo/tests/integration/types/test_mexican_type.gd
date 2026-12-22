extends TacoTest
## The MEXICAN ingredient type and the {mex} token.

const TYPE_PATH := "res://mods-unpacked/ItsKaleb-Tacoamo/scripts/types/mexican_type.gd"
const VANILLA_IDS: Array[String] = ["ANY", "BASE", "FISH", "MEAT", "RARE_FISH", "TOPPING", "VEGETARIAN", "WRAPPER"]
const VANILLA_SORT := {"BASE": 10, "WRAPPER": 20, "VEGETARIAN": 30, "FISH": 40, "RARE_FISH": 50, "MEAT": 60, "TOPPING": 70, "ANY": 80}


func _mexican() -> IngredientTypeRes:
	return SushiaModContent.getIngredientTypeByID("MEXICAN")


func _count_id(id: String) -> int:
	var n := 0
	for t: IngredientTypeRes in ResourcesDB.allIngredientTypes:
		if t.id == id: n += 1
	return n


## A copy of a vanilla ingredient res with an explicit type list (by id).
func _res_with_types(base_id: String, type_ids: Array[String]) -> IngredientRes:
	var res: IngredientRes = GetIngredients.getById(base_id).duplicate()
	var types: Array[IngredientTypeRes] = []
	for id in type_ids:
		types.append(SushiaModContent.getIngredientTypeByID(id))
	res.types = types
	return res


func _ingredient(res: IngredientRes) -> Ingredient:
	var ing := Ingredient.new(res, ResourcesDB.standardQualityRes)
	ing.instanceId = 1
	return ing


# ---------------------------------------------------------------- registration


func test_also_found_by_other_lookups() -> void:
	assert_same(GetIngredientTypes.getById("MEXICAN"), _mexican())
	assert_true(GetIngredientTypes.getAll().has(_mexican()))


func test_in_all_ingredient_types_exactly_once() -> void:
	assert_eq(_count_id("MEXICAN"), 1)


func test_register_is_idempotent() -> void:
	var script: GDScript = load(TYPE_PATH)
	var before := _mexican()
	var count_before := ResourcesDB.allIngredientTypes.size()
	script.register()
	script.register()
	assert_eq(_count_id("MEXICAN"), 1, "still exactly once")
	assert_eq(ResourcesDB.allIngredientTypes.size(), count_before)
	assert_same(_mexican(), before, "the original resource is kept")


func test_vanilla_types_unchanged() -> void:
	assert_eq(ResourcesDB.allIngredientTypes.size(), VANILLA_IDS.size() + 1, "8 vanilla + MEXICAN")
	var ids: Array[String] = []
	for t: IngredientTypeRes in ResourcesDB.allIngredientTypes:
		ids.append(t.id)
	for id in VANILLA_IDS:
		assert_true(ids.has(id), "vanilla type %s still present" % id)
		var t := SushiaModContent.getIngredientTypeByID(id)
		assert_eq(t.sortOrder, VANILLA_SORT[id], "%s sortOrder" % id)
		assert_eq(t.name, "TYPE_%s_NAME" % id, "%s name key" % id)
	var others := ids.filter(func(id: String) -> bool: return id != "MEXICAN" and not VANILLA_IDS.has(id))
	assert_eq(others, [], "no other types added")


func test_sort_order_is_above_every_vanilla_type() -> void:
	for t: IngredientTypeRes in ResourcesDB.allIngredientTypes:
		if t.id != "MEXICAN":
			assert_gt(_mexican().sortOrder, t.sortOrder, "above %s" % t.id)


func test_colour_differs_from_vanilla_types() -> void:
	for t: IngredientTypeRes in ResourcesDB.allIngredientTypes:
		if t.id != "MEXICAN":
			assert_ne(t.color, _mexican().color, "colour differs from %s" % t.id)


# ---------------------------------------------------------------- behaviour with real game code

func test_vegetarian_mexican_ingredient_is_vegetarian_for_vanilla_checks() -> void:
	var ing := _ingredient(_res_with_types("CUCUMBER", ["VEGETARIAN", "MEXICAN"]))
	var list: Array[Ingredient] = [ing]
	assert_true(ing.hasType("VEGETARIAN"))
	assert_true(ing.hasType("MEXICAN"))
	assert_false(ing.hasType("FISH"))
	assert_eq(IngredientUtils.filterByType(list, "VEGETARIAN").size(), 1)
	assert_eq(IngredientUtils.filterByType(list, "MEXICAN").size(), 1)
	assert_true(IngredientUtils.hasType(list, "MEXICAN"))


func test_most_unique_type_stays_the_vanilla_one() -> void:
	var res := _res_with_types("CUCUMBER", ["VEGETARIAN", "MEXICAN"])
	assert_eq(GetIngredientTypes.getMostUniqueType(res.types).id, "VEGETARIAN")
	var res2 := _res_with_types("CUCUMBER", ["MEXICAN", "VEGETARIAN"])
	assert_eq(GetIngredientTypes.getMostUniqueType(res2.types).id, "VEGETARIAN", "regardless of order")


func test_counts_as_a_second_unique_type() -> void:
	var mex := _ingredient(_res_with_types("CUCUMBER", ["VEGETARIAN", "MEXICAN"]))
	var plain := _ingredient(_res_with_types("CUCUMBER", ["VEGETARIAN"]))
	var only_mex: Array[Ingredient] = [mex]
	var only_plain: Array[Ingredient] = [plain]
	var both: Array[Ingredient] = [mex, plain]
	assert_eq(IngredientUtils.getUniqueIngredientTypes(only_mex).size(), 2)
	assert_eq(IngredientUtils.getUniqueIngredientTypes(only_plain).size(), 1)
	var ids: Array[String] = []
	for t in IngredientUtils.getUniqueIngredientTypes(both):
		ids.append(t.id)
	assert_eq(ids, ["VEGETARIAN", "MEXICAN"], "Mexican is a distinct type in the unique-type logic")


func test_sesame_oil_counts_mexican_as_a_unique_type() -> void:
	# Real vanilla Sesame Oil: +2 hype per unique type in the make.
	var mex_ing := _ingredient(_res_with_types("CUCUMBER", ["VEGETARIAN", "MEXICAN"]))
	var plain_ing := _ingredient(_res_with_types("CUCUMBER", ["VEGETARIAN"]))
	var sesame := TacoFixtures.sauce("SESAME_OIL")
	sesame.hasPendingScoringEffect = true
	var with_mex := TacoFixtures.score([mex_ing], [], [sesame])
	assert_eq(with_mex.total(Event.Type.ADD_HYPE), 4.0, "2 types x 2 hype\n" + with_mex.dump())
	var sesame2 := TacoFixtures.sauce("SESAME_OIL")
	sesame2.hasPendingScoringEffect = true
	var without := TacoFixtures.score([plain_ing], [], [sesame2])
	assert_eq(without.total(Event.Type.ADD_HYPE), 2.0, "1 type x 2 hype\n" + without.dump())


func test_unique_type_plate_counts_mexican_like_any_type() -> void:
	# UniqueTypeQuantityPlateTool filters on its requiredType by id: a MEXICAN plate counts Mexican ingredients.
	var plate := UniqueTypeQuantityPlateTool.new()
	plate.requiredType = _mexican()
	plate.requiredQuantity = 2
	plate.hypeBonus = 5
	plate.name = "TEST_PLATE"
	var tool_inst := Tool.new(plate)
	tool_inst.instanceId = 100
	var a := _ingredient(_res_with_types("CUCUMBER", ["VEGETARIAN", "MEXICAN"]))
	var b := _ingredient(_res_with_types("AVOCADO", ["VEGETARIAN", "MEXICAN"]))
	var c := _ingredient(_res_with_types("RADISH", ["VEGETARIAN"]))
	var three: Array[Ingredient] = [a, b, c]
	var two: Array[Ingredient] = [a, c]
	assert_gt(plate.executeOnScoring(tool_inst, three).size(), 0, "2 distinct Mexican ingredients reach the quantity")
	assert_eq(plate.executeOnScoring(tool_inst, two).size(), 0, "only 1 Mexican ingredient")


# ---------------------------------------------------------------- {mex} token


func test_mex_token_parses_like_a_vanilla_type_tag() -> void:
	var mex := TextParser._parseTags("{mex}Mexican{}")
	var veg := TextParser._parseTags("{veg}Vegetarian{}")
	var re := RegEx.create_from_string("^\\[color=#[0-9a-f]{6}\\]\\[highlight color=#([0-9a-f]{6})\\](.*)\\[/highlight\\]\\[/color\\]$")
	var m_mex := re.search(mex)
	var m_veg := re.search(veg)
	assert_not_null(m_mex, "same structure as {veg}: " + mex)
	assert_not_null(m_veg, veg)
	if m_mex == null: return
	assert_eq(m_mex.get_string(2), "Mexican")
	assert_eq(m_mex.get_string(1), _mexican().color.to_html(false), "highlight is the Mexican type colour")


func test_mex_token_through_full_parse_and_nesting() -> void:
	var parsed := TextParser.parse("{f}+10{} flavour per other {mex}Mexican{} ingredient")
	assert_string_contains(parsed, "[highlight color=#%s]Mexican[/highlight]" % _mexican().color.to_html(false))
	assert_false(parsed.contains("{mex}"), "token consumed")
	assert_false(parsed.contains("{}"), "closers consumed")
	var nested := TextParser.parse("{mex}Mexican {wrap}Wrapper{}{}")
	assert_false(nested.contains("{"), nested)
