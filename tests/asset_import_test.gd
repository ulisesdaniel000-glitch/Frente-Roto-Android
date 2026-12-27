extends SceneTree

func _init() -> void:
    call_deferred("_run")

func _run() -> void:
    var model_paths := [
        "res://assets/external/buildings/old_farmhouse.glb",
        "res://assets/external/buildings/old_village_house.glb",
        "res://assets/external/buildings/military_barracks.glb",
        "res://assets/external/fortifications/concrete_bunker.glb",
        "res://assets/external/fortifications/military_checkpoint.glb",
        "res://assets/external/fortifications/sandbag_firing_position_lod2.glb",
        "res://assets/external/vehicles/tracked_ifv_lod2.glb",
        "res://assets/external/vehicles/main_battle_tank_lod2.glb",
        "res://assets/external/vegetation/conifer_detailed.glb",
        "res://assets/external/vegetation/broadleaf_spreading.glb",
        "res://assets/external/vegetation/broadleaf_small.glb"
    ]
    var texture_paths := [
        "res://assets/external/terrain/forest_ground_01/diffuse.jpg",
        "res://assets/external/terrain/forest_ground_01/nor_gl.jpg",
        "res://assets/external/terrain/dirt_aerial_02/diffuse.jpg",
        "res://assets/external/terrain/dirt_aerial_02/nor_gl.jpg"
    ]
    for path in model_paths:
        print("ASSET IMPORT TEST: ", path)
        var packed := load(path) as PackedScene
        if packed == null:
            push_error("Godot 4.3 could not import GLB: " + path)
            quit(1)
            return
        var instance := packed.instantiate()
        if instance == null:
            push_error("Could not instantiate GLB: " + path)
            quit(1)
            return
        var meshes := instance.find_children("*", "MeshInstance3D", true, false)
        if meshes.is_empty():
            push_error("GLB has no MeshInstance3D: " + path)
            instance.free()
            quit(1)
            return
        instance.free()
    for path in texture_paths:
        print("TEXTURE IMPORT TEST: ", path)
        var texture := load(path) as Texture2D
        if texture == null or texture.get_width() <= 0 or texture.get_height() <= 0:
            push_error("Godot 4.3 could not import texture: " + path)
            quit(1)
            return
    print("ASSET IMPORT PASS: 11 GLB models and 4 terrain maps loaded in Godot 4.3.")
    quit()
