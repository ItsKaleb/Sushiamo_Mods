extends TacoTest
## Salsa Roja (single use, applies Extra Spicy to exactly 1 selected ingredient).

const ID := "SAUCE_SALSA_ROJA"
const EXTRA := "MODIFIER_EXTRA_SPICY"
const UNLOCK_ID := "UNLOCK_SALSA_ROJA"


func before_each() -> void:
	super()
	TacoUnlocks.begin()  # fresh, sandboxed player unlock save: Salsa Roja starts locked


func after_each() -> void:
	await TacoUnlocks.settle()
	if TacoUnlocks.end():
		await TacoUnlocks.pause()
	super()


func _selected(ings: Array) -> Array[Ingredient]:
	var out: Array[Ingredient] = []
	out.assign(ings)
	return out


## Plays the deferred events of an executeUse result (the test harness does not run an events processor).
func _play_deferred(events: Array[Event]) -> void:
	for e in events:
		if e.type == Event.Type.DEFERRED:
			e.args["callable"].call()


func test_description_is_translated() -> void:
	var sauce := TacoFixtures.sauce(ID)
	var text: String = tr(sauce.data.description)
	assert_ne(text, ID + "_DESC", "no raw key")
	assert_string_contains(text, "Extra Spicy")
	assert_false(text.contains("SAUCE_"), text)
	assert_eq(tr(sauce.data.name), "Salsa Roja")
	assert_true(sauce.data.createInstance() is DisposableSauce)


func test_can_use_on_a_spicy_ingredient() -> void:
	var sauce := TacoFixtures.sauce(ID)
	var spicy := TacoFixtures.ingredient("CUCUMBER", {"modifier": "SPICY"})
	assert_true(sauce.data.canUse(sauce, [spicy], _selected([spicy])))


func test_use_adds_extra_spicy_to_the_real_ingredient() -> void:
	var sauce := TacoFixtures.sauce(ID)
	var cuc := TacoFixtures.ingredient("CUCUMBER")
	var other := TacoFixtures.ingredient("RADISH")
	var events: Array[Event] = sauce.executeUse([cuc, other], _selected([cuc]))
	assert_false(cuc.hasModifierId(EXTRA), "nothing changes until the deferred event is played")
	_play_deferred(events)
	assert_true(cuc.hasModifierId(EXTRA))
	assert_false(other.hasModifierId(EXTRA), "other ingredients untouched")
	var texts := events.filter(func(e: Event) -> bool: return e.type == Event.Type.CARD_TEXT_POP and e.args["card_id"] == cuc.instanceId)
	assert_eq(texts.size(), 1, "card text on the target")
	assert_false(sauce.data.canUse(sauce, [cuc, other], _selected([cuc])), "now already Extra Spicy")


func test_modifier_persists_and_adds_5_hype_next_make() -> void:
	var sauce := TacoFixtures.sauce(ID)
	var cuc := TacoFixtures.ingredient("CUCUMBER")
	_play_deferred(sauce.executeUse([cuc], _selected([cuc])))
	var score := TacoFixtures.score([cuc, TacoFixtures.ingredient("RADISH")])
	assert_effect(score, Event.Type.ADD_HYPE, 5, cuc)
	assert_effect_count(score, 1, Event.Type.ADD_HYPE)
	var again := TacoFixtures.score([cuc])
	assert_effect(again, Event.Type.ADD_HYPE, 5, cuc, null, "still there in a later make")


func test_on_spicy_ingredient_replaces_spicy_in_a_single_slot_deck() -> void:
	assert_false(RunData.isMultiModifierEnabled(), "fixture run is single-slot")
	var sauce := TacoFixtures.sauce(ID)
	var spicy := TacoFixtures.ingredient("CUCUMBER", {"modifier": "SPICY"})
	_play_deferred(sauce.executeUse([spicy], _selected([spicy])))
	assert_true(spicy.hasModifierId(EXTRA))
	assert_false(spicy.hasModifierId("SPICY"), "Spicy replaced")
	var score := TacoFixtures.score([spicy])
	assert_eq(score.total(Event.Type.ADD_HYPE, spicy), 5.0, "only the +5, no +3")


func test_on_spicy_ingredient_keeps_both_in_a_multi_modifier_deck() -> void:
	TacoFixtures.start_run()
	RunData.getData()._config.deckId = "MEAT_PANTRY"
	assert_true(RunData.isMultiModifierEnabled(), "meat pantry supports several modifiers")
	var sauce := TacoFixtures.sauce(ID)
	var spicy := TacoFixtures.ingredient("CUCUMBER", {"modifier": "SPICY"})
	_play_deferred(sauce.executeUse([spicy], _selected([spicy])))
	assert_true(spicy.hasModifierId(EXTRA))
	assert_true(spicy.hasModifierId("SPICY"), "slot rule: appended, not replaced")
	RunData.getData()._config.deckId = ""


