extends TacoUnit
## Unit tests for scripts/ingredients/black_corn_tortilla_res.gd: executeOnOtherIngredient called directly.

const BlackCornTortillaRes := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/ingredients/black_corn_tortilla_res.gd")

var _res: BlackCornTortillaRes
var _me: Ingredient


func before_each() -> void:
	super()
	_res = BlackCornTortillaRes.new()
	_me = ing_of(_res, ["WRAPPER", "MEXICAN"])


func test_multiplies_another_mexican_ingredient() -> void:
	var target := ing(["MEXICAN", "BASE"])
	var events: Array[Event] = _res.executeOnOtherIngredient(_me, target, arr([_me, target]))
	assert_ez_effect(events, Event.Type.MULT_ING_FLAVOUR, 2.0, target.instanceId, _me.instanceId)


func test_ignores_a_non_mexican_ingredient() -> void:
	var target := ing(["WRAPPER"])
	assert_eq(_res.executeOnOtherIngredient(_me, target, arr([_me, target])).size(), 0)
