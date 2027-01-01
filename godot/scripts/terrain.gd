extends MeshInstance3D
## 无限地形：rebuild(start_z) 从 start_z 向前（-Z）重建 SPAN 长度条带。
## 多 surface：大地 / 路肩 / 柏油路面 / 车道线 / 波形护栏 / 三层远景山脊。

const SPAN := 900.0
const GROUND_Y := -1.56
const ROAD_HALF := 7.0
const SEG_LEN := 2.5
const DASH_PERIOD := 7.0
const DASH_LEN := 3.0
const RAIL_OFFSET := 8.9
const RAIL_SEG := 4.0

var _main: Node3D
var _mats: Array[Material] = []

func _road_profile(z: float) -> Dictionary:
	if _main != null and _main.has_method("road_profile_at"):
		return _main.road_profile_at(z)
	return {"class": "highway", "half": ROAD_HALF, "urban": 0.0, "mountain": 0.0, "city": 0.0, "town": 0.0}
var _noise_albedo: NoiseTexture2D   # 细节噪声（三平面）：暗部到亮部的表面斑驳
var _noise_rough: NoiseTexture2D    # 粗糙度噪声：同一噪声源的不同重映射，干湿颗粒感分层
var _noise_normal: NoiseTexture2D   # 程序化法线：柏油/碎石/混凝土近景颗粒感
var _noise_macro: NoiseTexture2D    # 低频脏污遮罩：大块明暗变化，消除花纹重复
var _noise_detail: FastNoiseLite
const ROAD_DRY := Color(0.185, 0.20, 0.21)   # 参考图沥青：被夕阳打亮的中灰，不再是近黑
var _wet := 0.0
## 三层空气透视：中景山体/地面淡出色与地平线霾色，由 main 从 world.json atmosphere 注入
var _atmo_mid := Color(0.60, 0.72, 0.83)
var _atmo_mid_strength := 0.4

## 雨天湿路面：压低粗糙度、加一点金属感并压暗底色，配合 SSR 才有可见反光
func set_wetness(w: float) -> void:
	if _mats.is_empty() or absf(w - _wet) < 0.002:
		return
	_wet = clampf(w, 0.0, 1.0)
	var m := _mats[3] as StandardMaterial3D
	if m == null:
		return
	m.albedo_color = ROAD_DRY.lerp(ROAD_DRY.darkened(0.35), _wet)
	m.roughness = lerpf(0.95, 0.12, _wet)
	m.metallic = 0.05 * _wet
	# 卡通高光模式不产生环境反射：湿路面切到 GGX 才有天光反光
	m.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX if _wet > 0.3 else BaseMaterial3D.SPECULAR_TOON
var _col_shape: CollisionShape3D
var _build_active := false
var _pending_mesh: ArrayMesh
var _pending_start := 0.0
var _pending_surface := 0

# 碰撞高度图：x ∈ ±400m 步长 2.5，z 覆盖条带前后各留余量（与视觉地面同一高度函数）
const COL_HALF_X := 400.0
const COL_STEP := 2.5
const COL_BACK := 40.0    # 条带起点向后（+Z）覆盖
const COL_FWD := 900.0    # 向前（-Z）覆盖
const SURFACE_COUNT := 25

func _ready() -> void:
	# 静态碰撞体常驻，shape 随 rebuild 换新（真实地形高度，丧尸/车/人贴地）
	var col := StaticBody3D.new()
	col.add_to_group("terrain_collision")
	_col_shape = CollisionShape3D.new()
	col.add_child(_col_shape)
	add_child(col)

func rebuild(start_z: float, immediate := false) -> void:
	_main = get_parent()
	# 开局与里程跳转没有可保留的就近地形，必须同步完成；常规行驶仅视觉网格分帧执行
	if immediate or mesh == null:
		_build_active = false
		_pending_mesh = null
		mesh = _make_mesh(start_z)
		_rebuild_collision(start_z)
		return
	_pending_start = start_z
	_pending_mesh = ArrayMesh.new()
	_pending_surface = 0
	_ensure_materials()
	# 车辆不能在旧碰撞边界前等待分帧生成，碰撞必须在本次重建返回前就绪
	_rebuild_collision(start_z)
	_build_active = true

## 每帧只生成一个视觉 surface，旧网格保留到新地形完整就绪
func _process(_delta: float) -> void:
	if not _build_active:
		return
	var index := _pending_surface
	_pending_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _surface_arrays(index, _pending_start))
	_pending_mesh.surface_set_material(index, _mats[index])
	_pending_surface += 1
	if _pending_surface < SURFACE_COUNT:
		return
	mesh = _pending_mesh
	_pending_mesh = null
	_build_active = false

## 碰撞高度图：行缓存 gy/rx/zone，逐点取 ground_height_c，与视觉地面严格一致
func _rebuild_collision(start_z: float) -> void:
	var w := int(COL_HALF_X * 2.0 / COL_STEP) + 1
	var d := int((COL_BACK + COL_FWD) / COL_STEP) + 1
	var map := PackedFloat32Array()
	map.resize(w * d)
	var z0 := start_z + COL_BACK
	for zi in d:
		var z := z0 - (d - 1 - zi) * COL_STEP
		var gy: float = _main.ground_y(z)
		var rx: float = _main.road_x(z)
		var zone: String = _main.zone_at(z)
		var base := zi * w
		for xi in w:
			var x := -COL_HALF_X + xi * COL_STEP
			map[base + xi] = _main.ground_height_c(x, z, gy, rx, zone) - 0.02
	_apply_collision(map, w, d, z0)

func _apply_collision(map: PackedFloat32Array, w: int, d: int, z0: float) -> void:
	var hm := HeightMapShape3D.new()
	hm.map_width = w
	hm.map_depth = d
	hm.map_data = map
	_col_shape.shape = hm
	_col_shape.scale = Vector3(COL_STEP, 1.0, COL_STEP)
	_col_shape.position = Vector3(0.0, 0.0, z0 - (d - 1) * COL_STEP * 0.5)

func _make_mesh(start_z: float) -> ArrayMesh:
	_ensure_materials()
	var am := ArrayMesh.new()
	for i in SURFACE_COUNT:
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _surface_arrays(i, start_z))
		am.surface_set_material(i, _mats[i])
	return am

func _surface_arrays(index: int, start_z: float) -> Array:
	match index:
		0:
			# 与 HeightMapShape3D 共用同一世界坐标采样网格，避免弯曲道路两侧视觉/碰撞高度分叉
			var gxs := PackedFloat32Array([-600.0, -500.0, -450.0])
			for xi in range(-160, 161):
				gxs.append(float(xi) * COL_STEP)
			gxs.append_array(PackedFloat32Array([450.0, 500.0, 600.0]))
			return _band(start_z, 0.0, 0.0, -0.3, false, 1, gxs)
		1:
			return _band(start_z, -ROAD_HALF - 16.0, -ROAD_HALF, -0.05, false, 2, PackedFloat32Array(), 2)
		2:
			return _band(start_z, ROAD_HALF, ROAD_HALF + 16.0, -0.05, false, 2, PackedFloat32Array(), 3)
		3:
			# 柏油必须连续；横向细分只用于车辙与修补斑块顶点色；宽度随城/镇/山路段变化
			return _band(start_z, -ROAD_HALF, ROAD_HALF, 0.0, false, 8, PackedFloat32Array(), 1)
		4:
			return _band(start_z, -ROAD_HALF + 0.35, -ROAD_HALF + 0.65, 0.02, false, 1, PackedFloat32Array(), 4)
		5:
			return _band(start_z, ROAD_HALF - 0.65, ROAD_HALF - 0.35, 0.02, false, 1, PackedFloat32Array(), 5)
		6:
			return _band(start_z, -0.12, 0.12, 0.02, true)
		7:
			return _rail(start_z, -1.0)
		8:
			return _rail(start_z, 1.0)
		9:
			return _ridge(start_z, -150.0)
		10:
			return _ridge(start_z, 150.0)
		11:
			return _ridge(start_z, -380.0, 280.0, 0.6)
		12:
			return _ridge(start_z, 380.0, 280.0, 0.6)
		13:
			return _ridge(start_z, -620.0, 180.0, 0.85)
		14:
			return _ridge(start_z, 620.0, 180.0, 0.85)
		15:
			return _water(start_z, -1.0)
		16:
			return _water(start_z, 1.0)
		17:
			return _side_roads(start_z, false)
		18:
			return _side_roads(start_z, true)
		19:
			# 路面裂缝：细窄暗色条带，沿路随机分叉
			return _road_cracks(start_z)
		20:
			# 路面积水：贴近路面的反光椭圆片
			return _road_puddles(start_z)
		21:
			# 路面贴花层：油污、轮胎痕、沥青修补块、井盖，合并为单 surface 单 draw call
			return _road_decals(start_z)
		22:
			# 路侧结构细节：路缘石、排水沟、路面接缝、护栏螺栓、轮廓桩，合并单 surface
			return _road_structure(start_z)
		23, 24:
			# 多车道分隔虚线：只在公路/城区主干道保留；乡镇与山路是窄双车道，不画多余车道线
			return _band(start_z, -3.62 if index == 23 else 3.38, -3.38 if index == 23 else 3.62,
				0.02, true, 1, PackedFloat32Array(), 6, true)
		_:
			return _road_structure(start_z)

