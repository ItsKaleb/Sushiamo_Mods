extends "res://resources/sauces/logic/apply_modifier_sauce_res.gd"

## Salsa Roja: single-use sauce that applies Extra Spicy to exactly 1 selected deck ingredient.
## Locked until the pantry holds 3 Extra Spicy ingredients at once (registerUnlock below).

# class_name lookup is unreliable for mod scripts in the exported game: preload it explicitly.
const TacoUtils := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/common/taco_utils.gd")
const LOG_NAME := "ItsKaleb-Tacoamo:SalsaRoja"
const ID := "SAUCE_SALSA_ROJA"
const RES_PATH := "res://mods-unpacked/ItsKaleb-Tacoamo/scripts/sauces/salsa_roja_res.gd"
# Vanilla generic sachet art for modifier-applying sauces: the card prints the name on it
# and tints it with helperTint. load() keeps the resource_path the card checks for "sachet_blank".
const SACHET_PATH := "res://resources/sauces/assets/sachet_blank_modifier.png"
const MODIFIER_ID := "MODIFIER_EXTRA_SPICY"
# Unlock: vanilla's "N ingredients with modifier X in the pantry at once" requirement.
# The hint reuses vanilla's UNLOCK_FORMAT_PANTRY_MODIFIER_COUNT string.
const UNLOCK_ID := "UNLOCK_SALSA_ROJA"
const UNLOCK_HINT_KEY := "UNLOCK_FORMAT_PANTRY_MODIFIER_COUNT"
const UNLOCK_SORT_ORDER := 2 # same as every vanilla sauce unlock

# --- Tunables ---
const PRICE := 5
const UNLOCK_EXTRA_SPICY_COUNT := 3

static func register() -> void:
	var res: SauceRes = load(RES_PATH).new()
	res.id = ID
	res.name = ID + "_NAME"
	res.description = ID + "_DESC"
	res.basePrice = PRICE
	res.rarity = Rarity.Type.UNCOMMON
	res.alreadyUnlocked = false
	res.targetType = SauceRes.TargetCategory.INGREDIENTS
	res.helperTint = Color(0.85, 0.12, 0.05, 1.0)
	res.modifier = GetModifiers.getById(MODIFIER_ID)
	if res.modifier == null:
		ModLoaderLog.error("Modifier %s is not registered; Salsa Roja would do nothing." % MODIFIER_ID, LOG_NAME)
	res.icon = load(SACHET_PATH)
	SushiaModContent.registerSauce(res)
	ModLoaderLog.info("Registered the %s sauce." % ID, LOG_NAME)
	registerUnlock(res)

## Locks `sauce` until the pantry holds UNLOCK_EXTRA_SPICY_COUNT Extra Spicy ingredients at once. Returns the requirement.
static func registerUnlock(sauce: SauceRes) -> UnlockReqDeckModifierCountRes:
	var req := UnlockReqDeckModifierCountRes.new()
	req.id = UNLOCK_ID
	req.sortOrder = UNLOCK_SORT_ORDER
	req.rewardName = sauce.name
	req.isSecret = true # reward name shows as ??? on the progress screen until unlocked (like Aged Sauce)
	req.unlockableItem = sauce
	req.description = UNLOCK_HINT_KEY
	req.requiredModifierId = MODIFIER_ID
	req.requiredCount = UNLOCK_EXTRA_SPICY_COUNT
	SushiaModContent.registerUnlockRequirement(req)
	# GetUnlockReq caches item id -> requirement on first use and never refreshes it; make sure this one is seen.
	GetUnlockReq._itemToRequirementMap.clear()
	ModLoaderLog.info("Registered the %s unlock requirement." % UNLOCK_ID, LOG_NAME)
	return req

###############
# Sauce Logic #
###############

func requiresSelection() -> bool:
	return true

## Exactly one selected ingredient that is not already Extra Spicy (the base class only needs >= 1).
func canUse(_me: Sauce, _ingredients: Array[Ingredient] = [], selected: Array[Ingredient] = []) -> bool:
	if selected.size() != 1:
		return false
	return not TacoUtils.hasModifier(selected[0], MODIFIER_ID)

func executeUse(me: Sauce, ingredients: Array[Ingredient] = [], selected: Array[Ingredient] = []) -> Array[Event]:
	if selected.size() != 1 or modifier == null:
		return [Event.sauceUseAborted()]
	return super.executeUse(me, ingredients, selected)
