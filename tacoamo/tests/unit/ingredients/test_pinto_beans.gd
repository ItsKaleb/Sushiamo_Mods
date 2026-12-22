extends TacoUnit
## Unit tests for scripts/ingredients/pinto_beans_res.gd: executeOnOtherIngredient called directly.

const PintoBeansRes := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/ingredients/pinto_beans_res.gd")

var _res: PintoBeansRes
var _me: Ingredient


func before_each() -> void:
	super()
	_res = PintoBeansRes.new()
	_me = ing_of(_res, ["BASE", "VEGETARIAN", "MEXICAN"])


func test_adds_flavour_to_a_topping() -> void:
	var target := ing(["TOPPING"])
	var events: Array[Event] = _res.executeOnOtherIngredient(_me, target, arr([_me, target]))
	assert_ez_effect(events, Event.Type.ADD_ING_FLAVOUR, 25, target.instanceId, _me.instanceId)


func test_ignores_non_toppings() -> void:
	for types: Array in [["BASE"], ["WRAPPER", "MEXICAN"], ["VEGETARIAN"]]:
		var target := ing(types)
		assert_eq(_res.executeOnOtherIngredient(_me, target, arr([_me, target])).size(), 0, str(types))
