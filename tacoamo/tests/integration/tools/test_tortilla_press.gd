extends TacoTest
## Tortilla Press, +1 max ingredients (Value.Type.MAX_PLAYABLE_CARDS) while the selected hand cards
## include a Mexican Wrapper.
##
## Runs the real path `ValueChanger.do(MAX_PLAYABLE_CARDS, 5)` with real hand cards (IngredientCardV2 nodes in
## Groups.CARD_IN_HAND, `isSelected`) added to the scene tree. The pure rule `hasMexicanWrapper(selected)` is covered in
## tests/unit/tools/test_tortilla_press.gd. What remains for the in-game check is listed at the bottom.

const ID := "TOOL_TORTILLA_PRESS"
const MEX := {"types": ["MEXICAN"]}
const BASE_LIMIT := 5

var _cards: Array = []


func after_each() -> void:
	for c in _cards:
		if is_instance_valid(c):
			if c.is_inside_tree(): c.get_parent().remove_child(c)
			c.free()
	_cards.clear()
	super()


## Mexican wrapper: vanilla Nori with the MEXICAN type added.
func _mex_wrapper() -> Ingredient:
	return TacoFixtures.ingredient("NORI", MEX)


func _plain_wrapper() -> Ingredient:
	return TacoFixtures.ingredient("NORI")


func _mex_topping() -> Ingredient:
	return TacoFixtures.ingredient("CUCUMBER", MEX)


## Creates a real hand card for `ing`, selected or not, in the hand group.
func _hand_card(ing: Ingredient, selected: bool) -> Node:
	_ensure_events_processor()
	var card: Node = IngredientCardV2.create(ing)
	assert_not_null(card, "hand card for " + ing.data.id)
	_cards.append(card)
	get_tree().root.add_child(card)
	card.add_to_group(Groups.CARD_IN_HAND)
	card.isSelected = selected
	return card


## Real hand cards connect to RunData.getEventsProcessor() signals in _ready; give the run a bare one.
func _ensure_events_processor() -> void:
	if RunData.getEventsProcessor() == null:
		var ep := EventsProcessor.new()
		_cards.append(ep)  # freed in after_each
		RunData.setEventsProcessor(ep)


func _limit() -> int:
	return ValueChanger.do(Value.Type.MAX_PLAYABLE_CARDS, BASE_LIMIT)


func _install_press() -> Tool:
	_ensure_events_processor()
	var press := TacoFixtures.tool(ID)
	RunData.getData()._tools.assign([press])
	return press


# ---------------------------------------------------------------- registration


func test_description_is_translated() -> void:
	var res: ToolRes = GetTools.getById(ID)
	var text := tr(res.description)
	assert_ne(text, res.description, "raw key leaked")
	assert_string_contains(text, "+1")
	assert_false("{" in text.replace("{b}", "").replace("{mex}", "").replace("{wrap}", "").replace("{}", ""), "unformatted token/placeholder in: " + text)
	assert_eq(tr(res.name), "Tortilla Press")
	# Two boxed tokens with a single space between them render with no visible gap, so the string uses two spaces.
	assert_string_contains(text, "{mex}Mexican{}  {wrap}Wrapper{}")


# ---------------------------------------------------------------- changeValue (no UI needed)


func test_other_value_types_untouched_with_mexican_wrapper_selected() -> void:
	var press := _install_press()
	_hand_card(_mex_wrapper(), true)
	var res: ToolRes = GetTools.getById(ID)
	assert_eq(res.changeValue(press, Value.Type.DRAW_SIZE, 7), 7)
	assert_eq(res.changeValue(press, Value.Type.SHOP_ITEMS_COUNT, 4), 4)


# ---------------------------------------------------------------- changeValue with real hand cards

func test_selected_mexican_wrapper_adds_one() -> void:
	_install_press()
	_hand_card(_mex_wrapper(), true)
	assert_eq(_limit(), BASE_LIMIT + 1)


func test_unselected_mexican_wrapper_adds_nothing() -> void:
	_install_press()
	_hand_card(_mex_wrapper(), false)
	assert_eq(_limit(), BASE_LIMIT)


func test_selected_non_mexican_wrapper_adds_nothing() -> void:
	_install_press()
	_hand_card(_plain_wrapper(), true)
	assert_eq(_limit(), BASE_LIMIT)


func test_selected_mexican_non_wrapper_adds_nothing() -> void:
	_install_press()
	_hand_card(_mex_topping(), true)
	assert_eq(_limit(), BASE_LIMIT)


func test_registered_tacoamo_wrapper_selected_adds_one() -> void:
	_install_press()
	_hand_card(TacoFixtures.ingredient("INGREDIENT_FLOUR_TORTILLA"), true)
	assert_eq(_limit(), BASE_LIMIT + 1)


func test_two_mexican_wrappers_still_add_only_one() -> void:
	_install_press()
	_hand_card(_mex_wrapper(), true)
	_hand_card(_mex_wrapper(), true)
	assert_eq(_limit(), BASE_LIMIT + 1)


func test_deselecting_the_wrapper_drops_the_bonus() -> void:
	_install_press()
	var card := _hand_card(_mex_wrapper(), true)
	assert_eq(_limit(), BASE_LIMIT + 1)
	card.isSelected = false
	assert_eq(_limit(), BASE_LIMIT)


func test_wrapper_among_other_selected_cards() -> void:
	_install_press()
	_hand_card(_mex_topping(), true)
	_hand_card(TacoFixtures.ingredient("RICE"), true)
	_hand_card(_mex_wrapper(), true)
	_hand_card(TacoFixtures.ingredient("RADISH"), false)
	assert_eq(_limit(), BASE_LIMIT + 1)


func test_without_the_tool_nothing_changes() -> void:
	_hand_card(_mex_wrapper(), true)
	assert_eq(_limit(), BASE_LIMIT, "no tool owned")
	assert_eq(RunData.getMaxPlayableCards(), Config.MAX_PLAYABLE_CARDS)


func test_run_data_max_playable_cards_reflects_press() -> void:
	_install_press()
	_hand_card(_mex_wrapper(), true)
	assert_eq(RunData.getMaxPlayableCards(), Config.MAX_PLAYABLE_CARDS + 1)

# Remaining for the in-game check (cannot be exercised headless): the real HandManager re-reading the limit
# on selection change (select the wrapper first -> a 6th card can be selected; with 5 others already selected
# the wrapper itself cannot be selected; deselecting it re-locks cards), and the "N/5" -> "N/6" label.
