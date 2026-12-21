extends TacoUnit
## Unit tests for scripts/tools/sour_cream_res.gd: shouldRetriggerIngredient called directly.

const SourCreamRes := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/tools/sour_cream_res.gd")
const SPICY := "SPICY"
const EXTRA_SPICY := "MODIFIER_EXTRA_SPICY"

var _res: SourCreamRes
var _me: Tool


func before_each() -> void:
	super()
	_res = SourCreamRes.new()
	_me = tool_of(_res)


func test_retriggers_spicy_once() -> void:
	var spicy := ing([], [SPICY])
	assert_true(_res.shouldRetriggerIngredient(_me, spicy, 0).shouldRetrigger, "first ask: yes")
	assert_false(_res.shouldRetriggerIngredient(_me, spicy, 1).shouldRetrigger, "second ask: no")


func test_retriggers_extra_spicy_once() -> void:
	var extra := ing([], [EXTRA_SPICY])
	assert_true(_res.shouldRetriggerIngredient(_me, extra, 0).shouldRetrigger)
	assert_false(_res.shouldRetriggerIngredient(_me, extra, 1).shouldRetrigger)


func test_both_modifiers_still_retrigger_once() -> void:
	var both := ing([], [SPICY, EXTRA_SPICY])
	assert_true(_res.shouldRetriggerIngredient(_me, both, 0).shouldRetrigger)
	assert_false(_res.shouldRetriggerIngredient(_me, both, 1).shouldRetrigger)


func test_no_retrigger_without_spice() -> void:
	for mods: Array in [[], ["SALTY"]]:
		var i := ing(["MEXICAN"], mods)
		assert_false(_res.shouldRetriggerIngredient(_me, i, 0).shouldRetrigger, str(mods))


func test_answers_carry_no_events() -> void:
	assert_eq(_res.shouldRetriggerIngredient(_me, ing([], [SPICY]), 0).events.size(), 0)
