extends TacoTest
## Tests for the fixtures themselves, using only vanilla content (works before any Tacoamo content exists).
## Cucumber: +20 flavour to itself for each OTHER vegetarian on the plate.
## Lettuce: +5 flavour to every vegetarian (shown on the target, caused by the lettuce).

func test_ingredient_from_res_id() -> void:
	var cuc := TacoFixtures.ingredient("CUCUMBER")
	assert_not_null(cuc)
	assert_eq(cuc.data.id, "CUCUMBER")
	assert_true(cuc.hasType("VEGETARIAN"), "cucumber is vegetarian")
	assert_eq(cuc.quality, ResourcesDB.standardQualityRes)


func test_ids_are_sequential_and_reset_by_start_run() -> void:
	var a := TacoFixtures.ingredient("CUCUMBER")
	var b := TacoFixtures.ingredient("LETTUCE")
	assert_eq(b.instanceId, a.instanceId + 1)
	TacoFixtures.start_run()
	assert_eq(TacoFixtures.ingredient("TOFU").instanceId, 1)


func test_ingredient_options() -> void:
	var ing := TacoFixtures.ingredient("CUCUMBER", {"bonus": 5, "types": ["SPICY_X"], "state": {"k": 1}, "id": 777})
	assert_eq(ing.instanceId, 777)
	assert_eq(ing.bonusScore, 5.0)
	assert_true(ing.additionalTypes.has("SPICY_X"))
	assert_eq(ing.state["k"], 1)


func test_cucumber_with_two_vegetarians_gets_two_plus_20_with_causes() -> void:
	var cuc := TacoFixtures.ingredient("CUCUMBER")
	var lettuce := TacoFixtures.ingredient("LETTUCE")
	var radish := TacoFixtures.ingredient("RADISH")
	var score := TacoFixtures.score([cuc, lettuce, radish])
	assert_effect_count(score, 1, Event.Type.ADD_ING_FLAVOUR, 20, cuc, lettuce)
	assert_effect_count(score, 1, Event.Type.ADD_ING_FLAVOUR, 20, cuc, radish)
	assert_effect_count(score, 1, Event.Type.ADD_ING_FLAVOUR, 5, cuc, lettuce) # lettuce's own +5 to vegetarians
	assert_eq(score.total(Event.Type.ADD_ING_FLAVOUR, cuc), 45.0)
	assert_eq(score.count(Event.Type.ADD_ING_FLAVOUR, 20, cuc), 2)
	assert_eq(score.count(Event.Type.ADD_ING_FLAVOUR, 20, cuc, cuc), 0, "not caused by itself")


func test_cucumber_alone_has_no_add_effect() -> void:
	var cuc := TacoFixtures.ingredient("CUCUMBER")
	var score := TacoFixtures.score([cuc])
	assert_no_effect(score, Event.Type.ADD_ING_FLAVOUR, NAN, cuc)
	assert_eq(score.bubble_value(cuc), cuc.data.baseFlavour * cuc.quality.flavourMult)


func test_bubble_value_includes_effects() -> void:
	var cuc := TacoFixtures.ingredient("CUCUMBER")
	var lettuce := TacoFixtures.ingredient("LETTUCE")
	var score := TacoFixtures.score([cuc, lettuce])
	var base := cuc.data.baseFlavour
	assert_eq(score.bubble_values(cuc), [(base + 20.0 + 5.0) * cuc.quality.flavourMult] as Array[float], "+20 cucumber, +5 lettuce")


func test_query_by_id_equals_query_by_item() -> void:
	var cuc := TacoFixtures.ingredient("CUCUMBER")
	var lettuce := TacoFixtures.ingredient("LETTUCE")
	var score := TacoFixtures.score([cuc, lettuce])
	assert_eq(score.count(Event.Type.ADD_ING_FLAVOUR, 20, cuc.instanceId, lettuce.instanceId), 1)


func test_events_are_deterministic_for_a_seed() -> void:
	var a := TacoFixtures.score([TacoFixtures.ingredient("CUCUMBER"), TacoFixtures.ingredient("LETTUCE")])
	TacoFixtures.start_run()
	var b := TacoFixtures.score([TacoFixtures.ingredient("CUCUMBER"), TacoFixtures.ingredient("LETTUCE")])
	assert_eq(a.dump(), b.dump())


func test_score_registers_tools_in_run() -> void:
	var tool_res: ToolRes = ResourcesDB.allTools[0]
	var t := TacoFixtures.tool (tool_res.id)
	assert_not_null(t)
	TacoFixtures.score([TacoFixtures.ingredient("CUCUMBER")], [t])
	assert_true(RunData.getTools().has(t))


func test_unknown_ids_return_null() -> void:
	assert_null(TacoFixtures.ingredient("NOT_A_REAL_ID"))
	assert_push_error("unknown ingredient res id")


func test_vanilla_rice_cooker_retriggers_a_base_ingredient_once() -> void:
	var rice := TacoFixtures.ingredient("RICE")
	var cooker := TacoFixtures.tool ("RICE_COOKER")
	var score := TacoFixtures.score([rice], [cooker])
	var rt := score.retriggers(rice, cooker)
	assert_eq(rt.size(), 1, "one retrigger of the rice by the cooker\n" + score.dump())
	assert_eq(score.bubble_values(rice).size(), 2, "two scoring passes")
	var plain := TacoFixtures.score([rice])
	assert_eq(plain.retriggers().size(), 0)


func test_full_run_starts() -> void:
	var data := TacoFixtures.start_full_run()
	assert_not_null(data)
	assert_true(RunData.isRunActive())
	assert_gt(RunData.getMasterDeck().size(), 0, "deck was created")
	var score := TacoFixtures.score([TacoFixtures.ingredient("CUCUMBER")])
	assert_gt(score.events.size(), 0)
