extends PlateTool

## Taco Scroll: +10 hype if the sushi includes a Mexican Wrapper (one ingredient that is both WRAPPER and MEXICAN) and
## a Mexican Base (one ingredient that is both BASE and MEXICAN; may be another ingredient). A vanilla Scroll
## (`PlateTool`, so it keeps `hypeBonus` and the plate class) with its own pairwise condition. Locked until the player
## makes a sushi using only Mexican ingredients (scripts/unlocks/unlock_mexican_sushi_res.gd).

# class_name lookup is unreliable for mod scripts in the exported game: preload it explicitly.
const TacoUtils := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/common/taco_utils.gd")
const LOG_NAME := "ItsKaleb-Tacoamo:TacoScroll"
const ID := "TOOL_TACO_SCROLL"
const RES_PATH := "res://mods-unpacked/ItsKaleb-Tacoamo/scripts/tools/taco_scroll_res.gd"
const UNLOCK_PATH := "res://mods-unpacked/ItsKaleb-Tacoamo/scripts/unlocks/unlock_mexican_sushi_res.gd"
const ICON_PATH := "res://mods-unpacked/ItsKaleb-Tacoamo/assets/tools/taco_scroll.png"

# --- Tunables (mirror the vanilla Nigiri Scroll: +10 hype, price 6, Uncommon) ---
const PRICE := 6
const HYPE_BONUS := 10
const SORTING_ORDER := 8                            # after the vanilla scrolls (1 to 7)


static func register() -> void:
	var res: PlateTool = TacoUtils.registerTool(RES_PATH, ID, PRICE, Rarity.Type.UNCOMMON, ICON_PATH, null, false)
	res.hypeBonus = HYPE_BONUS
	res.requiredTypes = TacoUtils.buildTypes([IdDB.IngredientTypeID.WRAPPER, IdDB.IngredientTypeID.BASE], true)
	res.sortingOrder = SORTING_ORDER
	res.canBeDoubled = true
	res.notInDemo = true

	var req_script: GDScript = load(UNLOCK_PATH)
	var req: UnlockRequirementRes = req_script.new()
	req.id = req_script.ID
	req.sortOrder = 1                      # like the vanilla tool requirements
	req.rewardName = res.name
	req.isSecret = true                    # like the vanilla scroll requirements
	req.unlockableItem = res
	req.description = req_script.DESC_KEY
	SushiaModContent.registerUnlockRequirement(req)
	# GetUnlockReq builds its item -> requirement map lazily and never refreshes it; if it was built before
	# this point the scroll would silently count as unlocked.
	GetUnlockReq._itemToRequirementMap.clear()
	ModLoaderLog.info("Registered the %s unlock." % req.id, LOG_NAME)


## True if `ingredients` has an ingredient that is both a Wrapper and Mexican and one that is both a Base and Mexican
## (the same ingredient may be both). Types are checked with `Ingredient.hasType`, so `additionalTypes` count.
static func has_mexican_wrapper_and_base(ingredients: Array) -> bool:
	var wrapper := false
	var base := false
	for ing: Ingredient in ingredients:
		if not TacoUtils.isMexican(ing): continue
		wrapper = wrapper or TacoUtils.isWrapper(ing)
		base = base or TacoUtils.isBase(ing)
	return wrapper and base


#############
# Tool Logic #
#############

func executeOnScoring(me: Tool, ingredients: Array[Ingredient]) -> Array[Event]:
	if not has_mexican_wrapper_and_base(ingredients): return []
	return EzCardEvent.addGlobalHype(hypeBonus).to(me).build()
