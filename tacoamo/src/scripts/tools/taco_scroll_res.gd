extends PlateTool

## Taco Scroll: +10 hype if the sushi includes a Mexican Wrapper (one ingredient that is both WRAPPER and MEXICAN) and
## a Mexican Base (one ingredient that is both BASE and MEXICAN; may be another ingredient). A vanilla Scroll
## (`PlateTool`, so it keeps `hypeBonus` and the plate class) with its own pairwise condition. Locked until the player
## makes a sushi using only Mexican ingredients (scripts/unlocks/unlock_mexican_sushi_res.gd).

# class_name lookup is unreliable for mod scripts in the exported game: preload it explicitly.
const TacoUtils := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/common/taco_utils.gd")
const ID := "TOOL_TACO_SCROLL"
const UnlockMexicanSushi := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/unlocks/unlock_mexican_sushi_res.gd")
const ICON_PATH := "res://mods-unpacked/ItsKaleb-Tacoamo/assets/tools/taco_scroll.png"

# --- Tunables (mirror the vanilla Nigiri Scroll: +10 hype, price 6, Uncommon) ---
const PRICE := 6
const HYPE_BONUS := 10
const SORTING_ORDER := 8                            # after the vanilla scrolls (1 to 7)


static func register() -> void:
	var res: PlateTool = new()
	res.hypeBonus = HYPE_BONUS
	res.requiredTypes = TacoUtils.buildTypes([IdDB.IngredientTypeID.WRAPPER, IdDB.IngredientTypeID.BASE], true)
	res.sortingOrder = SORTING_ORDER
	res.canBeDoubled = true
	res.notInDemo = true
	TacoUtils.registerTool(res, ID, PRICE, Rarity.Type.UNCOMMON, ICON_PATH, false)
	# Sort order 1 like the vanilla tool requirements; secret like the vanilla scroll requirements.
	TacoUtils.registerUnlock(UnlockMexicanSushi.new(), UnlockMexicanSushi.ID, res, res.name, UnlockMexicanSushi.DESC_KEY, 1, true)


## True if `ingredients` has an ingredient that is both a Wrapper and Mexican and one that is both a Base and Mexican
## (the same ingredient may be both). Types are checked with `Ingredient.hasType`, so `additionalTypes` count.
static func has_mexican_wrapper_and_base(ingredients: Array) -> bool:
	var mexican := ingredients.filter(TacoUtils.isMexican)
	return mexican.any(TacoUtils.isWrapper) and mexican.any(TacoUtils.isBase)


#############
# Tool Logic #
#############

func executeOnScoring(me: Tool, ingredients: Array[Ingredient]) -> Array[Event]:
	if not has_mexican_wrapper_and_base(ingredients): return []
	return EzCardEvent.addGlobalHype(hypeBonus).to(me).build()
