class_name TacoUtils
extends RefCounted
## Shared static helpers for the Tacoamo mod (registration, ingredient type/modifier checks, filtering,
## seeded RNG, "destroyed after N uses" logic). Only static members; never instantiate.

const LOG_NAME := "ItsKaleb-Tacoamo"
const MEXICAN_TYPE_ID := "MEXICAN"
const SPICY_MODIFIER_ID := "SPICY"
const EXTRA_SPICY_MODIFIER_ID := "MODIFIER_EXTRA_SPICY"


# --- Registration -----------------------------------------------------------------------------

## A texture from a PNG of the mod (loaded from the file, so no .import is needed).
static func loadIcon(path: String) -> ImageTexture:
	return ImageTexture.create_from_image(loadImage(path))


## The PNG's pixels, decoded from the file's bytes (works inside the mod zip too). Same result as
## Image.load_from_file, without its "this will not work on export" warning for every res:// path.
static func loadImage(path: String) -> Image:
	var img := Image.new()
	var err := img.load_png_from_buffer(FileAccess.get_file_as_bytes(path))
	if err != OK:
		push_error("%s: could not load %s (%s)" % [LOG_NAME, path, error_string(err)])
	return img


## A recoloured (see `colorize`), rotated copy of a PNG of the mod, so one drawing can serve several ingredients.
## The image turns `quarterTurns` x 90 degrees clockwise.
static func loadColorizedIcon(path: String, tint: Color, quarterTurns: int = 0) -> ImageTexture:
	var img := loadImage(path)
	img.convert(Image.FORMAT_RGBA8)
	colorize(img, tint)
	for i in posmod(quarterTurns, 4):
		img.rotate_90(CLOCKWISE)
	return ImageTexture.create_from_image(img)


## In place: keeps each pixel's brightness and alpha and replaces its colour with `tint`. Pixels of the image's
## average brightness become exactly `tint`, brighter pixels blend towards white and darker ones towards black, so
## shading and spots survive whatever the source colour was. Fully transparent pixels are left alone.
static func colorize(img: Image, tint: Color) -> void:
	var lumSum := 0.0
	var alphaSum := 0.0
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			lumSum += c.get_luminance() * c.a
			alphaSum += c.a
	if alphaSum <= 0.0:
		return
	var avg := clampf(lumSum / alphaSum, 0.001, 0.999)
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a <= 0.0:
				continue
			var lum := c.get_luminance()
			var out: Color
			if lum <= avg:
				out = Color.BLACK.lerp(tint, lum / avg)
			else:
				out = tint.lerp(Color.WHITE, (lum - avg) / (1.0 - avg))
			out.a = c.a
			img.set_pixel(x, y, out)


## Fills the fields every Tacoamo ingredient shares on `res` (a new instance of the ingredient's script: unlocked,
## `<id>_NAME` / `<id>_DESC` text keys, MEXICAN type last, see `buildTypes`) and registers it.
## `icon` replaces the texture loaded from `iconPath` (for a recoloured icon, see `loadColorizedIcon`).
static func registerIngredient(res: IngredientRes, id: String, baseFlavour: int, rarity: Rarity.Type, iconPath: String, vanillaTypeIds: Array, icon: Texture2D = null) -> void:
	res.id = id
	res.name = id + "_NAME"
	res.description = id + "_DESC"
	res.baseFlavour = baseFlavour
	res.rarity = rarity
	res.alreadyUnlocked = true
	res.icon = icon if icon != null else loadIcon(iconPath)
	res.types = buildTypes(vanillaTypeIds, true)
	SushiaModContent.registerIngredient(res)
	ModLoaderLog.info("Registered the %s ingredient." % id, LOG_NAME)


## Fills the fields every Tacoamo tool shares on `res` (a new instance of the tool's script) and registers it.
## `unlocked = false` registers it locked: the caller must then register an unlock requirement for it (`registerUnlock`).
static func registerTool(res: ToolRes, id: String, price: int, rarity: Rarity.Type, iconPath: String, unlocked: bool = true) -> void:
	res.id = id
	res.name = id + "_NAME"
	res.description = id + "_DESC"
	res.basePrice = price
	res.rarity = rarity
	res.alreadyUnlocked = unlocked
	res.icon = loadIcon(iconPath)
	SushiaModContent.registerTool(res)
	ModLoaderLog.info("Registered the %s tool." % id, LOG_NAME)


## Locks `item` behind the requirement `req` (already configured with what it checks) and registers it.
## `descKey` is the hint shown on the progress screen; a secret requirement shows its reward as ??? until completed.
static func registerUnlock(req: UnlockRequirementRes, id: String, item: Resource, rewardName: String, descKey: String, sortOrder: int, secret: bool) -> void:
	req.id = id
	req.sortOrder = sortOrder
	req.rewardName = rewardName
	req.isSecret = secret
	req.unlockableItem = item
	req.description = descKey
	SushiaModContent.registerUnlockRequirement(req)
	# GetUnlockReq builds its item -> requirement map lazily and never refreshes it; if it was built before this
	# point the item would silently count as unlocked.
	GetUnlockReq._itemToRequirementMap.clear()
	ModLoaderLog.info("Registered the %s unlock requirement." % id, LOG_NAME)


# --- Ingredient types -------------------------------------------------------------------------

static func isMexican(ing: Ingredient) -> bool:
	return ing.hasType(MEXICAN_TYPE_ID)


