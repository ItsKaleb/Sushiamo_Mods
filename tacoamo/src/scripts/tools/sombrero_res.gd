extends ToolRes

## Sombrero: +3 hype for every Mexican ingredient scored in the make (also on each retrigger of one).

# class_name lookup is unreliable for mod scripts in the exported game: preload it explicitly.
const TacoUtils := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/common/taco_utils.gd")
const ID := "TOOL_SOMBRERO"
const RES_PATH := "res://mods-unpacked/ItsKaleb-Tacoamo/scripts/tools/sombrero_res.gd"
const ICON_PATH := "res://mods-unpacked/ItsKaleb-Tacoamo/assets/tools/sombrero_v2.png"

# --- Tunables ---
const PRICE := 7
const HYPE_PER_MEXICAN := 3


static func register() -> void:
	TacoUtils.registerTool(RES_PATH, ID, PRICE, Rarity.Type.UNCOMMON, ICON_PATH)


#############
# Tool Logic #
#############

func executeOnIngredientScoring(me: Tool, ingredient: Ingredient, _allIngredients: Array[Ingredient]) -> Array[Event]:
	if not TacoUtils.isMexican(ingredient): return []
	return EzCardEvent.addGlobalHype(HYPE_PER_MEXICAN).to(me).becauseOf(ingredient).build()
