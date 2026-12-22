extends TacoTest
## The ingredient card shrinks the name of the four long Tacoamo names (and only on the card).
##   - scripts/common/taco_card_names.gd (a node added by mod_main, NOT a script extension) wraps the name in the
##     NameLabel with [font_size=N], N = the ingredient resource's `card_name_font_size` (0 / missing = untouched),
##     after every vanilla _setupUi (card ready, ingredient.updated).
##   - tr(res.name) itself stays plain (tooltips, events and popups use it), so strings.csv has no tags.

const SIZES := {
	"INGREDIENT_LIME_WEDGE": 6,
	"INGREDIENT_PICO_DE_GALLO": 6,
	"INGREDIENT_REFRIED_BEANS": 6,
	"INGREDIENT_BLACK_CORN_TORTILLA": 5,
}
const PRIME_SYMBOL := "[img=4]%s[/img]"


func _card(ing: Ingredient, mode: int = 0) -> IngredientCardV2:
	# No active run: the card's _ready then skips the events-processor wiring the headless harness does not have.
	TacoFixtures.end_run()
	var card: IngredientCardV2 = ResourcesDB.ingredientCardScene.instantiate()
	card._setup(ing)
	card.displayMode = mode
	add_child_autofree(card)
	await get_tree().process_frame
	# A vanilla refresh (resets the text) must be followed by the Tacoamo wrap again.
	ing.updated.emit()
	return card


func _wrapped(shown: String, size: int) -> String:
	return "[font_size=%d]%s[/font_size]" % [size, shown]


func test_the_card_scene_is_not_extended() -> void:
	# A script extension of the card breaks every Array[IngredientCardV2] passed between scripts compiled before and
	# after the take-over (the shop Trash showed no cards). The card scene must keep the vanilla script.
	var card: Node = ResourcesDB.ingredientCardScene.instantiate()
	autofree(card)
	assert_false(card.has_method("wrap_name_font_size"), "the card scene's script is vanilla")


func test_the_card_names_node_is_installed() -> void:
	var nodes := get_tree().root.find_children("TacoCardNames", "", true, false)
	assert_eq(nodes.size(), 1, "mod_main added the TacoCardNames node")


func test_the_four_names_are_wrapped_on_the_card() -> void:
	for id: String in SIZES:
		var ing := TacoFixtures.ingredient(id)
		var shown := tr(ing.data.name)
		var card := await _card(ing)
		assert_eq(card.uiName.text, _wrapped(shown, SIZES[id]), "%s name on the card" % id)


func test_card_name_font_size_values() -> void:
	for id: String in SIZES:
		assert_eq(GetIngredients.getById(id).get("card_name_font_size"), SIZES[id], id)


func test_translated_name_is_plain() -> void:
	# Tooltip titles, events and popups use the translated name: no BBCode in it.
	for id: String in SIZES:
		var shown := tr(GetIngredients.getById(id).name)
		assert_false("[" in shown, "%s: '%s' has no tags" % [id, shown])


func test_other_tacoamo_and_vanilla_ingredients_are_unchanged() -> void:
	for id in ["INGREDIENT_BLACK_BEANS", "INGREDIENT_MINCE", "RICE", "TAMAGO"]:
		var ing := TacoFixtures.ingredient(id)
		var card := await _card(ing)
		assert_eq(card.uiName.text, tr(ing.data.name), "%s name is plain on the card" % id)


func test_quality_symbols_stay_intact_around_the_wrapped_name() -> void:
	for quality in ["PRIME", "STALE"]:
		var ing := TacoFixtures.ingredient("INGREDIENT_REFRIED_BEANS", {"quality": quality})
		var rice := TacoFixtures.ingredient("RICE", {"quality": quality})
		var plain_card := await _card(rice)
		var shown := tr(ing.data.name)
		var card := await _card(ing)
		var text := card.uiName.text
		assert_string_contains(text, _wrapped(shown, 6), "%s: name wrapped" % quality)
		# Everything but the name is exactly what vanilla builds: the same text with the name unwrapped has the
		# symbol markup in the same places (compare with a plain-name ingredient's symbol frame).
		var frame := plain_card.uiName.text.replace(tr(plain_card.ingredient.data.name), "%s")
		assert_eq(text, frame % _wrapped(shown, 6), "%s: symbol frame untouched" % quality)
		assert_true(text.begins_with("[img="), "%s: starts with the symbol tag" % quality)
		assert_true(text.ends_with("[/img]"), "%s: ends with the symbol tag" % quality)


func test_locked_undiscovered_and_demo_locked_are_not_wrapped() -> void:
	for mode in [1, 2, 3]:
		var card := await _card(TacoFixtures.ingredient("INGREDIENT_LIME_WEDGE"), mode)
		assert_false("font_size" in card.uiName.text, "display mode %d: no font_size tag (%s)" % [mode, card.uiName.text])