func test_sauce_is_consumed() -> void:
	var sauce := TacoFixtures.sauce(ID)
	var cuc := TacoFixtures.ingredient("CUCUMBER")
	var events: Array[Event] = sauce.executeUse([cuc], _selected([cuc]))
	assert_true(sauce is DisposableSauce)
	assert_true(events.any(func(e: Event) -> bool: return e.type == Event.Type.CONSUME_SAUCE_CARD), "consumed after use")
	assert_true((sauce as DisposableSauce).wasConsumed)
	assert_false(events.any(func(e: Event) -> bool: return e.type == Event.Type.SAUCE_USE_ABORTED))


# --- Unlock: 3 Extra Spicy ingredients in the pantry at once ------------------------------------

func _pantry(extra_spicy: int, others: Array = []) -> Array[Ingredient]:
	var deck := RunData.getMasterDeck()
	deck.clear()
	for i in extra_spicy:
		deck.append(TacoFixtures.ingredient("CUCUMBER", {"modifier": EXTRA}))
	for o in others:
		deck.append(o)
	return deck


func _req() -> UnlockRequirementRes:
	return GetUnlockReq.getByUnlockableItemId(ID)


func test_unlock_requirement_is_registered_like_aged_sauce() -> void:
	var req := _req()
	assert_not_null(req, "a requirement is registered for the sauce (GetUnlockReq cache sees it)")
	assert_eq(req.id, UNLOCK_ID)
	assert_true(req is UnlockReqDeckModifierCountRes, "the vanilla requirement type Aged/Lab Grown Sauce use")
	assert_eq(req.requiredModifierId, EXTRA)
	assert_eq(req.requiredCount, 3)
	assert_eq(req.unlockableItem, GetSauces.getById(ID))
	assert_eq(req.rewardName, ID + "_NAME")
	assert_true(req.isSecret, "reward name hidden until unlocked, like Aged Sauce")
	assert_false(req.isRequirementSecret, "the hint is visible")
	assert_true(GetUnlockReq.getAll().has(req), "listed on the progress screen")
	assert_true(UnlockableEvent.Type.INGREDIENT_ADDED_TO_PANTRY in req.listenForEvents())
	assert_true(UnlockableEvent.Type.SAUCE_USED in req.listenForEvents(), "a sauce can create the 3rd Extra Spicy")


func test_locked_until_the_requirement_is_completed() -> void:
	var data := PlayerUnlockSaveManager.getUnlockData()
	var res: SauceRes = GetSauces.getById(ID)
	assert_false(data.isUnlocked(res))
	assert_false(GetSauces.getAll(true).has(res), "locked sauces are not in the shop / box pools")
	assert_eq(PreviewFactory.calculateDisplayMode(res), BaseCardV2.DisplayMode.LOCKED, "collection shows it locked")


func test_hint_text_uses_the_vanilla_wording() -> void:
	var text := _req().getDescriptionText()
	assert_false(text.contains("UNLOCK_"), "no raw key: " + text)
	assert_string_contains(text, "Have 3 ingredients with the")
	assert_string_contains(text, "Extra Spicy")
	assert_string_contains(text, "modifier in the pantry at the same time")
	assert_eq(tr(_req().rewardName), "Salsa Roja")


func test_condition_false_at_two_extra_spicy() -> void:
	_pantry(2, [TacoFixtures.ingredient("RADISH"), TacoFixtures.ingredient("RADISH")])
	assert_false(_req().evaluateUnlock())


func test_condition_true_at_three_extra_spicy() -> void:
	_pantry(3)
	assert_true(_req().evaluateUnlock())


func test_condition_true_above_three() -> void:
	_pantry(5)
	assert_true(_req().evaluateUnlock())


func test_condition_counts_the_whole_pantry_not_the_hand() -> void:
	# 3 Extra Spicy ingredients are in the pantry, but any hand/sushi of 2 could never show them all.
	var pantry := _pantry(3, [TacoFixtures.ingredient("RADISH"), TacoFixtures.ingredient("RADISH"), TacoFixtures.ingredient("RADISH")])
	var hand: Array[Ingredient] = [pantry[0], pantry[1]]
	assert_eq(hand.size(), 2)
	assert_true(_req().evaluateUnlock({"ingredients": hand}), "master deck (6 cards, 3 Extra Spicy) counts, not the 2 in hand")


func test_only_extra_spicy_counts() -> void:
	_pantry(2, [TacoFixtures.ingredient("RADISH", {"modifier": "SPICY"}), TacoFixtures.ingredient("RADISH", {"modifier": "MODIFIER_AGED"})])
	assert_false(_req().evaluateUnlock(), "2 Extra Spicy + Spicy + another modifier is still 2")


func test_condition_needs_them_at_the_same_time() -> void:
	var deck := _pantry(3)
	assert_true(_req().evaluateUnlock())
	deck.pop_back()
	assert_false(_req().evaluateUnlock(), "one fewer: not true any more (it is only completed when evaluated true)")


