extends TacoUnit
## Unit tests for scripts/tools/great_taco_scroll_res.gd: executeOnScoring called directly.

const GreatTacoScrollRes := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/tools/great_taco_scroll_res.gd")
const TacoScrollRes := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/tools/taco_scroll_res.gd")

var _res: GreatTacoScrollRes
var _me: Tool


func before_each() -> void:
	super()
	_res = GreatTacoScrollRes.new()
	_res.multiplier_factor = GreatTacoScrollRes.HYPE_MULTIPLIER   # set by register() in the game
	_me = tool_of(_res)


func test_multiplies_hype_when_the_taco_scroll_condition_holds() -> void:
	var events: Array[Event] = _res.executeOnScoring(_me, arr([ing(["WRAPPER", "MEXICAN"]), ing(["BASE", "MEXICAN"])]))
	assert_ez_effect(events, Event.Type.MULT_HYPE, 2.5, _me.instanceId)


func test_uses_the_multiplier_field() -> void:
	_res.multiplier_factor = 3.0
	assert_ez_effect(_res.executeOnScoring(_me, arr([ing(["WRAPPER", "BASE", "MEXICAN"])])), Event.Type.MULT_HYPE, 3.0, _me.instanceId)


func test_same_condition_as_the_taco_scroll() -> void:
	var plates: Array = [
		[],
		[ing(["WRAPPER", "MEXICAN"])],
		[ing(["WRAPPER"]), ing(["BASE", "MEXICAN"])],
		[ing(["WRAPPER", "MEXICAN"]), ing(["BASE", "MEXICAN"])],
		[ing(["WRAPPER", "BASE", "MEXICAN"])],
	]
	for plate: Array in plates:
		var scores := not _res.executeOnScoring(_me, arr(plate)).is_empty()
		assert_eq(scores, TacoScrollRes.has_mexican_wrapper_and_base(plate))
