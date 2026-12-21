extends IngredientRes

## Flour Tortilla: +10 flavour to itself for each OTHER Mexican ingredient in the sushi.

# class_name lookup is unreliable for mod scripts in the exported game: preload it explicitly.
const TacoUtils := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/common/taco_utils.gd")
const ID := "INGREDIENT_FLOUR_TORTILLA"
const RES_PATH := "res://mods-unpacked/ItsKaleb-Tacoamo/scripts/ingredients/flour_tortilla_res.gd"
const ICON_PATH := "res://mods-unpacked/ItsKaleb-Tacoamo/assets/ingredients/flour_tortilla.png"

# --- Tunables ---
const BASE_FLAVOUR := 2
const FLAVOUR_PER_MEXICAN := 10


static func register() -> void:
	TacoUtils.registerIngredient(RES_PATH, ID, BASE_FLAVOUR, Rarity.Type.COMMON, ICON_PATH, [IdDB.IngredientTypeID.WRAPPER])


####################
# Ingredient Logic #
####################

func executeOnIngredient(me: Ingredient, allIngredients: Array[Ingredient]) -> Array[Event]:
	var events: Array[Event] = []
	for other: Ingredient in TacoUtils.filterOthers(allIngredients, me, TacoUtils.isMexican):
		events.append_array(EzCardEvent.addIngFlavour(FLAVOUR_PER_MEXICAN).to(me).becauseOf(other).build())
	return events
