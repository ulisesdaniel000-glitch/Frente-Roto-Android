extends Node3D

const FOREST_DIFFUSE := preload("res://assets/external/terrain/forest_ground_01/diffuse.jpg")
const FOREST_NORMAL := preload("res://assets/external/terrain/forest_ground_01/nor_gl.jpg")
const DIRT_DIFFUSE := preload("res://assets/external/terrain/dirt_aerial_02/diffuse.jpg")
const DIRT_NORMAL := preload("res://assets/external/terrain/dirt_aerial_02/nor_gl.jpg")
const FARMHOUSE := preload("res://assets/external/buildings/old_farmhouse.glb")
const VILLAGE_HOUSE := preload("res://assets/external/buildings/old_village_house.glb")
const BARRACKS := preload("res://assets/external/buildings/military_barracks.glb")
const BUNKER := preload("res://assets/external/fortifications/concrete_bunker.glb")
const CHECKPOINT := preload("res://assets/external/fortifications/military_checkpoint.glb")
const SANDBAGS := preload("res://assets/external/fortifications/sandbag_firing_position_lod2.glb")
const TREES := [
\tpreload("res://assets/external/vegetation/conifer_detailed.glb"),
\tpreload("res://assets/external/vegetation/broadleaf_spreading.glb"),
\tpreload("res://assets/external/vegetation/broadleaf_small.glb")
]
var battlefield: Variant

func build(owner: Variant) -> void:
\tbattlefield = owner
\t_build_forest_floor()
\t_build_roads()
\t_build_forests()
\t_build_settlement()
\t_build_defenses()

func _height(x: float, z: float) -> float:
\treturn float(battlefield.call("_height_at",x,z))

func _material(diffuse: Texture2D, normal: Texture2D = null) -> StandardMaterial3D:
\tvar mat := StandardMaterial3D.new()
\tmat.albedo_texture = diffuse
\tmat.roughness = 0.96
\tif normal != null:
\t\tmat.normal_enabled = true
\t\tmat.normal_texture = normal
\treturn mat

func _add_triangle(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, uv_scale: float) -> void:
\tst.set_uv(Vector2(a.x*uv_scale,a.z*uv_scale))
	st.add_vertex(a)
\tst.set_uv(Vector2(b.x*uv_scale,b.z*uv_scale))
	st.add_vertex(b)
\tst.set_uv(Vector2(c.x*uv_scale,c.z*uv_scale))
	st.add_vertex(c)

func _ribbon(points: PackedVector3Array, width: float, y_offset: float, material: Material, uv_scale: float) -> void:
\tvar st := SurfaceTool.new()
\tst.begin(Mesh.PRIMITIVE_TRIANGLES)
\tfor i in range(points.size()-1):
\t\tvar a := points[i]
\t\tvar b := points[i+1]
\t\tvar direction := Vector2(b.x-a.x,b.z-a.z).normalized()
\t\tvar side := Vector3(-direction.y,0,direction.x)*width*0.5
\t\ta.y = _height(a.x,a.z)+y_offset
\t\tb.y = _height(b.x,b.z)+y_offset
\t\t_add_triangle(st,a-side,a+side,b-side,uv_scale)
\t\t_add_triangle(st,b-side,a+side,b+side,uv_scale)
\tst.generate_normals()
\tvar mi := MeshInstance3D.new()
\tmi.mesh = st.commit()
\tmi.material_override = material
\tadd_child(mi)

func _build_roads() -> void:
\tvar dirt := _material(DIRT_DIFFUSE,DIRT_NORMAL)
\tvar road := PackedVector3Array([
\t\tVector3(0,0,250),Vector3(400,0,360),Vector3(770,0,500),Vector3(1100,0,640),
\t\tVector3(1430,0,795),Vector3(1770,0,930),Vector3(2100,0,1080),Vector3(2400,0,1220)
\t])
\t_ribbon(road,34.0,1.6,dirt,0.12)
\tvar track := PackedVector3Array([
\t\tVector3(550,0,1490),Vector3(840,0,1370),Vector3(1120,0,1260),
\t\tVector3(1420,0,1180),Vector3(1740,0,1140),Vector3(2020,0,1220)
\t])
\t_ribbon(track,13.0,1.8,dirt,0.12)

func _build_forest_floor() -> void:
\tvar centers := [Vector2(380,330),Vector2(520,970),Vector2(1020,1310),Vector2(1720,320),Vector2(2030,1390),Vector2(2180,650)]
\tvar rng := RandomNumberGenerator.new()
\trng.seed = 1881
\tvar mat := _material(FOREST_DIFFUSE,FOREST_NORMAL)
\tmat.cull_mode = BaseMaterial3D.CULL_DISABLED
\tfor center in centers:
\t\tvar points := PackedVector2Array()
\t\tfor i in range(14):
\t\t\tvar angle := TAU*float(i)/14.0
\t\t\tpoints.append(center+Vector2(cos(angle)*rng.randf_range(125,175),sin(angle)*rng.randf_range(90,135)))
\t\tvar indices := Geometry2D.triangulate_polygon(points)
\t\tif indices.is_empty(): continue
\t\tvar st := SurfaceTool.new()
\t\tst.begin(Mesh.PRIMITIVE_TRIANGLES)
\t\tfor index in indices:
\t\t\tvar p: Vector2 = points[index]
\t\t\tst.set_uv(Vector2(p.x*0.035,p.y*0.035))
\t\t\tst.add_vertex(Vector3(p.x,_height(p.x,p.y)+0.22,p.y))
\t\tst.generate_normals()
\t\tvar patch := MeshInstance3D.new()
\t\tpatch.mesh = st.commit()
\t\tpatch.material_override = mat
\t\tadd_child(patch)

