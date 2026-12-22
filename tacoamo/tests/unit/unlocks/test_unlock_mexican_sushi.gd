extends TacoUnit
## Unit tests for scripts/unlocks/unlock_mexican_sushi_res.gd (the Taco Scroll's requirement), called directly.

const UnlockMexicanSushi := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/unlocks/unlock_mexican_sushi_res.gd")

var _req: UnlockRequirementRes


func before_each() -> void:
	super()
	_req = UnlockMexicanSushi.new()


func test_listens_for_hand_played_only() -> void:
	assert_eq(_req.listenForEvents(), [UnlockableEvent.Type.HAND_PLAYED] as Array[UnlockableEvent.Type])


func test_an_all_mexican_make_unlocks() -> void:
	assert_true(_req.evaluateUnlock({"ingredients": [ing(["MEXICAN"])]}), "one card")
	assert_true(_req.evaluateUnlock({"ingredients": [ing(["MEXICAN", "WRAPPER"]), ing(["MEXICAN", "BASE"])]}))


func test_a_mixed_make_does_not_unlock() -> void:
	assert_false(_req.evaluateUnlock({"ingredients": [ing(["MEXICAN"]), ing(["BASE"])]}))


func test_no_plate_does_not_unlock() -> void:
	assert_false(_req.evaluateUnlock({}), "no ingredients key")
	assert_false(_req.evaluateUnlock({"ingredients": []}), "empty plate")
	assert_false(_req.evaluateUnlock(), "default params")
