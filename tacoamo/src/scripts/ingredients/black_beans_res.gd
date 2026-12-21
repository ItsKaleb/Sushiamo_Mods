extends IngredientRes

## Black Beans: +1 hype for each Base in the make, itself included.

# class_name lookup is unreliable for mod scripts in the exported game: preload it explicitly.
const TacoUtils := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/common/taco_utils.gd")
const ID := "INGREDIENT_BLACK_BEANS"
const RES_PATH := "res://mods-unpacked/ItsKaleb-Tacoamo/scripts/ingredients/black_beans_res.gd"
const ICON_PATH := "res://mods-unpacked/ItsKaleb-Tacoamo/assets/ingredients/black_beans.png"

# --- Tunables ---
const BASE_FLAVOUR := 4
const HYPE_PER_BASE := 1


static func register() -> void:
	TacoUtils.registerIngredient(RES_PATH, ID, BASE_FLAVOUR, Rarity.Type.COMMON, ICON_PATH, [IdDB.IngredientTypeID.BASE, IdDB.IngredientTypeID.VEGETARIAN])


####################
# Ingredient Logic #
####################

func executeOnIngredient(me: Ingredient, allIngredients: Array[Ingredient]) -> Array[Event]:
	# "(this included)": Black Beans is a Base itself, so it counts itself (always at least one event).
	var bases: Array[Ingredient] = TacoUtils.filterOthers(allIngredients, null, TacoUtils.isBase)
	var events: Array[Event] = []
	for base: Ingredient in bases:
		events.append_array(EzCardEvent.addGlobalHype(HYPE_PER_BASE).to(me).becauseOf(base).build())
	return events