func _ensure_materials() -> void:
	if not _mats.is_empty():
		return
	var rail_mat := _detail_mat(Color(0.4, 0.45, 0.46), 0.8, 2.2)
	rail_mat.metallic = 0.15
	# 远山走大气透视：近山蓝绿灰、远山淡青蓝（越远越偏天色），告别绿色塑料薄片
	var ridge_mat := _mat(Color(0.42, 0.58, 0.58), 1.0)
	ridge_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var ridge_far_mat := _mat(Color(0.6, 0.72, 0.83), 1.0)
	ridge_far_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var ridge_horizon_mat := _mat(Color(0.70, 0.79, 0.88), 1.0)
	ridge_horizon_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	# 湖面/海面：片元卡通波光，双频正弦亮纹随时间漂移，近岸浅远水深，不扰动顶点避免碟形岸沿离缝
	var water_mat := ShaderMaterial.new()
	var wsh := Shader.new()
	wsh.code = """
shader_type spatial;
render_mode cull_disabled;
uniform vec3 shallow_col : source_color = vec3(0.26, 0.55, 0.62);
uniform vec3 deep_col : source_color = vec3(0.09, 0.27, 0.38);
varying vec3 wpos;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 w = wpos.xz;
	float r1 = sin(w.x * 0.35 + TIME * 1.3) + sin(w.y * 0.27 - TIME * 0.9);
	float r2 = sin((w.x + w.y) * 0.12 + TIME * 0.5);
	float glint = smoothstep(1.25, 1.95, r1 + r2 * 0.8);
	float depth = smoothstep(0.2, 0.85, COLOR.r);
	vec3 base = mix(shallow_col, deep_col, depth);
	ALBEDO = base + vec3(0.35, 0.42, 0.45) * glint;
	ROUGHNESS = 0.18;
	METALLIC = 0.25;
}
"""
	water_mat.shader = wsh
	var crack_mat := _mat(Color(1.0, 1.0, 1.0), 0.98)
	# 土路支路：顶点色当反照率，边缘顶点往草色偏，条带才不会是一块硬边棕板
	var dirt_mat := _mat(Color(0.29, 0.235, 0.155), 1.0)
	dirt_mat.vertex_color_use_as_albedo = true
	var decal_mat := _mat(Color(1.0, 1.0, 1.0), 0.72)
	decal_mat.vertex_color_use_as_albedo = true
	var structure_mat := _detail_mat(Color(1.0, 1.0, 1.0), 0.86, 1.6)
	var puddle_sh := Shader.new()
	puddle_sh.code = """
shader_type spatial;
render_mode cull_disabled, unshaded, depth_draw_never, blend_mix;
varying vec3 wpos;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec3 v = normalize(CAMERA_POSITION_WORLD - wpos);
	// 越接近平视越亮：低角度看水面主要反射天空，俯视则透出底下深色
	float fres = pow(1.0 - clamp(v.y, 0.0, 1.0), 2.2);
	float ripple = sin(wpos.x * 2.7 + TIME * 1.6) * sin(wpos.z * 3.3 - TIME * 1.2);
	vec3 sky = vec3(0.20, 0.32, 0.46);
	vec3 deep = vec3(0.03, 0.045, 0.06);
	vec3 col = mix(deep, sky, 0.10 + fres * 0.24 + ripple * 0.03);
	ALBEDO = col;
	ALPHA = 0.07 + fres * 0.08;
}
"""
	var puddle_mat := ShaderMaterial.new()
	puddle_mat.shader = puddle_sh
	_mats = [
		_grass_tex_mat(Color(0.118, 0.132, 0.072), "res://assets/textures/terrain/forest_ground_04", 0.45),
		_detail_mat(Color(0.163, 0.168, 0.098), 1.0, 0.55),
		_detail_mat(Color(0.163, 0.168, 0.098), 1.0, 0.55),
		_detail_mat(Color(0.175, 0.19, 0.20), 0.95, 0.45),
		_mat(Color(0.75, 0.78, 0.72), 0.9),
		_mat(Color(0.75, 0.78, 0.72), 0.9),
		_mat(Color(0.95, 0.72, 0.25), 0.9),
		rail_mat,
		rail_mat,
		ridge_mat,
		ridge_mat,
		ridge_far_mat,
		ridge_far_mat,
		ridge_horizon_mat,
		ridge_horizon_mat,
		water_mat,
		water_mat,
		_mat(Color(0.29, 0.235, 0.155), 1.0),
		_mat(Color(0.13, 0.125, 0.12), 0.98),
		crack_mat,
		puddle_mat,
		decal_mat,
		structure_mat,
		_mat(Color(0.78, 0.8, 0.76), 0.9),
		_mat(Color(0.78, 0.8, 0.76), 0.9),
	]
	dirt_mat.albedo_color = Color(0.20, 0.165, 0.12)
	_mats[17] = dirt_mat
	# 主路沥青：换成真实沥青贴图，色调用中性灰保亮度，不再是一块纯色板
	_mats[18] = _texture_mat(Color(0.86, 0.86, 0.88), 0.92, "res://assets/textures/terrain/asphalt_05", 0.30)

## 三层空气透视注入：中景山体 / 地平线山脊 / 地面淡出分三档独立调
func set_atmosphere(cfg: Dictionary) -> void:
	_ensure_materials()
	var mid: Array = cfg.get("mid", {}).get("color", [0.60, 0.72, 0.83])
	var horizon: Array = cfg.get("horizon", {}).get("color", [0.70, 0.79, 0.88])
	_atmo_mid = Color(float(mid[0]), float(mid[1]), float(mid[2]))
	_atmo_mid_strength = clampf(float(cfg.get("mid", {}).get("ground_strength", 0.4)), 0.0, 1.0)
	var mid_col := _atmo_mid
	var hz_col := Color(float(horizon[0]), float(horizon[1]), float(horizon[2]))
	for i in [9, 10]:
		(_mats[i] as StandardMaterial3D).albedo_color = mid_col.darkened(0.18)
	for i in [11, 12]:
		(_mats[i] as StandardMaterial3D).albedo_color = mid_col
	for i in [13, 14]:
		(_mats[i] as StandardMaterial3D).albedo_color = hz_col