func _tree_data(scene: PackedScene) -> Dictionary:
\tvar root := scene.instantiate() as Node3D
\tif root == null: return {}
\tvar meshes := root.find_children("*","MeshInstance3D",true,false)
\tif meshes.is_empty():
\t\troot.free()
\t\treturn {}
\tvar mi := meshes[0] as MeshInstance3D
\tvar data := {"mesh":mi.mesh,"transform":mi.transform}
\troot.free()
\treturn data

func _build_forests() -> void:
\tvar centers := [Vector2(380,330),Vector2(520,970),Vector2(1020,1310),Vector2(1720,320),Vector2(2030,1390),Vector2(2180,650)]
\tvar rng := RandomNumberGenerator.new()
\trng.seed = 911
\tfor scene in TREES:
\t\tvar data := _tree_data(scene)
\t\tif data.is_empty(): continue
\t\tvar mm := MultiMesh.new()
\t\tmm.transform_format = MultiMesh.TRANSFORM_3D
\t\tmm.mesh = data["mesh"] as Mesh
\t\tmm.instance_count = 40
\t\tvar local_transform: Transform3D = data["transform"]
\t\tfor i in range(40):
\t\t\tvar center: Vector2 = centers[rng.randi_range(0,centers.size()-1)]
\t\t\tvar p := center+Vector2(rng.randf_range(-155,155),rng.randf_range(-115,115))
\t\t\tvar scale_factor := rng.randf_range(0.82,1.18)
\t\t\tvar basis := Basis().rotated(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3.ONE*scale_factor)
\t\t\tmm.set_instance_transform(i,Transform3D(basis,Vector3(p.x,_height(p.x,p.y),p.y))*local_transform)
\t\tvar forest := MultiMeshInstance3D.new()
\t\tforest.multimesh = mm
\t\tadd_child(forest)

func _spawn_asset(scene: PackedScene, pos: Vector2, target_width: float, yaw: float = 0.0) -> void:
\tvar instance := scene.instantiate() as Node3D
\tif instance == null: return
\tvar meshes := instance.find_children("*","MeshInstance3D",true,false)
\tvar offset_y := 0.0
\tif not meshes.is_empty():
\t\tvar mi := meshes[0] as MeshInstance3D
\t\tvar bounds := mi.get_aabb()
\t\tvar footprint := maxf(bounds.size.x,bounds.size.z)
\t\tif footprint > 0.001:
\t\t\tvar scale_factor := target_width/footprint
\t\t\tinstance.scale = Vector3.ONE*scale_factor
\t\t\toffset_y = -bounds.position.y*scale_factor
\tinstance.position = Vector3(pos.x,_height(pos.x,pos.y)+offset_y,pos.y)
\tinstance.rotation.y = yaw
\tadd_child(instance)

func _build_settlement() -> void:
\tvar rng := RandomNumberGenerator.new()
\trng.seed = 72
\tfor i in range(10):
\t\tvar p := Vector2(1480+rng.randf_range(-170,170),710+rng.randf_range(-150,150))
\t\tvar scene: PackedScene = FARMHOUSE if rng.randf()<0.55 else VILLAGE_HOUSE
\t\t_spawn_asset(scene,p,rng.randf_range(18,34),rng.randf_range(-PI,PI))
\tfor i in range(4):
\t\tvar p := Vector2(1960+rng.randf_range(-100,100),1220+rng.randf_range(-90,90))
\t\tvar scene: PackedScene = BARRACKS if i==0 else (FARMHOUSE if rng.randf()<0.5 else VILLAGE_HOUSE)
\t\t_spawn_asset(scene,p,rng.randf_range(20,34),rng.randf_range(-PI,PI))

func _build_defenses() -> void:
\tvar dirt := _material(DIRT_DIFFUSE,DIRT_NORMAL)
\tvar trench := PackedVector3Array([Vector3(1080,0,940),Vector3(1160,0,925),Vector3(1240,0,945),Vector3(1320,0,930),Vector3(1400,0,950)])
\t_ribbon(trench,13.0,0.65,dirt,0.12)
\tfor i in range(6):
\t\tvar x := 1110+float(i)*34.0
\t\tvar z := 940+sin(float(i)*0.45)*13.0
\t\t_spawn_asset(SANDBAGS,Vector2(x,z),19.0,-0.12+float(i%2)*0.08)
\t_spawn_asset(BUNKER,Vector2(1030,900),28.0,0.22)
\t_spawn_asset(CHECKPOINT,Vector2(390,570),48.0,-0.28)
\tfor i in range(8):
\t\tvar p := Vector2(660+float(i)*19.0,1070+sin(float(i)*0.7)*15.0)
\t\tvar crater := MeshInstance3D.new()
\t\tvar mesh := CylinderMesh.new()
\t\tmesh.top_radius = 8.0
		mesh.bottom_radius = 11.0
		mesh.height = 1.0
		mesh.radial_segments = 8
\t\tcrater.mesh=mesh
\t\tvar mat := StandardMaterial3D.new()
\t\tmat.albedo_color = Color(0.12,0.12,0.095)
		mat.roughness = 1.0
\t\tcrater.material_override=mat
\t\tcrater.position=Vector3(p.x,_height(p.x,p.y)+0.8,p.y)
\t\tadd_child(crater)
