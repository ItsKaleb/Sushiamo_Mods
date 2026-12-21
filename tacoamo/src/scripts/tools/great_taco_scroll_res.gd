extends PorcelainPlateTool

## Great Taco Scroll: x2.5 hype if the sushi includes a Mexican Wrapper and a Mexican Base (same condition as the Taco
## Scroll). A vanilla Great Scroll (`PorcelainPlateTool`, so it keeps `multiplier_factor` and the plate class).
## Locked until the player acquires the Taco Scroll, with the vanilla `UnlockReqHasToolRes`, like the vanilla Great
## Scroll chain.

# class_name lookup is unreliable for mod scripts in the exported game: preload it explicitly.
const TacoUtils := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/common/taco_utils.gd")
const TacoScroll := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/tools/taco_scroll_res.gd")
const LOG_NAME := "ItsKaleb-Tacoamo:GreatTacoScroll"
const ID := "TOOL_GREAT_TACO_SCROLL"
const UNLOCK_ID := "UNLOCK_GREAT_TACO_SCROLL"
const RES_PATH := "res://mods-unpacked/ItsKaleb-Tacoamo/scripts/tools/great_taco_scroll_res.gd"
const ICON_PATH := "res://mods-unpacked/ItsKaleb-Tacoamo/assets/tools/great_taco_scroll.png"

# --- Tunables (mirror the vanilla Great Gunkan Scroll: x2.5 hype, price 9, Rare) ---
const PRICE := 9
const HYPE_MULTIPLIER := 2.5


static func register() -> void:
	var res: PorcelainPlateTool = TacoUtils.registerTool(RES_PATH, ID, PRICE, Rarity.Type.RARE, ICON_PATH, null, false)
	res.multiplier_factor = HYPE_MULTIPLIER
	res.requiredTypes = TacoUtils.buildTypes([IdDB.IngredientTypeID.WRAPPER, IdDB.IngredientTypeID.BASE], true)
	res.sortingOrder = TacoScroll.SORTING_ORDER
	res.canBeDoubled = true
	res.canBeRepeated = true
	res.notInDemo = true

	# The vanilla Great Scroll chain: acquire the matching Scroll.
	var req := UnlockReqHasToolRes.new()
	req.requiredToolId = TacoScroll.ID
	req.id = UNLOCK_ID
	req.sortOrder = 1
	req.rewardName = res.name
	req.isSecret = true
	req.unlockableItem = res
	req.description = "UNLOCK_FORMAT_ACQUIRE_ITEM"   # vanilla string: "Acquire the {ITEM}"
	SushiaModContent.registerUnlockRequirement(req)
	GetUnlockReq._itemToRequirementMap.clear()       # see taco_scroll_res.gd
	ModLoaderLog.info("Registered the %s unlock." % req.id, LOG_NAME)


#############
# Tool Logic #
#############

func executeOnScoring(me: Tool, ingredients: Array[Ingredient]) -> Array[Event]:
	if not TacoScroll.has_mexican_wrapper_and_base(ingredients): return []
	return EzCardEvent.multGlobalHype(multiplier_factor).to(me).build()
