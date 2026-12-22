extends TacoUnit
## Unit tests for scripts/tools/taquero_knife_res.gd: executeBeforeScoring called directly.

const TaqueroKnifeRes := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/tools/taquero_knife_res.gd")

var _res: TaqueroKnifeRes
var _me: Tool


func before_each() -> void:
	super()
	_res = TaqueroKnifeRes.new()
	_me = tool_of(_res)


func test_permanent_bonus_for_each_mexican_ingredient() -> void:
	var real := ing(["MEXICAN"])
	var c := clone(real)
	var plain := ing(["TOPPING"])
	var events: Array[Event] = _res.executeBeforeScoring(_me, arr([c, plain]))
	assert_eq(types_of(events), [Event.Type.DEFERRED, Event.Type.CARD_TEXT_POP, Event.Type.SHAKE])
	assert_eq(one(events, Event.Type.CARD_TEXT_POP).args["card_id"], c.instanceId, "text on the ingredient")
	assert_eq(one(events, Event.Type.SHAKE).args["card_id"], _me.instanceId, "the knife shakes")
	assert_eq(c.bonusScore, 10.0, "the clone at once")
	assert_eq(real.bonusScore, 0.0, "the real ingredient only when played")
	play_deferred(events)
	assert_eq(real.bonusScore, 10.0)
	assert_eq(plain.bonusScore, 0.0, "non-Mexican untouched")


func test_bonus_scales_with_sharpness() -> void:
	_me.state[KnifeTool.SHARPNESS] = 3
	var c := clone(ing(["MEXICAN"]))
	_res.executeBeforeScoring(_me, arr([c]))
	assert_eq(c.bonusScore, 30.0)


func test_bonus_adds_to_an_existing_bonus() -> void:
	var c := clone(ing(["MEXICAN"]))
	c.bonusScore = 5.0
	_res.executeBeforeScoring(_me, arr([c]))
	assert_eq(c.bonusScore, 15.0)


func test_blunt_knife_does_nothing() -> void:
	for sharpness: int in [0, -1]:
		_me.state[KnifeTool.SHARPNESS] = sharpness
		var c := clone(ing(["MEXICAN"]))
		assert_eq(_res.executeBeforeScoring(_me, arr([c])).size(), 0, "sharpness %d" % sharpness)
		assert_eq(c.bonusScore, 0.0)


func test_three_events_per_mexican_ingredient() -> void:
	var events: Array[Event] = _res.executeBeforeScoring(_me, arr([clone(ing(["MEXICAN"])), clone(ing()), clone(ing(["MEXICAN"]))]))
	assert_eq(events.size(), 6)
	assert_eq(of_type(events, Event.Type.DEFERRED).size(), 2)


func test_no_mexican_ingredient_no_events() -> void:
	assert_eq(_res.executeBeforeScoring(_me, arr([ing(["BASE"]), ing(["WRAPPER"])])).size(), 0)
