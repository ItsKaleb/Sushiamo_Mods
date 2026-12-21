extends TacoUnit
## Unit tests for scripts/ingredients/lime_wedge_res.gd: state, description and both hooks called directly.

const LimeWedgeRes := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/ingredients/lime_wedge_res.gd")

var _res: LimeWedgeRes
var _me: Ingredient


func before_each() -> void:
	super()
	_res = LimeWedgeRes.new()
	_res.description = "{USES_LEFT} left"   # untranslated, so tr() returns it as is
	_me = ing_of(_res, ["VEGETARIAN", "TOPPING", "MEXICAN"])


func test_description_counts_down_and_stops_at_zero() -> void:
	assert_eq(_res.getDescription(_me), "5 left")
	_me.state[LimeWedgeRes.STATE_USES] = 3
	assert_eq(_res.getDescription(_me), "2 left")
	_me.state[LimeWedgeRes.STATE_USES] = 9
	assert_eq(_res.getDescription(_me), "0 left", "never negative")
	_me.state.erase(LimeWedgeRes.STATE_USES)
	assert_eq(_res.getDescription(_me), "5 left", "missing state = unused")


func test_gives_two_hype_on_itself() -> void:
	assert_ez_effect(_res.executeOnIngredient(_me, arr([_me])), Event.Type.ADD_HYPE, 2, _me.instanceId)


func test_hype_does_not_depend_on_the_plate() -> void:
	var events: Array[Event] = _res.executeOnIngredient(_me, arr([ing(["VEGETARIAN"]), _me, ing(["MEXICAN"])]))
	assert_ez_effect(events, Event.Type.ADD_HYPE, 2, _me.instanceId)


func test_after_scoring_counts_a_use() -> void:
	var c := clone(_me)
	var events: Array[Event] = _res.executeIngredientAfterScoring(c, arr([c]))
	assert_eq(types_of(events), [Event.Type.DEFERRED])
	assert_eq(c.state[LimeWedgeRes.STATE_USES], 1)


func test_fifth_use_destroys_it() -> void:
	_me.state[LimeWedgeRes.STATE_USES] = 4
	var deck := RunData.getMasterDeck()
	deck.append(_me)
	for i in 30: deck.append(ing())
	var c := clone(_me)
	var events: Array[Event] = _res.executeIngredientAfterScoring(c, arr([c]))
	assert_eq(one(events, Event.Type.DESTROY_CARD).args["card_id"], _me.instanceId)
	var text: String = one(events, Event.Type.CARD_TEXT_SHAKE).args["text"]
	assert_eq(text, TextUtil.destroy("Used up!"), "the message, wrapped once")
