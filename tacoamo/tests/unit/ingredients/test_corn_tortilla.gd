extends TacoUnit
## Unit tests for scripts/ingredients/corn_tortilla_res.gd: executeOnOtherIngredient called directly.

const CornTortillaRes := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/ingredients/corn_tortilla_res.gd")

var _res: CornTortillaRes
var _me: Ingredient


func before_each() -> void:
	super()
	_res = CornTortillaRes.new()
	_me = ing_of(_res, ["WRAPPER", "MEXICAN"])


func test_adds_flavour_to_another_mexican_ingredient() -> void:
	var target := ing(["MEXICAN"])
	var events: Array[Event] = _res.executeOnOtherIngredient(_me, target, arr([_me, target]))
	assert_ez_effect(events, Event.Type.ADD_ING_FLAVOUR, 25, target.instanceId, _me.instanceId)


func test_ignores_a_non_mexican_ingredient() -> void:
	var target := ing(["TOPPING", "VEGETARIAN"])
	assert_eq(_res.executeOnOtherIngredient(_me, target, arr([_me, target])).size(), 0)


func test_another_corn_tortilla_counts() -> void:
	var other := ing_of(CornTortillaRes.new(), ["WRAPPER", "MEXICAN"])
	assert_ez_effect(_res.executeOnOtherIngredient(_me, other, arr([_me, other])), Event.Type.ADD_ING_FLAVOUR, 25, other.instanceId, _me.instanceId)
