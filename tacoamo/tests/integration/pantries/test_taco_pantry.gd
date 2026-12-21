extends TacoTest
## The Taco Pantry (a starting pantry of only Mexican ingredients) and its unlock requirement
## (complete, i.e. win, a service in which every sushi had only Mexican ingredients).

const ID := "DECK_TACO_PANTRY"
const REQ_ID := "UNLOCK_TACO_PANTRY"
const COMMON := Rarity.Type.COMMON

var _saved_unlock_data: PlayerUnlockSaveData


func before_each() -> void:
	super()
	# A fresh unlock save for every test, so nothing depends on what the SushiamoDev user dir already holds.
	_saved_unlock_data = PlayerUnlockSaveManager._data
	PlayerUnlockSaveManager._data = PlayerUnlockSaveData.new()


func after_each() -> void:
	PlayerUnlockSaveManager._data = _saved_unlock_data
	super()


func _deck() -> DeckRes:
	return GetDecks.getById(ID)


func _req() -> UnlockRequirementRes:
	return GetUnlockReq.getById(REQ_ID)


func _unlocked() -> bool:
	return PlayerUnlockSaveManager.getUnlockData().isUnlocked(_deck())


func _count(items: Array[DeckItemRes], ing_id: String) -> int:
	var n := 0
	for item in items:
		if item.ingredient.id == ing_id: n += 1
	return n


func _has_type(res: IngredientRes, type_id: String) -> bool:
	return res.types.any(func(t: IngredientTypeRes) -> bool: return t.id == type_id)


# ---------------------------------------------------------------- registration

func test_registered_once() -> void:
	assert_not_null(_deck(), "registered by id")
	var n := 0
	for d: DeckRes in ResourcesDB.allDecks:
		if d.id == ID: n += 1
	assert_eq(n, 1, "registered exactly once")


func test_listed_on_the_new_run_screen_after_the_vanilla_pantries() -> void:
	var sorted := GetDecks.getSortedAll()
	assert_true(sorted.has(_deck()), "included although locked")
	assert_eq(sorted.back().id, ID, "last")


func test_name_fits_and_is_translated() -> void:
	var name_text: String = tr(_deck().name)
	assert_eq(name_text, "Taco Pantry")
	assert_lte(name_text.length(), 13, "names are kept to 13 characters")
	assert_ne(tr(_deck().description), _deck().description, "description is translated")
	assert_string_contains(tr(_deck().description), "ingredients")
	assert_eq(tr(_req().rewardName), "Taco Pantry", "the unlock popup shows the pantry name")


# ---------------------------------------------------------------- contents


func test_starting_contents_are_sized_like_the_vanilla_starter_pantries() -> void:
	var items := _deck().getItemsFilteringLocked()
	assert_eq(items.size(), 36)
	assert_between(items.size(), 24, 44, "between the Vegetarian (24) and Meat (44) pantries")
	assert_eq(_count(items, "INGREDIENT_BLACK_BEANS"), 9)
	assert_eq(_count(items, "INGREDIENT_FLOUR_TORTILLA"), 9)
	assert_eq(_count(items, "INGREDIENT_PICO_DE_GALLO"), 6)
	assert_eq(_count(items, "INGREDIENT_TOMATILLO"), 6)
	assert_eq(_count(items, "INGREDIENT_MINCE"), 6)


func test_starting_contents_are_playable_a_quarter_bases_a_quarter_wrappers_rest_toppings() -> void:
	var bases := 0
	var wrappers := 0
	var toppings := 0
	for item in _deck().getItemsFilteringLocked():
		if _has_type(item.ingredient, "BASE"): bases += 1
		if _has_type(item.ingredient, "WRAPPER"): wrappers += 1
		if _has_type(item.ingredient, "TOPPING"): toppings += 1
	assert_eq(bases, 9)
	assert_eq(wrappers, 9)
	assert_eq(toppings, 18)


