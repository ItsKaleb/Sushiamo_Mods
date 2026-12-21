class_name TacoFixtures
extends RefCounted
## Fixtures for Tacoamo tests (see .github/TEST.md).
##
## All functions are static. They only need the vanilla autoloads (ResourcesDB etc.) that the headless
## test run starts, so they work before any Tacoamo content exists.
##
##   TacoFixtures.start_run()                         # minimal seeded run (fresh RNG, ids restart at 1)
##   var cuc := TacoFixtures.ingredient("CUCUMBER")   # Ingredient from a registered res id
##   var lettuce := TacoFixtures.ingredient("LETTUCE")
##   var score := TacoFixtures.score([cuc, lettuce])  # ScoringCalculator.calculate -> TacoScore
##   score.effects(Event.Type.ADD_ING_FLAVOUR, 20, cuc, lettuce)   # query the events
##
## Instance ids are sequential (1, 2, 3, ...) after `start_run()` instead of random, so tests can
## assert on `card_id`/`instanceId` deterministically.

const DEFAULT_SEED := "TACOTEST"

static var _next_id: int = 1


## Starts a minimal run: `RunData` with default values (base hype etc.), a fixed RNG seed, no deck, no
## tools, no sauces, no round. It does NOT call `RunData.newRun` (that picks a deck/map, flips the
## tutorial flag and writes a save file); use `start_full_run()` if you really need that.
## Resets the sequential instance ids. Returns the RunData. Call it in `before_each()`.
static func start_run(seed_string: String = DEFAULT_SEED) -> RunData:
	_next_id = 1
	var data := RunData.new()
	data.version = RunData.VERSION
	data._config = RunConfig.new("", "", "", seed_string, true)
	data._runSeed = SushiRand.setSeedFromString(seed_string)
	data._pendingEffects = PendingEffects.new()
	data._runStats = PlayerRunStats.new()
	RunData._data = data
	return data


## Starts a run through the real `RunData.newRun` with a manual seed (so the tutorial path is skipped).
## Heavier: generates the map and the master deck of `deck_id` and records "played" in the PlayerStats
## save (written to the SushiamoDev user dir, never the real game's). Defaults: first deck / notebook /
## difficulty found in ResourcesDB.
static func start_full_run(seed_string: String = DEFAULT_SEED, deck_id: String = "", notebook_id: String = "", difficulty_id: String = "") -> RunData:
	_next_id = 1
	if deck_id == "": deck_id = ResourcesDB.allDecks[0].id
	if notebook_id == "": notebook_id = ResourcesDB.allNotebooks[0].id
	if difficulty_id == "": difficulty_id = ResourcesDB.allDifficulties[0].id
	RunData.newRun(RunConfig.new(deck_id, notebook_id, difficulty_id, seed_string, true))
	return RunData.getData()


## Drops the current run (`RunData._data = null`). Call it in `after_each()` if a test needs a clean slate.
static func end_run() -> void:
	RunData._data = null


## Re-seeds the RNG (and resets the bucket positions) without touching the rest of the run.
static func reseed(seed_string: String = DEFAULT_SEED) -> void:
	var data := RunData.getData()
	var run_seed := SushiRand.setSeedFromString(seed_string)
	if data != null: data._runSeed = run_seed


static func _ensure_run() -> void:
	if not RunData.isRunActive():
		start_run()


static func _new_id() -> int:
	var id := _next_id
	_next_id += 1
	return id


