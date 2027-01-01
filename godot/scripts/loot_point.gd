extends Node3D
## 可交互搜刮点：废弃车辆 / 便利店 / 民宅。
## 玩家步行靠近后按 E 打开搜刮面板；物资内容由 main 按 world.json loot 表生成。
## 场景陈设按类型程序化布置：货架/冰柜、餐桌沙发、敞开的车厢与散落行李。

const FURN := {
	"bookshelf": preload("res://assets/furniture/bookshelf.glb"),
	"fridge": preload("res://assets/furniture/fridge.glb"),
	"couch": preload("res://assets/furniture/couch.glb"),
	"chair": preload("res://assets/furniture/chair.glb"),
	"round_table": preload("res://assets/furniture/round_table.glb"),
	"tv_cabinet": preload("res://assets/furniture/tv_cabinet.glb"),
	"single_bed": preload("res://assets/furniture/single_bed.glb"),
	"nightstand": preload("res://assets/furniture/nightstand.glb"),
	"bedside_lamp": preload("res://assets/furniture/bedside_lamp.glb"),
	"rug_rect": preload("res://assets/furniture/rug_rect.glb"),
}

var kind := "wreck"
var label := "废弃车辆"
var items: Array = []   # [{kind: String, amount: int, label: String}]
var _rng := RandomNumberGenerator.new()

func setup(kind_id: String, label_text: String, contents: Array) -> void:
	kind = kind_id
	label = label_text
	items = contents
	add_to_group("loot_point")
	_rng.seed = int(absf(global_position.x) * 1000.0 + absf(global_position.z) * 7.0 + float(kind.length()))
	# 醒目的琥珀色小箱 + 暖光：远处也能看出这里能搜
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.42, 0.42, 0.42)
	mesh.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.92, 0.58, 0.18)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.55, 0.15)
	mat.emission_energy_multiplier = 1.6
	mesh.material_override = mat
	mesh.position.y = 1.05
	add_child(mesh)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.62, 0.22)
	light.omni_range = 5.0
	light.light_energy = 0.85
	light.position.y = 1.15
	add_child(light)
	match kind:
		"store":
			_dress_store()
		"house":
			_dress_house()
		_:
			_dress_wreck()

# ---------- 场景陈设 ----------

## 便利店：两组货架 + 冰柜 + 收银台 + 散落商品
func _dress_store() -> void:
	var wood := Color(0.5, 0.4, 0.3)
	var steel := Color(0.55, 0.57, 0.56)
	# 两组端头货架 + 贯通长货架：给中段商品真正的搁板，避免货箱悬空
	_glb("bookshelf", Vector3(-1.9, 0.0, -1.3), 2.05, PI * 0.5)
	_glb("bookshelf", Vector3(1.9, 0.0, -1.3), 2.05, -PI * 0.5)
	var board := Color(0.36, 0.32, 0.27)
	for by in [0.38, 0.90, 1.42]:
		_box(Vector3(4.9, 0.06, 0.72), Vector3(0, by, -1.3), board)
	_box(Vector3(4.9, 2.0, 0.06), Vector3(0, 1.0, -1.66), board.darkened(0.22))
	_box(Vector3(0.06, 2.0, 0.72), Vector3(-2.45, 1.0, -1.3), board.darkened(0.12))
	_box(Vector3(0.06, 2.0, 0.72), Vector3(2.45, 1.0, -1.3), board.darkened(0.12))
	var colors: Array[Color] = [Color(0.82, 0.32, 0.24), Color(0.85, 0.68, 0.24), Color(0.32, 0.56, 0.72), Color(0.42, 0.62, 0.34), Color(0.78, 0.52, 0.28)]
	for row in 3:
		for i in 7:
			var px := -2.2 + float(i) * 0.62
			var pz := -1.3 + _rng.randf_range(-0.22, 0.22)
			var s := Vector3(_rng.randf_range(0.12, 0.22), _rng.randf_range(0.16, 0.26), _rng.randf_range(0.1, 0.18))
			_box(s, Vector3(px, 0.5 + float(row) * 0.52, pz), colors[_rng.randi() % colors.size()],
				Vector3(0, _rng.randf_range(-0.4, 0.4), 0))
	# 收银台与台上杂物
	_box(Vector3(2.6, 1.0, 0.72), Vector3(0, 0.5, 1.5), wood)
	_box(Vector3(2.7, 0.08, 0.82), Vector3(0, 1.04, 1.5), wood.lightened(0.12))
	_box(Vector3(0.38, 0.3, 0.32), Vector3(-0.7, 1.23, 1.5), Color(0.22, 0.24, 0.26))
	_cyl(0.045, 0.16, Vector3(0.55, 1.15, 1.42), Color(0.9, 0.88, 0.82))
	# 冰柜：门歪开着，里面透一点冷光
	_glb("fridge", Vector3(2.6, 0.0, 0.6), 1.95, -PI * 0.25)
	var cold := OmniLight3D.new()
	cold.light_color = Color(0.55, 0.78, 0.95)
	cold.light_energy = 0.6
	cold.omni_range = 2.6
	cold.position = Vector3(2.6, 1.1, 0.6)
	add_child(cold)
	# 倒塌的货架与散落商品
	_box(Vector3(1.6, 0.08, 0.5), Vector3(-1.2, 0.05, 1.8), steel, Vector3(0, 0.3, 0.06))
	for i in 5:
		_cyl(0.055, 0.16, Vector3(_rng.randf_range(-1.4, 1.4), 0.1, _rng.randf_range(1.7, 2.4)),
			colors[_rng.randi() % colors.size()], Vector3(PI * 0.5, 0, 0))

