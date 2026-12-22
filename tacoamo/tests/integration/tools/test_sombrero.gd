extends TacoTest
## Sombrero, +3 hype per Mexican ingredient scored (re-fires on retrigger).

const ID := "TOOL_SOMBRERO"


## Vanilla ingredients carrying the MEXICAN type through `additionalTypes`.
const MEX := {"types": ["MEXICAN"]}


func _sombrero() -> Tool:
	return TacoFixtures.tool(ID)


func test_description_is_translated() -> void:
	var res: ToolRes = GetTools.getById(ID)
	var text := tr(res.description)
	assert_ne(text, res.description, "raw key leaked")
	assert_string_contains(text, "+3")
	assert_false("{" in text.replace("{h}", "").replace("{mex}", "").replace("{}", ""), "unformatted token/placeholder in: " + text)
	assert_eq(tr(res.name), "Sombrero")


func test_three_mexican_ingredients_give_nine_hype() -> void:
	var a := TacoFixtures.ingredient("CUCUMBER", MEX)
	var b := TacoFixtures.ingredient("RADISH", MEX)
	var c := TacoFixtures.ingredient("NORI", MEX)
	var tool := _sombrero()
	var score := TacoFixtures.score([a, b, c], [tool])
	for ing in [a, b, c]:
		assert_effect(score, Event.Type.ADD_HYPE, 3, tool, ing)
	assert_effect_count(score, 3, Event.Type.ADD_HYPE, NAN, tool)
	assert_eq(score.total(Event.Type.ADD_HYPE, tool), 9.0, score.dump())


func test_only_mexican_ones_count_in_a_mixed_make() -> void:
	var mex := TacoFixtures.ingredient("CUCUMBER", MEX)
	var van := TacoFixtures.ingredient("RADISH")
	var tool := _sombrero()
	var score := TacoFixtures.score([mex, van], [tool])
	assert_effect(score, Event.Type.ADD_HYPE, 3, tool, mex)
	assert_eq(score.count(Event.Type.ADD_HYPE, NAN, tool, van), 0, score.dump())
	assert_eq(score.total(Event.Type.ADD_HYPE, tool), 3.0)


func test_refires_on_retrigger() -> void:
	# Vanilla Rice Cooker retriggers each Base once, so a Mexican Base is scored twice.
	var rice := TacoFixtures.ingredient("RICE", MEX)
	var tool := _sombrero()
	var cooker := TacoFixtures.tool("RICE_COOKER")
	var score := TacoFixtures.score([rice], [tool, cooker])
	assert_eq(score.retriggers(rice).size(), 1, "rice must be retriggered once\n" + score.dump())
	assert_eq(score.count(Event.Type.ADD_HYPE, 3, tool, rice), 2, score.dump())
	assert_eq(score.total(Event.Type.ADD_HYPE, tool), 6.0)


func test_non_mexican_retrigger_gives_nothing() -> void:
	var rice := TacoFixtures.ingredient("RICE")
	var tool := _sombrero()
	var cooker := TacoFixtures.tool("RICE_COOKER")
	var score := TacoFixtures.score([rice], [tool, cooker])
	assert_eq(score.retriggers(rice).size(), 1)
	assert_eq(score.count(Event.Type.ADD_HYPE, NAN, tool), 0, score.dump())


func test_with_a_tacoamo_ingredient() -> void:
	var a := TacoFixtures.ingredient("INGREDIENT_TOMATILLO")
	var b := TacoFixtures.ingredient("CUCUMBER")
	var tool := _sombrero()
	var score := TacoFixtures.score([a, b], [tool])
	assert_effect(score, Event.Type.ADD_HYPE, 3, tool, a)
	assert_eq(score.count(Event.Type.ADD_HYPE, NAN, tool, b), 0)
