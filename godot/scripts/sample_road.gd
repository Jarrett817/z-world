extends Node3D

## 500m「真实资产样板路」验证场景。
## 只负责布局/生成/光照/摆放/性能采样，资产全部来自 Poly Haven（CC0）。
## 与游戏主场景完全独立，通过 --shot=<png> 在同机位截帧对比。

const ROAD_HALF := 7.0
const SIDEWALK_W := 4.0
const WALK_H := 0.16
const ROAD_Z0 := 60.0
const ROAD_Z1 := -500.0
const ROAD_LEN := ROAD_Z0 - ROAD_Z1
const CELL := 3.0
const ASSET := "res://assets/sample_road/"
const KIT_PATH := ASSET + "modular_urban_apartments_facade/modular_urban_apartments_facade_1k.gltf"

const WINDOW_PAIRS := [
	["wall_window_centered_large_01", "window_centered_large_01"],
	["wall_window_centered_large_02", "window_centered_large_02"],
	["wall_window_centered_large_03", "window_centered_large_03"],
	["wall_window_centered_double_02", "window_centered_double_02"],
	["wall_window_offset_small_01", "window_offset_small_01"],
]

var _rng := RandomNumberGenerator.new()
var _shot_path := ""
var _t := 0.0
var _done := false
var _kit_meshes := {}
var _module_poses := {}
var _damaged_walls: Array = []
var _scene_poses := {}
var _damaged_mat: StandardMaterial3D
var _road_mark_mat: StandardMaterial3D
var _building_count := 0
var _prop_count := 0
var _module_tris := 0
var _prop_tris := 0
var _ft_acc := 0.0
var _ft_n := 0

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			_shot_path = a.trim_prefix("--shot=")
		elif a == "--novsync":
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_rng.seed = 20261210
	_load_kit()
	_damaged_mat = _pbr_mat("damaged_plaster", "2k", Vector3(1, 1, 1))
	_build_environment()
	_build_ground()
	_build_road()
	_build_buildings()
	_flush_modules()
	_build_props()
	_flush_scenes()
	_build_camera()
	var mod_inst := _damaged_walls.size()
	for k in _module_poses:
		mod_inst += (_module_poses[k] as Array).size()
	print("SAMPLEBUILD buildings=", _building_count, " module_instances=", mod_inst,
		" module_tris=", _module_tris, " prop_instances=", _prop_count, " prop_tris=", _prop_tris)

func _process(delta: float) -> void:
	_t += delta
	if _t > 2.0:
		_ft_acc += delta
		_ft_n += 1
	if _t < 10.0 or _done:
		return
	_done = true
	var fps := Engine.get_frames_per_second()
	print("SAMPLESTAT draw_calls=", int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		" fps=", fps,
		" frame_ms=", snappedf(1000.0 / maxf(fps, 1.0), 0.1),
		" avg_ms=", snappedf(_ft_acc / maxf(_ft_n, 1) * 1000.0, 0.1),
		" prims=", int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
		" vram_mb=", snappedf(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, 0.1),
		" process_ms=", snappedf(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, 0.1),
		" physics_ms=", snappedf(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, 0.1))
	if _shot_path != "" and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(_shot_path)
	get_tree().quit()

