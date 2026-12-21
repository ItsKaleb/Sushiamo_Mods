extends Node

# Entry point of the Tacoamo mod.
# NOTE: This file deliberately references no other Tacoamo class_names (class_name registration
# may be unreliable for mods); it only loads scripts by path.

const LOG_NAME := "ItsKaleb-Tacoamo:Main"
const MOD_ROOT := "res://mods-unpacked/ItsKaleb-Tacoamo/"

const EXTENSIONS: Array[String] = [
	"scripts/extensions/events_processor.gd",
]

# Registration order matters: Mexican type first, then the modifier,
# then everything else (boxes after the ingredients they offer), then the pantry last
const CONTENT: Array[String] = [
	"scripts/types/mexican_type.gd",
	"scripts/modifiers/extra_spicy_res.gd",
	"scripts/ingredients/black_beans_res.gd",
	"scripts/ingredients/pinto_beans_res.gd",
	"scripts/ingredients/refried_beans_res.gd",
	"scripts/ingredients/flour_tortilla_res.gd",
	"scripts/ingredients/corn_tortilla_res.gd",
	"scripts/ingredients/black_corn_tortilla_res.gd",
	"scripts/ingredients/pico_de_gallo_res.gd",
	"scripts/ingredients/mince_res.gd",
	"scripts/ingredients/tomatillo_res.gd",
	"scripts/ingredients/brisket_res.gd",
	"scripts/ingredients/oaxaca_res.gd",
	"scripts/ingredients/lime_wedge_res.gd",
	"scripts/ingredients/jalapeno_res.gd",
	"scripts/ingredients/habanero_res.gd",
	"scripts/sauces/salsa_roja_res.gd",
	"scripts/sauces/salsa_verde_res.gd",
	"scripts/sauces/guacamole_res.gd",
	"scripts/tools/tortilla_press_res.gd",
	"scripts/tools/sombrero_res.gd",
	"scripts/tools/sour_cream_res.gd",
	"scripts/tools/taquero_knife_res.gd",
	"scripts/tools/taco_scroll_res.gd",
	"scripts/tools/great_taco_scroll_res.gd",
	"scripts/boxes/mexican_box_res.gd",
	"scripts/pantries/taco_pantry_res.gd",
]

# Called before vanilla resources load: install script extensions here.
# ResourceLoader.exists() (not FileAccess.file_exists()) also works for res:// paths inside a packed zip.
func _init() -> void:
	for rel in EXTENSIONS:
		if ResourceLoader.exists(MOD_ROOT + rel):
			ModLoaderMod.install_script_extension(MOD_ROOT + rel)

# Called after _init() and after all the game autoloads: register content here.
func _ready() -> void:
	SushiaModContent.registerTranslations(MOD_ROOT + "strings.csv")
	# Card-only name font size. A node, not a script extension of ingredient_card_v2.gd: see the script's header.
	var card_names: Node = load(MOD_ROOT + "scripts/common/taco_card_names.gd").new()
	card_names.name = "TacoCardNames"
	add_child(card_names)
	for rel in CONTENT:
		if not ResourceLoader.exists(MOD_ROOT + rel):
			ModLoaderLog.warning("Missing content script, skipped: " + rel, LOG_NAME)
			continue
		load(MOD_ROOT + rel).register()
