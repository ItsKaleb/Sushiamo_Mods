extends TacoUnit
## Unit tests for scripts/tools/tortilla_press_res.gd: hasMexicanWrapper, getSelectedIngredients and changeValue called
## directly. (tests/integration/tools/test_tortilla_press.gd covers real selected hand cards.)

const TortillaPressRes := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/tools/tortilla_press_res.gd")

var _res: TortillaPressRes
var _me: Tool


func before_each() -> void:
	super()
	_res = TortillaPressRes.new()
	_me = tool_of(_res)


func test_hasMexicanWrapper() -> void:
	assert_true(TortillaPressRes.hasMexicanWrapper([ing(["WRAPPER", "MEXICAN"])]))
	assert_true(TortillaPressRes.hasMexicanWrapper([ing(["TOPPING"]), ing(["WRAPPER", "MEXICAN"])]), "anywhere in the selection")
	assert_false(TortillaPressRes.hasMexicanWrapper([]), "empty")
	assert_false(TortillaPressRes.hasMexicanWrapper([ing(["WRAPPER"])]), "wrapper not Mexican")
	assert_false(TortillaPressRes.hasMexicanWrapper([ing(["BASE", "MEXICAN"])]), "Mexican, not a wrapper")
	assert_false(TortillaPressRes.hasMexicanWrapper([ing(["WRAPPER"]), ing(["MEXICAN"])]), "the two types on different ingredients")


func test_no_hand_means_no_selection() -> void:
	assert_eq(TortillaPressRes.getSelectedIngredients().size(), 0)


func test_changeValue_without_a_selection_keeps_the_limit() -> void:
	assert_eq(_res.changeValue(_me, Value.Type.MAX_PLAYABLE_CARDS, 5), 5)


func test_changeValue_passes_other_value_types_through() -> void:
	for type: Value.Type in Value.Type.values():
		if type == Value.Type.MAX_PLAYABLE_CARDS: continue
		var sentinel := {"unchanged": true}
		assert_eq(_res.changeValue(_me, type, sentinel), sentinel, "%s untouched" % Value.Type.keys()[type])
