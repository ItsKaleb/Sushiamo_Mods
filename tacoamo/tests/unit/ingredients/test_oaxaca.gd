extends TacoUnit
## Unit tests for scripts/ingredients/oaxaca_res.gd: executeOnOtherIngredient called directly.

const OaxacaRes := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/ingredients/oaxaca_res.gd")

var _res: OaxacaRes
var _me: Ingredient


func before_each() -> void:
	super()
	_res = OaxacaRes.new()
	_me = ing_of(_res, ["VEGETARIAN", "TOPPING", "MEXICAN"])


func test_adds_flavour_to_meat() -> void:
	var target := ing(["MEAT"])
	var events: Array[Event] = _res.executeOnOtherIngredient(_me, target, arr([_me, target]))
	assert_ez_effect(events, Event.Type.ADD_ING_FLAVOUR, 50, target.instanceId, _me.instanceId)


func test_ignores_non_meat() -> void:
	for types: Array in [["VEGETARIAN"], ["MEXICAN"], ["FISH"]]:
		var target := ing(types)
		assert_eq(_res.executeOnOtherIngredient(_me, target, arr([_me, target])).size(), 0, str(types))
