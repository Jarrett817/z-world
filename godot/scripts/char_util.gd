class_name CharUtil
extends RefCounted
## 精细 VRM 角色实例化：按队友 id 选择 roles_glb 下的 GLB（自带 idle/sit 动画与多材质）。

const ROLE_SCENES := {
	"hero": "res://assets/roles_glb/hero.glb",
	"role1": "res://assets/roles_glb/role1.glb",
	"role2": "res://assets/roles_glb/role2.glb",
}
const AK_SCENE := preload("res://assets/guns/ak.glb")
const ERIN_HAIR_TINT := Color(0.26, 0.135, 0.070, 1.0)

## 卡通三阶明暗：纹理保底，NdotL 切三段色阶，暖色轮廓光只落在受光侧
const TOON_SHADER_CODE := """
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

uniform vec4 albedo_color : source_color = vec4(1.0);
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform bool has_texture = true;
uniform float band_low = 0.18;
uniform float band_high = 0.55;
uniform float band_shadow = 0.42;
uniform float band_mid = 0.74;
uniform vec4 rim_color : source_color = vec4(1.0, 0.72, 0.44, 1.0);
uniform float rim_strength = 0.5;

void fragment() {
	vec3 base = albedo_color.rgb;
	float alpha = albedo_color.a;
	if (has_texture) {
		vec4 tex = texture(albedo_tex, UV);
		base *= tex.rgb;
		alpha *= tex.a;
	}
	ALBEDO = base;
	ALPHA = alpha;
	ALPHA_SCISSOR_THRESHOLD = 0.45;
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
	SPECULAR = 0.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float band = ndl < band_low ? band_shadow : (ndl < band_high ? band_mid : 1.0);
	DIFFUSE_LIGHT += band * ATTENUATION * LIGHT_COLOR / PI;
	// 菲涅尔暖边走 SPECULAR_LIGHT，不被深色外套的 albedo 吃掉
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	float lit = smoothstep(-0.25, 0.15, ndl);
	SPECULAR_LIGHT += rim * lit * ATTENUATION * LIGHT_COLOR * rim_color.rgb * rim_strength;
}
"""

## 面部不透明贴图（脸/嘴/眼白）在无光照基础上加一点对比，睫毛与眼线不被环境光洗白
const FACE_SHADER_CODE := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;

uniform vec4 albedo_color : source_color = vec4(1.0);
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform bool has_texture = true;
uniform float contrast = 1.35;
uniform float saturation = 1.3;

void fragment() {
	vec3 c = albedo_color.rgb;
	float a = albedo_color.a;
	if (has_texture) {
		vec4 tex = texture(albedo_tex, UV);
		c *= tex.rgb;
		a *= tex.a;
	}
	c = clamp((c - 0.5) * contrast + 0.5, 0.0, 1.0);
	float l = dot(c, vec3(0.2126, 0.7152, 0.0722));
	c = clamp(mix(vec3(l), c, saturation), 0.0, 1.0);
	ALBEDO = c;
	ALPHA = a;
	ALPHA_SCISSOR_THRESHOLD = 0.45;
}
"""

## 虹膜/高光/眉/睫毛/眼线是透明叠加层：同样无光照 + 对比/饱和度，但保留混合
const FACE_BLEND_SHADER_CODE := """
shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

uniform vec4 albedo_color : source_color = vec4(1.0);
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform bool has_texture = true;
uniform float contrast = 1.35;
uniform float saturation = 1.3;

