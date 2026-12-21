extends TacoUnit
## Unit tests for scripts/ingredients/flour_tortilla_res.gd: executeOnIngredient called directly.

const FlourTortillaRes := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/ingredients/flour_tortilla_res.gd")

var _res: FlourTortillaRes
var _me: Ingredient


func before_each() -> void:
	super()
	_res = FlourTortillaRes.new()
	_me = ing_of(_res, ["WRAPPER", "MEXICAN"])


func test_alone_gives_nothing() -> void:
	assert_eq(_res.executeOnIngredient(_me, arr([_me])).size(), 0, "itself does not count")


func test_one_bonus_per_other_mexican_ingredient() -> void:
	var a := ing(["MEXICAN"])
	var plain := ing(["TOPPING"])
	var b := ing(["MEXICAN", "BASE"])
	var events: Array[Event] = _res.executeOnIngredient(_me, arr([a, _me, plain, b]))
	assert_eq(types_of(events), [Event.Type.SYNERGY_EFFECT, Event.Type.ADD_ING_FLAVOUR, Event.Type.SYNERGY_EFFECT, Event.Type.ADD_ING_FLAVOUR])
	assert_ez_effect(events.slice(0, 2), Event.Type.ADD_ING_FLAVOUR, 10, _me.instanceId, a.instanceId)
	assert_ez_effect(events.slice(2, 4), Event.Type.ADD_ING_FLAVOUR, 10, _me.instanceId, b.instanceId)


func test_a_clone_of_itself_is_not_another_ingredient() -> void:
	assert_eq(_res.executeOnIngredient(_me, arr([_me, clone(_me)])).size(), 0)
