extends TacoUnit
## Unit tests for scripts/types/mexican_type.gd: the procedural icon and the text token helper.

const MexicanType := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/types/mexican_type.gd")


func _icon() -> Image:
	return MexicanType._make_icon().get_image()


func test_icon_is_a_64px_square() -> void:
	var img := _icon()
	assert_eq(img.get_width(), 64)
	assert_eq(img.get_height(), 64)


func test_icon_is_a_white_silhouette_on_transparent() -> void:
	var img := _icon()
	var opaque := 0
	var not_white := 0
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a == 0.0: continue
			opaque += 1
			if c != Color(1, 1, 1, 1): not_white += 1
	assert_eq(not_white, 0, "every drawn pixel is pure white (the game tints it)")
	assert_gt(opaque, 200, "a visible shape")
	assert_lt(opaque, 2048, "mostly transparent (under half of 64 x 64)")


func test_icon_corners_are_transparent() -> void:
	var img := _icon()
	for p: Vector2i in [Vector2i(0, 0), Vector2i(63, 0), Vector2i(0, 63), Vector2i(63, 63)]:
		assert_eq(img.get_pixelv(p).a, 0.0, "corner %s" % p)


func test_icon_is_mirror_symmetric() -> void:
	var img := _icon()
	for y in img.get_height():
		for x in 32:
			if img.get_pixel(x, y) != img.get_pixel(63 - x, y):
				fail_test("asymmetric at (%d, %d)" % [x, y])
				return
	pass_test("left half mirrors the right half")


func test_icon_shape() -> void:
	# Shell: the lower half of a ring centred at (32, 46), radii 19.2 to 29.4. Filling: three bumps above it.
	var img := _icon()
	assert_eq(img.get_pixel(32, 5).a, 0.0, "nothing at the top")
	assert_gt(img.get_pixel(56, 50).a, 0.0, "the shell ring, right side")
	assert_gt(img.get_pixel(7, 50).a, 0.0, "the shell ring, left side")
	assert_eq(img.get_pixel(32, 55).a, 0.0, "the shell is hollow inside the ring")
	assert_gt(img.get_pixel(32, 40).a, 0.0, "the middle filling bump")


func test_register_installs_the_token() -> void:
	assert_eq(TextParser.COMBO_TAGS[MexicanType.TOKEN], ["bg:WARNING"])