## 生成一条沿路弯曲的条带（x0/x1 为相对路中心的横向范围，nx 为横向细分数）
## 顶点叠加确定性多频噪声色，做出柏油/泥地旧化斑驳，避免纯色塑料感
## xs 非空时改用给定 x 断点（大地带用），顶点叠加 side_elev 地势（山坡/海床）
func _band(start_z: float, x0: float, x1: float, y_off: float, dashed: bool, nx := 1,
		xs := PackedFloat32Array(), road_mode := 0, lane_only := false) -> Array:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var steps := int(SPAN / SEG_LEN)
	var use_xs := xs.size() >= 2
	var enx := xs.size() - 1 if use_xs else nx
	for i in steps:
		var za := start_z - i * SEG_LEN
		var zb := start_z - (i + 1) * SEG_LEN
		var mid_profile := _road_profile((za + zb) * 0.5)
		if lane_only and not (String(mid_profile.get("class", "highway")) in ["highway", "city"]):
			continue
		# 虚线相位使用世界坐标，流式重建后图案不跳动
		if dashed and fposmod(za, DASH_PERIOD) > DASH_LEN:
			continue
		var cxa: float = _main.road_x(za)
		var cxb: float = _main.road_x(zb)
		var gya: float = _main.ground_y(za)
		var gyb: float = _main.ground_y(zb)
		var ya: float = gya + y_off
		var yb: float = gyb + y_off
		var zone_a: String = _main.zone_at(za) if use_xs else ""
		var zone_b: String = _main.zone_at(zb) if use_xs else ""
		var pa := _road_profile(za)
		var pb := _road_profile(zb)
		var ha: float = float(pa.get("half", ROAD_HALF))
		var hb: float = float(pb.get("half", ROAD_HALF))
		var row_a: int = verts.size()
		for j in enx + 1:
			var t := float(j) / nx
			var xx: float = xs[j] if use_xs else _road_offset(x0, x1, t, road_mode, ha)
			var x: float = xx if use_xs else cxa + xx
			var height: float = _main.ground_height_c(x, za, gya, cxa, zone_a) - 0.02 if use_xs else ya
			var col := _mottle(x, za, zone_a, use_xs)
			if road_mode == 2 or road_mode == 3:
				col = col.lerp(Color(0.56, 0.49, 0.38), float(pa.get("mountain", 0.0)) * 0.58)
			verts.append(Vector3(x, height, za))
			normals.append(Vector3.UP)
			colors.append(col)
		for j in enx + 1:
			var t := float(j) / nx
			var xx: float = xs[j] if use_xs else _road_offset(x0, x1, t, road_mode, hb)
			var x: float = xx if use_xs else cxb + xx
			var height: float = _main.ground_height_c(x, zb, gyb, cxb, zone_b) - 0.02 if use_xs else yb
			var col := _mottle(x, zb, zone_b, use_xs)
			if road_mode == 2 or road_mode == 3:
				col = col.lerp(Color(0.56, 0.49, 0.38), float(pb.get("mountain", 0.0)) * 0.58)
			verts.append(Vector3(x, height, zb))
			normals.append(Vector3.UP)
			colors.append(col)
		for j in enx:
			var a := row_a + j
			var b := row_a + j + 1
			var c := row_a + (enx + 1) + j + 1
			var d := row_a + (enx + 1) + j
			indices.append(a); indices.append(c); indices.append(b)
			indices.append(a); indices.append(d); indices.append(c)
	if verts.is_empty():
		verts.append_array([Vector3(0, -500, 0), Vector3(1, -500, 0), Vector3(0, -500, 1)])
		normals.append_array([Vector3.UP, Vector3.UP, Vector3.UP])
		colors.append_array([Color.WHITE, Color.WHITE, Color.WHITE])
		indices.append_array([0, 1, 2])
	# 按实际三角形累加顶点法线，坡面光照不再沿用固定竖直法线
	normals.fill(Vector3.ZERO)
	for k in range(0, indices.size(), 3):
		var ia := indices[k]
		var ib := indices[k + 1]
		var ic := indices[k + 2]
		var n: Vector3 = (verts[ib] - verts[ia]).cross(verts[ic] - verts[ia])
		if n.y < 0.0:
			n = -n
		normals[ia] += n
		normals[ib] += n
		normals[ic] += n
	for i in normals.size():
		normals[i] = normals[i].normalized()
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normals
	arr[Mesh.ARRAY_COLOR] = colors
	arr[Mesh.ARRAY_INDEX] = indices
	return arr

## 动态道路横断面：mode 1=路面，2/3=左右路肩，4/5=左右边线，6=车道虚线（随路宽缩放）
func _road_offset(x0: float, x1: float, t: float, mode: int, half_w: float) -> float:
	match mode:
		1:
			return lerpf(-half_w, half_w, t)
		2:
			return lerpf(-half_w - 16.0, -half_w, t)
		3:
			return lerpf(half_w, half_w + 16.0, t)
		4:
			return lerpf(-half_w + 0.35, -half_w + 0.65, t)
		5:
			return lerpf(half_w - 0.65, half_w - 0.35, t)
		6:
			return lerpf(x0, x1, t) * (half_w / ROAD_HALF)
		_:
			return lerpf(x0, x1, t)

## 低对比多频色块：保留手绘式明暗变化，不让高频脏噪声盖过卡通色板
## 公路带内保留轻量轮迹与修补斑块，重建时同位置颜色不变
## 野外大地按景观段染不同草色、叠草地斑块，并随离路距离做近鲜远淡的地面大气透视
func _mottle(x: float, z: float, zone: String = "", is_ground := false) -> Color:
	var n := sin(x * 0.91 + z * 0.37) * 0.5 + sin(x * 2.3 - z * 1.7) * 0.3 + sin(z * 4.7 + x * 0.4) * 0.2
	var v: float = clampf(0.98 + n * 0.045, 0.9, 1.06)
	var dx: float = absf(x - _main.road_x(z))
	if is_ground and dx >= ROAD_HALF:
		var zmul: Color = {
			"plain": Color(1.0, 1.0, 0.9),
			"forest": Color(0.8, 0.94, 0.76),
			"hills": Color(0.95, 1.0, 0.86),
			"mountain": Color(0.86, 0.9, 0.82),
			"lake": Color(1.0, 1.02, 0.94),
			"coast": Color(1.02, 0.98, 0.88),
			"city": Color(0.94, 0.92, 0.86),
		}.get(zone, Color(1.0, 1.0, 0.92))
		# 大块低频明暗当坡面光影，叠一层中频斑块打破塑料平涂
		var big: float = sin(x * 0.045 + z * 0.02) * 0.6 + sin(x * 0.017 - z * 0.033) * 0.4
		var mid: float = sin(x * 0.13 + z * 0.09) * 0.5 + sin(x * 0.05 - z * 0.11) * 0.5
		var c := Color(v, v, v) * zmul * (1.0 + big * 0.2 + mid * 0.07)
		var far: float = smoothstep(60.0, 240.0, dx)
		return c.lerp(_atmo_mid, far * _atmo_mid_strength)
	var dry: float = sin(x * 0.05 + z * 0.031) * 0.5 + sin(x * 0.013 - z * 0.017) * 0.5
	if dx < ROAD_HALF:
		var wear: float = smoothstep(1.1, 1.7, dx) * (1.0 - smoothstep(2.6, 3.2, dx))
		v *= 1.0 - wear * 0.12
		if sin(z * 0.023 + 1.7) * sin(z * 0.11) > 0.72:
			v *= 0.94
	return Color(v * (1.0 + dry * 0.035), v, v * (1.0 - dry * 0.045))

