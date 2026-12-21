extends TacoUnit
## Unit tests for scripts/unlocks/unlock_mexican_service_res.gd: the static rules on a bare RoundData, and
## evaluateUnlock with the round set directly on RunData. (tests/integration/pantries/test_taco_pantry.gd plays whole
## services through the unlock system.)

const UnlockMexicanService := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/unlocks/unlock_mexican_service_res.gd")

var _round: RoundData


func before_each() -> void:
	super()
	_round = RoundData.new()


func _mex() -> Ingredient:
	return ing(["MEXICAN"])


## Records one make on the round like the game does: the round counts the hand, then HAND_PLAYED is recorded.
func _play(round_data: RoundData, plate: Array) -> void:
	round_data._handsPlayedInRound += 1
	UnlockMexicanService.record_hand(round_data, plate)


# --- is_all_mexican_sushi -------------------------------------------------------------------------------------------

func test_all_mexican_sushi() -> void:
	assert_true(UnlockMexicanService.is_all_mexican_sushi([_mex()]), "one card")
	assert_true(UnlockMexicanService.is_all_mexican_sushi([_mex(), ing(["MEXICAN", "BASE"]), _mex()]))
	assert_false(UnlockMexicanService.is_all_mexican_sushi([]), "empty plate")
	assert_false(UnlockMexicanService.is_all_mexican_sushi([_mex(), ing(["BASE"])]), "one non-Mexican card")
	assert_false(UnlockMexicanService.is_all_mexican_sushi([ing()]))


func test_disabled_cards_count_by_their_types() -> void:
	var disabled := _mex()
	disabled.isDisabled = true
	assert_true(UnlockMexicanService.is_all_mexican_sushi([disabled]))


# --- record_hand ----------------------------------------------------------------------------------------------------

func test_record_hand_counts_makes() -> void:
	UnlockMexicanService.record_hand(_round, [_mex()])
	UnlockMexicanService.record_hand(_round, [_mex(), _mex()])
	assert_eq(_round.get_meta(UnlockMexicanService.META_HANDS), 2)
	assert_false(_round.has_meta(UnlockMexicanService.META_SPOILED), "all Mexican: not spoiled")


func test_record_hand_marks_a_non_mexican_make() -> void:
	UnlockMexicanService.record_hand(_round, [_mex(), ing()])
	assert_true(_round.get_meta(UnlockMexicanService.META_SPOILED))
	UnlockMexicanService.record_hand(_round, [_mex()])
	assert_true(_round.get_meta(UnlockMexicanService.META_SPOILED), "stays spoiled")


func test_record_hand_ignores_empty_plates_and_no_round() -> void:
	UnlockMexicanService.record_hand(_round, [])
	assert_false(_round.has_meta(UnlockMexicanService.META_HANDS))
	UnlockMexicanService.record_hand(null, [_mex()])
	pass_test("no crash without a round")


# --- is_mexican_service ---------------------------------------------------------------------------------------------

func test_service_of_only_mexican_makes() -> void:
	_play(_round, [_mex()])
	_play(_round, [_mex(), _mex()])
	assert_true(UnlockMexicanService.is_mexican_service(_round))


func test_service_with_one_spoiled_make() -> void:
	_play(_round, [_mex()])
	_play(_round, [ing()])
	assert_false(UnlockMexicanService.is_mexican_service(_round))


func test_service_without_makes() -> void:
	assert_false(UnlockMexicanService.is_mexican_service(_round))
	assert_false(UnlockMexicanService.is_mexican_service(null))


func test_service_with_an_unrecorded_make() -> void:
	_round._handsPlayedInRound = 1   # a make before the requirement was tracking
	_play(_round, [_mex()])
	assert_false(UnlockMexicanService.is_mexican_service(_round), "1 recorded of 2 played")


# --- the requirement itself ----------------------------------------------------------------------------------------

func test_listens_for_hand_played_and_round_won() -> void:
	var req: UnlockRequirementRes = UnlockMexicanService.new()
	assert_eq(req.listenForEvents(), [UnlockableEvent.Type.HAND_PLAYED, UnlockableEvent.Type.ROUND_WON] as Array[UnlockableEvent.Type])


func test_evaluate_records_plates_and_unlocks_on_the_win() -> void:
	var req: UnlockRequirementRes = UnlockMexicanService.new()
	var plate: Array = [_mex(), _mex()]    # built before the round exists (an active round changes Ingredient updates)
	RunData.getData().activeRound = _round
	_round._handsPlayedInRound += 1
	assert_false(req.evaluateUnlock({"ingredients": plate}), "a make alone never unlocks")
	assert_eq(_round.get_meta(UnlockMexicanService.META_HANDS), 1, "recorded on the active round")
	assert_true(req.evaluateUnlock({}), "the win (no plate) unlocks")


func test_evaluate_win_after_a_mixed_make_does_not_unlock() -> void:
	var req: UnlockRequirementRes = UnlockMexicanService.new()
	var plate: Array = [_mex(), ing()]
	RunData.getData().activeRound = _round
	_round._handsPlayedInRound += 1
	req.evaluateUnlock({"ingredients": plate})
	assert_false(req.evaluateUnlock({}))


func test_evaluate_without_a_round() -> void:
	var req: UnlockRequirementRes = UnlockMexicanService.new()
	assert_false(req.evaluateUnlock({"ingredients": [_mex()]}))
	assert_false(req.evaluateUnlock({}))