static func isTopping(ing: Ingredient) -> bool:
	return ing.hasType(IdDB.IngredientTypeID.TOPPING)


static func isWrapper(ing: Ingredient) -> bool:
	return ing.hasType(IdDB.IngredientTypeID.WRAPPER)


static func isBase(ing: Ingredient) -> bool:
	return ing.hasType(IdDB.IngredientTypeID.BASE)


static func isVegetarian(ing: Ingredient) -> bool:
	return ing.hasType(IdDB.IngredientTypeID.VEGETARIAN)


static func isMeat(ing: Ingredient) -> bool:
	return ing.hasType(IdDB.IngredientTypeID.MEAT)


## Builds an `IngredientRes.types` array: the vanilla types in the given order, then (if `mexican`) the
## MEXICAN type LAST (the game colours and sorts an ingredient by `types[0]`). A type id that cannot be
## found logs an error and is skipped (so the result never contains null).
static func buildTypes(vanillaTypeIds: Array, mexican: bool) -> Array[IngredientTypeRes]:
	var ids := vanillaTypeIds.duplicate()
	if mexican:
		ids.append(MEXICAN_TYPE_ID)
	var out: Array[IngredientTypeRes] = []
	for id: String in ids:
		var t: IngredientTypeRes = SushiaModContent.getIngredientTypeByID(id)
		if t == null:
			push_error("TacoUtils.buildTypes: unknown ingredient type id '%s'" % id)
			continue
		out.append(t)
	return out


# --- Ingredient lists -------------------------------------------------------------------------

## The ingredients of `all` other than `me` (compared by `instanceId`, so it also works with scoring clones) for which
## `predicate(ing: Ingredient) -> bool` is true. Returns a new array.
static func filterOthers(all: Array, me: Ingredient, predicate: Callable) -> Array[Ingredient]:
	var out: Array[Ingredient] = []
	for ing: Ingredient in all:
		if ing.instanceId != me.instanceId and predicate.call(ing):
			out.append(ing)
	return out


## The ingredients directly before and after `me` in plate order (`all` = the make's ingredient array), as
## vanilla's Eel, Squid and the Mutated modifier index it: position in `all` +/- 1, no wrap-around, and disabled
## ingredients still occupy a position (they are neighbours, they just do not score). Left neighbour first. Matches
## `me` by `instanceId` so it works with clones. Empty if `me` is not in `all`.
static func adjacent(all: Array, me: Ingredient) -> Array[Ingredient]:
	var out: Array[Ingredient] = []
	var idx := all.find_custom(func(ing: Ingredient) -> bool: return ing.instanceId == me.instanceId)
	if idx < 0: return out
	if idx > 0: out.append(all[idx - 1])
	if idx < all.size() - 1: out.append(all[idx + 1])
	return out


# --- Modifiers --------------------------------------------------------------------------------

## Vanilla Spicy or the mod's Extra Spicy.
static func isSpicyOrExtraSpicy(ing: Ingredient) -> bool:
	return ing.hasModifierId(SPICY_MODIFIER_ID) or ing.hasModifierId(EXTRA_SPICY_MODIFIER_ID)


# --- Randomness (the game's seeded RNG; never randf()) ----------------------------------------

## True with probability 1/denominator (`denominator <= 1` is always true; Sakura Petal's doubling is
## applied by `SushiRand.chance` as in vanilla). Uses the bucket of vanilla's ingredient-side rolls (Salty, Aged,
## Mutated) and consumes one number of its stream.
static func randomChance(denominator: int) -> bool:
	if denominator <= 1: return true
	return SushiRand.chance(RandBucket.Type.INGREDIENT_MODIFIER_EFFECT, 1.0 / float(denominator))


# --- Limited uses -----------------------------------------------------------------------------

## Shared "destroyed after N uses" logic (Lime Wedge, Jalapeno, Habanero). Call it once per use on the scoring
## clone `me`. It adds 1 to `me.state[stateKey]` (missing = 0) on the clone now and on the real
## ingredient when the returned deferred event is played (`EzChangeItem`), so the counter persists.
## While the new count is below `maxUses` only that event is returned. When it reaches `maxUses` the
## destroy events are appended: a "used up" card text (`usedUpMsgKey` translated, with the destroy effect), `cardDestroy`,
## and a deferred removal from the run. Like Ginger, if the deck is at its minimum size the ingredient is not
## destroyed (an error text is shown instead) and destruction is retried on the next use.
static func tickUses(me: Ingredient, maxUses: int, stateKey: String, usedUpMsgKey: String) -> Array[Event]:
	var events: Array[Event] = [EzChangeItem.change(me, func(i: Ingredient) -> void:
		i.state[stateKey] = int(i.state.get(stateKey, 0)) + 1
		i.updated.emit())]
	if me.state[stateKey] < maxUses:
		return events

	if not RunData.isDeckOverTheMinimumLimit():
		events.append(Event.cardTextShake(me.instanceId, TranslationServer.translate(T.COMMON_PANTRY_TOO_SMALL), SoundLib.Sound.ERROR))
		return events

	events.append(Event.cardTextShake(me.instanceId, TextUtil.destroy(TranslationServer.translate(usedUpMsgKey)), SoundLib.Sound.MUTE))
	events.append(Event.cardDestroy(me.instanceId))
	events.append(Event.deferred(func() -> void: RunUtils.removeIngredientFromRun(me)))
	return events