# ---------- 光照/天空：与 main.gd 同一套参数 ----------
func _build_environment() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.27, 0.5, 0.82)
	sky_mat.sky_horizon_color = Color(0.62, 0.78, 0.92)
	sky_mat.ground_bottom_color = Color(0.16, 0.22, 0.12)
	sky_mat.ground_horizon_color = Color(0.55, 0.66, 0.52)
	sky_mat.sun_angle_max = 45.0
	sky_mat.sun_curve = 0.13
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.45
	env.fog_enabled = true
	env.fog_light_color = Color(0.58, 0.75, 0.9)
	env.fog_density = 0.00065
	env.fog_sky_affect = 0.12
	env.glow_enabled = true
	env.glow_intensity = 0.62
	env.glow_bloom = 0.06
	env.glow_hdr_threshold = 0.92
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.96
	env.ssao_enabled = true
	env.ssao_radius = 1.4
	env.ssao_intensity = 3.0
	env.ssao_power = 1.8
	env.ssao_detail = 0.7
	env.ssao_horizon = 0.06
	env.ssao_sharpness = 0.85
	env.ssil_enabled = true
	env.ssil_radius = 3.0
	env.ssil_intensity = 1.6
	env.ssil_sharpness = 0.9
	env.ssil_normal_rejection = 1.0
	if RenderingServer.get_current_rendering_method() == "forward_plus":
		env.sdfgi_enabled = true
		env.sdfgi_use_occlusion = true
		env.sdfgi_read_sky_light = true
		env.sdfgi_cascades = 3
		env.sdfgi_min_cell_size = 0.5
		env.sdfgi_bounce_feedback = 0.55
		env.sdfgi_energy = 0.9
		env.sdfgi_normal_bias = 1.1
		env.sdfgi_probe_bias = 1.5
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.0
	env.adjustment_contrast = 1.12
	get_viewport().world_3d.environment = env
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.97, 0.9)
	sun.light_energy = 1.75
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 160.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_blend_splits = true
	sun.directional_shadow_fade_start = 0.88
	sun.light_angular_distance = 0.6
	sun.rotation_degrees = Vector3(-42, 24, 0)
	add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.light_color = Color(0.38, 0.55, 0.92)
	fill.light_energy = 0.24
	fill.rotation_degrees = Vector3(-28, 18, 0)
	fill.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(fill)

func _build_camera() -> void:
	var cam := Camera3D.new()
	cam.position = Vector3(0.0, 2.0, 0.0)
	cam.fov = 62.0
	cam.near = 0.05
	cam.far = 1200.0
	add_child(cam)
	cam.look_at(Vector3(0.0, 2.4, -70.0), Vector3.UP)
	cam.current = true

# ---------- 地面/道路 ----------
func _build_ground() -> void:
	var mat := _pbr_mat("grass_ground", "1k", Vector3(62.5, 87.5, 1.0))
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(500.0, 700.0)
	mi.mesh = pm
	mi.position = Vector3(0.0, -0.02, -220.0)
	mi.material_override = mat
	add_child(mi)

func _build_road() -> void:
	var road_mat := _pbr_mat("asphalt_01", "2k", Vector3(ROAD_HALF * 2.0 / 6.0, ROAD_LEN / 6.0, 1.0))
	var road := MeshInstance3D.new()
	var rp := PlaneMesh.new()
	rp.size = Vector2(ROAD_HALF * 2.0, ROAD_LEN)
	road.mesh = rp
	road.position = Vector3(0.0, 0.0, (ROAD_Z0 + ROAD_Z1) * 0.5)
	road.material_override = road_mat
	add_child(road)

	var walk_mat := _pbr_mat("concrete_pavement_02", "2k", Vector3(2.0, ROAD_LEN / 2.0, 1.0))
	for side in [-1.0, 1.0]:
		var walk := MeshInstance3D.new()
		var wb := BoxMesh.new()
		wb.size = Vector3(SIDEWALK_W, WALK_H, ROAD_LEN)
		walk.mesh = wb
		walk.position = Vector3(side * (ROAD_HALF + SIDEWALK_W * 0.5), WALK_H * 0.5, (ROAD_Z0 + ROAD_Z1) * 0.5)
		walk.material_override = walk_mat
		add_child(walk)
		var curb := MeshInstance3D.new()
		var cb := BoxMesh.new()
		cb.size = Vector3(0.18, 0.22, ROAD_LEN)
		curb.mesh = cb
		curb.position = Vector3(side * (ROAD_HALF + 0.09), 0.11, (ROAD_Z0 + ROAD_Z1) * 0.5)
		curb.material_override = walk_mat
		add_child(curb)
	_build_markings()

