extends TacoUnit
## Unit tests for scripts/sauces/salsa_verde_res.gd: canUse and executeUse called directly.

const SalsaVerdeRes := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/sauces/salsa_verde_res.gd")

var _res: SalsaVerdeRes
var _me: Sauce


func before_each() -> void:
	super()
	_res = SalsaVerdeRes.new()
	_me = sauce_of(_res)


func test_canUse_needs_exactly_one_selected_ingredient() -> void:
	var a := ing()
	assert_true(_res.canUse(_me, arr([a]), arr([a])))
	assert_false(_res.canUse(_me, arr([a]), arr([])))
	assert_false(_res.canUse(_me, arr([a]), arr([a, ing()])))


func test_any_ingredient_can_be_the_target() -> void:
	assert_true(_res.canUse(_me, arr([]), arr([ing(["FISH"], ["SPICY"])])), "no type or modifier restriction")


func test_use_adds_60_permanent_flavour_when_played() -> void:
	var target := ing()
	target.bonusScore = 10.0
	var events: Array[Event] = _res.executeUse(_me, arr([target]), arr([target]))
	assert_eq(types_of(events), [Event.Type.POP, Event.Type.PAUSE, Event.Type.DEFERRED, Event.Type.CARD_TEXT_POP])
	assert_eq(events[0].args["card_id"], _me.instanceId, "the sauce pops")
	assert_eq(events[3].args["card_id"], target.instanceId, "the text is on the target")
	assert_string_contains(String(events[3].args["text"]), "60")
	assert_eq(target.bonusScore, 10.0, "not before playback")
	play_deferred(events)
	assert_eq(target.bonusScore, 70.0)
