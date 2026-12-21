extends IngredientRes

## Tomatillo: +20 flavour (to self) per other Vegetarian ingredient in the make.

# class_name lookup is unreliable for mod scripts in the exported game: preload it explicitly.
const TacoUtils := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/common/taco_utils.gd")
const ID := "INGREDIENT_TOMATILLO"
const RES_PATH := "res://mods-unpacked/ItsKaleb-Tacoamo/scripts/ingredients/tomatillo_res.gd"
const ICON_PATH := "res://mods-unpacked/ItsKaleb-Tacoamo/assets/ingredients/tomatillo.png"

# --- Tunables ---
const BASE_FLAVOUR := 15
const FLAVOUR_PER_VEGETARIAN := 20


static func register() -> void:
	TacoUtils.registerIngredient(RES_PATH, ID, BASE_FLAVOUR, Rarity.Type.COMMON, ICON_PATH, [IdDB.IngredientTypeID.VEGETARIAN, IdDB.IngredientTypeID.TOPPING])


####################
# Ingredient Logic #
####################

func executeOnIngredient(me: Ingredient, allIngredients: Array[Ingredient]) -> Array[Event]:
	var events: Array[Event] = []
	for veg: Ingredient in TacoUtils.filterOthers(allIngredients, me, TacoUtils.isVegetarian):
		events.append_array(EzCardEvent.addIngFlavour(FLAVOUR_PER_VEGETARIAN).to(me).becauseOf(veg).build())
	return events