func _build_markings() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var yellow := Color(0.92, 0.72, 0.12)
	var white := Color(0.9, 0.9, 0.86)
	# 中心双黄虚线
	var z := ROAD_Z0 - 2.0
	while z > ROAD_Z1 + 2.0:
		_quad(st, -0.16, 0.012, z, 0.16, z - 4.5, yellow)
		z -= 9.0
	# 车道白虚线
	for lx in [-3.4, 3.4]:
		z = ROAD_Z0 - 4.0
		while z > ROAD_Z1 + 2.0:
			_quad(st, lx - 0.07, 0.012, z, lx + 0.07, z - 3.5, white)
			z -= 8.0
	# 路缘实线
	for lx in [-6.55, 6.55]:
		_quad(st, lx - 0.07, 0.012, ROAD_Z0, lx + 0.07, ROAD_Z1, white)
	# 斑马线
	for i in 8:
		var x0 := -6.0 + i * 1.5
		_quad(st, x0, 0.013, -54.0, x0 + 0.8, -58.0, white)
	_road_mark_mat = StandardMaterial3D.new()
	_road_mark_mat.albedo_color = Color.WHITE
	_road_mark_mat.vertex_color_use_as_albedo = true
	_road_mark_mat.roughness = 0.8
	_road_mark_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _road_mark_mat
	add_child(mi)

func _quad(st: SurfaceTool, x0: float, y: float, z0: float, x1: float, z1: float, c: Color) -> void:
	st.set_color(c)
	st.set_normal(Vector3.UP)
	st.add_vertex(Vector3(x0, y, z0))
	st.add_vertex(Vector3(x0, y, z1))
	st.add_vertex(Vector3(x1, y, z1))
	st.add_vertex(Vector3(x0, y, z0))
	st.add_vertex(Vector3(x1, y, z1))
	st.add_vertex(Vector3(x1, y, z0))

# ---------- 楼体：Poly Haven 模块化立面套件 ----------
func _load_kit() -> void:
	var ps := load(KIT_PATH) as PackedScene
	var kit := ps.instantiate()
	var names: Array = []
	for pair in WINDOW_PAIRS:
		names.append(pair[0])
		names.append(pair[1])
	names.append_array([
		"wall_standard_standard_01", "wall_door_centered_large_01", "door_centered_large_01",
		"crown_standard_standard_01", "cornice_standard_standard_01", "dado_standard_standard_01",
		"wall_door_angled_large_01", "door_angled_large_01",
	])
	for n in names:
		var mi := kit.find_child(String(n), true, false) as MeshInstance3D
		if mi != null:
			_kit_meshes[String(n)] = mi.mesh
	kit.free()

func _build_buildings() -> void:
	for side in [-1.0, 1.0]:
		var z_cursor := 55.0
		while z_cursor > -498.0:
			var cells := _rng.randi_range(8, 14)
			var gap := _rng.randf_range(2.0, 8.0)
			var floors := _rng.randi_range(2, 6)
			var setback := 13.0 + _rng.randf_range(0.0, 2.5)
			var damaged := _rng.randf() < 0.3
			_add_building(side, z_cursor - cells * CELL * 0.5, cells, floors, setback, damaged)
			z_cursor -= cells * CELL + gap
			_building_count += 1

