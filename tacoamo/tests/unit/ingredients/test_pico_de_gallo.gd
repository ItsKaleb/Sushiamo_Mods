extends TacoUnit
## Unit tests for scripts/ingredients/pico_de_gallo_res.gd: executeOnIngredient called directly.

const PicoDeGalloRes := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/ingredients/pico_de_gallo_res.gd")

var _res: PicoDeGalloRes
var _me: Ingredient


func before_each() -> void:
	super()
	_res = PicoDeGalloRes.new()
	_me = ing_of(_res, ["VEGETARIAN", "TOPPING", "MEXICAN"])


func test_alone_gives_nothing() -> void:
	assert_eq(_res.executeOnIngredient(_me, arr([_me])).size(), 0)


func test_flavour_and_hype_per_other_vegetarian() -> void:
	var veg := ing(["VEGETARIAN"])
	var meat := ing(["MEAT"])
	var events: Array[Event] = _res.executeOnIngredient(_me, arr([_me, veg, meat]))
	assert_eq(events.size(), 4, "one flavour and one hype effect, each with its synergy line")
	assert_ez_effect(events.slice(0, 2), Event.Type.ADD_ING_FLAVOUR, 10, _me.instanceId, veg.instanceId)
	assert_ez_effect(events.slice(2, 4), Event.Type.ADD_HYPE, 1, _me.instanceId, veg.instanceId)


func test_counts_every_other_vegetarian() -> void:
	var events: Array[Event] = _res.executeOnIngredient(_me, arr([ing(["VEGETARIAN"]), _me, ing(["VEGETARIAN"]), ing(["VEGETARIAN"])]))
	assert_eq(of_type(events, Event.Type.ADD_ING_FLAVOUR).size(), 3)
	assert_eq(of_type(events, Event.Type.ADD_HYPE).size(), 3)