## 路边河湖：沿 z 的确定性包络让水面一段段出现/消失，宽度平滑收缩到零
## 按景观段增强：海岸段右侧常在大海、湖泊段两侧大湖，宽度随段权重渐变
func _water(start_z: float, side: float) -> Array:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var steps := int(SPAN / SEG_LEN)
	var nx := 6
	var rows: Array[PackedInt32Array] = []
	for i in steps + 1:
		var zz: float = start_z - i * SEG_LEN
		var cx: float = _main.road_x(zz)
		var gy: float = _main.ground_y(zz)
		# 沿 z 周期出现的河湖段，左右岸错相；0~1 包络控制水面半宽
		var phase := zz * 0.0062 + (2.1 if side > 0.0 else 0.0)
		var env: float = clampf(sin(phase) * 2.2 - 0.55, 0.0, 1.0)
		var center := side * 150.0
		var half := 30.0 * env
		var sink := 0.22 * env
		var zw: float = _main.zone_weight(zz)
		match _main.zone_at(zz):
			"coast":
				if side > 0.0:
					# 海面收窄贴岸（10~170m）：车载视角下清晰可见，否则 150m 外被透视压成细线融进远山
					center = 90.0
					half = maxf(half, 80.0 * zw)
					sink = maxf(sink, 1.5 * zw)
			"lake":
				center = side * 95.0
				half = maxf(half, 55.0 * zw)
				sink = maxf(sink, 0.8 * zw)
		var row: int = verts.size()
		var row_idx := PackedInt32Array()
		for j in nx + 1:
			var t := float(j) / nx
			# 岸边与地面齐平、中心下沉的碟形；half→0 时整条与地面齐平即隐形
			var xx: float = center + lerpf(-half, half, t)
			var sag := sin(t * PI) * sink
			var y := gy - sag
			verts.append(Vector3(cx + xx, y, zz))
			normals.append(Vector3.UP)
			# 顶点色 r 编码归一化水深（碟心最深），供水面 shader 近岸浅/远水深混色
			colors.append(Color(clampf(sag / 1.5, 0.0, 1.0), 1, 1))
			row_idx.append(row + j)
		rows.append(row_idx)
	for i in steps:
		var a: PackedInt32Array = rows[i]
		var b: PackedInt32Array = rows[i + 1]
		for j in nx:
			indices.append(a[j]); indices.append(b[j + 1]); indices.append(a[j + 1])
			indices.append(a[j]); indices.append(b[j]); indices.append(b[j + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normals
	arr[Mesh.ARRAY_COLOR] = colors
	arr[Mesh.ARRAY_INDEX] = indices
	return arr

## 岔路条带：cross=false 土路支路（斜出主路、末端收窄），cross=true 沥青十字路口
## 窗口内无对应岔路时塞地底退化三角形（add_surface 不允许空数组）
func _side_roads(start_z: float, cross: bool) -> Array:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for j in _main.junctions_in(start_z, start_z - SPAN):
		if (int(j["kind"]) == 1) != cross:
			continue
		if cross:
			_cross_road(verts, normals, colors, indices, j)
		else:
			_branch_road(verts, normals, colors, indices, j)
	if verts.is_empty():
		verts.append_array([Vector3(0, -500, 0), Vector3(1, -500, 0), Vector3(0, -500, 1)])
		normals.append_array([Vector3.UP, Vector3.UP, Vector3.UP])
		colors.append_array([Color.WHITE, Color.WHITE, Color.WHITE])
		indices.append_array([0, 1, 2])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normals
	arr[Mesh.ARRAY_COLOR] = colors
	arr[Mesh.ARRAY_INDEX] = indices
	return arr

## 土路支路：普通岔路末端收窄；探索支线经过 POI 后以平滑弯道回接下一处主路
func _branch_road(verts: PackedVector3Array, normals: PackedVector3Array,
		colors: PackedColorArray, indices: PackedInt32Array, j: Dictionary) -> void:
	var zj: float = j["z"]
	var side: float = j["side"]
	var dir := Vector3(side * sin(j["ang"]), 0, -cos(j["ang"])).normalized()
	var org := Vector3(_main.road_x(zj) + side * (ROAD_HALF - 0.8), 0, zj)
	var seg := 3.0
	var steps := int(j["len"] / seg)
	var is_loop := bool(j.get("loop", false))
	var points: Array[Vector3] = []
	for i in steps + 1:
		points.append(org + dir * (i * seg))
	if is_loop:
		# 三次贝塞尔：出发方向沿支路，回接方向顺主路，避免 POI 后出现锐角掉头
		var p0: Vector3 = points[-1]
		var p1 := p0 + dir * 18.0
		var rejoin_z: float = j["rejoin_z"]
		var p3 := Vector3(_main.road_x(rejoin_z) + side * (ROAD_HALF - 0.8), 0, rejoin_z)
		var p2 := p3 + Vector3(0, 0, 22.0)
		var return_steps := maxi(12, int((p0.distance_to(p1) + p1.distance_to(p2) + p2.distance_to(p3)) / seg))
		for i in range(1, return_steps + 1):
			var t := float(i) / return_steps
			var u := 1.0 - t
			points.append(p0 * (u * u * u) + p1 * (3.0 * u * u * t) + p2 * (3.0 * u * t * t) + p3 * (t * t * t))
	for i in points.size():
		var p: Vector3 = points[i]
		var tangent: Vector3
		if i == 0:
			tangent = points[1] - p
		elif i == points.size() - 1:
			tangent = p - points[i - 1]
		else:
			tangent = points[i + 1] - points[i - 1]
		tangent.y = 0.0
		tangent = tangent.normalized()
		var perp := Vector3(-tangent.z, 0, tangent.x)
		var t := float(i) / steps
		var half := 2.6
		if not is_loop and t >= 0.85:
			half *= maxf(0.15, (1.0 - t) / 0.15)
		var y: float = _main.ground_height(p.x, p.z) + 0.015
		var gy: float = _main.ground_height(p.x, p.z) + 0.004
		var mott := _mottle(p.x, p.z)
		# 羽化边的顶点色按草/土反射率比 (0.17,0.23,0.1)/(0.29,0.235,0.155) 偏绿，
		# 配合 dirt_mat 的 vertex_color_use_as_albedo，让条带边缘淡到草色而不是一刀切
		var edge := Color(0.62, 1.0, 0.66) * mott
		# 每行 4 点：中间两条是土路本体，最外两条是羽化边，压低 1cm 埋进草地
		var row: int = verts.size()
		for k in 4:
			var off: float = [-1.5, -1.0, 1.0, 1.5][k] * half
			var inner := k == 1 or k == 2
			verts.append(Vector3(p.x + perp.x * off, y if inner else gy, p.z + perp.z * off))
			normals.append(Vector3.UP)
			colors.append(mott if inner else edge)
		if i > 0:
			var prev := row - 4
			for k in 3:
				indices.append_array([prev + k, row + k, row + k + 1, prev + k, row + k + 1, prev + k + 1])

## 沥青十字路口：垂直主路横穿 ±80m，略抬高避免与主路 z-fight
func _cross_road(verts: PackedVector3Array, normals: PackedVector3Array,
		colors: PackedColorArray, indices: PackedInt32Array, j: Dictionary) -> void:
	var zj: float = j["z"]
	var cx: float = _main.road_x(zj)
	var half_w := 4.2
	var step := 4.0
	var steps := int(160.0 / step)
	for i in steps + 1:
		var x := cx - 80.0 + i * step
		var y: float = _main.ground_y(zj) + 0.012
		var row: int = verts.size()
		verts.append(Vector3(x, y, zj - half_w))
		verts.append(Vector3(x, y, zj + half_w))
		normals.append_array([Vector3.UP, Vector3.UP])
		colors.append_array([_mottle(x, zj), _mottle(x, zj)])
		if i > 0:
			var a := row - 2
			indices.append_array([a, a + 2, a + 3, a, a + 3, a + 1])

## 公路波形护栏：每 RAIL_SEG 一段横梁（矩形截面挤出）+ 段首立柱，沿路随弯平移
func _rail(start_z: float, side: float) -> Array:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	var steps := int(SPAN / RAIL_SEG)
	for i in steps:
		var za := start_z - i * RAIL_SEG
		var zb := za - RAIL_SEG
		var zmid := (za + zb) * 0.5
		var prof := _road_profile(zmid)
		var rail_offset: float = float(prof.get("half", ROAD_HALF)) + 1.9
		# 城区/乡镇街道不设公路波形护栏；每 15 段留损毁缺口，岔口与回接口也断开
		var urban_rail_gap := float(prof.get("urban", 0.0)) >= 0.55
		var broken: bool = urban_rail_gap \
			or fmod(float(i) + (1.0 if side > 0.0 else 7.0), 15.0) == 0.0 \
			or _main.junction_gap(zmid, side)
		var xa: float = _main.road_x(za) + side * rail_offset
		var xb: float = _main.road_x(zb) + side * rail_offset
		if not broken:
			_extrude_box(verts, normals, indices,
				Vector3(xa, _main.ground_y(za) + 0.72, za),
				Vector3(xb, _main.ground_y(zb) + 0.72, zb), 0.24, 0.3)
			# 立柱 0.12 宽 × 0.85 高，立于段首
			_extrude_box(verts, normals, indices,
				Vector3(xa, _main.ground_y(za) + 0.425, za + 0.15),
				Vector3(xa, _main.ground_y(za) + 0.425, za - 0.15), 0.12, 0.85)
	if verts.is_empty():
		verts.append_array([Vector3(0, -500, 0), Vector3(1, -500, 0), Vector3(0, -500, 1)])
		normals.append_array([Vector3.UP, Vector3.UP, Vector3.UP])
		indices.append_array([0, 1, 2])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normals
	arr[Mesh.ARRAY_INDEX] = indices
	return arr

## 矩形截面沿 a→b（主要沿 Z）挤出盒子，宽为 X、高为 Y；6 面各自独立顶点+正确法线
func _extrude_box(verts: PackedVector3Array, normals: PackedVector3Array,
		indices: PackedInt32Array, a: Vector3, b: Vector3, half_x: float, height: float) -> void:
	var hy := height * 0.5
	# 局部角点：0-3 为 a 端（逆时针，朝 -Z 看），4-7 为 b 端
	var ca := [
		Vector3(-half_x, -hy, 0.0), Vector3(half_x, -hy, 0.0),
		Vector3(half_x, hy, 0.0), Vector3(-half_x, hy, 0.0),
	]
	var p: Array[Vector3] = []
	for c in ca:
		p.append(a + c)
	for c in ca:
		p.append(b + c)
	# 每面：4 角点索引（从面外看顺时针）+ 面法线
	var faces := [
		[[0, 1, 2, 3], Vector3.BACK],
		[[4, 7, 6, 5], Vector3.FORWARD],
		[[1, 2, 6, 5], Vector3.RIGHT],
		[[0, 4, 7, 3], Vector3.LEFT],
		[[2, 3, 7, 6], Vector3.UP],
		[[0, 1, 5, 4], Vector3.DOWN],
	]
	for f in faces:
		var base := verts.size()
		for idx in f[0]:
			verts.append(p[idx])
			normals.append(f[1])
		indices.append_array(PackedInt32Array([base, base + 1, base + 2, base, base + 2, base + 3]))

## 山脊竖起伏带：内端埋入地平线、外端为起伏峰顶，宽度与峰高按层传入，双面材质配雾做纵深
## 三排顶点（坡脚/坡肩/峰顶）形成有坡度的山体剖面，顶点色压暗基部，避免单排平面像立起来的贴纸
func _ridge(start_z: float, side_x: float, width: float = 200.0, h_scale: float = 1.0) -> Array:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var steps := int(SPAN / SEG_LEN)
	var dir := signf(side_x)
	var x0 := side_x
	var x1 := side_x + dir * width
	var xm := lerpf(x0, x1, 0.42)
	for i in steps + 1:
		var zz: float = start_z - i * SEG_LEN
		var cx: float = _main.road_x(zz)
		var gy: float = _main.ground_y(zz)
		# 固定区域决定峰高与轮廓相位；三层共用数据但距离和层高压低不同，形成连续地平线
		var ridge: Vector2 = _main.ridge_params(zz)
		var phase: float = ridge.y + side_x * 0.01
		var h: float = maxf((9.0 + sin(zz * 0.0041 + phase) * 6.0
			+ sin(zz * 0.0013 + phase * 0.7 + 3.0) * 9.5 + sin(zz * 0.011 + phase) * 2.0) * h_scale * ridge.x, 8.0)
		var y0 := gy - 3.0
		var y1 := gy + h * 0.35
		var y2 := gy + h
		# 法线按坡度取：山体受光有明暗过渡，而不是一整片纯色平面
		var s1 := (y1 - y0) / maxf(absf(xm - x0), 0.01)
		var s2 := (y2 - y1) / maxf(absf(x1 - xm), 0.01)
		var shade := 0.92 + _dh(zz, 11) * 0.08
		verts.append(Vector3(cx + x0, y0, zz)); normals.append(Vector3(-dir * s1, 1.0, 0.0).normalized()); colors.append(Color(0.80, 0.80, 0.80) * shade)
		verts.append(Vector3(cx + xm, y1, zz)); normals.append(Vector3(-dir * (s1 + s2) * 0.5, 1.0, 0.0).normalized()); colors.append(Color(0.91, 0.91, 0.91) * shade)
		verts.append(Vector3(cx + x1, y2, zz)); normals.append(Vector3(-dir * s2, 1.0, 0.0).normalized()); colors.append(Color(1.0, 1.0, 1.0) * shade)
	for i in steps:
		var r := i * 3
		var n := r + 3
		indices.append_array(PackedInt32Array([r, n, n + 1, r, n + 1, r + 1]))
		indices.append_array(PackedInt32Array([r + 1, n + 1, n + 2, r + 1, n + 2, r + 2]))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normals
	arr[Mesh.ARRAY_COLOR] = colors
	arr[Mesh.ARRAY_INDEX] = indices
	return arr

## 确定性哈希：同一世界位置每次重建得到相同裂缝/积水
func _dh(z: float, salt: int) -> float:
	return fposmod(sin(z * 0.371 + float(salt) * 17.17) * 43758.5453, 1.0)

## 路面裂缝：沿路随机出现、缓慢延伸的暗色细带，偶尔分叉
func _road_cracks(start_z: float) -> Array:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var dark := Color(0.055, 0.06, 0.07)
	var step := 9.0
	for i in int(SPAN / step):
		var z0 := start_z - float(i) * step - 4.5
		var h := _dh(z0, 1)
		if h > 0.42:
			continue
		var x0: float = _main.road_x(z0) + (_dh(z0, 2) - 0.5) * 11.0
		var p := Vector2(x0, z0)
		var ang := (_dh(z0, 3) - 0.5) * 1.3
		var segs := 3 + int(_dh(z0, 4) * 3.0)
		for k in segs:
			var sl := 1.0 + _dh(p.y + float(k), 5) * 1.8
			var dir := Vector2(sin(ang + (_dh(p.y, 6) - 0.5) * 0.5), cos(ang))
			var p2 := p + dir * sl
			var half := Vector2(-dir.y, dir.x).normalized() * (0.025 + _dh(p.y, 7) * 0.03)
			var y1: float = _main.ground_height(p.x, p.y) + 0.014
			var y2: float = _main.ground_height(p2.x, p2.y) + 0.014
			var base := verts.size()
			verts.append(Vector3(p.x - half.x, y1, p.y - half.y))
			verts.append(Vector3(p.x + half.x, y1, p.y + half.y))
			verts.append(Vector3(p2.x + half.x, y2, p2.y + half.y))
			verts.append(Vector3(p2.x - half.x, y2, p2.y - half.y))
			for _n in 4:
				normals.append(Vector3.UP)
				colors.append(dark)
			indices.append_array(PackedInt32Array([base, base + 1, base + 2, base, base + 2, base + 3]))
			p = p2
	if verts.is_empty():
		verts.append_array([Vector3(0, -500, 0), Vector3(1, -500, 0), Vector3(0, -500, 1)])
		normals.append_array([Vector3.UP, Vector3.UP, Vector3.UP])
		colors.append_array([dark, dark, dark])
		indices.append_array([0, 1, 2])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normals
	arr[Mesh.ARRAY_COLOR] = colors
	arr[Mesh.ARRAY_INDEX] = indices
	return arr

## 路面积水：碟形椭圆片，靠 shader 做低角度天空反射与细微波纹
func _road_puddles(start_z: float) -> Array:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	var step := 16.0
	var ring := 12
	for i in int(SPAN / step):
		var z0 := start_z - float(i) * step - 8.0
		var h := _dh(z0, 9)
		if h > 0.38:
			continue
		var cx: float = _main.road_x(z0) + (_dh(z0, 10) - 0.5) * 9.5
		var rx := 0.55 + _dh(z0, 11) * 1.25
		var rz := 1.0 + _dh(z0, 12) * 2.4
		var y: float = _main.ground_y(z0) + 0.010
		var center := verts.size()
		verts.append(Vector3(cx, y, z0))
		normals.append(Vector3.UP)
		var row := verts.size()
		for k in ring:
			var a := TAU * float(k) / float(ring)
			var wobble := 0.82 + _dh(z0 + float(k) * 0.7, 13) * 0.3
			verts.append(Vector3(cx + cos(a) * rx * wobble, y, z0 + sin(a) * rz * wobble))
			normals.append(Vector3.UP)
		for k in ring:
			var a := row + k
			var b := row + (k + 1) % ring
			indices.append_array(PackedInt32Array([center, b, a]))
	if verts.is_empty():
		verts.append_array([Vector3(0, -500, 0), Vector3(1, -500, 0), Vector3(0, -500, 1)])
		normals.append_array([Vector3.UP, Vector3.UP, Vector3.UP])
		indices.append_array([0, 1, 2])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normals
	arr[Mesh.ARRAY_INDEX] = indices
	return arr

## 路面贴花层：轮胎磨痕、油污、沥青修补块、井盖。全部合并进一个 surface，重建后不跳动
func _road_decals(start_z: float) -> Array:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var step := 4.0
	# 四条车道磨痕：轮距固定、深浅随路段确定性起伏
	for i in int(SPAN / step):
		var za: float = start_z - float(i) * step
		var zb: float = za - step
		var rxa: float = _main.road_x(za)
		var rxb: float = _main.road_x(zb)
		var gya: float = _main.ground_y(za) + 0.02
		var gyb: float = _main.ground_y(zb) + 0.02
		var pa_w := _road_profile(za)
		var pb_w := _road_profile(zb)
		var track_scale := clampf(
			((float(pa_w.get("half", ROAD_HALF)) + float(pb_w.get("half", ROAD_HALF))) * 0.5) / ROAD_HALF,
			0.72, 1.18)
		var wear_seed := _dh(za * 0.37, 41)
		if wear_seed < 0.12:
			continue
		var tone := 0.075 + wear_seed * 0.035
		var col := Color(tone, tone * 1.12, tone * 1.28)
		for off in [-4.9, -1.6, 1.6, 4.9]:
			var track_off: float = float(off) * track_scale
			_append_quad(verts, normals, colors, indices,
				Vector3(rxa + track_off, gya, za), Vector3(rxb + track_off, gyb, zb), 0.19, col)
	# 油污 / 修补块 / 井盖 / 山路剥落：按道路等级改变路面“病害”构成，不做任何限速
	var cell := 18.0
	for i in int(SPAN / cell):
		var z0: float = start_z - (float(i) + 0.37) * cell
		var h := _dh(z0, 42)
		var rx: float = _main.road_x(z0)
		var gy: float = _main.ground_y(z0)
		var prof := _road_profile(z0)
		var road_half := float(prof.get("half", ROAD_HALF))
		var urban_w: float = maxf(float(prof.get("city", 0.0)), float(prof.get("town", 0.0)))
		var mountain_w: float = float(prof.get("mountain", 0.0))
		var lateral_span := maxf(1.0, road_half - 1.15) * 2.0
		if mountain_w >= 0.45:
			if h < 0.56:
				# 山路表层剥落/碎石带：低饱和灰褐不规则斑块，集中在轮迹和路缘
				var edge_bias := -1.0 if _dh(z0, 43) < 0.5 else 1.0
				var off := edge_bias * (0.35 + _dh(z0, 44) * maxf(0.8, road_half - 1.7))
				var y := gy + 0.026
				var gravel := Color(0.145 + _dh(z0, 48) * 0.035, 0.140 + _dh(z0, 48) * 0.03, 0.125 + _dh(z0, 48) * 0.025)
				_append_blob(verts, normals, colors, indices, Vector3(rx + off, y, z0),
					0.55 + _dh(z0, 45) * 1.15, 0.9 + _dh(z0, 46) * 2.4, 10, gravel)
			elif h < 0.74:
				# 坑槽/冷补块：比普通公路补丁更碎、更窄
				var off := (_dh(z0, 46) - 0.5) * lateral_span
				var l := 1.2 + _dh(z0, 47) * 2.6
				var y := gy + 0.014
				_append_quad(verts, normals, colors, indices,
					Vector3(rx + off, y, z0), Vector3(rx + off, y, z0 - l), 0.48 + _dh(z0, 49) * 0.42,
					Color(0.052, 0.055, 0.058))
			continue
		if urban_w >= 0.45:
			if h < 0.22:
				# 城镇油污更集中在路口/车道中央，但密度低于公路补丁
				var off := (_dh(z0, 43) - 0.5) * lateral_span
				var y := gy + 0.03
				_append_blob(verts, normals, colors, indices, Vector3(rx + off, y, z0),
					0.42 + _dh(z0, 44) * 1.0, 0.75 + _dh(z0, 45) * 1.7, 11, Color(0.045, 0.05, 0.058))
			elif h < 0.72:
				# 城区/乡镇反复开挖后的大方量冷补块
				var off := (_dh(z0, 46) - 0.5) * lateral_span
				var l := 2.6 + _dh(z0, 47) * 4.6
				var tone := 0.108 if _dh(z0, 48) > 0.5 else 0.083
				var y := gy + 0.012
				_append_quad(verts, normals, colors, indices,
					Vector3(rx + off, y, z0), Vector3(rx + off, y, z0 - l), 1.05 + _dh(z0, 49) * 0.62,
					Color(tone * 0.90, tone, tone * 1.15))
			elif h < 0.90:
				# 井盖：城镇道路密度明显更高
				var off := (_dh(z0, 50) - 0.5) * lateral_span
				var y := gy + 0.028
				_append_blob(verts, normals, colors, indices, Vector3(rx + off, y, z0), 0.38, 0.38, 12, Color(0.075, 0.078, 0.082))
				_append_blob(verts, normals, colors, indices, Vector3(rx + off, y + 0.004, z0), 0.30, 0.30, 12, Color(0.115, 0.118, 0.12))
			continue
		if h < 0.5:
			# 油污：深色不规则斑块，靠路肩或车道中央
			var off := (_dh(z0, 43) - 0.5) * lateral_span
			var y := gy + 0.03
			_append_blob(verts, normals, colors, indices, Vector3(rx + off, y, z0),
				0.45 + _dh(z0, 44) * 1.3, 0.8 + _dh(z0, 45) * 2.1, 11, Color(0.045, 0.05, 0.058))
		elif h < 0.72:
			# 沥青修补块：比原路面略深的冷灰补丁，避免暖光下发黄像土块
			var off := (_dh(z0, 46) - 0.5) * lateral_span
			var l := 2.2 + _dh(z0, 47) * 4.0
			var tone := 0.100 if _dh(z0, 48) > 0.5 else 0.078
			var y := gy + 0.012
			_append_quad(verts, normals, colors, indices,
				Vector3(rx + off, y, z0), Vector3(rx + off, y, z0 - l), 0.85 + _dh(z0, 49) * 0.5,
				Color(tone * 0.90, tone, tone * 1.16))
		elif h < 0.82:
			# 井盖：深色圆盘 + 外圈微亮边
			var off := (_dh(z0, 50) - 0.5) * lateral_span
			var y := gy + 0.028
			_append_blob(verts, normals, colors, indices, Vector3(rx + off, y, z0), 0.38, 0.38, 12, Color(0.075, 0.078, 0.082))
			_append_blob(verts, normals, colors, indices, Vector3(rx + off, y + 0.004, z0), 0.30, 0.30, 12, Color(0.115, 0.118, 0.12))
	if verts.is_empty():
		verts.append_array([Vector3(0, -500, 0), Vector3(1, -500, 0), Vector3(0, -500, 1)])
		normals.append_array([Vector3.UP, Vector3.UP, Vector3.UP])
		colors.append_array([Color.WHITE, Color.WHITE, Color.WHITE])
		indices.append_array([0, 1, 2])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normals
	arr[Mesh.ARRAY_COLOR] = colors
	arr[Mesh.ARRAY_INDEX] = indices
	return arr

## 路侧结构层：路缘石、排水沟、路面伸缩缝、护栏螺栓、轮廓桩。合并单 surface 单 draw call
func _road_structure(start_z: float) -> Array:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var steps := int(SPAN / SEG_LEN)
	var curb_col := Color(0.5, 0.49, 0.45)
	var gutter_col := Color(0.065, 0.07, 0.075)
	var sidewalk_col := Color(0.43, 0.42, 0.39)
	for i in steps:
		var za: float = start_z - float(i) * SEG_LEN
		var zb: float = za - SEG_LEN
		var rxa: float = _main.road_x(za)
		var rxb: float = _main.road_x(zb)
		var gya: float = _main.ground_y(za)
		var gyb: float = _main.ground_y(zb)
		var pa := _road_profile(za)
		var pb := _road_profile(zb)
		var ha: float = float(pa.get("half", ROAD_HALF))
		var hb: float = float(pb.get("half", ROAD_HALF))
		var urban_w: float = (float(pa.get("urban", 0.0)) + float(pb.get("urban", 0.0))) * 0.5
		var mountain_w: float = (float(pa.get("mountain", 0.0)) + float(pb.get("mountain", 0.0))) * 0.5
		var hmid := (ha + hb) * 0.5
		var cz := (za + zb) * 0.5
		var cz_len := absf(za - zb)
		for side: float in [-1.0, 1.0]:
			if mountain_w < 0.55:
				# 排水沟：路沿内侧一条潮湿暗带
				_append_quad(verts, normals, colors, indices,
					Vector3(rxa + side * (ha - 0.62), gya + 0.022, za),
					Vector3(rxb + side * (hb - 0.62), gyb + 0.022, zb), 0.16, gutter_col)
				# 路缘石：沿路连续的浅色石条，把柏油和路肩分开
				var cx: float = rxa + side * (ha + 0.17)
				var cx2: float = rxb + side * (hb + 0.17)
				_append_cuboid(verts, normals, colors, indices,
					Vector3((cx + cx2) * 0.5, (gya + gyb) * 0.5 + 0.055, cz),
					Vector3(0.32, 0.22, cz_len), curb_col.lerp(sidewalk_col, urban_w * 0.35))
			if urban_w > 0.12:
				# 城镇/城区临街人行道：高出路面的连续混凝土条，宽度随城镇权重过渡
				var walk_w := 3.0 * urban_w
				var wx: float = (rxa + rxb) * 0.5 + side * (hmid + 0.34 + walk_w * 0.5)
				_append_cuboid(verts, normals, colors, indices,
					Vector3(wx, (gya + gyb) * 0.5 + 0.06, cz),
					Vector3(walk_w, 0.18, cz_len + 0.05), sidewalk_col)
	# 伸缩缝：每 6m 一道细暗线，和两侧路缘石形成路面尺度参考
	for i in int(SPAN / 6.0):
		var zj: float = start_z - float(i) * 6.0 - 3.0
		var rx: float = _main.road_x(zj)
		var y: float = _main.ground_y(zj) + 0.026
		var hj: float = float(_road_profile(zj).get("half", ROAD_HALF))
		_append_quad(verts, normals, colors, indices,
			Vector3(rx - hj + 0.1, y, zj), Vector3(rx + hj - 0.1, y, zj), 0.035,
			Color(0.05, 0.055, 0.06))
	# 护栏螺栓：立柱位置两侧各两枚，正对路面；城镇街道无波形护栏
	for i in int(SPAN / RAIL_SEG):
		var z: float = start_z - float(i) * RAIL_SEG
		var gy: float = _main.ground_y(z)
		var rail_profile := _road_profile(z)
		if float(rail_profile.get("urban", 0.0)) >= 0.55:
			continue
		var rail_half: float = float(rail_profile.get("half", ROAD_HALF)) + 1.9
		for side in [-1.0, 1.0]:
			var broken: bool = fmod(float(i) + (1.0 if side > 0.0 else 7.0), 15.0) == 0.0 \
				or _main.junction_gap(z, side)
			if broken:
				continue
			var bx: float = _main.road_x(z) + side * (rail_half - 0.135)
			for by in [0.57, 0.73]:
				_append_billboard(verts, normals, colors, indices,
					Vector3(bx, gy + by, z), Vector3(-side, 0, 0), 0.035, 0.035, Color(0.66, 0.68, 0.68))
	# 轮廓桩：每 24m 一根白柱黑基座；城区由路灯和人行道承担边界，不再插公路桩
	for i in int(SPAN / 24.0):
		var z2: float = start_z - float(i) * 24.0 - 12.0
		var gy2: float = _main.ground_y(z2)
		var post_profile := _road_profile(z2)
		if float(post_profile.get("urban", 0.0)) >= 0.55:
			continue
		var post_half: float = float(post_profile.get("half", ROAD_HALF))
		for side in [-1.0, 1.0]:
			var px: float = _main.road_x(z2) + side * (post_half + 0.55)
			_append_cuboid(verts, normals, colors, indices,
				Vector3(px, gy2 + 0.42, z2), Vector3(0.09, 0.84, 0.09), Color(0.68, 0.68, 0.63))
			_append_cuboid(verts, normals, colors, indices,
				Vector3(px, gy2 + 0.11, z2), Vector3(0.15, 0.22, 0.15), Color(0.12, 0.12, 0.12))
	if verts.is_empty():
		verts.append_array([Vector3(0, -500, 0), Vector3(1, -500, 0), Vector3(0, -500, 1)])
		normals.append_array([Vector3.UP, Vector3.UP, Vector3.UP])
		colors.append_array([Color.WHITE, Color.WHITE, Color.WHITE])
		indices.append_array([0, 1, 2])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normals
	arr[Mesh.ARRAY_COLOR] = colors
	arr[Mesh.ARRAY_INDEX] = indices
	return arr

## 沿 a→b 的水平四边形带（half_w 为横向半宽），用于磨痕/沟槽/接缝
func _append_quad(verts: PackedVector3Array, normals: PackedVector3Array, colors: PackedColorArray,
		indices: PackedInt32Array, pa: Vector3, pb: Vector3, half_w: float, col: Color) -> void:
	var d := pb - pa
	d.y = 0.0
	if d.length() < 0.001:
		return
	var s := Vector3(-d.z, 0, d.x).normalized() * half_w
	var base := verts.size()
	verts.append(pa - s); verts.append(pa + s); verts.append(pb + s); verts.append(pb - s)
	for k in 4:
		normals.append(Vector3.UP)
		colors.append(col)
	indices.append_array(PackedInt32Array([base, base + 1, base + 2, base, base + 2, base + 3]))

## 圆盘状贴花（油污/井盖）
func _append_blob(verts: PackedVector3Array, normals: PackedVector3Array, colors: PackedColorArray,
		indices: PackedInt32Array, center: Vector3, rx: float, rz: float, ring: int, col: Color) -> void:
	var ci := verts.size()
	verts.append(center)
	normals.append(Vector3.UP)
	colors.append(col)
	var row := verts.size()
	for k in ring:
		var a := TAU * float(k) / float(ring)
		var wobble := 0.84 + _dh(center.z + float(k) * 0.73, 51) * 0.28
		verts.append(center + Vector3(cos(a) * rx * wobble, 0, sin(a) * rz * wobble))
		normals.append(Vector3.UP)
		colors.append(col)
	for k in ring:
		var a2 := row + k
		var b2 := row + (k + 1) % ring
		indices.append_array(PackedInt32Array([ci, b2, a2]))

## 轴对齐立方体（路缘石/轮廓桩/螺栓座）
func _append_cuboid(verts: PackedVector3Array, normals: PackedVector3Array, colors: PackedColorArray,
		indices: PackedInt32Array, center: Vector3, size: Vector3, col: Color) -> void:
	var h := size * 0.5
	var p: Array[Vector3] = []
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				p.append(center + Vector3(sx * h.x, sy * h.y, sz * h.z))
	# 顶点序：0(-,-,-) 1(-,-,+) 2(-,+,-) 3(-,+,+) 4(+,-,-) 5(+,-,+) 6(+,+,-) 7(+,+,+)
	var faces := [
		[[0, 1, 3, 2], Vector3.LEFT],
		[[4, 6, 7, 5], Vector3.RIGHT],
		[[0, 4, 5, 1], Vector3.DOWN],
		[[2, 3, 7, 6], Vector3.UP],
		[[0, 2, 6, 4], Vector3.FORWARD],
		[[1, 5, 7, 3], Vector3.BACK],
	]
	for f in faces:
		var base := verts.size()
		for idx in f[0]:
			verts.append(p[idx])
			normals.append(f[1])
			colors.append(col)
		indices.append_array(PackedInt32Array([base, base + 1, base + 2, base, base + 2, base + 3]))

## 面向法线的方形贴片（护栏螺栓等小件）
func _append_billboard(verts: PackedVector3Array, normals: PackedVector3Array, colors: PackedColorArray,
		indices: PackedInt32Array, center: Vector3, normal: Vector3, hw: float, hh: float, col: Color) -> void:
	var n := normal.normalized()
	var right := Vector3.UP.cross(n).normalized()
	var up := Vector3.UP
	var base := verts.size()
	verts.append(center - right * hw + up * hh)
	verts.append(center - right * hw - up * hh)
	verts.append(center + right * hw - up * hh)
	verts.append(center + right * hw + up * hh)
	for k in 4:
		normals.append(n)
		colors.append(col)
	indices.append_array(PackedInt32Array([base, base + 1, base + 2, base, base + 2, base + 3]))

## 程序化细节噪声：一张 albedo 斑驳 + 一张粗糙度重映射，共用同一 FBM 源
func _ensure_noise() -> void:
	if _noise_detail != null:
		return
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 0.028
	n.fractal_type = FastNoiseLite.FRACTAL_FBM
	n.fractal_octaves = 5
	n.fractal_lacunarity = 2.07
	n.fractal_gain = 0.58
	_noise_detail = n
	var ga := Gradient.new()
	ga.set_color(0, Color(0.72, 0.72, 0.72))
	ga.set_color(1, Color(1.0, 1.0, 1.0))
	ga.add_point(0.55, Color(0.90, 0.90, 0.90))
	_noise_albedo = NoiseTexture2D.new()
	_noise_albedo.width = 256
	_noise_albedo.height = 256
	_noise_albedo.seamless = true
	_noise_albedo.seamless_blend_skirt = 0.12
	_noise_albedo.generate_mipmaps = true
	_noise_albedo.noise = n
	_noise_albedo.color_ramp = ga
	var gr := Gradient.new()
	gr.set_color(0, Color(0.42, 0.42, 0.42))
	gr.set_color(1, Color(1.0, 1.0, 1.0))
	gr.add_point(0.5, Color(0.74, 0.74, 0.74))
	_noise_rough = NoiseTexture2D.new()
	_noise_rough.width = 256
	_noise_rough.height = 256
	_noise_rough.seamless = true
	_noise_rough.seamless_blend_skirt = 0.12
	_noise_rough.generate_mipmaps = true
	_noise_rough.noise = n
	_noise_rough.color_ramp = gr
	# 更细的颗粒法线：近景柏油/碎石/混凝土不再是平涂色块
	var nn := FastNoiseLite.new()
	nn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	nn.frequency = 0.06
	nn.fractal_type = FastNoiseLite.FRACTAL_FBM
	nn.fractal_octaves = 4
	nn.fractal_lacunarity = 2.1
	nn.fractal_gain = 0.55
	_noise_normal = NoiseTexture2D.new()
	_noise_normal.width = 256
	_noise_normal.height = 256
	_noise_normal.seamless = true
	_noise_normal.seamless_blend_skirt = 0.12
	_noise_normal.generate_mipmaps = true
	_noise_normal.as_normal_map = true
	_noise_normal.noise = nn
	# 低频脏污：大尺度暗块/磨损，和细噪声叠加后不再有等距平铺感
	var nm := FastNoiseLite.new()
	nm.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	nm.frequency = 0.006
	nm.fractal_type = FastNoiseLite.FRACTAL_FBM
	nm.fractal_octaves = 3
	nm.fractal_gain = 0.6
	_noise_macro = NoiseTexture2D.new()
	_noise_macro.width = 128
	_noise_macro.height = 128
	_noise_macro.seamless = true
	_noise_macro.seamless_blend_skirt = 0.16
	_noise_macro.generate_mipmaps = true
	_noise_macro.noise = nm
	var gm := Gradient.new()
	gm.set_color(0, Color(0.64, 0.62, 0.58))
	gm.set_color(1, Color(1.0, 1.0, 1.0))
	gm.add_point(0.55, Color(0.85, 0.84, 0.81))
	_noise_macro.color_ramp = gm

## 带程序化噪声 + 三平面映射的材质：无需 UV，曲面/盒体都能均匀铺细节
func _detail_mat(col: Color, rough: float, scale: float) -> StandardMaterial3D:
	_ensure_noise()
	var m := _mat(col, rough)
	m.albedo_texture = _noise_albedo
	m.roughness_texture = _noise_rough
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(scale, scale, scale)
	# 颗粒法线 + 低频脏污遮罩：近景有凹凸与旧化，远看仍保持卡通色块
	m.normal_enabled = true
	m.normal_texture = _noise_normal
	m.normal_scale = 0.85
	m.detail_enabled = true
	m.detail_albedo = _noise_macro
	m.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
	m.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2
	m.uv2_triplanar = true
	m.uv2_scale = Vector3(0.045, 0.045, 0.045)
	m.rim_enabled = true
	m.rim = 0.1
	m.rim_tint = 0.4
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m

## PBR 贴图版地表材质：贴图自己当反照率（世界三平面，按米铺），顶点色只做色调权重，
## 专给"颜色均匀、面积巨大"的路面/铺装用；草地那类靠顶点色分生境的表面继续走 _detail_mat
func _texture_mat(col: Color, rough: float, tex_base: String, tile: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_TOON
	var d := load(tex_base + "_diffuse.jpg") as Texture2D
	if d == null:
		return _detail_mat(col, rough, tile)
	m.albedo_texture = d
	var n := load(tex_base + "_nor_gl.jpg") as Texture2D
	if n != null:
		m.normal_enabled = true
		m.normal_texture = n
		m.normal_scale = 0.9
	var r := load(tex_base + "_rough.jpg") as Texture2D
	if r != null:
		m.roughness_texture = r
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * tile
	m.uv1_triplanar_sharpness = 3.0
	# 低频脏污遮罩压住贴图的中尺度重复
	_ensure_noise()
	m.detail_enabled = true
	m.detail_albedo = _noise_macro
	m.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
	m.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2
	m.uv2_triplanar = true
	m.uv2_scale = Vector3(0.03, 0.03, 0.03)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m

## 草地：顶点色继续负责生境配色，真实草地贴图只做明暗粒度（归一化后当亮度乘子），
## 这样既不会把分区染色压死，也不会让 10 米级的大草甸是一块平涂
func _grass_tex_mat(col: Color, tex_base: String, tile: float) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode diffuse_toon, specular_toon;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float tile = 0.45;
uniform float lift = 0.55;
uniform float gain = 1.35;
varying vec3 wpos;
varying vec3 wnrm;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 n = abs(wnrm);
	n = n / max(n.x + n.y + n.z, 0.001);
	vec3 p = wpos * tile;
	vec3 a = texture(tex, p.zy).rgb * n.x;
	vec3 b = texture(tex, p.xz).rgb * n.y;
	vec3 c = texture(tex, p.xy).rgb * n.z;
	vec3 t = a + b + c;
	float l = dot(t, vec3(0.3333));
	// 贴图当亮度乘子（均值≈1）；本层顶点不带颜色，基色由 tint 给，避免乘出白色草甸
	ALBEDO = tint.rgb * (lift + l * gain);
	ROUGHNESS = 1.0;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	var d := load(tex_base + "_diffuse.jpg") as Texture2D
	if d != null:
		m.set_shader_parameter("tex", d)
	m.set_shader_parameter("tint", col)
	m.set_shader_parameter("tile", tile)
	return m

func _mat(col: Color, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.vertex_color_use_as_albedo = true
	m.roughness = rough
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_TOON
	return m
