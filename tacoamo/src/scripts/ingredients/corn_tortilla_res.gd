extends IngredientRes

## Corn Tortilla: +25 flavour to each OTHER Mexican ingredient in the sushi.

# class_name lookup is unreliable for mod scripts in the exported game: preload it explicitly.
const TacoUtils := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/common/taco_utils.gd")
const ID := "INGREDIENT_CORN_TORTILLA"
const RES_PATH := "res://mods-unpacked/ItsKaleb-Tacoamo/scripts/ingredients/corn_tortilla_res.gd"
# The Flour Tortilla drawing, colourized yellow and turned, so the three tortillas share one PNG.
const ICON_PATH := "res://mods-unpacked/ItsKaleb-Tacoamo/assets/ingredients/flour_tortilla.png"
const ICON_TINT := Color(0.96, 0.78, 0.25) # warm corn yellow (the main body colour; see TacoUtils.colorize)
const ICON_QUARTER_TURNS := 1 # 90 degrees clockwise

# --- Tunables ---
const BASE_FLAVOUR := 5
const MEXICAN_BONUS := 25


static func register() -> void:
	TacoUtils.registerIngredient(RES_PATH, ID, BASE_FLAVOUR, Rarity.Type.UNCOMMON, ICON_PATH, [IdDB.IngredientTypeID.WRAPPER],
		TacoUtils.loadColorizedIcon(ICON_PATH, ICON_TINT, ICON_QUARTER_TURNS))


####################
# Ingredient Logic #
####################

func executeOnOtherIngredient(me: Ingredient, target: Ingredient, _allIngredients: Array[Ingredient]) -> Array[Event]:
	if target.instanceId == me.instanceId or not TacoUtils.isMexican(target):
		return []
	return EzCardEvent.addIngFlavour(MEXICAN_BONUS).to(target).becauseOf(me).build()
