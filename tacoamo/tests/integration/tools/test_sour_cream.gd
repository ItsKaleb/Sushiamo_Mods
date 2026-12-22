extends TacoTest
## Sour Cream, retriggers each Spicy / Extra Spicy ingredient exactly once.

const ID := "TOOL_SOUR_CREAM"
const SPICY := {"modifier": "SPICY"}
const EXTRA := {"modifier": "MODIFIER_EXTRA_SPICY"}


func _cream() -> Tool:
	return TacoFixtures.tool(ID)


func test_description_is_translated() -> void:
	var res: ToolRes = GetTools.getById(ID)
	var text := tr(res.description)
	assert_ne(text, res.description, "raw key leaked")
	assert_string_contains(text, "Spicy")
	assert_string_contains(text, "Extra Spicy")
	# Formatting tokens ({c:..}, {st:..}, {}) are resolved at render time; no $-style placeholders may remain.
	var re := RegEx.create_from_string("\\{[a-z]+:[A-Z_]+\\}|\\{\\}")
	assert_false("{" in re.sub(text, "", true), "unknown placeholder in: " + text)
	assert_eq(tr(res.name), "Sour Cream")


func test_spicy_ingredient_retriggers_once_and_hype_applies_twice() -> void:
	var ing := TacoFixtures.ingredient("CUCUMBER", SPICY)
	var cream := _cream()
	var score := TacoFixtures.score([ing], [cream])
	assert_eq(score.retriggers(ing, cream).size(), 1, score.dump())
	assert_eq(score.retriggers(ing).size(), 1, score.dump())
	assert_eq(score.count(Event.Type.ADD_HYPE, 3, ing), 2, score.dump())
	assert_eq(score.total(Event.Type.ADD_HYPE, ing), 6.0, score.dump())


func test_only_spicy_ones_retrigger_in_a_mixed_make() -> void:
	var spicy := TacoFixtures.ingredient("CUCUMBER", SPICY)
	var extra := TacoFixtures.ingredient("RADISH", EXTRA)
	var plain := TacoFixtures.ingredient("NORI")
	var cream := _cream()
	var score := TacoFixtures.score([spicy, extra, plain], [cream])
	assert_eq(score.retriggers(spicy, cream).size(), 1, score.dump())
	assert_eq(score.retriggers(extra, cream).size(), 1, score.dump())
	assert_eq(score.retriggers(plain).size(), 0, score.dump())
	assert_eq(score.retriggers(null, cream).size(), 2, score.dump())


func test_two_sour_creams_retrigger_twice_total() -> void:
	# Separate sources each count from zero (vanilla stacking); still bounded, no loop.
	var ing := TacoFixtures.ingredient("CUCUMBER", SPICY)
	var a := _cream()
	var b := _cream()
	var score := TacoFixtures.score([ing], [a, b])
	assert_eq(score.retriggers(ing, a).size(), 1, score.dump())
	assert_eq(score.retriggers(ing, b).size(), 1, score.dump())
	assert_eq(score.count(Event.Type.ADD_HYPE, 3, ing), 3, score.dump())


func test_stacks_with_rice_cooker_without_looping() -> void:
	# A Spicy Base: Rice Cooker retriggers it once and Sour Cream retriggers it once (separate sources).
	var rice := TacoFixtures.ingredient("RICE", SPICY)
	var cream := _cream()
	var cooker := TacoFixtures.tool("RICE_COOKER")
	var score := TacoFixtures.score([rice], [cream, cooker])
	assert_eq(score.retriggers(rice, cream).size(), 1, score.dump())
	assert_eq(score.retriggers(rice, cooker).size(), 1, score.dump())
	assert_eq(score.retriggers(rice).size(), 2, score.dump())
	assert_eq(score.count(Event.Type.ADD_HYPE, 3, rice), 3, score.dump())


func test_rice_cooker_alone_does_not_involve_sour_cream() -> void:
	var rice := TacoFixtures.ingredient("RICE", SPICY)
	var cooker := TacoFixtures.tool("RICE_COOKER")
	var score := TacoFixtures.score([rice], [cooker])
	assert_eq(score.retriggers(rice).size(), 1, score.dump())
	assert_eq(score.count(Event.Type.ADD_HYPE, 3, rice), 2, score.dump())


func test_without_the_tool_spicy_scores_once() -> void:
	var ing := TacoFixtures.ingredient("CUCUMBER", SPICY)
	var score := TacoFixtures.score([ing])
	assert_eq(score.retriggers().size(), 0, score.dump())
	assert_eq(score.count(Event.Type.ADD_HYPE, 3, ing), 1, score.dump())