func _add_building(side: float, zc: float, cells: int, floors: int, setback: float, damaged: bool) -> void:
	var basis := Basis(Vector3.UP, -side * PI * 0.5)
	var origin := Vector3(side * setback, WALK_H, zc)
	var length := cells * CELL
	var top_y := floors * CELL
	for f in floors:
		var top_floor := f == floors - 1
		for c in cells:
			var lx := -length * 0.5 + c * CELL + CELL
			var pos := origin + basis * Vector3(lx, f * CELL, 0.0)
			var xf := Transform3D(basis, pos)
			var roll := _rng.randf()
			if top_floor and roll < 0.14:
				continue
			if f == 0 and c % 5 == 2:
				_queue_module("wall_door_centered_large_01", xf)
				_queue_module("door_centered_large_01", xf)
			elif roll < 0.68:
				var pair: Array = WINDOW_PAIRS[_rng.randi() % WINDOW_PAIRS.size()]
				_queue_module(String(pair[0]), xf)
				_queue_module(String(pair[1]), xf)
			elif roll < 0.94:
				if damaged and _rng.randf() < 0.35:
					_damaged_walls.append(xf)
				else:
					_queue_module("wall_standard_standard_01", xf)
			# 其余为爆空缺口
	# 底层勒脚 + 顶檐
	for c in cells:
		var lx := -length * 0.5 + c * CELL + CELL
		_queue_module("dado_standard_standard_01", Transform3D(basis, origin + basis * Vector3(lx, 0.0, 0.0)))
		if not damaged:
			_queue_module("cornice_standard_standard_01", Transform3D(basis, origin + basis * Vector3(lx, top_y - 0.2, 0.0)))
			if c % 2 == 0:
				_queue_module("crown_standard_standard_01", Transform3D(basis, origin + basis * Vector3(lx, top_y, 0.0)))
	# 消防梯
	if _rng.randf() < 0.32:
		var esc_basis := basis * Basis(Vector3.UP, PI)
		var esc := Transform3D(esc_basis, origin + basis * Vector3(_rng.randf_range(-length * 0.25, length * 0.25), CELL + 1.0, 0.1))
		_queue_scene(ASSET + "modular_fire_escape/modular_fire_escape_1k.gltf", esc)

func _queue_module(name: String, xf: Transform3D) -> void:
	if not _module_poses.has(name):
		_module_poses[name] = []
	(_module_poses[name] as Array).append(xf)

