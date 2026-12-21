extends ToolRes

## Tortilla Press: +1 max ingredient in the make while the selected ingredients include a Mexican Wrapper.
##
## Player-visible consequences: select the Mexican wrapper BEFORE the 5th other ingredient
## (at the limit the unselected cards can no longer be selected); deselecting it drops the limit to 5.

# class_name lookup is unreliable for mod scripts in the exported game: preload it explicitly.
const TacoUtils := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/common/taco_utils.gd")
const ID := "TOOL_TORTILLA_PRESS"
const RES_PATH := "res://mods-unpacked/ItsKaleb-Tacoamo/scripts/tools/tortilla_press_res.gd"
const ICON_PATH := "res://mods-unpacked/ItsKaleb-Tacoamo/assets/tools/tortilla_press.png"

# --- Tunables ---
const PRICE := 12
const EXTRA_SLOTS := 1


static func register() -> void:
	TacoUtils.registerTool(RES_PATH, ID, PRICE, Rarity.Type.RARE, ICON_PATH)


#############
# Tool Logic #
#############

## Pure rule: true if any of the given (selected) ingredients is a Mexican Wrapper.
static func hasMexicanWrapper(selected: Array) -> bool:
	for ing: Ingredient in selected:
		if TacoUtils.isWrapper(ing) and TacoUtils.isMexican(ing):
			return true
	return false


## The ingredients of the currently selected hand cards (empty when there is no hand, e.g. in the shop).
static func getSelectedIngredients() -> Array[Ingredient]:
	var out: Array[Ingredient] = []
	for card: IngredientCardV2 in IngredientUtils.getCardsInGroup(Groups.CARD_IN_HAND):
		if card.isSelected and card.ingredient != null:
			out.append(card.ingredient)
	return out


func changeValue(_me: Tool, type: Value.Type, currentValue: Variant) -> Variant:
	if type != Value.Type.MAX_PLAYABLE_CARDS: return currentValue
	if hasMexicanWrapper(getSelectedIngredients()):
		return currentValue + EXTRA_SLOTS
	return currentValue
