extends Node3D
## 可交互搜刮点：废弃车辆 / 便利店 / 民宅。
## 玩家步行靠近后按 E 打开搜刮面板；物资内容由 main 按 world.json loot 表生成。

var kind := "wreck"
var label := "废弃车辆"
var items: Array = []   # [{kind: String, amount: int}]

func setup(kind_id: String, label_text: String, contents: Array) -> void:
	kind = kind_id
	label = label_text
	items = contents
	add_to_group("loot_point")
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
