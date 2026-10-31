# Finds scene mistakes Godot loads without complaint: stored properties the node doesn't have
# (typos are silently dropped) and signal connections that can't fire.
# Usage: godot --headless --path <project> --script validate.gd
extends SceneTree

var problems := 0


func _init() -> void:
	var scenes := PackedStringArray()
	_walk("res://", scenes)
	for path in scenes:
		_check(path)
	print("VALIDATE: %d scene(s), %d problem(s)" % [scenes.size(), problems])
	quit(1 if problems > 0 else 0)


func _walk(dir: String, out: PackedStringArray) -> void:
	if FileAccess.file_exists(dir.path_join(".gdignore")):
		return
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".tscn"):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		if not d.begins_with(".") and d != "addons":
			_walk(dir.path_join(d), out)


func _bad(msg: String) -> void:
	problems += 1
	print("PROBLEM: ", msg)


func _check(path: String) -> void:
	var ps := load(path) as PackedScene
	if ps == null:
		_bad("%s: failed to load" % path)
		return
	var st := ps.get_state()
	var root := ps.instantiate()
	for i in st.get_node_count():
		var np := st.get_node_path(i)
		var node := root.get_node_or_null(np)
		if node == null:
			_bad("%s: node %s missing after instantiate" % [path, np])
			continue
		var known := {}
		for p in node.get_property_list():
			known[p.name] = true
		for j in st.get_node_property_count(i):
			var prop := st.get_node_property_name(i, j)
			if not known.has(prop):
				_bad("%s: %s has no property '%s'" % [path, np, prop])
	for i in st.get_connection_count():
		var from := root.get_node_or_null(st.get_connection_source(i))
		var to := root.get_node_or_null(st.get_connection_target(i))
		var sig := st.get_connection_signal(i)
		var method := st.get_connection_method(i)
		if from == null or to == null:
			_bad("%s: connection %s has a missing node" % [path, sig])
		elif not from.has_signal(sig):
			_bad("%s: %s has no signal '%s'" % [path, st.get_connection_source(i), sig])
		elif not to.has_method(method):
			_bad("%s: %s has no method '%s'" % [path, st.get_connection_target(i), method])
	root.free()
