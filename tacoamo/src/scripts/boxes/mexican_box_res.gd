extends BoxRes

## Mexican Box: a shop ingredient box like the vanilla Topping / Surf & Turf boxes. It offers 3 random
## Mexican-type ingredients and the player keeps 1.
## `SushiaModContent.registerBox`, no script extension.

# class_name lookup is unreliable for mod scripts in the exported game: preload it explicitly.
const TacoUtils := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/common/taco_utils.gd")
const LOG_NAME := "ItsKaleb-Tacoamo:MexicanBox"
const ID := "BOX_MEXICAN_BOX"
const NAME_KEY := "BOX_MEXICAN_BOX_NAME" # "Mexican Box"
const DESC_KEY := "BOX_MEXICAN_BOX_DESC" # the ITEMS part of "Choose 1 of 3 <ITEMS>"
const RES_PATH := "res://mods-unpacked/ItsKaleb-Tacoamo/scripts/boxes/mexican_box_res.gd"
const ICON_PATH := "res://mods-unpacked/ItsKaleb-Tacoamo/assets/boxes/mexican_box.png"

# --- Tunables (same as the vanilla Topping and Surf & Turf boxes) ---
const BASE_PRICE := 4
const ITEMS_TO_PICK := 3 # ingredients offered
const MAX_SELECTABLE := 1 # ingredients the player keeps
const RARITY := Rarity.Type.UNCOMMON # like Surf & Turf, the other single-theme box (Topping is COMMON)
const SORTING_ORDER := 24 # after the vanilla ingredient boxes (10 to 23), before the tool boxes (30+)


static func register() -> void:
	var box: BoxRes = load(RES_PATH).new()
	box.id = ID
	box.name = NAME_KEY
	box.description = DESC_KEY
	box.basePrice = BASE_PRICE
	box.itemsToPick = ITEMS_TO_PICK
	box.maxSelectable = MAX_SELECTABLE
	box.sortingOrder = SORTING_ORDER
	box.rarity = RARITY
	box.isIngredientBox = true
	box.alreadyUnlocked = true
	box.notInDemo = true # like the vanilla Surf & Turf box
	box.icon = TacoUtils.loadIcon(ICON_PATH)
	SushiaModContent.registerBox(box)
	ModLoaderLog.info("Registered the %s box." % ID, LOG_NAME)


func getDescription() -> String:
	return tr(T.SELECTION_CHOOSE_FORMAT).format({"CHOOSE": maxSelectable, "TOTAL": itemsToPick, "ITEMS": tr(description)})


func generateBoxSelection() -> Array:
	return GetIngredients.getSomeRandomByType(itemsToPick, TacoUtils.MEXICAN_TYPE_ID, true)