void fragment() {
	vec3 c = albedo_color.rgb;
	float a = albedo_color.a;
	if (has_texture) {
		vec4 tex = texture(albedo_tex, UV);
		c *= tex.rgb;
		a *= tex.a;
	}
	c = clamp((c - 0.5) * contrast + 0.5, 0.0, 1.0);
	float l = dot(c, vec3(0.2126, 0.7152, 0.0722));
	c = clamp(mix(vec3(l), c, saturation), 0.0, 1.0);
	ALBEDO = c;
	ALPHA = a;
}
"""

static var _scene_cache: Dictionary = {}
static var _toon_shader: Shader
static var _face_shader: Shader
static var _face_blend_shader: Shader
static var _prone_anim: Animation
static var _drive_anim: Animation

## 返回 {"node": 角色根 Node3D, "anim": AnimationPlayer}；anim_name 不存在时保持静息。
## expr 为 morph 常态表情参数（如 {"Fcl_ALL_Joy": 0.15}），自动挂 CharLively 活感组件；lively=false 跳过（战斗态自管动画）。
static func instantiate(cid: String, anim_name := "idle", expr: Dictionary = {}, lively := true) -> Dictionary:
	var packed: PackedScene = _get_scene(cid)
	var char: Node3D = packed.instantiate()
	_apply_identity_overrides(char, cid)
	var anim: AnimationPlayer = char.find_child("AnimationPlayer", true, false)
	# 核心骨架同源：队友直接复用 hero 的现成卧姿轨道，避免跨骨架重定向扭曲
	if anim != null and anim_name == "prone" and _role_key(cid) != "hero":
		if _prone_anim == null:
			var hero: Node3D = _get_scene("hero").instantiate()
			var hero_anim := hero.find_child("AnimationPlayer", true, false) as AnimationPlayer
			_prone_anim = hero_anim.get_animation("prone")
			hero.free()
		anim.get_animation_library("").add_animation("prone", _prone_anim)
	# 主角复用队友已按方向盘校准的 drive 动作，淘汰旧动作中过高、过宽的手位
	if anim != null and anim_name == "drive" and _role_key(cid) == "hero":
		if _drive_anim == null:
			var role: Node3D = _get_scene("role1").instantiate()
			var role_anim := role.find_child("AnimationPlayer", true, false) as AnimationPlayer
			_drive_anim = role_anim.get_animation("drive")
			role.free()
		anim.get_animation_library("").add_animation("drive", _drive_anim)
	if anim != null and anim_name != "" and anim.has_animation(anim_name):
		# idle/sit 必须循环，否则播完停在末帧，人物变成静止人偶
		anim.get_animation(anim_name).loop_mode = Animation.LOOP_LINEAR
		anim.play(anim_name)
	if lively:
		char.add_child(CharLively.new(expr, anim_name))
	return {"node": char, "anim": anim}

## 队员 id → 角色基底：写实 role1 / 洋装 role2 按人设分配，未知名回退 role1。
static func _get_scene(cid: String) -> PackedScene:
	var key := _role_key(cid)
	if not _scene_cache.has(key):
		var packed: PackedScene = load(ROLE_SCENES[key])
		# GLB 材质缺 metallicFactor（glTF 默认 1.0），皮肤变全金属反射环境泛灰蓝；实例化一次修正共享材质
		var probe := packed.instantiate()
		_fix_materials(probe)
		probe.free()
		_scene_cache[key] = packed
	return _scene_cache[key]

static func _fix_materials(root: Node) -> void:
	if root is MeshInstance3D:
		var mi := root as MeshInstance3D
		# Face 网格只做无光照平面着色：眼睛/睫毛/嘴保持贴图原色，五官不被明暗糊掉
		var is_face := mi.name.to_lower().contains("face")
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i)
			if not (m is StandardMaterial3D):
				continue
			var sm := m as StandardMaterial3D
			sm.metallic = 0.0
			if is_face:
				# 不透明层走 alpha 剪裁，透明叠加层保留混合；两者都无光照并加强五官对比
				var blend := sm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED \
					and sm.transparency != BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				var face_mat := ShaderMaterial.new()
				face_mat.shader = _get_face_blend_shader() if blend else _get_face_shader()
				face_mat.set_shader_parameter("albedo_color", sm.albedo_color)
				face_mat.set_shader_parameter("albedo_tex", sm.albedo_texture)
				face_mat.set_shader_parameter("has_texture", sm.albedo_texture != null)
				mi.mesh.surface_set_material(i, face_mat)
				continue
			# 身体/衣服/头发：纹理 + 三段色阶 + 暖轮廓光，再用反向外壳补描边
			var toon := ShaderMaterial.new()
			toon.shader = _get_toon_shader()
			toon.set_shader_parameter("albedo_color", sm.albedo_color)
			toon.set_shader_parameter("albedo_tex", sm.albedo_texture)
			toon.set_shader_parameter("has_texture", sm.albedo_texture != null)
			var is_hair := mi.name.to_upper().contains("HAIR") or sm.resource_name.to_upper().contains("HAIR")
			toon.set_shader_parameter("rim_strength", 0.7 if is_hair else 0.45)
			toon.next_pass = _make_outline(sm)
			mi.mesh.surface_set_material(i, toon)
	for c in root.get_children():
		_fix_materials(c)

static func _get_toon_shader() -> Shader:
	if _toon_shader == null:
		_toon_shader = Shader.new()
		_toon_shader.code = TOON_SHADER_CODE
	return _toon_shader

static func _get_face_shader() -> Shader:
	if _face_shader == null:
		_face_shader = Shader.new()
		_face_shader.code = FACE_SHADER_CODE
	return _face_shader

static func _get_face_blend_shader() -> Shader:
	if _face_blend_shader == null:
		_face_blend_shader = Shader.new()
		_face_blend_shader.code = FACE_BLEND_SHADER_CODE
	return _face_blend_shader

## 反向外壳描边：沿法线外扩 + 只画背面，深色无光照；保留原贴图 alpha 剪裁避免发片变实心
static func _make_outline(sm: StandardMaterial3D) -> StandardMaterial3D:
	var om := StandardMaterial3D.new()
	om.albedo_color = Color(0.07, 0.045, 0.055)
	om.albedo_texture = sm.albedo_texture
	om.texture_filter = sm.texture_filter
	om.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	om.alpha_scissor_threshold = 0.45
	om.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	om.cull_mode = BaseMaterial3D.CULL_FRONT
	om.grow = true
	om.grow_amount = 0.006
	om.disable_receive_shadows = true
	return om

## 命名角色的低成本辨识度修正：不新增模型包，只在同一骨骼上改专属发色。
static func _apply_identity_overrides(root: Node3D, cid: String) -> void:
	if cid != "erin":
		return
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null or not mi.name.to_upper().contains("HAIR"):
			continue
		# 复制 mesh/material，避免改到 hero 共享资源后污染主角和其他复用者。
		mi.mesh = mi.mesh.duplicate()
		for i in mi.mesh.get_surface_count():
			var mat := mi.mesh.surface_get_material(i)
			if mat is ShaderMaterial:
				var hair_mat := (mat as ShaderMaterial).duplicate() as ShaderMaterial
				hair_mat.set_shader_parameter("albedo_color", ERIN_HAIR_TINT)
				mi.mesh.surface_set_material(i, hair_mat)

static func _role_key(cid: String) -> String:
	if ROLE_SCENES.has(cid):
		return cid
	# Erin 是前线医疗兵：复用最贴近末日战术装的 hero 基底，再把发色压成棕发；
	# 其余 role1 给医生/司机/教练，role2 给记者/外贸跟单（优雅都市人设）。
	var roles := {"erin": "hero", "lin_wan": "role1", "shen_man": "role1", "tang_tang": "role1", "ye_lan": "role2", "ivory": "role2"}
	if roles.has(cid):
		return roles[cid]
	# 泛型幸存者 gen<序号>：两基底按序号奇偶轮换，车厢里外观有区分
	if cid.begins_with("gen"):
		return "role2" if int(cid.trim_prefix("gen")) % 2 == 1 else "role1"
	return "role1"

## 队友步枪：AKM GLB（guns.json ak 同源 0.066 缩放；GLB 枪口朝 -Z，绕 Y 转 180° 对齐枪手 +Z 瞄准向；grip 对齐原程序化枪握把位）
static func build_gun() -> Node3D:
	var g := Node3D.new()
	var wm: Node3D = AK_SCENE.instantiate()
	wm.scale = Vector3.ONE * 0.066
	wm.rotation_degrees = Vector3(0, 180, 0)
	wm.position = Vector3(0, -0.041, 0.166)
	g.add_child(wm)
	return g