## 民宅：沙发/餐桌椅/电视柜/床铺/地毯/台灯，保留生活痕迹
func _dress_house() -> void:
	_glb_flat("rug_rect", Vector3(0.0, 0.02, 0.0), 1.15)
	_glb("couch", Vector3(-1.9, 0.0, 1.2), 1.0, PI * 0.5)
	_glb("round_table", Vector3(1.3, 0.0, 0.3), 0.78, 0.0)
	_glb("chair", Vector3(0.7, 0.0, 1.1), 1.0, -PI * 0.35)
	_glb("chair", Vector3(1.9, 0.0, -0.5), 1.0, PI * 0.8)
	_glb("tv_cabinet", Vector3(2.0, 0.0, 2.3), 0.75, PI)
	_glb("single_bed", Vector3(-2.4, 0.0, -1.8), 0.72, PI * 0.5)
	_glb("nightstand", Vector3(-1.1, 0.0, -2.1), 0.62, 0.0)
	_glb("bedside_lamp", Vector3(-1.1, 0.62, -2.1), 0.46, 0.0)
	_glb("bookshelf", Vector3(2.4, 0.0, -1.8), 1.9, -PI * 0.5)
	# 桌上碗盘与椅背衣物
	_cyl(0.13, 0.05, Vector3(1.25, 0.83, 0.28), Color(0.88, 0.86, 0.78))
	_cyl(0.1, 0.04, Vector3(1.55, 0.83, 0.42), Color(0.72, 0.68, 0.58))
	_box(Vector3(0.42, 0.06, 0.34), Vector3(0.7, 0.62, 1.1), Color(0.46, 0.34, 0.32), Vector3(0, 0.3, 0.1))
	# 墙边纸箱与相框
	_box(Vector3(0.5, 0.42, 0.4), Vector3(-2.9, 0.21, -0.4), Color(0.45, 0.35, 0.24), Vector3(0, 0.4, 0))
	var photo := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.26, 0.34)
	photo.mesh = q
	photo.position = Vector3(2.39, 1.15, -1.55)
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color(0.72, 0.64, 0.48)
	pm.cull_mode = BaseMaterial3D.CULL_DISABLED
	photo.material_override = pm
	add_child(photo)

