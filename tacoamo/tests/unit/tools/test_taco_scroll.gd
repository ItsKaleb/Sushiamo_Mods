extends TacoUnit
## Unit tests for scripts/tools/taco_scroll_res.gd: has_mexican_wrapper_and_base and executeOnScoring called directly.

const TacoScrollRes := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/tools/taco_scroll_res.gd")

var _res: TacoScrollRes
var _me: Tool


func before_each() -> void:
	super()
	_res = TacoScrollRes.new()
	_res.hypeBonus = TacoScrollRes.HYPE_BONUS   # set by register() in the game
	_me = tool_of(_res)


# --- has_mexican_wrapper_and_base ---------------------------------------------------------------------------------

func test_condition_true_cases() -> void:
	assert_true(TacoScrollRes.has_mexican_wrapper_and_base([ing(["WRAPPER", "MEXICAN"]), ing(["BASE", "MEXICAN"])]), "two ingredients")
	assert_true(TacoScrollRes.has_mexican_wrapper_and_base([ing(["WRAPPER", "BASE", "MEXICAN"])]), "one ingredient that is both")
	assert_true(TacoScrollRes.has_mexican_wrapper_and_base([ing(["BASE", "MEXICAN"]), ing(["TOPPING"]), ing(["WRAPPER", "MEXICAN"])]), "any order, with extras")


func test_condition_false_cases() -> void:
	assert_false(TacoScrollRes.has_mexican_wrapper_and_base([]), "empty")
	assert_false(TacoScrollRes.has_mexican_wrapper_and_base([ing(["WRAPPER", "MEXICAN"])]), "wrapper only")
	assert_false(TacoScrollRes.has_mexican_wrapper_and_base([ing(["BASE", "MEXICAN"])]), "base only")
	assert_false(TacoScrollRes.has_mexican_wrapper_and_base([ing(["WRAPPER"]), ing(["BASE", "MEXICAN"])]), "wrapper not Mexican")
	assert_false(TacoScrollRes.has_mexican_wrapper_and_base([ing(["WRAPPER", "MEXICAN"]), ing(["BASE"])]), "base not Mexican")
	assert_false(TacoScrollRes.has_mexican_wrapper_and_base([ing(["WRAPPER"]), ing(["BASE"]), ing(["MEXICAN"])]),
		"Mexican on a third ingredient does not count")


# --- executeOnScoring ----------------------------------------------------------------------------------------------

func test_hype_when_the_condition_holds() -> void:
	var events: Array[Event] = _res.executeOnScoring(_me, arr([ing(["WRAPPER", "MEXICAN"]), ing(["BASE", "MEXICAN"])]))
	assert_ez_effect(events, Event.Type.ADD_HYPE, 10, _me.instanceId)


func test_uses_the_hype_bonus_field() -> void:
	_res.hypeBonus = 4
	assert_ez_effect(_res.executeOnScoring(_me, arr([ing(["WRAPPER", "BASE", "MEXICAN"])])), Event.Type.ADD_HYPE, 4, _me.instanceId)


func test_nothing_otherwise() -> void:
	assert_eq(_res.executeOnScoring(_me, arr([ing(["WRAPPER", "MEXICAN"])])).size(), 0)
	assert_eq(_res.executeOnScoring(_me, arr([])).size(), 0)