func test_every_content_ingredient_is_unlocked_so_nothing_is_filtered_out() -> void:
	var data := PlayerUnlockSaveManager.getUnlockData()
	for entry: Array in load("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/pantries/taco_pantry_res.gd").CONTENTS:
		var res := GetIngredients.getById(entry[0])
		assert_not_null(res, "%s exists" % entry[0])
		assert_true(data.isUnlocked(res), "%s is unlocked in a fresh save" % entry[0])
	assert_eq(_deck().getItemsFilteringLocked().size(), 36, "fresh save: nothing dropped")


func test_description_lists_the_ingredients() -> void:
	var text := _deck().getDescription()
	assert_string_contains(text, "x9")
	assert_string_contains(text, "Black Beans")
	assert_string_contains(text, "Flour Tortilla")
	assert_string_contains(text, "Mince")
	assert_false(text.contains("DECK_TACO_PANTRY"), "no raw key")


func test_master_deck_is_built_from_it() -> void:
	var ings := RunData._createIngredientsFromMasterDeck(_deck())
	assert_eq(ings.size(), 36)
	for ing in ings:
		assert_true(ing.hasType("MEXICAN"), "%s" % ing.data.id)


# ---------------------------------------------------------------- start choice


func test_start_choice_offers_only_mexican_ingredients() -> void:
	RunData.getData()._config = RunConfig.new(ID, "", "", "TACOTEST", false)   # discoverDef is a no-op in manual-seed runs
	for res: IngredientRes in _deck().getItemsFilteringLocked().map(func(i: DeckItemRes) -> IngredientRes: return i.ingredient):
		PlayerUnlockSaveManager.getUnlockData().discoverDef(res)
	for seed_name in ["A", "B", "C", "D"]:
		TacoFixtures.reseed(seed_name)
		var offered := GetIngredients.getSomeRandom(3, false, _deck().getBannedIngredientsForStartChoice(), false)
		assert_eq(offered.size(), 3)
		for ing in offered:
			assert_true(_has_type(ing.data, "MEXICAN"), "%s offered with seed %s" % [ing.data.id, seed_name])


func test_other_pantries_are_unaffected() -> void:
	assert_true(GetDecks.getById("APPRENTICE_PANTRY").getBannedIngredientsForStartChoice().is_empty())
	assert_true(PlayerUnlockSaveManager.getUnlockData().isUnlocked(GetDecks.getById("APPRENTICE_PANTRY")))


# ---------------------------------------------------------------- locked by default

func test_locked_by_default() -> void:
	assert_false(_deck().alreadyUnlocked)
	assert_false(_unlocked(), "a fresh save has it locked")
	assert_false(PlayerUnlockSaveManager.getUnlockData().isUnlockRequirementCompleted(_req()))


func test_requirement_is_registered_and_found_through_the_item_lookup() -> void:
	var req := _req()
	assert_not_null(req)
	assert_eq(req.unlockableItem, _deck())
	assert_eq(GetUnlockReq.getByUnlockableItemId(ID), req, "the lazily built lookup knows it (cache gotcha)")
	var n := 0
	for r: UnlockRequirementRes in ResourcesDB.allUnlockRequirements:
		if r.id == REQ_ID: n += 1
	assert_eq(n, 1, "registered exactly once")
	assert_false(req.isRequirementSecret, "the hint is shown in the tooltip")
	assert_eq(req.listenForEvents(), [UnlockableEvent.Type.HAND_PLAYED, UnlockableEvent.Type.ROUND_WON] as Array[UnlockableEvent.Type])


func test_hint_text_is_translated() -> void:
	var text := _req().getDescriptionText()
	assert_ne(text, "UNLOCK_TACO_PANTRY_DESC", "no raw key")
	assert_string_contains(text, "Mexican")
	assert_string_contains(text, "service")
	assert_string_contains(text, "{mex}Mexican{}", "coloured with the vanilla type token, like vanilla's {fish}Fish{} hints")
	assert_false(text.contains("{COUNT}"), "no leftover placeholder")


# ---------------------------------------------------------------- the condition: a service of only Mexican sushi
#
# A "service" is a round (RoundData). The requirement records each make on HAND_PLAYED and decides on ROUND_WON.

