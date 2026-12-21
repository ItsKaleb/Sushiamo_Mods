extends "res://resources/sauces/logic/apply_modifier_sauce_res.gd"

## Salsa Roja: single-use sauce that applies Extra Spicy to exactly 1 selected deck ingredient (the vanilla
## modifier-applying sauce, limited to one target). Locked until the pantry holds 3 Extra Spicy ingredients at once.

# class_name lookup is unreliable for mod scripts in the exported game: preload it explicitly.
const TacoUtils := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/common/taco_utils.gd")
const LOG_NAME := "ItsKaleb-Tacoamo:SalsaRoja"
const ID := "SAUCE_SALSA_ROJA"
# Vanilla generic sachet art for modifier-applying sauces: the card prints the name on it
# and tints it with helperTint. load() keeps the resource_path the card checks for "sachet_blank".
const SACHET_PATH := "res://resources/sauces/assets/sachet_blank_modifier.png"
const MODIFIER_ID := "MODIFIER_EXTRA_SPICY"
# Unlock: vanilla's "N ingredients with modifier X in the pantry at once" requirement and its hint string.
const UNLOCK_ID := "UNLOCK_SALSA_ROJA"
const UNLOCK_HINT_KEY := "UNLOCK_FORMAT_PANTRY_MODIFIER_COUNT"
const UNLOCK_SORT_ORDER := 2 # same as every vanilla sauce unlock

# --- Tunables ---
const PRICE := 5
const UNLOCK_EXTRA_SPICY_COUNT := 3


## Registers the sauce, then its unlock requirement. The Extra Spicy modifier must already be registered.
static func register() -> void:
	var res: SauceRes = new()
	res.id = ID
	res.name = ID + "_NAME"
	res.description = ID + "_DESC"
	res.basePrice = PRICE
	res.rarity = Rarity.Type.UNCOMMON
	res.alreadyUnlocked = false
	res.targetType = SauceRes.TargetCategory.INGREDIENTS
	res.helperTint = Color(0.85, 0.12, 0.05, 1.0)
	res.modifier = GetModifiers.getById(MODIFIER_ID)
	res.icon = load(SACHET_PATH)
	SushiaModContent.registerSauce(res)
	ModLoaderLog.info("Registered the %s sauce." % ID, LOG_NAME)

	var req := UnlockReqDeckModifierCountRes.new()
	req.requiredModifierId = MODIFIER_ID
	req.requiredCount = UNLOCK_EXTRA_SPICY_COUNT
	# Secret: the reward shows as ??? on the progress screen until unlocked (like Aged Sauce).
	TacoUtils.registerUnlock(req, UNLOCK_ID, res, res.name, UNLOCK_HINT_KEY, UNLOCK_SORT_ORDER, true)


###############
# Sauce Logic #
###############

## Exactly one selected ingredient that is not already Extra Spicy (the base class allows several targets and
## compares modifier objects, not ids).
func canUse(_me: Sauce, _ingredients: Array[Ingredient] = [], selected: Array[Ingredient] = []) -> bool:
	return selected.size() == 1 and not selected[0].hasModifierId(MODIFIER_ID)