## 废弃车辆：敞开的车尾箱 + 后座垫 + 散落行李/工具/水壶
func _dress_wreck() -> void:
	var paint := Color(0.42, 0.46, 0.5).darkened(_rng.randf_range(0.05, 0.22))
	var dark := Color(0.14, 0.14, 0.15)
	var rust := Color(0.36, 0.22, 0.13)
	# 车尾箱与掀起的盖板
	_box(Vector3(1.5, 0.52, 1.0), Vector3(0, 0.52, 0.2), paint)
	_box(Vector3(1.46, 0.08, 0.94), Vector3(0, 0.8, 0.2), paint.darkened(0.1))
	_box(Vector3(1.5, 0.06, 0.82), Vector3(0, 1.12, -0.36), paint.darkened(0.08), Vector3(0.5, 0, 0))
	# 后座垫与靠背
	_box(Vector3(1.35, 0.18, 0.55), Vector3(0, 0.78, 1.0), Color(0.26, 0.24, 0.22))
	_box(Vector3(1.35, 0.5, 0.14), Vector3(0, 1.08, 1.3), Color(0.24, 0.22, 0.2), Vector3(-0.18, 0, 0))
	# 备用轮胎、工具箱、行李箱、水壶、地图
	_wheel(Vector3(-0.85, 0.34, 0.5), 0.34)
	_box(Vector3(0.6, 0.32, 0.34), Vector3(0.7, 0.16, 0.95), Color(0.62, 0.16, 0.12), Vector3(0, 0.2, 0))
	_box(Vector3(0.72, 0.46, 0.5), Vector3(-0.7, 0.23, 1.25), Color(0.34, 0.3, 0.26), Vector3(0, -0.3, 0))
	_cyl(0.075, 0.24, Vector3(0.62, 0.12, 1.45), Color(0.68, 0.7, 0.66), Vector3(0, 0, PI * 0.5))
	_box(Vector3(0.5, 0.01, 0.38), Vector3(0.1, 0.02, 1.7), Color(0.78, 0.74, 0.6), Vector3(0, 0.5, 0))
	# 撕裂的车门内饰板
	_box(Vector3(0.08, 0.72, 0.9), Vector3(0.95, 0.36, 0.0), rust, Vector3(0.15, 0.1, 0.2))
	# 车底漏出的暗色油渍
	var stain := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(1.7, 1.1)
	stain.mesh = q
	# PlaneMesh 原生 XZ 水平，勿再 rotate_x(-90°)，否则油渍竖成小黑板
	stain.position = Vector3(0, 0.012, 1.6)
	stain.material_override = _mat(Color(0.08, 0.07, 0.06))
	add_child(stain)

# ---------- 构建小工具 ----------

func _glb(key: String, pos: Vector3, target_h: float, rot_y := 0.0) -> Node3D:
	var m: Node3D = FURN[key].instantiate()
	var aabb := _node_aabb(m)
	var s := target_h / maxf(aabb.size.y, 0.001)
	m.scale = Vector3.ONE * s
	m.position = pos + Vector3(0.0, -aabb.position.y * s, 0.0)
	m.rotation.y = rot_y
	add_child(m)
	return m

## 地毯等扁平件按固定倍率缩放，避免按高度缩放被拉爆
func _glb_flat(key: String, pos: Vector3, scale_f: float) -> Node3D:
	var m: Node3D = FURN[key].instantiate()
	m.scale = Vector3.ONE * scale_f
	m.position = pos
	add_child(m)
	return m

func _box(size: Vector3, pos: Vector3, col: Color, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = pos
	mi.rotation = rot
	mi.material_override = _mat(col)
	add_child(mi)
	return mi

func _cyl(radius: float, height: float, pos: Vector3, col: Color, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = height
	mi.mesh = cm
	mi.position = pos
	mi.rotation = rot
	mi.material_override = _mat(col)
	add_child(mi)
	return mi

func _wheel(pos: Vector3, radius: float) -> void:
	var mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = radius * 0.58
	tm.outer_radius = radius
	mi.mesh = tm
	mi.position = pos
	mi.rotation = Vector3(PI * 0.5, 0, 0)
	mi.material_override = _mat(Color(0.09, 0.09, 0.1))
	add_child(mi)

func _mat(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.92
	return m

func _node_aabb(n: Node) -> AABB:
	var out := AABB()
	var first := true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var box: AABB = (mi as MeshInstance3D).get_aabb()
		box = mi.transform * box
		if first:
			out = box
			first = false
		else:
			out = out.merge(box)
	return out
