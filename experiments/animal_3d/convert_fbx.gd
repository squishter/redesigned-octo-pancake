extends SceneTree
## Convert FBX animals (e.g. Quaternius' CC0 Animated Dinosaur Pack) to GLB with
## Godot's built-in ufbx importer, keeping skins and every clip:
##   godot --headless -s res://experiments/animal_3d/convert_fbx.gd -- OUT_DIR PREFIX in1.fbx in2.fbx ...
## Writes OUT_DIR/<PREFIX><lower-case name>.glb.


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var failed := false
	for path: String in args.slice(2):
		var state := FBXState.new()
		var fbx := FBXDocument.new()  # One document must read and build the scene.
		if fbx.append_from_file(path, state) != OK:
			printerr("Could not read ", path)
			failed = true
			continue
		var scene := fbx.generate_scene(state)
		var gltf_state := GLTFState.new()
		var gltf := GLTFDocument.new()
		var out: String = args[0].path_join(args[1] + path.get_file().get_basename().to_lower() + ".glb")
		if gltf.append_from_scene(scene, gltf_state) != OK or gltf.write_to_filesystem(gltf_state, out) != OK:
			printerr("Could not write ", out)
			failed = true
		else:
			print(path.get_file(), " -> ", out)
		scene.free()
	quit(1 if failed else 0)
