extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var raw := FileAccess.get_file_as_string("res://assets/external/ASSET_MANIFEST.json")
	var manifest = JSON.parse_string(raw)
	if not manifest is Dictionary or not manifest.has("assets"):
		push_error("Asset manifest missing or invalid.")
		quit(1)
		return
	var asset_builder := load("res://battlefield_assets.gd") as Script
	if asset_builder == null:
		push_error("battlefield_assets.gd failed to parse in Godot 4.3.")
		quit(1)
		return
	var battlefield_script := load("res://battlefield_3d.gd") as Script
	if battlefield_script == null:
		push_error("battlefield_3d.gd failed to parse in Godot 4.3.")
		quit(1)
		return
	var model_count := 0
	var texture_count := 0
	var audio_count := 0
	for asset in manifest.assets:
		var path := "res://" + String(asset.file)
		match String(asset.format):
			"glb":
				var packed := load(path) as PackedScene
				if packed == null:
					push_error("Godot 4.3 could not import GLB: " + path)
					quit(1)
					return
				var instance := packed.instantiate()
				if instance == null or instance.find_children("*","MeshInstance3D",true,false).is_empty():
					push_error("GLB has no instantiable mesh: " + path)
					if instance != null: instance.free()
					quit(1)
					return
				instance.free()
				model_count += 1
			"jpg","png":
				var texture := load(path) as Texture2D
				if texture == null or texture.get_width() <= 0 or texture.get_height() <= 0:
					push_error("Godot 4.3 could not import texture: " + path)
					quit(1)
					return
				texture_count += 1
			"ogg":
				var stream := load(path) as AudioStream
				if stream == null:
					push_error("Godot 4.3 could not import OGG: " + path)
					quit(1)
					return
				audio_count += 1
	var vfx_script := load("res://addons/vfx_2d/vfx_2d.gd") as Script
	if vfx_script == null:
		push_error("VFX2D script failed to load.")
		quit(1)
		return
	var vfx := vfx_script.new() as Node2D
	for effect_name in ["explosion","smoke","spark","fire"]:
		vfx.set("effect",effect_name)
		var shader_material := vfx.get("material") as ShaderMaterial
		if shader_material == null or shader_material.shader == null:
			push_error("VFX shader failed: " + effect_name)
			vfx.free()
			quit(1)
			return
	vfx.free()
	print("ASSET IMPORT PASS: models=%d textures=%d audio=%d VFX=4 in Godot 4.3." % [model_count,texture_count,audio_count])
	quit()

# This test intentionally imports every licensed asset recorded in ASSET_MANIFEST.json.

# Validate all four included CC BY 4.0 VFX shaders in Godot 4.3.