func test_adding_the_third_extra_spicy_to_the_pantry_unlocks_the_sauce() -> void:
	# The real flow: RunData add -> UnlockableEvent -> UnlockManager.notifyUnlockRequirements (skipped in manually seeded runs).
	RunData.getData()._config.useManualSeed = false
	UnlockPopup._isShowing = true  # headless: make UnlockPopup.display() only queue (the popup scene needs a round)
	var data := PlayerUnlockSaveManager.getUnlockData()
	var res: SauceRes = GetSauces.getById(ID)
	var deck := _pantry(2)
	UnlockableEvent.ingredientAddedToPantry()
	assert_false(data.isUnlocked(res), "2 Extra Spicy: still locked")
	deck.append(TacoFixtures.ingredient("CUCUMBER", {"modifier": EXTRA}))
	UnlockableEvent.ingredientAddedToPantry()
	assert_true(data.isUnlocked(res), "3 Extra Spicy in the pantry: unlocked")
	assert_true(UNLOCK_ID in data.completedUnlockRequirementIds)
	await TacoUnlocks.settle()
	assert_true(GetSauces.getAll(true).has(res), "now offered by shops and boxes")
	assert_ne(PreviewFactory.calculateDisplayMode(res), BaseCardV2.DisplayMode.LOCKED)
	# (a fresh save may also complete unrelated vanilla requirements on the same event, so filter by reward)
	var popups := UnlockPopup._queue.filter(func(q: Dictionary) -> bool: return q["name"] == ID + "_NAME")
	assert_eq(popups.size(), 1, "the unlock popup was requested once")
	UnlockPopup._queue.clear()
	UnlockPopup._isShowing = false


func test_unlock_is_persisted_in_the_player_unlock_save() -> void:
	var data := PlayerUnlockSaveManager.getUnlockData()
	var res: SauceRes = GetSauces.getById(ID)
	assert_true(TacoUnlocks.complete(UNLOCK_ID), "newly completed")
	assert_false(TacoUnlocks.complete(UNLOCK_ID), "completing again is a no-op")
	await TacoUnlocks.settle()
	assert_true(data.isUnlocked(res))
	# through the dictionary the save file is made of
	var copy := PlayerUnlockSaveData.new()
	copy.from_dict(data.to_dict())
	assert_true(copy.isUnlocked(res), "survives to_dict / from_dict")
	assert_eq(copy.completedUnlockRequirementIds.count(UNLOCK_ID), 1)
	# and through the real file: reload from disk, a new run starts with it unlocked
	TacoUnlocks.reload()
	assert_true(PlayerUnlockSaveManager.getUnlockData().isUnlocked(res), "still unlocked after reloading the save file")
	TacoFixtures.start_run("OTHER")
	assert_true(PlayerUnlockSaveManager.getUnlockData().isUnlocked(res), "unlock is account-wide, not per run")
	assert_true(GetSauces.getAll(true).has(res))


func test_unlock_state_does_not_leak_between_tests() -> void:
	assert_false(PlayerUnlockSaveManager.getUnlockData().isUnlocked(GetSauces.getById(ID)), "fresh save is locked again")


## Vanilla generic sachet art (no custom PNG): the card then prints the sauce name and tints the icon.
func test_uses_vanilla_generic_sachet_icon() -> void:
	var res: SauceRes = GetSauces.getById(ID)
	assert_string_contains(res.icon.resource_path, "sachet_blank", "the card's generic-sachet check looks for this")
	assert_string_contains(res.icon.resource_path, "_modifier", "modifier-applying sauces use the modifier sachet, like vanilla")
	assert_ne(res.helperTint, Color.WHITE, "tint set, otherwise the sachet is plain white")
	assert_true(res.helperTint.r > res.helperTint.g and res.helperTint.r > res.helperTint.b, "red")

func test_no_custom_png_is_left() -> void:
	assert_false(FileAccess.file_exists("res://mods-unpacked/ItsKaleb-Tacoamo/assets/sauces/salsa_roja.png"), "custom placeholder art removed")
	var src := FileAccess.get_file_as_string("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/sauces/salsa_roja_res.gd")
	assert_false(src.contains("salsa_roja.png"), "script does not reference the removed PNG")
	assert_false(src.contains("create_from_image"), "icon is a loaded game texture, not an in-memory image")


## Real sauce card scene: name text visible on the sachet, translated, icon tinted.
func test_sauce_card_shows_name_on_tinted_sachet() -> void:
	var sauce := TacoFixtures.sauce(ID)
	# Real cards connect to RunData.getEventsProcessor() signals in _ready; give the run a bare one.
	if RunData.getEventsProcessor() == null:
		RunData.setEventsProcessor(add_child_autofree(EventsProcessor.new()))
	var card := SauceCardV2.create(sauce)
	add_child_autofree(card)
	await get_tree().process_frame
	var helper: Node = card.get_node("%HelperText")
	assert_true(helper.visible, "HelperText shown for a generic sachet")
	assert_eq(helper.rawText, "Salsa Roja", "translated name, no raw key")
	assert_eq(card.get_node("%Sprite").modulate, sauce.data.helperTint, "icon tinted with helperTint")
