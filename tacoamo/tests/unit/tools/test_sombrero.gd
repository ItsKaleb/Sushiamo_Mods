extends TacoUnit
## Unit tests for scripts/tools/sombrero_res.gd: executeOnIngredientScoring called directly.

const SombreroRes := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/tools/sombrero_res.gd")

var _res: SombreroRes
var _me: Tool


func before_each() -> void:
	super()
	_res = SombreroRes.new()
	_me = tool_of(_res)


func test_hype_for_a_mexican_ingredient() -> void:
	var mex := ing(["MEXICAN", "TOPPING"])
	var events: Array[Event] = _res.executeOnIngredientScoring(_me, mex, arr([mex]))
	assert_ez_effect(events, Event.Type.ADD_HYPE, 3, _me.instanceId, mex.instanceId)


func test_nothing_for_a_non_mexican_ingredient() -> void:
	var plain := ing(["TOPPING"])
	assert_eq(_res.executeOnIngredientScoring(_me, plain, arr([plain])).size(), 0)


func test_only_the_scored_ingredient_counts() -> void:
	var plain := ing(["BASE"])
	var all := arr([ing(["MEXICAN"]), plain, ing(["MEXICAN"])])
	assert_eq(_res.executeOnIngredientScoring(_me, plain, all).size(), 0, "other Mexican ingredients in the make do not matter")
