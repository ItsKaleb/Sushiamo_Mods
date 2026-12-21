extends Modifier

# The Extra Spicy modifier. Same shape as vanilla Spicy, but +5 global hype
# instead of +3. Loaded by path from mod_main.gd, which calls the static register() below. No class_name on
# purpose.
#
# Random pools: every vanilla random-modifier source weighs candidates through
# GetIngredients._getModifierWeights(), which reads Config.MODIFIER_CHANCES (unknown ids weigh 0). So
# register() copies Spicy's weight into that dictionary; no script extension is needed.

const LOG_NAME := "ItsKaleb-Tacoamo:ExtraSpicy"

const ID := "MODIFIER_EXTRA_SPICY"
const NAME_KEY := "MODIFIER_EXTRA_SPICY_NAME"
const DESC_KEY := "MODIFIER_EXTRA_SPICY_DESC"
const HYPE_BONUS := 5
# Vanilla Spicy's id in IdDB.ModifierID, whose weight in Config.MODIFIER_CHANCES Extra Spicy copies.
const SPICY_ID := "SPICY"
# Used only if Spicy has no entry in Config.MODIFIER_CHANCES (it does in vanilla: 0.03).
const FALLBACK_CHANCE := 0.03
# Last vanilla collectionOrder is 10 (Salty).
const COLLECTION_ORDER := 11
# Darker red than vanilla Spicy's Color(1, 0.4, 0, 1).
const COLOR := Color(0.85, 0.12, 0.05, 1.0)


func executeOnIngredient(ingredient: Ingredient, _hand: Array[Ingredient]) -> Array[Event]:
	return EzCardEvent.addGlobalHype(HYPE_BONUS).to(ingredient).build()


static func register() -> void:
	# Idempotent: do not register twice if called again.
	if GetModifiers.getById(ID) == null:
		var res: Modifier = new()
		res.id = ID
		res.name = NAME_KEY
		res.description = DESC_KEY
		res.color = COLOR
		res.colorKey = "SPICY"
		# No custom shader is possible without an extension: reuse the Spicy overlay.
		res.shader = CardShaderType.Type.SPICY
		res.collectionOrder = COLLECTION_ORDER
		SushiaModContent.registerModifier(res)
		ModLoaderLog.info("Registered the %s modifier" % ID, LOG_NAME)
	# Same weight as Spicy in every random pool (Config.MODIFIER_CHANCES is the only weight source).
	# (Held in an untyped variable: the analyzer rejects String keys on the typed Dictionary[Variant, float].)
	var chances: Dictionary = Config.MODIFIER_CHANCES
	chances[ID] = chances.get(SPICY_ID, FALLBACK_CHANCE)
