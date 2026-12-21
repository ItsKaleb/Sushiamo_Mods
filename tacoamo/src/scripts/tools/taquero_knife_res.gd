extends KnifeTool

## Taquero Knife: a knife that gives each Mexican ingredient in the make a permanent +10 flavour per Sharpness.

# class_name lookup is unreliable for mod scripts in the exported game: preload it explicitly.
const TacoUtils := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/common/taco_utils.gd")
const ID := "TOOL_TAQUERO_KNIFE"
const RES_PATH := "res://mods-unpacked/ItsKaleb-Tacoamo/scripts/tools/taquero_knife_res.gd"
const ICON_PATH := "res://mods-unpacked/ItsKaleb-Tacoamo/assets/tools/taquero_knife.png"

# --- Tunables ---
const PRICE := 11
const FLAVOUR_PER_SHARPNESS := 10


static func register() -> void:
	TacoUtils.registerTool(RES_PATH, ID, PRICE, Rarity.Type.UNCOMMON, ICON_PATH)


##############
# Tool Logic #
##############

func executeBeforeScoring(me: Tool, ingredients: Array[Ingredient]) -> Array[Event]:
	var events: Array[Event] = []
	var sharpness: int = me.getState(SHARPNESS, 1)
	if sharpness <= 0:
		return events
	var flavourBonus: int = sharpness * FLAVOUR_PER_SHARPNESS

	for ing in ingredients:
		if TacoUtils.isMexican(ing):
			events.append(EzChangeItem.change(ing, func(i: Ingredient) -> void: i.bonusScore += flavourBonus))
			events.append(Event.cardTextPop(ing.instanceId, tr(T.TOOL_KNIFE_MSG_FLAVOUR_BONUS).format({"BONUS": UtilsNumbers.formatNumber(flavourBonus)}), SoundLib.Sound.FLAVOUR_ADD))
			events.append(Event.shake(me.instanceId))

	return events
