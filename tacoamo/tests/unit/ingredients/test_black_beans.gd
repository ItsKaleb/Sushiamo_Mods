extends TacoUnit
## Unit tests for scripts/ingredients/black_beans_res.gd: executeOnIngredient called directly.

const BlackBeansRes := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/ingredients/black_beans_res.gd")

var _res: BlackBeansRes
var _me: Ingredient


func before_each() -> void:
	super()
	_res = BlackBeansRes.new()
	_me = ing_of(_res, ["BASE", "VEGETARIAN", "MEXICAN"])


func test_alone_counts_itself_as_a_base() -> void:
	var events: Array[Event] = _res.executeOnIngredient(_me, arr([_me]))
	assert_ez_effect(events, Event.Type.ADD_HYPE, 1, _me.instanceId, _me.instanceId)


func test_one_hype_per_base_in_plate_order() -> void:
	var rice := ing(["BASE"])
	var lettuce := ing(["WRAPPER"])
	var other_base := ing(["BASE", "MEXICAN"])
	var events: Array[Event] = _res.executeOnIngredient(_me, arr([rice, _me, lettuce, other_base]))
	var hype := of_type(events, Event.Type.ADD_HYPE)
	assert_eq(hype.size(), 3, "rice, itself and the other base")
	var causes: Array = []
	for e: Event in of_type(events, Event.Type.SYNERGY_EFFECT): causes.append(e.args["from_ids"][0])
	assert_eq(causes, [rice.instanceId, _me.instanceId, other_base.instanceId])
	for e: Event in hype:
		assert_eq(e.args["card_id"], _me.instanceId, "the hype is shown on the beans")
		assert_eq(e.args["amount"], 1.0)


func test_no_base_no_hype() -> void:
	var beans := ing_of(_res, ["MEXICAN"])   # not a Base itself here, to isolate the count
	assert_eq(_res.executeOnIngredient(beans, arr([beans, ing(["WRAPPER"]), ing(["TOPPING"])])).size(), 0)
