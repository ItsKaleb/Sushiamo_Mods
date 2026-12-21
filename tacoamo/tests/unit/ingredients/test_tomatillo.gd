extends TacoUnit
## Unit tests for scripts/ingredients/tomatillo_res.gd: executeOnIngredient called directly.

const TomatilloRes := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/ingredients/tomatillo_res.gd")

var _res: TomatilloRes
var _me: Ingredient


func before_each() -> void:
	super()
	_res = TomatilloRes.new()
	_me = ing_of(_res, ["VEGETARIAN", "TOPPING", "MEXICAN"])


func test_alone_gives_nothing() -> void:
	assert_eq(_res.executeOnIngredient(_me, arr([_me])).size(), 0)


func test_flavour_to_itself_per_other_vegetarian() -> void:
	var veg := ing(["VEGETARIAN"])
	var events: Array[Event] = _res.executeOnIngredient(_me, arr([ing(["MEAT"]), veg, _me]))
	assert_ez_effect(events, Event.Type.ADD_ING_FLAVOUR, 20, _me.instanceId, veg.instanceId)


func test_no_hype() -> void:
	var events: Array[Event] = _res.executeOnIngredient(_me, arr([_me, ing(["VEGETARIAN"]), ing(["VEGETARIAN"])]))
	assert_eq(of_type(events, Event.Type.ADD_ING_FLAVOUR).size(), 2)
	assert_eq(of_type(events, Event.Type.ADD_HYPE).size(), 0)
