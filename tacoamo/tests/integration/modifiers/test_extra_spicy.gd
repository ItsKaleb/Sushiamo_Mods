extends TacoTest
## The Extra Spicy modifier (registration, +5 hype, retrigger, pool weight and picker candidates).

const ID := "MODIFIER_EXTRA_SPICY"
const SCRIPT_PATH := "res://mods-unpacked/ItsKaleb-Tacoamo/scripts/modifiers/extra_spicy_res.gd"


func _count_id(id: String) -> int:
	var n := 0
	for m: Modifier in ResourcesDB.allModifiers:
		if m.id == id: n += 1
	return n


func _candidate_ids(weights: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for m: Modifier in weights:
		out.append(m.id)
	return out


# ---------------------------------------------------------------- registration


func test_registered_once_and_register_is_idempotent() -> void:
	assert_eq(_count_id(ID), 1)
	var script: GDScript = load(SCRIPT_PATH)
	script.register()
	assert_eq(_count_id(ID), 1, "second register() adds nothing")


func test_is_a_distinct_darker_red_than_spicy() -> void:
	var m := GetModifiers.getById(ID)
	var spicy := GetModifiers.getById("SPICY")
	assert_ne(m.color, spicy.color)
	assert_lt(m.color.g, spicy.color.g, "darker/redder")


func test_text_resolves() -> void:
	var m := GetModifiers.getById(ID)
	assert_ne(tr(m.name), m.name, "name key is translated")
	assert_eq(tr(m.name), "Extra Spicy")
	var desc := tr(m.description)
	assert_ne(desc, m.description, "description key is translated")
	assert_true(desc.contains("+5 hype"), desc)
	assert_false(desc.contains("MODIFIER_"), desc)
	var ing := TacoFixtures.ingredient("RICE", {"modifier": ID})
	assert_eq(m.getDescription(ing), m.description)


# ---------------------------------------------------------------- scoring

func test_adds_5_global_hype_when_scored() -> void:
	var rice := TacoFixtures.ingredient("RICE", {"modifier": ID})
	var score := TacoFixtures.score([rice])
	assert_effect(score, Event.Type.ADD_HYPE, 5, rice)
	assert_effect_count(score, 1, Event.Type.ADD_HYPE)
	assert_eq(score.total(Event.Type.ADD_HYPE, rice), 5.0)


func test_is_a_hype_event_like_spicy_but_larger() -> void:
	var spicy := TacoFixtures.ingredient("RICE", {"modifier": "SPICY"})
	var extra := TacoFixtures.ingredient("RICE", {"modifier": ID})
	var s1 := TacoFixtures.score([spicy])
	var s2 := TacoFixtures.score([extra])
	assert_eq(s1.total(Event.Type.ADD_HYPE, spicy), 3.0)
	assert_eq(s2.total(Event.Type.ADD_HYPE, extra), 5.0)


func test_no_modifier_no_hype() -> void:
	var rice := TacoFixtures.ingredient("RICE")
	var score := TacoFixtures.score([rice])
	assert_no_effect(score, Event.Type.ADD_HYPE)


func test_only_the_modified_ingredient_gets_the_hype() -> void:
	var a := TacoFixtures.ingredient("RICE", {"modifier": ID})
	var b := TacoFixtures.ingredient("CUCUMBER")
	var score := TacoFixtures.score([a, b])
	assert_effect_count(score, 1, Event.Type.ADD_HYPE)
	assert_effect(score, Event.Type.ADD_HYPE, 5, a)
	assert_eq(score.total(Event.Type.ADD_HYPE, b), 0.0)


func test_two_extra_spicy_ingredients_stack() -> void:
	var a := TacoFixtures.ingredient("RICE", {"modifier": ID})
	var b := TacoFixtures.ingredient("CUCUMBER", {"modifier": ID})
	var score := TacoFixtures.score([a, b])
	assert_effect(score, Event.Type.ADD_HYPE, 5, a)
	assert_effect(score, Event.Type.ADD_HYPE, 5, b)
	assert_eq(score.total(Event.Type.ADD_HYPE), 10.0)


func test_reapplied_on_every_retrigger() -> void:
	var rice := TacoFixtures.ingredient("RICE", {"modifier": ID})
	var cooker := TacoFixtures.tool("RICE_COOKER")
	var score := TacoFixtures.score([rice], [cooker])
	assert_eq(score.retriggers(rice, cooker).size(), 1, score.dump())
	assert_eq(score.count(Event.Type.ADD_HYPE, 5, rice), 2, "once per scoring pass\n" + score.dump())
	assert_eq(score.total(Event.Type.ADD_HYPE, rice), 10.0)


# ---------------------------------------------------------------- random pools

func test_chance_weight_equals_spicy() -> void:
	var chances: Dictionary = Config.MODIFIER_CHANCES
	assert_true(chances.has(ID))
	assert_eq(chances[ID], chances[IdDB.ModifierID.SPICY])
	assert_eq(chances[ID], 0.03)


func test_weights_built_by_the_vanilla_picker_include_it() -> void:
	var weights: Dictionary = GetIngredients._getModifierWeights()
	var extra := GetModifiers.getById(ID)
	var spicy := GetModifiers.getById("SPICY")
	assert_true(weights.has(extra), "candidate list contains Extra Spicy")
	assert_eq(weights[extra], weights[spicy], "same weight as Spicy")
	assert_gt(weights[extra], 0.0)


func test_pickRandomModifierExcluding_can_return_it() -> void:
	var seen := {}
	for i in 600:
		TacoFixtures.reseed("EXTRASPICY%d" % i)
		var m := GetIngredients.pickRandomModifierExcluding([] as Array[String])
		if m != null: seen[m.id] = int(seen.get(m.id, 0)) + 1
	assert_true(seen.has(ID), "Extra Spicy picked at least once: %s" % str(seen))
	assert_true(seen.has("SPICY"), "sanity: Spicy is picked too")


func test_pickRandomModifierExcluding_respects_exclusion() -> void:
	for i in 100:
		TacoFixtures.reseed("EXCL%d" % i)
		var m := GetIngredients.pickRandomModifierExcluding([ID] as Array[String])
		assert_not_null(m)
		assert_ne(m.id, ID)


func test_pickSomeRandomModifiers_candidates_include_it() -> void:
	# Asking for as many as there are weighted candidates must return every one of them, so Extra Spicy is in.
	var n := GetIngredients._getModifierWeights().size()
	var picked := GetIngredients.pickSomeRandomModifiers(n)
	var ids: Array[String] = []
	for m in picked: ids.append(m.id)
	assert_true(ids.has(ID), str(ids))


func test_pickAbsolute_shop_path_can_roll_it() -> void:
	# _rollForModifier() is the per-ingredient chance used by shop/box ingredient generation.
	var found := false
	for i in 4000:
		TacoFixtures.reseed("ROLL%d" % i)
		var m := GetIngredients._rollForModifier()
		if m != null and m.id == ID:
			found = true
			break
	assert_true(found, "rolled Extra Spicy at least once in 4000 seeds")
