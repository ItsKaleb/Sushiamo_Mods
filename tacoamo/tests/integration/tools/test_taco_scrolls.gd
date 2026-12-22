extends TacoTest
## Taco Scroll (+10 hype) and Great Taco Scroll (x2.5 hype): both score when the sushi includes a Mexican Wrapper and
## a Mexican Base. The Taco Scroll unlocks on a make of only Mexican ingredients, the Great one on acquiring the Taco
## Scroll (vanilla Great Scroll chain).

const ID := "TOOL_TACO_SCROLL"
const GREAT_ID := "TOOL_GREAT_TACO_SCROLL"
const REQ_ID := "UNLOCK_TACO_SCROLL"
const GREAT_REQ_ID := "UNLOCK_GREAT_TACO_SCROLL"

const MEX := {"types": ["MEXICAN"]}
const MEX_WRAPPER := "INGREDIENT_FLOUR_TORTILLA"     # WRAPPER + MEXICAN
const MEX_BASE := "INGREDIENT_BLACK_BEANS"           # BASE + VEGETARIAN + MEXICAN
const MEX_TOPPING := "INGREDIENT_PICO_DE_GALLO"      # VEGETARIAN + TOPPING + MEXICAN


func before_each() -> void:
	super()
	TacoUnlocks.begin()


func after_each() -> void:
	await TacoUnlocks.settle()
	if TacoUnlocks.end():
		await TacoUnlocks.pause()
	super()


func _ing(res_id: String, opts: Dictionary = {}) -> Ingredient:
	return TacoFixtures.ingredient(res_id, opts)


## [scroll ADD_HYPE total, great scroll MULT_HYPE count] for the plate.
func _scores(ings: Array) -> Array:
	var scroll := TacoFixtures.tool(ID)
	var great := TacoFixtures.tool(GREAT_ID)
	var s1 := TacoFixtures.score(ings, [scroll])
	var s2 := TacoFixtures.score(ings, [great])
	return [s1.total(Event.Type.ADD_HYPE, scroll), s2.count(Event.Type.MULT_HYPE, NAN, great)]


func _assert_scores(ings: Array, expected: bool, msg: String) -> void:
	var r := _scores(ings)
	assert_eq(r[0], 10.0 if expected else 0.0, "Taco Scroll: " + msg)
	assert_eq(r[1], 1 if expected else 0, "Great Taco Scroll: " + msg)


# ---------------------------------------------------------------- registration


func test_registered_once() -> void:
	for id in [ID, GREAT_ID]:
		var n := 0
		for t: ToolRes in ResourcesDB.allTools:
			if t.id == id: n += 1
		assert_eq(n, 1, id + " registered exactly once")


func test_strings_are_translated() -> void:
	assert_eq(tr("TOOL_TACO_SCROLL_NAME"), "Taco Scroll")
	assert_eq(tr("TOOL_GREAT_TACO_SCROLL_NAME"), "Great Taco Scroll")
	var desc := tr("TOOL_TACO_SCROLL_DESC")
	assert_string_contains(desc, "{h}+10{}")
	assert_string_contains(desc, "{wrap}Wrapper{}")
	assert_string_contains(desc, "{base}Base{}")
	assert_string_contains(desc, "{mex}Mexican{}")
	var great := tr("TOOL_GREAT_TACO_SCROLL_DESC")
	assert_string_contains(great, "{*h}x2.5{}")
	assert_string_contains(great, "{wrap}Wrapper{}")
	assert_eq(tr("UNLOCK_TACO_SCROLL_DESC"), "Make a sushi using only {mex}Mexican{} ingredients")


func test_icons_are_the_mod_pngs() -> void:
	for pair in [[ID, "taco_scroll.png"], [GREAT_ID, "great_taco_scroll.png"]]:
		var icon: Texture2D = GetTools.getById(pair[0]).icon
		var png := TacoUtils.loadImage("res://mods-unpacked/ItsKaleb-Tacoamo/assets/tools/" + pair[1])
		png.convert(Image.FORMAT_RGBA8)
		var img := icon.get_image()
		img.convert(Image.FORMAT_RGBA8)
		assert_eq(img.get_data(), png.get_data(), pair[0] + " shows " + pair[1] + " unchanged")


# ---------------------------------------------------------------- scoring


func test_with_a_topping_and_vanilla_extras_still_scores() -> void:
	_assert_scores([_ing("RICE"), _ing(MEX_BASE), _ing(MEX_TOPPING), _ing(MEX_WRAPPER), _ing("NORI")], true, "full mixed sushi")


func test_hype_amount_and_cause() -> void:
	var scroll := TacoFixtures.tool(ID)
	var score := TacoFixtures.score([_ing(MEX_WRAPPER), _ing(MEX_BASE)], [scroll])
	assert_effect(score, Event.Type.ADD_HYPE, 10, scroll)
	assert_effect_count(score, 1, Event.Type.ADD_HYPE, NAN, scroll)
	var great := TacoFixtures.tool(GREAT_ID)
	var gscore := TacoFixtures.score([_ing(MEX_WRAPPER), _ing(MEX_BASE)], [great])
	assert_effect(gscore, Event.Type.MULT_HYPE, 2.5, great)
	assert_effect_count(gscore, 1, Event.Type.MULT_HYPE, NAN, great)


func test_additional_types_count() -> void:
	_assert_scores([_ing("NORI", MEX), _ing("RICE", MEX)], true, "vanilla Nori and Rice made Mexican")


# ---------------------------------------------------------------- Taco Scroll unlock

func _req() -> UnlockRequirementRes:
	return GetUnlockReq.getById(REQ_ID)


func _great_req() -> UnlockRequirementRes:
	return GetUnlockReq.getById(GREAT_REQ_ID)


func _unlocked(id: String) -> bool:
	return PlayerUnlockSaveManager.getUnlockData().isUnlocked(GetTools.getById(id))


func test_both_locked_in_a_fresh_save_and_not_offered() -> void:
	assert_false(_unlocked(ID))
	assert_false(_unlocked(GREAT_ID))
	var offered := GetTools.getAll(true, false).map(func(t: ToolRes) -> String: return t.id)
	assert_does_not_have(offered, ID, "locked tools are not in the pools")
	assert_does_not_have(offered, GREAT_ID)


func test_all_mexican_sushi_unlocks_it() -> void:
	var req := _req()
	assert_true(req.evaluateUnlock({"ingredients": [_ing(MEX_WRAPPER), _ing(MEX_BASE), _ing(MEX_TOPPING)]}))
	assert_true(req.evaluateUnlock({"ingredients": [_ing(MEX_TOPPING)]}), "a one-card Mexican sushi counts")
	assert_true(req.evaluateUnlock({"ingredients": [_ing("RICE", MEX)]}), "additionalTypes count")
	req.completeUnlock()
	assert_true(_unlocked(ID))
	assert_false(_unlocked(GREAT_ID), "the Great one still needs the Taco Scroll acquired")


# ---------------------------------------------------------------- Great Taco Scroll unlock


func test_great_unlocks_when_the_taco_scroll_is_held() -> void:
	var req := _great_req()
	assert_false(req.evaluateUnlock(), "no tools")
	RunData.getData()._tools.append(TacoFixtures.tool("TOOL_SOMBRERO"))
	assert_false(req.evaluateUnlock(), "another tool")
	RunData.getData()._tools.append(TacoFixtures.tool(ID))
	assert_true(req.evaluateUnlock(), "the Taco Scroll")
	req.completeUnlock()
	assert_true(_unlocked(GREAT_ID))
