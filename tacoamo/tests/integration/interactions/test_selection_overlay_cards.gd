extends TacoTest
## Regression: the shop Trash (bin) showed no cards, only Skip. A Tacoamo script extension of ingredient_card_v2.gd
## made BinSelectionContent build an Array[IngredientCardV2] typed with a different script than the one
## SelectionOverlay.addIngredients expects, so the call failed and no card was added. The overlays are opened the way
## the shop opens them and must show their cards, for vanilla and Tacoamo ingredients.


func before_each() -> void:
	super()
	# A card's _ready connects to the run's events processor, which the run screen normally provides.
	var processor := EventsProcessor.new()
	add_child_autofree(processor)
	RunData.setEventsProcessor(processor)


## Replaces the starting pantry with `ids`.
func _fill(ids: Array) -> void:
	var deck := RunData.getMasterDeck()
	deck.clear()
	for id: String in ids:
		deck.append(TacoFixtures.ingredient(id))


func _open(content: SelectionContent) -> SelectionOverlay:
	var overlay := SelectionOverlay.open(content)
	await wait_process_frames(2)
	return overlay


func _close(overlay: SelectionOverlay) -> void:
	overlay.queue_free()
	await wait_process_frames(1)


func _assert_bin_shows_cards() -> void:
	var overlay := await _open(BinSelectionContent.create())
	var offered := BinSelectionContent.getOfferedCount()
	assert_gt(offered, 0, "the bin offers ingredients")
	assert_eq(overlay.uiTopContainer.get_child_count(), offered, "the bin shows every offered card")
	await _close(overlay)


func test_bin_shows_cards_for_a_vanilla_pantry() -> void:
	_fill(["RICE", "RICE", "RICE", "TAMAGO", "TAMAGO", "CUCUMBER"])
	await _assert_bin_shows_cards()


func test_bin_shows_cards_for_a_tacoamo_pantry() -> void:
	_fill(["INGREDIENT_FLOUR_TORTILLA", "INGREDIENT_MINCE", "INGREDIENT_BLACK_BEANS", "INGREDIENT_LIME_WEDGE",
		"INGREDIENT_JALAPENO", "INGREDIENT_HABANERO"])
	await _assert_bin_shows_cards()


func test_bin_cards_still_get_the_card_name_font_size() -> void:
	_fill(["INGREDIENT_LIME_WEDGE", "INGREDIENT_LIME_WEDGE", "INGREDIENT_LIME_WEDGE", "INGREDIENT_LIME_WEDGE",
		"INGREDIENT_LIME_WEDGE"])
	var overlay := await _open(BinSelectionContent.create())
	var cards := overlay.uiTopContainer.get_children()
	assert_eq(cards.size(), 5)
	for card: IngredientCardV2 in cards:
		assert_string_contains(card.uiName.text, "[font_size=6]")
	await _close(overlay)


func test_sauce_usage_overlay_shows_cards() -> void:
	_fill(["RICE", "RICE", "RICE", "RICE", "RICE", "RICE", "RICE", "RICE", "RICE", "RICE"])
	var overlay := await _open(SauceUsageContent.create(TacoFixtures.sauce("RAYU")))
	assert_gt(overlay.uiTopContainer.get_child_count(), 0, "the sauce overlay shows ingredient cards")
	await _close(overlay)
