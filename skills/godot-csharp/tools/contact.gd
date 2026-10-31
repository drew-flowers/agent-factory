# Lays up to 12 evenly spaced captured frames into <dir>/contact.png, in time order.
# Usage: godot --headless --script contact.gd -- <dir>
extends SceneTree

const MAX_FRAMES := 12
const COLUMNS := 4
const GAP := 4


func _init() -> void:
	var dir: String = OS.get_cmdline_user_args()[0]
	var files := Array(DirAccess.get_files_at(dir)).filter(
		func(f): return f.begins_with("f") and f.ends_with(".png")
	)
	files.sort()
	if files.is_empty():
		quit(1)
		return
	var step := maxi(1, ceili(float(files.size()) / MAX_FRAMES))
	var picked := []
	for i in range(0, files.size(), step):
		picked.append(files[i])
	var first := Image.load_from_file(dir.path_join(picked[0]))
	var w := first.get_width()
	var h := first.get_height()
	var rows := ceili(float(picked.size()) / COLUMNS)
	var sheet := Image.create_empty(
		COLUMNS * (w + GAP) + GAP, rows * (h + GAP) + GAP, false, Image.FORMAT_RGB8
	)
	sheet.fill(Color(0.1, 0.1, 0.1))
	for i in picked.size():
		var im := Image.load_from_file(dir.path_join(picked[i]))
		im.convert(Image.FORMAT_RGB8)
		var at := Vector2i(GAP + (i % COLUMNS) * (w + GAP), GAP + (i / COLUMNS) * (h + GAP))
		sheet.blit_rect(im, Rect2i(0, 0, w, h), at)
	sheet.save_png(dir.path_join("contact.png"))
	quit()
