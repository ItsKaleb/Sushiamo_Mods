extends Node
# Shrinks the ingredient's name on its CARD only, for the few Tacoamo names that do not fit the 49 px NameLabel at the
# default font size 7. The size comes from the ingredient resource (`card_name_font_size`, 0 / missing = default), and
# it is applied with a BBCode [font_size] tag around the name inside the label only; the translated name itself
# (tooltips, events, score popups) is untouched, and so are the Stale/Prime quality symbol tags around it.
#
# WHY NOT A SCRIPT EXTENSION
# This used to be a ModLoader script extension of ingredient_card_v2.gd. An extension takes over the vanilla script's
# path, so scripts compiled before the take-over (SelectionOverlay) and after it (BinSelectionContent) type
# `Array[IngredientCardV2]` with two different scripts; Godot rejects the call and the shop Trash showed no cards.
# Instead, mod_main adds this node, which watches the scene tree and re-applies the size after each vanilla
# `_setupUi` of an ingredient card (on `ready`, and on `ingredient.updated`, connected after vanilla's own handler).

const HOOKED_META := &"taco_card_name_hooked"


func _ready() -> void:
	get_tree().node_added.connect(_on_node_added)


func _on_node_added(node: Node) -> void:
	if not (node is IngredientCardV2) or node.has_meta(HOOKED_META):
		return
	var card := node as IngredientCardV2
	card.set_meta(HOOKED_META, true)
	if card.is_node_ready():
		apply(card)
	else:
		card.ready.connect(apply.bind(card), CONNECT_ONE_SHOT)
	if card.ingredient != null:
		card.ingredient.updated.connect(apply.bind(card))


## Wraps the name in `card`'s NameLabel in [font_size=N] when its ingredient sets `card_name_font_size`.
## Safe to call any time (only NORMAL cards in the tree, never wraps twice).
static func apply(card: IngredientCardV2) -> void:
	if not is_instance_valid(card) or not card.is_inside_tree() or not card.is_node_ready():
		return
	if card.displayMode != BaseCardV2.DisplayMode.NORMAL or card.ingredient == null or card.ingredient.data == null:
		return
	# Vanilla ingredient resources have no such property: get() returns null for them.
	var size: Variant = card.ingredient.data.get("card_name_font_size")
	if not (size is int and size > 0) or "[font_size=" in card.uiName.text:
		return
	card.uiName.text = wrap_name_font_size(card.uiName.text, card.tr(card.ingredient.data.name), size)


## Wraps the first occurrence of `shown` in `text` in a [font_size=size] tag. Returns `text` unchanged when `shown`
## is empty or not found.
static func wrap_name_font_size(text: String, shown: String, size: int) -> String:
	var idx := text.find(shown)
	if idx < 0 or shown.is_empty():
		return text
	return text.substr(0, idx) + "[font_size=%d]%s[/font_size]" % [size, shown] + text.substr(idx + shown.length())
