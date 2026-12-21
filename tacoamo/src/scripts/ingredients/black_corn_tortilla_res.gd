extends IngredientRes

## Black Corn Tortilla: x2 flavour to each OTHER Mexican ingredient in the sushi.

# class_name lookup is unreliable for mod scripts in the exported game: preload it explicitly.
const TacoUtils := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/common/taco_utils.gd")
const ID := "INGREDIENT_BLACK_CORN_TORTILLA"
const RES_PATH := "res://mods-unpacked/ItsKaleb-Tacoamo/scripts/ingredients/black_corn_tortilla_res.gd"
# The Flour Tortilla drawing, colourized purple and turned, so the three tortillas share one PNG.
const ICON_PATH := "res://mods-unpacked/ItsKaleb-Tacoamo/assets/ingredients/flour_tortilla.png"
const ICON_TINT := Color(0.16, 0.08, 0.21)         # near-black purple (the main body colour; see TacoUtils.colorize)
const ICON_QUARTER_TURNS := 2                       # 180 degrees

## Font size of the name on the ingredient CARD only (scripts/common/taco_card_names.gd); the full name does not fit at the default 7.
@export var card_name_font_size: int = 5

# --- Tunables ---
const BASE_FLAVOUR := 12
const MEXICAN_MULT := 2.0


static func register() -> void:
	TacoUtils.registerIngredient(RES_PATH, ID, BASE_FLAVOUR, Rarity.Type.UNCOMMON, ICON_PATH, [IdDB.IngredientTypeID.WRAPPER],
		TacoUtils.loadColorizedIcon(ICON_PATH, ICON_TINT, ICON_QUARTER_TURNS))


####################
# Ingredient Logic #
####################

func executeOnOtherIngredient(me: Ingredient, target: Ingredient, _allIngredients: Array[Ingredient]) -> Array[Event]:
	if target.instanceId == me.instanceId or not TacoUtils.isMexican(target):
		return []
	return EzCardEvent.multIngFlavour(MEXICAN_MULT).becauseOf(me).to(target).build()
