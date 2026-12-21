extends IngredientRes

## Pinto Beans: +25 flavour to each Topping in the make.

# class_name lookup is unreliable for mod scripts in the exported game: preload it explicitly.
const TacoUtils := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/common/taco_utils.gd")
const ID := "INGREDIENT_PINTO_BEANS"
const RES_PATH := "res://mods-unpacked/ItsKaleb-Tacoamo/scripts/ingredients/pinto_beans_res.gd"
const ICON_PATH := "res://mods-unpacked/ItsKaleb-Tacoamo/assets/ingredients/pinto_beans.png"

# --- Tunables ---
const BASE_FLAVOUR := 3
const TOPPING_BONUS := 25


static func register() -> void:
	TacoUtils.registerIngredient(RES_PATH, ID, BASE_FLAVOUR, Rarity.Type.UNCOMMON, ICON_PATH, [IdDB.IngredientTypeID.BASE, IdDB.IngredientTypeID.VEGETARIAN])


####################
# Ingredient Logic #
####################

func executeOnOtherIngredient(me: Ingredient, target: Ingredient, _allIngredients: Array[Ingredient]) -> Array[Event]:
	if target.instanceId == me.instanceId or not TacoUtils.isTopping(target):
		return []
	return EzCardEvent.addIngFlavour(TOPPING_BONUS).to(target).becauseOf(me).build()
