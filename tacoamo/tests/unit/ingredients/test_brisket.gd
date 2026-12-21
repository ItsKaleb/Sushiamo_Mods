extends TacoUnit
## Unit tests for scripts/ingredients/brisket_res.gd: executeOnOtherIngredient called directly.

const BrisketRes := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/ingredients/brisket_res.gd")

var _res: BrisketRes
var _me: Ingredient


func before_each() -> void:
	super()
	_res = BrisketRes.new()
	_me = ing_of(_res, ["MEAT", "TOPPING", "MEXICAN"])


func test_multiplies_other_meat() -> void:
	var target := ing(["MEAT"])
	var events: Array[Event] = _res.executeOnOtherIngredient(_me, target, arr([_me, target]))
	assert_ez_effect(events, Event.Type.MULT_ING_FLAVOUR, 2.5, target.instanceId, _me.instanceId)


func test_meat_does_not_need_to_be_mexican() -> void:
	var target := ing(["MEAT", "FISH"])
	assert_ez_effect(_res.executeOnOtherIngredient(_me, target, arr([_me, target])), Event.Type.MULT_ING_FLAVOUR, 2.5, target.instanceId, _me.instanceId)


func test_ignores_non_meat() -> void:
	for types: Array in [["VEGETARIAN"], ["MEXICAN", "TOPPING"], []]:
		var target := ing(types)
		assert_eq(_res.executeOnOtherIngredient(_me, target, arr([_me, target])).size(), 0, str(types))
