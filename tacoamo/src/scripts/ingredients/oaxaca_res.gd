extends IngredientRes

## Oaxaca: +50 flavour to each other Meat ingredient in the make.

# class_name lookup is unreliable for mod scripts in the exported game: preload it explicitly.
const TacoUtils := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/common/taco_utils.gd")
const ID := "INGREDIENT_OAXACA"
const RES_PATH := "res://mods-unpacked/ItsKaleb-Tacoamo/scripts/ingredients/oaxaca_res.gd"
const ICON_PATH := "res://mods-unpacked/ItsKaleb-Tacoamo/assets/ingredients/oaxaca.png"

# --- Tunables ---
const BASE_FLAVOUR := 18
const MEAT_BONUS := 50


static func register() -> void:
	TacoUtils.registerIngredient(RES_PATH, ID, BASE_FLAVOUR, Rarity.Type.UNCOMMON, ICON_PATH, [IdDB.IngredientTypeID.VEGETARIAN, IdDB.IngredientTypeID.TOPPING])


####################
# Ingredient Logic #
####################

func executeOnOtherIngredient(me: Ingredient, target: Ingredient, _allIngredients: Array[Ingredient]) -> Array[Event]:
	if target.instanceId == me.instanceId or not TacoUtils.isMeat(target):
		return []
	return EzCardEvent.addIngFlavour(MEAT_BONUS).to(target).becauseOf(me).build()
