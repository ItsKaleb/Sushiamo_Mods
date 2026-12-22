extends GutTest
## Smoke tests for the harness itself: autoloads + ResourcesDB and the Tacoamo mod loaded by the real ModLoader.

const MOD_ID := "ItsKaleb-Tacoamo"


func test_engine_version_is_4_6() -> void:
	var v := Engine.get_version_info()
	assert_eq(v["major"], 4)
	assert_eq(v["minor"], 6, "tests are written for Godot 4.6.x, got %s" % v["string"])


func test_resources_db_is_populated() -> void:
	assert_gt(ResourcesDB.allIngredients.size(), 20, "vanilla ingredients")
	assert_gt(ResourcesDB.allTools.size(), 20, "vanilla tools")
	assert_gt(ResourcesDB.allSauces.size(), 5, "vanilla sauces")
	assert_gt(ResourcesDB.allModifiers.size(), 3, "vanilla modifiers")
	assert_not_null(ResourcesDB.standardQualityRes, "standard quality")
	assert_not_null(GetIngredients.getById("CUCUMBER"), "CUCUMBER by id")


func test_tacoamo_mod_is_loaded_by_the_mod_loader() -> void:
	var data: ModData = ModLoaderMod.get_mod_data(MOD_ID)
	assert_not_null(data, "mod data for %s" % MOD_ID)
	if data == null: return
	assert_true(data.is_loadable, "mod is loadable")
	assert_true(data.is_active, "mod is active")
	assert_eq(data.manifest.get_mod_id(), MOD_ID)
	assert_true(ModLoader.has_node(MOD_ID), "mod_main.gd instance was added under ModLoader")


## mod_main.gd skips (with a warning) any listed script that does not exist: make sure none is missing, and that every
## content script under scripts/ is actually registered.
func test_every_script_mod_main_lists_exists_and_all_content_is_listed() -> void:
	var main: GDScript = load("res://mods-unpacked/%s/mod_main.gd" % MOD_ID)
	var root: String = main.MOD_ROOT
	for rel: String in main.CONTENT:
		assert_true(ResourceLoader.exists(root + rel), rel)
	for dir in ["ingredients", "modifiers", "pantries", "sauces", "tools", "types"]:
		for file in DirAccess.get_files_at(root + "scripts/" + dir):
			if file.ends_with(".gd"):
				assert_has(main.CONTENT, "scripts/%s/%s" % [dir, file], "registered by mod_main")


func test_mod_files_are_visible_under_res() -> void:
	assert_true(FileAccess.file_exists("res://mods-unpacked/%s/mod_main.gd" % MOD_ID))
	assert_true(FileAccess.file_exists("res://mods-unpacked/%s/manifest.json" % MOD_ID))

