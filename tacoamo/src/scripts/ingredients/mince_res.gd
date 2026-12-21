extends IngredientRes

## Mince: +25 flavour to each other Vegetarian ingredient in the make.

# class_name lookup is unreliable for mod scripts in the exported game: preload it explicitly.
const TacoUtils := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/common/taco_utils.gd")
const ID := "INGREDIENT_MINCE"
const RES_PATH := "res://mods-unpacked/ItsKaleb-Tacoamo/scripts/ingredients/mince_res.gd"
const ICON_PATH := "res://mods-unpacked/ItsKaleb-Tacoamo/assets/ingredients/mince.png"

# --- Tunables ---
const BASE_FLAVOUR := 14
const VEGETARIAN_BONUS := 25


static func register() -> void:
	TacoUtils.registerIngredient(RES_PATH, ID, BASE_FLAVOUR, Rarity.Type.COMMON, ICON_PATH, [IdDB.IngredientTypeID.MEAT, IdDB.IngredientTypeID.TOPPING])


####################
# Ingredient Logic #
####################

func executeOnOtherIngredient(me: Ingredient, target: Ingredient, _allIngredients: Array[Ingredient]) -> Array[Event]:
	if target.instanceId == me.instanceId or not TacoUtils.isVegetarian(target):
		return []
	return EzCardEvent.addIngFlavour(VEGETARIAN_BONUS).to(target).becauseOf(me).build()