func _flush_modules() -> void:
	for name in _module_poses:
		var mesh: Mesh = _kit_meshes.get(name)
		if mesh == null:
			continue
		var poses: Array = _module_poses[name]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = poses.size()
		for i in poses.size():
			mm.set_instance_transform(i, poses[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "MM_" + String(name)
		mmi.multimesh = mm
		add_child(mmi)
		_module_tris += (mesh.get_faces().size() / 3) * poses.size()
	if not _damaged_walls.is_empty():
		var mesh2: Mesh = _kit_meshes.get("wall_standard_standard_01")
		var mm2 := MultiMesh.new()
		mm2.transform_format = MultiMesh.TRANSFORM_3D
		mm2.mesh = mesh2
		mm2.instance_count = _damaged_walls.size()
		for i in _damaged_walls.size():
			mm2.set_instance_transform(i, _damaged_walls[i])
		var mmi2 := MultiMeshInstance3D.new()
		mmi2.name = "MM_damaged_wall"
		mmi2.multimesh = mm2
		mmi2.material_override = _damaged_mat
		add_child(mmi2)
		_module_tris += (mesh2.get_faces().size() / 3) * _damaged_walls.size()

# ---------- 街道道具 ----------
func _build_props() -> void:
	var lamp := ASSET + "street_lamp_01/street_lamp_01_1k.gltf"
	var car := ASSET + "covered_car/covered_car_1k.gltf"
	var hydrant := ASSET + "fire_hydrant/fire_hydrant_1k.gltf"
	var can := ASSET + "metal_trash_can/metal_trash_can_1k.gltf"
	var bag := ASSET + "trashbag/trashbag_1k.gltf"
	var tyre := ASSET + "old_tyre/old_tyre_1k.gltf"
	var crate := ASSET + "wooden_crate_01/wooden_crate_01_1k.gltf"
	var manhole := ASSET + "water_manhole_cover/water_manhole_cover_1k.gltf"
	var ubox := ASSET + "utility_box_01/utility_box_01_1k.gltf"
	var pole := ASSET + "modular_electricity_poles/modular_electricity_poles_1k.gltf"
	var shrub_a := ASSET + "shrub_01/shrub_01_1k.gltf"
	var shrub_b := ASSET + "shrub_02/shrub_02_1k.gltf"
	var shrub_c := ASSET + "shrub_03/shrub_03_1k.gltf"
	var shrub_d := ASSET + "shrub_04/shrub_04_1k.gltf"
	var dead_tree := ASSET + "dead_tree_trunk/dead_tree_trunk_1k.gltf"
	var planter := ASSET + "planter_box_01/planter_box_01_1k.gltf"
	var rock := ASSET + "rock_07/rock_07_1k.gltf"
	var boulder := ASSET + "boulder_01/boulder_01_1k.gltf"
	var barrier := ASSET + "concrete_road_barrier/concrete_road_barrier_1k.gltf"
	var bench := ASSET + "painted_wooden_bench/painted_wooden_bench_1k.gltf"
	var chair := ASSET + "plastic_monobloc_chair_01/plastic_monobloc_chair_01_1k.gltf"
	var barrels := ASSET + "wooden_barrels_01/wooden_barrels_01_1k.gltf"
	var boxes := ASSET + "cardboard_box_01/cardboard_box_01_1k.gltf"

	var z := 42.0
	var k := 0
	while z > -488.0:
		for side in [-1.0, 1.0]:
			# 路灯：两侧交错
			if k % 2 == 0 or side > 0.0:
				_queue_scene(lamp, Transform3D(Basis(), Vector3(side * 8.1, WALK_H, z)))
			# 车辆：靠边停
			if k % 3 == 0:
				var cb := Basis(Vector3.UP, _rng.randf_range(-0.12, 0.12) + (0.0 if _rng.randf() < 0.5 else PI))
				_queue_scene(car, Transform3D(cb, Vector3(side * 4.9, 0.0, z - 7.0)))
			# 绿化：低面数灌木/枯树（高面数乔木单棵 200–450MB，不适合验证段）
			if k % 2 == 1:
				var pick := _rng.randi() % 5
				var tpath: String = [shrub_a, shrub_b, shrub_c, shrub_d, dead_tree][pick]
				var ts := _rng.randf_range(1.8, 2.8) if pick < 4 else _rng.randf_range(0.9, 1.3)
				var tb := Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * ts)
				_queue_scene(tpath, Transform3D(tb, Vector3(side * 10.0, WALK_H, z + 5.0)))
			# 长椅
			if k % 4 == 2:
				var bb := Basis(Vector3.UP, -side * PI * 0.5)
				_queue_scene(bench, Transform3D(bb, Vector3(side * 9.6, WALK_H, z + 12.0)))
			# 垃圾桶/消防栓/配电箱
			if k % 2 == 0:
				_queue_scene(can, Transform3D(Basis(Vector3.UP, _rng.randf() * TAU), Vector3(side * 8.7, WALK_H, z + 18.0)))
			if k % 5 == 1:
				_queue_scene(hydrant, Transform3D(Basis(Vector3.UP, _rng.randf() * TAU), Vector3(side * 7.9, WALK_H, z + 23.0)))
			if k % 6 == 3:
				_queue_scene(ubox, Transform3D(Basis(Vector3.UP, -side * PI * 0.5), Vector3(side * 11.2, WALK_H, z - 12.0)))
			# 电线杆
			if k % 4 == 0:
				_queue_scene(pole, Transform3D(Basis(Vector3.UP, _rng.randf() * TAU), Vector3(side * 12.2, WALK_H, z - 2.0)))
			# 花箱/塑料椅/纸箱/油桶/垃圾袋
			if k % 3 == 1:
				_queue_scene(planter, Transform3D(Basis(Vector3.UP, _rng.randf() * TAU), Vector3(side * 9.3, WALK_H, z - 4.0)))
			if k % 5 == 2:
				_queue_scene(chair, Transform3D(Basis(Vector3.UP, _rng.randf() * TAU), Vector3(side * 8.5, WALK_H, z - 20.0)))
			if k % 4 == 1:
				_queue_scene(boxes, Transform3D(Basis(Vector3.UP, _rng.randf() * TAU), Vector3(side * 9.8, WALK_H, z + 26.0)))
			if k % 6 == 0:
				_queue_scene(barrels, Transform3D(Basis(Vector3.UP, _rng.randf() * TAU), Vector3(side * 10.4, WALK_H, z + 8.0)))
			if k % 3 == 2:
				_queue_scene(bag, Transform3D(Basis(Vector3.UP, _rng.randf() * TAU), Vector3(side * 8.2, WALK_H, z - 9.0)))
			# 路障
			if k % 7 == 4:
				_queue_scene(barrier, Transform3D(Basis(Vector3.UP, _rng.randf_range(-0.4, 0.4)), Vector3(side * 6.3, 0.0, z - 15.0)))
			# 轮胎/碎石堆
			if k % 5 == 0:
				_queue_scene(tyre, Transform3D(Basis(Vector3.UP, _rng.randf() * TAU), Vector3(side * 9.1, WALK_H, z + 2.0)))
			if k % 4 == 3:
				var rb := Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(0.5, 1.4))
				_queue_scene(rock, Transform3D(rb, Vector3(side * _rng.randf_range(11.0, 12.6), WALK_H, z - 6.0)))
			if k % 8 == 5:
				var bb2 := Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(0.7, 1.6))
				_queue_scene(boulder, Transform3D(bb2, Vector3(side * _rng.randf_range(11.5, 12.8), WALK_H, z + 15.0)))
			# 井盖
			if k % 6 == 2:
				_queue_scene(manhole, Transform3D(Basis(), Vector3(_rng.randf_range(-4.0, 4.0), 0.012, z - 10.0)))
		z -= 26.0
		k += 1
	# 垃圾袋/纸箱/轮胎随机靠墙堆
	for i in 26:
		var side := -1.0 if _rng.randf() < 0.5 else 1.0
		var zz := _rng.randf_range(-490.0, 50.0)
		var pick := _rng.randi() % 4
		var path: String = [bag, boxes, tyre, crate][pick]
		var bb := Basis(Vector3.UP, _rng.randf() * TAU)
		_queue_scene(path, Transform3D(bb, Vector3(side * _rng.randf_range(8.0, 9.8), WALK_H, zz)))

