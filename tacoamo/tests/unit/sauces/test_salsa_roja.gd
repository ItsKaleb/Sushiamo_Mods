extends TacoUnit
## Unit tests for scripts/sauces/salsa_roja_res.gd: canUse and executeUse called directly (register/registerUnlock are
## global registrations, covered by tests/integration/sauces/test_salsa_roja.gd).

const SalsaRojaRes := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/sauces/salsa_roja_res.gd")
const EXTRA_SPICY := "MODIFIER_EXTRA_SPICY"

var _res: SalsaRojaRes
var _me: Sauce


func before_each() -> void:
	super()
	_res = SalsaRojaRes.new()
	_res.modifier = GetModifiers.getById(EXTRA_SPICY)   # set by register() in the game
	_me = sauce_of(_res)


func test_canUse_needs_exactly_one_selected_ingredient() -> void:
	var a := ing()
	assert_true(_res.canUse(_me, arr([a]), arr([a])))
	assert_false(_res.canUse(_me, arr([a]), arr([])), "none selected")
	assert_false(_res.canUse(_me, arr([a, ing()]), arr([a, ing()])), "two selected")


func test_canUse_refuses_an_extra_spicy_ingredient() -> void:
	assert_false(_res.canUse(_me, arr([]), arr([ing([], [EXTRA_SPICY])])))
	assert_true(_res.canUse(_me, arr([]), arr([ing([], ["SPICY"])])), "plain Spicy can be upgraded")


func test_use_applies_extra_spicy_when_played() -> void:
	var target := ing()
	var events: Array[Event] = _res.executeUse(_me, arr([target]), arr([target]))
	assert_eq(types_of(events), [Event.Type.POP, Event.Type.PAUSE, Event.Type.DEFERRED, Event.Type.CARD_TEXT_POP])
	assert_eq(events[0].args["card_id"], _me.instanceId)
	assert_eq(events[3].args["card_id"], target.instanceId)
	assert_false(target.hasModifierId(EXTRA_SPICY), "not before playback")
	play_deferred(events)
	assert_true(target.hasModifierId(EXTRA_SPICY))