func _mex(ids: Array = ["INGREDIENT_BLACK_BEANS", "INGREDIENT_FLOUR_TORTILLA"]) -> Array:
	var out: Array = []
	for id: String in ids: out.append(TacoFixtures.ingredient(id))
	return out


func _mixed() -> Array:
	return [TacoFixtures.ingredient("INGREDIENT_BLACK_BEANS"), TacoFixtures.ingredient("CUCUMBER")]


func _start_service() -> RoundData:
	if RunData.getMap() == null:
		RunData.getData()._map = MapData.new()   # no stops: ingredients built during a round look up the current stop
	RunData.newRound(100.0, 4, 3, [] as Array[Ingredient])
	return RunData.getRound()


## One make in the current service: the game consumes the hand, scores it, then fires HAND_PLAYED with the plate.
func _make(ings: Array) -> void:
	RunData.getRound().consumeHand()
	_notify(UnlockableEvent.Type.HAND_PLAYED, {"ingredients": ings})


## The vanilla flow when the round is won and the player continues (round_won.gd).
func _win_service() -> void:
	_notify(UnlockableEvent.Type.ROUND_WON, {"payoutAmount": 5.0})


## What `UnlockManager.notifyUnlockRequirements` does for this requirement (without the popup scene, which cannot be
## instantiated headless): skip it if completed or if the event is not one it listens for, else evaluate and complete.
func _notify(event: UnlockableEvent.Type, params: Dictionary) -> void:
	var req := _req()
	if PlayerUnlockSaveManager.getUnlockData().isUnlockRequirementCompleted(req): return
	if event not in req.listenForEvents(): return
	if req.evaluateUnlock(params):
		req.completeUnlock()


func test_service_of_only_mexican_sushi_won_unlocks_the_pantry() -> void:
	_start_service()
	_make(_mex())
	_make(_mex(["INGREDIENT_MINCE", "INGREDIENT_PICO_DE_GALLO", "INGREDIENT_TOMATILLO"]))
	assert_false(_unlocked(), "not yet: the service is not won")
	_win_service()
	assert_true(_unlocked(), "unlocked when the service is won")
	assert_true(PlayerUnlockSaveManager.getUnlockData().isUnlockRequirementCompleted(_req()))
	assert_true(RunData.getStats().unlockedItemIds.has(ID), "listed in the run summary as newly unlocked")


func test_making_sushi_alone_never_unlocks_it() -> void:
	_start_service()
	_make(_mex())
	_make(_mex())
	assert_false(_unlocked(), "HAND_PLAYED only records")
	assert_false(_req().evaluateUnlock({"ingredients": _mex()}), "recording a make never reports a win")


func test_one_non_mexican_sushi_in_the_service_spoils_it() -> void:
	_start_service()
	_make(_mex())
	_make(_mixed())
	_make(_mex())
	_win_service()
	assert_false(_unlocked(), "one mixed make anywhere in the service")


func test_service_lost_does_not_unlock_it() -> void:
	_start_service()
	_make(_mex())
	_make(_mex())
	# A lost service fires RUN_LOST / drops the round and never ROUND_WON; neither event unlocks.
	_notify(UnlockableEvent.Type.RUN_LOST, {})
	RunData.destroyRound()
	_notify(UnlockableEvent.Type.ROUND_WON, {"payoutAmount": 0.0})   # even if a stray win event came without a round
	assert_false(_unlocked())


func test_discarded_or_unplayed_cards_do_not_matter() -> void:
	_start_service()
	# Cards sitting in the round deck / hand (here a vanilla one) and discards are not part of any plate.
	RunData.getRound().consumeDiscard()
	_notify(UnlockableEvent.Type.INGREDIENT_DISCARDED, {"count": 3})
	RunData.getRound().getDeck().handPile.append(TacoFixtures.ingredient("RICE"))
	_make(_mex())
	_win_service()
	assert_true(_unlocked())


