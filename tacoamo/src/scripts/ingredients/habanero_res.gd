extends IngredientRes

## Habanero: base flavour 250. AFTER scoring (the same timing as the Jalapeno) it changes every ADJACENT ingredient
## (plate order +/- 1, see TacoUtils.adjacent) that holds the vanilla Spicy modifier into this mod's Extra Spicy.
## Ingredients without Spicy (including ones that already have Extra Spicy) are untouched. The change is permanent
## (EzChangeItem), so Extra Spicy's +5 hype (instead of Spicy's +3) first counts in the NEXT make. Destroyed after 5 makes
## (the upgrade runs before the use is counted, so the last make still upgrades).
## ORDER DEPENDENCE: the after-scoring hooks of one make run in plate order (left to right). A Jalapeno LEFT of the
## Habanero gives a shared neighbour Spicy first, and the Habanero then upgrades it in the same after-scoring phase (so
## it scores as Extra Spicy next make). A Jalapeno RIGHT of the Habanero acts later, so the neighbour only becomes Spicy
## this make and is upgraded after the next make.

# class_name lookup is unreliable for mod scripts in the exported game: preload it explicitly.
const TacoUtils := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/common/taco_utils.gd")
const ID := "INGREDIENT_HABANERO"
const ICON_PATH := "res://mods-unpacked/ItsKaleb-Tacoamo/assets/ingredients/habanero.png"

# --- Tunables ---
const BASE_FLAVOUR := 250
const MAX_USES := 5
const STATE_USES := "USES"
const MSG_USED_UP := "INGREDIENT_HABANERO_MSG_USED_UP"
const MODIFIER_NAME_KEY := "MODIFIER_EXTRA_SPICY_NAME"


static func register() -> void:
	TacoUtils.registerIngredient(new(), ID, BASE_FLAVOUR, Rarity.Type.RARE, ICON_PATH, [IdDB.IngredientTypeID.VEGETARIAN, IdDB.IngredientTypeID.TOPPING])


####################
# Ingredient Logic #
####################

func getDescription(me: Ingredient) -> String:
	var used: int = int(me.getState(STATE_USES, 0))
	return tr(description).format({"USES_LEFT": maxi(MAX_USES - used, 0)})


func executeIngredientAfterScoring(me: Ingredient, all: Array[Ingredient]) -> Array[Event]:
	var events := upgradeSpicy(me, all)
	events.append_array(TacoUtils.tickUses(me, MAX_USES, STATE_USES, MSG_USED_UP))
	return events


## Once per make, after scoring. No Spicy neighbour: no events.
func upgradeSpicy(me: Ingredient, all: Array[Ingredient]) -> Array[Event]:
	var extra: Modifier = GetModifiers.getById(TacoUtils.EXTRA_SPICY_MODIFIER_ID)
	var events: Array[Event] = []
	for target: Ingredient in TacoUtils.adjacent(all, me):
		if not target.hasModifierId(TacoUtils.SPICY_MODIFIER_ID):
			continue
		events.append(Event.synergyEffect([me.instanceId] as Array[int], target.instanceId, extra.color, false))
		events.append(EzChangeItem.change(target, func(i: Ingredient) -> void:
			_upgrade(i, extra)))
		var text: String = "{c:SPICY}%s!{}" % TranslationServer.translate(MODIFIER_NAME_KEY)
		events.append(Event.cardTextShake(target.instanceId, text, SoundLib.Sound.MECHANISM))
	if events.is_empty():
		return events
	events.append(Event.shake(me.instanceId))
	events.append(Event.pause())
	return events


## Replaces Spicy by Extra Spicy on `ing` and keeps its other modifiers (relevant in multi-modifier decks only).
## Runs on the clone now and on the real deck item when the change event is played.
static func _upgrade(ing: Ingredient, extra: Modifier) -> void:
	for m: Modifier in ing.modifiers.filter(func(mod: Modifier) -> bool: return mod.id == TacoUtils.SPICY_MODIFIER_ID):
		ing.removeModifier(m)
	ing.addModifier(extra)
