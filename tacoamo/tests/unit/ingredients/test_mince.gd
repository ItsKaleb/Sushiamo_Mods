extends TacoUnit
## Unit tests for scripts/ingredients/mince_res.gd: executeOnOtherIngredient called directly.

const MinceRes := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/ingredients/mince_res.gd")

var _res: MinceRes
var _me: Ingredient


func before_each() -> void:
	super()
	_res = MinceRes.new()
	_me = ing_of(_res, ["MEAT", "TOPPING", "MEXICAN"])


func test_adds_flavour_to_a_vegetarian() -> void:
	var target := ing(["VEGETARIAN"])
	var events: Array[Event] = _res.executeOnOtherIngredient(_me, target, arr([_me, target]))
	assert_ez_effect(events, Event.Type.ADD_ING_FLAVOUR, 25, target.instanceId, _me.instanceId)


func test_ignores_non_vegetarians() -> void:
	for types: Array in [["MEAT"], ["MEXICAN"], ["FISH", "TOPPING"]]:
		var target := ing(types)
		assert_eq(_res.executeOnOtherIngredient(_me, target, arr([_me, target])).size(), 0, str(types))