## Creates an `Ingredient` from a registered res id (`"CUCUMBER"`, `"INGREDIENT_BLACK_BEANS"`, ...).
## `opts` (all optional):
##   "quality":   Quality id (default: the standard quality)
##   "modifier":  Modifier id, or "modifiers": Array of ids
##   "bonus":     float added to `bonusScore`
##   "types":     Array[String] of extra ingredient type ids (`additionalTypes`)
##   "state":     Dictionary merged into `state`
##   "disabled":  bool, sets `isDisabled`
##   "id":        explicit instanceId (default: next sequential id)
## Fails the test run loudly (push_error + returns null) if the id is unknown.
static func ingredient(res_id: String, opts: Dictionary = {}) -> Ingredient:
	_ensure_run()
	var res: IngredientRes = GetIngredients.getById(res_id)
	if res == null:
		push_error("TacoFixtures.ingredient: unknown ingredient res id '%s'" % res_id)
		return null
	var quality: Quality = ResourcesDB.standardQualityRes
	if opts.has("quality"):
		quality = _find_by_id(ResourcesDB.allQualities, opts["quality"])
	var ing := Ingredient.new(res, quality)
	ing.instanceId = int(opts.get("id", _new_id()))
	var modifier_ids: Array = opts.get("modifiers", [])
	if opts.has("modifier"): modifier_ids = modifier_ids + [opts["modifier"]]
	for mod_id: String in modifier_ids:
		var mod: Modifier = GetModifiers.getById(mod_id)
		if mod == null:
			push_error("TacoFixtures.ingredient: unknown modifier id '%s'" % mod_id)
			continue
		ing.modifiers.append(mod)
	ing.bonusScore = float(opts.get("bonus", 0.0))
	for t: String in opts.get("types", []):
		ing.additionalTypes.append(t)
	ing.state.merge(opts.get("state", {}), true)
	ing.isDisabled = bool(opts.get("disabled", false))
	return ing


## `count` fresh ingredients of the same res id.
static func ingredients(res_id: String, count: int, opts: Dictionary = {}) -> Array[Ingredient]:
	var out: Array[Ingredient] = []
	for i in count:
		var o := opts.duplicate()
		o.erase("id")
		out.append(ingredient(res_id, o))
	return out


## Creates a `Tool` from a registered tool res id. `opts`: "state" (Dictionary merged into state), "id".
static func tool(res_id: String, opts: Dictionary = {}) -> Tool:
	_ensure_run()
	var res: ToolRes = GetTools.getById(res_id)
	if res == null:
		push_error("TacoFixtures.tool: unknown tool res id '%s'" % res_id)
		return null
	var t := Tool.new(res)
	t.instanceId = int(opts.get("id", _new_id()))
	t.state.merge(opts.get("state", {}), true)
	return t


## Creates a `Sauce` from a registered sauce res id. `opts`: "state", "id".
static func sauce(res_id: String, opts: Dictionary = {}) -> Sauce:
	_ensure_run()
	var res: SauceRes = GetSauces.getById(res_id)
	if res == null:
		push_error("TacoFixtures.sauce: unknown sauce res id '%s'" % res_id)
		return null
	# createInstance() gives the real subclass (DisposableSauce / ReusableSauce), so consumption and cooldown work.
	var s: Sauce = res.createInstance()
	s.instanceId = int(opts.get("id", _new_id()))
	s.state.merge(opts.get("state", {}), true)
	return s


## Runs the game's `ScoringCalculator.calculate` (the mod has no scoring code of its own) and wraps the result.
## Starts a default run first if none is active. The given tools and sauces are also registered as the
## run's owned tools/sauces (`RunData.getTools()/getSauces()`), so effects that look at owned items work.
## Arrays may be untyped literals: they are converted to the typed arrays the game wants.
static func score(ings: Array = [], tools: Array = [], sauces: Array = [], boss: Boss = null) -> TacoScore:
	_ensure_run()
	var ia: Array[Ingredient] = []
	ia.assign(ings)
	var ta: Array[Tool] = []
	ta.assign(tools)
	var sa: Array[Sauce] = []
	sa.assign(sauces)
	var data := RunData.getData()
	data._tools.assign(ta)
	data._sauces.assign(sa)
	var result: ScoreResult = ScoringCalculator.calculate(ia, ta, sa, boss)
	return TacoScore.new(result, ia, ta, sa)


static func _find_by_id(list: Array, id: String) -> Variant:
	for item in list:
		if item.id == id: return item
	push_error("TacoFixtures: no item with id '%s'" % id)
	return null
