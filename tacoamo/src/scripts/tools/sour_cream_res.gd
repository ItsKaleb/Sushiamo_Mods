extends ToolRes

## Sour Cream: retriggers every Spicy or Extra Spicy ingredient in the make once.
## Scoring only asks the tool again with a higher count for the same source, so a retriggered ingredient is
## never retriggered by this tool a second time, and an ingredient carrying both modifiers still retriggers once.

# class_name lookup is unreliable for mod scripts in the exported game: preload it explicitly.
const TacoUtils := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/common/taco_utils.gd")
const ID := "TOOL_SOUR_CREAM"
const RES_PATH := "res://mods-unpacked/ItsKaleb-Tacoamo/scripts/tools/sour_cream_res.gd"
const ICON_PATH := "res://mods-unpacked/ItsKaleb-Tacoamo/assets/tools/sour_cream.png"

# --- Tunables ---
const PRICE := 10
const RETRIGGERS := 1


static func register() -> void:
	TacoUtils.registerTool(RES_PATH, ID, PRICE, Rarity.Type.RARE, ICON_PATH)


#############
# Tool Logic #
#############

func shouldRetriggerIngredient(_me: Tool, ingredient: Ingredient, retriggerCount: int) -> ShouldRetrigger:
	if TacoUtils.isSpicyOrExtraSpicy(ingredient):
		return ShouldRetrigger.times(retriggerCount, RETRIGGERS)
	return ShouldRetrigger.no()