func _queue_scene(path: String, xf: Transform3D) -> void:
	if not _scene_poses.has(path):
		_scene_poses[path] = []
	(_scene_poses[path] as Array).append(xf)

func _flush_scenes() -> void:
	for path in _scene_poses:
		var ps := load(String(path)) as PackedScene
		if ps == null:
			continue
		var root := ps.instantiate()
		var parts: Array = []
		var nodes: Array = []
		if root is MeshInstance3D:
			nodes.append(root)
		nodes.append_array(root.find_children("*", "MeshInstance3D", true, false))
		for n in nodes:
			var mi := n as MeshInstance3D
			var xf := Transform3D.IDENTITY
			var p := n as Node3D
			while p != null and p != root:
				xf = p.transform * xf
				p = p.get_parent() as Node3D
			parts.append([mi.mesh, xf])
		root.free()
		var poses: Array = _scene_poses[path]
		_prop_count += poses.size()
		for part in parts:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = part[0]
			mm.instance_count = poses.size()
			for i in poses.size():
				mm.set_instance_transform(i, (poses[i] as Transform3D) * (part[1] as Transform3D))
			var mmi := MultiMeshInstance3D.new()
			mmi.multimesh = mm
			add_child(mmi)
			_prop_tris += ((part[0] as Mesh).get_faces().size() / 3) * poses.size()

# ---------- PBR 材质 ----------
func _pbr_mat(id: String, res: String, uv: Vector3) -> StandardMaterial3D:
	var base := ASSET + "textures/" + id + "/" + id + "_"
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load(base + "diff_" + res + ".jpg")
	mat.normal_enabled = true
	mat.normal_texture = load(base + "nor_gl_" + res + ".jpg")
	var arm: Texture2D = load(base + "arm_" + res + ".jpg")
	mat.ao_enabled = true
	mat.ao_texture = arm
	mat.ao_texture_channel = StandardMaterial3D.TEXTURE_CHANNEL_RED
	mat.roughness_texture = arm
	mat.roughness_texture_channel = StandardMaterial3D.TEXTURE_CHANNEL_GREEN
	mat.metallic = 0.0
	mat.uv1_scale = uv
	return mat