func test_the_flag_resets_between_services() -> void:
	var first := _start_service()
	_make(_mixed())
	assert_true(first.get_meta(_req().script.META_SPOILED, false), "the first service is spoiled")
	var second := _start_service()
	assert_ne(first, second)
	assert_false(second.get_meta(_req().script.META_SPOILED, false), "a new service starts clean")
	_make(_mex())
	_win_service()
	assert_true(_unlocked(), "a clean service after a spoiled one still unlocks it")


func test_a_won_spoiled_service_then_a_clean_one() -> void:
	_start_service()
	_make(_mixed())
	_win_service()
	assert_false(_unlocked())
	RunData.destroyRound()
	_start_service()
	_make(_mex())
	_make(_mex())
	_win_service()
	assert_true(_unlocked())


func test_hand_played_is_not_recorded_once_unlocked() -> void:
	_start_service()
	_make(_mex())
	_win_service()
	assert_true(_unlocked())
	var round_data := _start_service()
	_make(_mixed())
	assert_false(round_data.has_meta(_req().script.META_HANDS), "completed requirements are skipped by the dispatcher: no tracking")


func test_service_state_survives_a_save_and_reload_mid_service() -> void:
	var round_data := _start_service()
	_make(_mex())
	var path := "user://tacoamo_pt1g_run_roundtrip.res"
	var err := ResourceSaver.save(RunData.getData(), path)
	assert_eq(err, OK, "RunData saved the way RunSaveManager does it")
	var loaded: Variant = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)
	DirAccess.remove_absolute(path)
	assert_true(loaded is RunData)
	var restored: RoundData = (loaded as RunData).activeRound
	assert_not_null(restored)
	assert_ne(restored, round_data, "a different object after the reload")
	assert_eq(restored.get_meta(_req().script.META_HANDS, 0), 1, "the recorded make survived")
	assert_eq(restored.getHandsPlayedInRound(), 1)
	# Continue the service after the reload: a clean second make and a win unlock it.
	RunData._data = loaded
	_make(_mex())
	_win_service()
	assert_true(_unlocked(), "the service continued after the reload counts both makes")


func test_a_spoiled_service_stays_spoiled_after_a_reload() -> void:
	_start_service()
	_make(_mixed())
	var path := "user://tacoamo_pt1g_run_roundtrip2.res"
	assert_eq(ResourceSaver.save(RunData.getData(), path), OK)
	var loaded: Variant = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)
	DirAccess.remove_absolute(path)
	RunData._data = loaded
	_make(_mex())
	_win_service()
	assert_false(_unlocked(), "the make before the save still spoils the service")


func test_other_events_do_not_unlock_it() -> void:
	_start_service()
	_make(_mex())
	_notify(UnlockableEvent.Type.RUN_WON, {})
	assert_false(_unlocked(), "only ROUND_WON completes it")


func test_the_vanilla_notify_loop_includes_the_requirement() -> void:
	assert_true(GetUnlockReq.getAll().has(_req()), "UnlockManager iterates GetUnlockReq.getAll()")


# ---------------------------------------------------------------- persistence of the unlock itself

func test_unlock_is_persisted_in_the_save_data() -> void:
	var save := PlayerUnlockSaveManager.getUnlockData()
	assert_true(save.completeUnlockRequirement(_req()), "newly completed")
	assert_false(save.completeUnlockRequirement(_req()), "second time: nothing new")
	assert_true(_unlocked())
	var dict := save.to_dict()
	assert_true((dict["completedUnlockRequirementIds"] as Array).has(REQ_ID), "stored by requirement id")
	# round trip through the same serialisation the save file uses
	var restored := PlayerUnlockSaveData.new()
	restored.from_dict(JSON.parse_string(JSON.stringify(dict)))
	assert_true(restored.isUnlocked(_deck()), "still unlocked after reload")
	assert_true(restored.isUnlockRequirementCompleted(_req()))
	assert_false(PlayerUnlockSaveData.new().isUnlocked(_deck()), "a different (fresh) save is still locked")
