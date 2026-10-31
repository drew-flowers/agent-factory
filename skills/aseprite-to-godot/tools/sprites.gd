# Builds <name>.tres (SpriteFrames) from each Aseprite <name>.png + <name>.json in a res:// directory.
# Usage: godot --headless --path <project> --script sprites.gd -- res://art/sprites
extends SceneTree


func _init() -> void:
	var dir: String = OS.get_cmdline_user_args()[0]
	var built := 0
	var failed := 0
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".json"):
			if _build(dir.path_join(f.get_basename())):
				built += 1
			else:
				failed += 1
	print("SPRITES: %d built, %d failed" % [built, failed])
	quit(1 if failed > 0 else 0)


func _build(base: String) -> bool:
	var data = JSON.parse_string(FileAccess.get_file_as_string(base + ".json"))
	var tex := load(base + ".png") as Texture2D
	if data == null or tex == null:
		printerr("SPRITES: can't read ", base, " (.png must be imported first)")
		return false
	var frames: Array = data.frames
	var tags: Array = data.meta.frameTags
	if tags.is_empty():
		tags = [{name = "default", from = 0, to = frames.size() - 1, direction = "forward"}]
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	for tag in tags:
		var order := _frame_order(tag)
		sf.add_animation(tag.name)
		# Durations are stored in ms, so 1000 fps plays them at Aseprite's real timing.
		sf.set_animation_speed(tag.name, 1000.0)
		sf.set_animation_loop(tag.name, not tag.has("repeat"))
		for i in order:
			var r: Dictionary = frames[i].frame
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(r.x, r.y, r.w, r.h)
			sf.add_frame(tag.name, at, float(frames[i].duration))
	var err := ResourceSaver.save(sf, base + ".tres")
	if err != OK:
		printerr("SPRITES: save failed ", base, " ", error_string(err))
		return false
	return true


func _frame_order(tag: Dictionary) -> Array[int]:
	var from := int(tag.from)
	var to := int(tag.to)
	var once: Array[int] = []
	for i in range(from, to + 1):
		once.append(i)
	match tag.direction:
		"reverse":
			once.reverse()
		"pingpong":
			for i in range(to - 1, from, -1):
				once.append(i)
		"pingpong_reverse":
			once.reverse()
			for i in range(from + 1, to):
				once.append(i)
	var order: Array[int] = []
	for n in int(tag.get("repeat", "1")):
		order.append_array(once)
	return order
