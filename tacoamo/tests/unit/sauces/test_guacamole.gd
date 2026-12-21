extends TacoUnit
## Unit tests for scripts/sauces/guacamole_res.gd: the sauce hooks called directly on a sauce instance.

const GuacamoleRes := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/sauces/guacamole_res.gd")

var _res: GuacamoleRes
var _me: Sauce


func before_each() -> void:
	super()
	_res = GuacamoleRes.new()
	_me = sauce_of(_res)


func test_use_arms_the_effect() -> void:
	assert_false(_me.hasPendingScoringEffect)
	var events: Array[Event] = _res.executeUse(_me)
	assert_true(_me.hasPendingScoringEffect)
	assert_eq(types_of(events), [Event.Type.CARD_TEXT_POP])
	assert_eq(events[0].args["card_id"], _me.instanceId)


func test_not_armed_gives_nothing() -> void:
	assert_eq(_res.executeOnScoring(_me, arr([ing(["MEXICAN"]), ing(["MEXICAN"])])).size(), 0)


func test_armed_gives_one_global_addition_of_50_per_mexican() -> void:
	_me.hasPendingScoringEffect = true
	var events: Array[Event] = _res.executeOnScoring(_me, arr([ing(["MEXICAN"]), ing(["TOPPING"]), ing(["MEXICAN", "BASE"])]))
	assert_ez_effect(events, Event.Type.ADD_GLOBAL_FLAVOUR, 100, _me.instanceId)


func test_disabled_mexican_ingredients_do_not_count() -> void:
	_me.hasPendingScoringEffect = true
	var disabled := ing(["MEXICAN"])
	disabled.isDisabled = true
	assert_ez_effect(_res.executeOnScoring(_me, arr([ing(["MEXICAN"]), disabled])), Event.Type.ADD_GLOBAL_FLAVOUR, 50, _me.instanceId)


func test_armed_without_mexican_gives_nothing() -> void:
	_me.hasPendingScoringEffect = true
	assert_eq(_res.executeOnScoring(_me, arr([ing(["TOPPING"])])).size(), 0)
	assert_eq(_res.executeOnScoring(_me, arr([])).size(), 0)


func test_scoring_does_not_clear_the_flag_itself() -> void:
	# Clearing it after the make is the vanilla Sauce.executeOnScoring's job.
	_me.hasPendingScoringEffect = true
	_res.executeOnScoring(_me, arr([ing(["MEXICAN"])]))
	assert_true(_me.hasPendingScoringEffect)
