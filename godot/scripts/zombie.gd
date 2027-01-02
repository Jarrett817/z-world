extends RigidBody3D
## 丧尸 AI：各处踱步游荡（WANDER/IDLE），听到声音才进入狂暴冲锋（CHASE）。
## 声源：引擎声随车速扩大感知半径（main 每物理帧推送），枪声全向大半径（on_hear_gunshot）。
## 目标：玩家下车后优先追玩家，否则追房车；贴身啃咬；被撞飞物理接管；高速碾压播放 Death。

const WALK := &"Walk"
const ATTACK := &"Attack"
const DEATH := &"Death"
const BITE_RANGE := 4.4
const RV_BITE_RANGE := 1.25
const BITE_INTERVAL := 0.8
const WANDER_SPEED := 0.9
const CHASE_SPEED_BASE := 5.2
const FAR_AI_DISTANCE := 45.0
const FAR_AI_INTERVAL := 0.1
const SHADOW_DISTANCE := 30.0
const ANIM_DISTANCE := 70.0
const RENDER_DISTANCE := 100.0
const RVO_DISTANCE := 26.0        # 仅近身丧尸参与 RVO 局部避让，远处游荡丧尸关闭以降尸群开销
const GROUND_SNAP_TOL := 0.35     # 活体离地超过该高度则拉回地形面（修浮空）
const FLASH_TIME := 0.14          # 受击红闪时长
const DEATH_PROP_HIDE_PHASE := 0.58 # 刚性前襟配件等到倒地中段再隐藏，避免死亡开始时凭空消失
const HP_BAR_HEIGHT := 2.35       # 头顶血条离地高度
const ROOF_SAFE_DY := 2.2         # 玩家高出丧尸该米数时处于车顶/够不到的位置，免疫啃咬
const PLAYER_SUNROOF := 1         # player.Mode.SUNROOF 枚举值（避免跨脚本类型依赖）
const BLOATER_FUSE_RANGE := 5.8   # 臃肿爆尸靠近目标该距离后停下引信
const BLOATER_FUSE_TIME := 1.35   # 引信时长，给玩家拉开距离的窗口
const BLOATER_RADIUS := 5.6       # 爆炸伤害半径
const BLOATER_DMG := 22.0         # 对丧尸/玩家的爆炸伤害
# 尸潮首领专属招式：蓄力 → 撞车（车身直接掉耐久）→ 撞完自己硬直
const CHIEF_RAM_RANGE := 10.0     # 进入该距离开始蓄力撞车
const CHIEF_RAM_CHARGE := 1.0     # 蓄力时长：给玩家把车开走/倒车的窗口
const CHIEF_RAM_DASH := 1.2       # 冲刺时长
const CHIEF_RAM_SPEED := 11.5     # 冲刺速度（普通冲刺 5.2 的两倍多）
const CHIEF_RAM_HIT := 2.7        # 距车壳该距离内算撞上
const CHIEF_RAM_CD := 9.0         # 撞完到下一次蓄力的冷却
const CHIEF_ROAR_HP := 0.5        # 血量掉到该比例时吼一次召小怪

# 尸群换皮：Quaternius 模型自带的是鲜绿尸皮，直接乘灰褐色调只会变成橄榄绿。
# 这一版把贴图饱和度压掉、亮度保留，再乘骑染色，落地美术基准里的"低饱和灰褐皮肉"。
const SKIN_SHADER := """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);        // 皮肉染色
uniform vec4 cloth_tint : source_color = vec4(0.42, 0.44, 0.46, 1.0); // 旧衣染色（乘在灰白衣料上）
uniform float desat : hint_range(0.0, 1.0) = 0.9;
uniform float skin_gain : hint_range(0.5, 1.8) = 1.18;  // 源尸皮偏暗绿，压饱和后再提亮，和深色衣料拉开
uniform float skin_rough : hint_range(0.0, 1.0) = 0.92;
uniform float hit_flash : hint_range(0.0, 1.0) = 0.0;   // 受击红闪强度（zombie.gd 按 FLASH_TIME 衰减写入）

void fragment() {
	vec4 c = texture(albedo_tex, UV);
	float lum = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	float mx = max(c.r, max(c.g, c.b));
	float mn = min(c.r, min(c.g, c.b));
	float chroma = mx - mn;
	// 衣料掩码：源贴图里的旧衬衫/灰布是低饱和、中高亮的灰；绿皮、粉脸、红血渍、
	// 黄牙都有明确色彩倾向或更暗，被阈值挡在外面。软过渡避免 UV 接缝处硬边。
	float cloth_mask = smoothstep(0.17, 0.07, chroma) * smoothstep(0.33, 0.52, lum);
	vec3 skin_col = mix(c.rgb, vec3(lum), desat) * tint.rgb * skin_gain;
	// 衣料只压一部分饱和以保留布纹明暗，再染成该只丧尸的衣服色
	vec3 cloth_col = mix(c.rgb, vec3(lum), 0.35) * cloth_tint.rgb;
	vec3 col = mix(skin_col, cloth_col, cloth_mask * 0.88);
	// 受击红闪：在最终衣/皮混色之后整体压向血红，并给一点自发光，避免被暗部吃掉
	col = mix(col, vec3(1.0, 0.16, 0.12), hit_flash * 0.82);
	ALBEDO = col;
	EMISSION = vec3(1.0, 0.07, 0.03) * hit_flash * 0.55;
	ROUGHNESS = skin_rough;
	SPECULAR = 0.18;
}
"""
static var _skin_shader: Shader = null
static var _white_tex: ImageTexture = null

# 低成本剪影配件（安全帽/头带/兜帽/鼓腹/首领护具）使用独立纯色 shader，
# 但保留同一个 hit_flash uniform，受击时不会出现配件不红闪的割裂感。
const PROP_SHADER := """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 albedo : source_color = vec4(0.3, 0.28, 0.24, 1.0);
uniform float rough : hint_range(0.2, 1.0) = 0.88;
uniform float hit_flash : hint_range(0.0, 1.0) = 0.0;
uniform float fuse_glow : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec3 col = mix(albedo.rgb, vec3(1.0, 0.16, 0.12), hit_flash * 0.82);
	ALBEDO = col;
	EMISSION = vec3(1.0, 0.07, 0.03) * hit_flash * 0.55
		+ vec3(0.95, 0.12, 0.025) * fuse_glow * 0.55;
	ROUGHNESS = rough;
	SPECULAR = 0.16;
}
"""
static var _prop_shader: Shader = null
static var _fuse_ring_mesh: ArrayMesh = null
static var _last_bloater_warn_msec := 0

enum St { WANDER, IDLE, CHASE }
enum Kind { SHAMBLER, RUNNER, BRUTE, SCREAMER, BLOATER, CHIEF }

var kind := Kind.SHAMBLER
var kind_name := ""   # main 遭遇组合指定的类型名；空则由 main 按里程权重抽取
var _fuse_t := 0.0
var _fuse_started := false
var _next_fuse_tick := 0.0
var _ram_cd := 6.0        # 首领：距下次撞车蓄力
var _ram_charge := 0.0    # 首领：蓄力剩余时间（>0 时原地不动、面向车）
var _ram_dash := 0.0      # 首领：冲刺剩余时间
var _ram_dir := Vector3.FORWARD
var _roar_done := false   # 首领：半血吼叫只吼一次
var bite_mul := 1.0
var wander_speed := WANDER_SPEED
var vision_radius := 40.0   # 视觉感知半径（白天远、夜间近，由 main 按昼夜下发）
var vision_cos := 0.17      # 前向视野半角的余弦阈值（140° 视野 ≈ cos70°）

var main_node: Node3D
var rv: Node3D
var hunt_target: Node3D   # 锁定猎杀目标（如逃命的幸存者）；null 时按玩家→房车优先级
var speed := 2.0
var state: int = St.WANDER
var state_t := 0.0
var wander_target := Vector3.ZERO
var flung_t := 0.0
var stagger_t := 0.0  # 中弹硬直：短暂定身，读得出命中感
var lunge_t := 0.0    # 冲锋节奏：扑击-踉跄交替，避免匀速直线滑行过来的"扫地机器人"观感
var hp := 2.0         # 身体血量；爆头伤害 ×2，身体按枪械 dmg 扣血
var max_hp := 2.0     # 血量上限（血条比例用，setup 时与 hp 同步）
var bite_t := 0.0
var dead := false
var death_t := 0.0
var should_free := false
var growl_t := 0.0
var anim: AnimationPlayer
var _agent: NavigationAgent3D
var _ai_accum := 0.0
var _meshes: Array[MeshInstance3D] = []
var _death_hide_props: Array[MeshInstance3D] = []
var _death_props_hidden := false
var _bloater_belly: MeshInstance3D
var _bloater_belly_mat: ShaderMaterial
var _bloater_belly_base_scale := Vector3.ONE
var _fuse_ring: MeshInstance3D
var _fuse_ring_mat: StandardMaterial3D
var _shadows_on := true
var _flash_t := 0.0                       # 受击红闪剩余时间
var _flash_mats: Array[ShaderMaterial] = []  # 本只僵尸各表面的尸皮 shader 实例（写 hit_flash 用）
var _hp_bar: Sprite3D                     # 头顶世界空间血条（仅受损后出现）
var _hp_bar_bg: Sprite3D
var _hp_bar_w := 0.9
var _bar_h := HP_BAR_HEIGHT   # 血条离地高度（首领更高更宽，看得见还剩几枪）
var _bar_fixed := Color(0, 0, 0, 0)   # 非零则血条固定此色（首领血红），否则按比例绿→黄→红

func setup(main: Node3D) -> void:
	main_node = main
	rv = main.rv
	speed = CHASE_SPEED_BASE + randf_range(-0.8, 1.4) * (1.0 + clampf(main.dist_km * 0.05, 0.0, 0.5))
	hp = 2.0 + clampf(main.dist_km / 150.0, 0.0, 2.0)  # 后期更耐打：150km 后 3、300km 后 4
	var vis: Vector2 = main_node.zombie_vision()
	vision_radius = vis.x
	vision_cos = vis.y
	# 五种行为变体：蹒跚者（默认）/ 疾行者（快而脆）/ 巨尸（慢而肉、咬得更狠）
	# 尖叫者（瘦小高频、发现目标时尖啸拉群） / 臃肿爆尸（缓慢逼近，近身自爆）
	if kind_name == "":
		kind_name = String(main_node.roll_zombie_kind())
	kind = _kind_from_name(kind_name)
	match kind:
		Kind.RUNNER:
			speed = 8.0 + randf_range(-0.5, 1.0) * (1.0 + clampf(main.dist_km * 0.02, 0.0, 0.3))
			hp = maxf(1.0, hp * 0.6)
			wander_speed = WANDER_SPEED * 1.8
		Kind.BRUTE:
			speed = 3.5 + randf_range(-0.4, 0.6)
			hp *= 2.3
			bite_mul = 1.6
			wander_speed = WANDER_SPEED * 0.65
		Kind.SCREAMER:
			speed = 6.4 + randf_range(-0.3, 0.8)
			hp = maxf(1.0, hp * 0.8)
			bite_mul = 0.85
			wander_speed = WANDER_SPEED * 1.45
		Kind.BLOATER:
			speed = 2.6 + randf_range(-0.2, 0.4)
			hp *= 3.4
			bite_mul = 0.0
			wander_speed = WANDER_SPEED * 0.55
		Kind.CHIEF:
			# 尸潮首领：整场遭遇里唯一的大个子，扛得住车顶步枪，也够得着爬车的人
			speed = 3.3 + randf_range(-0.2, 0.3)
			hp *= 6.0
			bite_mul = 2.0
			wander_speed = WANDER_SPEED * 0.7
	max_hp = hp
	mass = 70.0 * (2.6 if kind == Kind.CHIEF else (1.6 if kind == Kind.BRUTE else (0.8 if kind in [Kind.RUNNER, Kind.SCREAMER] else (2.4 if kind == Kind.BLOATER else 1.0))))
	linear_damp = 1.2
	# layer=层3(丧尸独占)：房车不再与丧尸物理互撞（碾压由房车触发区接管），子弹射线仍正常命中
	collision_layer = 4
	# mask=层1(地面/障碍/玩家)+层2(房车)：平时能贴身围车；被撞飞/击毙后清第2位不再蹭车
	collision_mask = 3
	# 锁死物理旋转：否则胶囊体受地面/碰撞扭矩会整体乱转，朝向只由 AI 脚本控制
	lock_rotation = true
	angular_velocity = Vector3.ZERO
	_agent = NavigationAgent3D.new()
	_agent.radius = 0.5
	_agent.max_speed = speed + 1.0
	_agent.avoidance_enabled = true
	_agent.velocity_computed.connect(_on_velocity_computed)
	add_child(_agent)
	# 变体体型：巨尸放大、疾行者精瘦（只缩模型，不动刚体与碰撞胶囊）
	for c in get_children():
		if c is Node3D and not (c is CollisionShape3D) and c != _agent \
				and not c.find_children("*", "MeshInstance3D", true, false).is_empty():
			c.scale *= 1.55 if kind == Kind.CHIEF else (1.18 if kind == Kind.BRUTE else (1.24 if kind == Kind.BLOATER else (0.92 if kind == Kind.RUNNER else (0.88 if kind == Kind.SCREAMER else 1.0))))
			break
	_vary_materials(self)
	_add_silhouette_props()
	_build_fuse_ring()
	# 首领是整场尸潮唯一的大个子：头顶挂名牌，隔着 30m 也能一眼认出"该打的是这只"
	if kind == Kind.CHIEF:
		var tag := Label3D.new()
		tag.text = "尸潮首领"
		# 中文名牌必须用系统字体：引擎默认字没有中文字形，会渲成一排方块
		if main_node != null and main_node.crew_font != null:
			tag.font = main_node.crew_font
		tag.font_size = 40
		tag.pixel_size = 0.0085
		tag.outline_size = 22
		tag.modulate = Color(1.0, 0.66, 0.30)
		tag.outline_modulate = Color(0.08, 0.03, 0.01, 1.0)
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.no_depth_test = true   # 名牌永远压在景物上：隔着废车/护栏也能读出来
		tag.position.y = 3.42
		add_child(tag)
		_hp_bar_w = 1.7          # 首领血条加宽加高，常显：看得见它离半血（怒吼）还有多远
		_bar_h = 3.18
		_bar_fixed = Color(0.92, 0.24, 0.18)   # 首领血条固定血红，不随比例变绿黄
		_update_hp_bar()
	anim = _find_anim_player(self)
	state = St.WANDER if randf() < 0.7 else St.IDLE
	_agent.avoidance_enabled = state != St.IDLE
	_ai_accum = randf_range(0.0, FAR_AI_INTERVAL)
	state_t = randf_range(1.5, 5.0)
	_pick_wander_target()
	if anim == null:
		return
	var names := anim.get_animation_list()
	if WALK in names:
		anim.get_animation(WALK).loop_mode = Animation.LOOP_LINEAR
		anim.play(WALK)
		# 随机起步相位，避免尸群动作同步
		anim.seek(randf() * anim.get_animation(WALK).length, true)
	if ATTACK in names:
		anim.get_animation(ATTACK).loop_mode = Animation.LOOP_NONE
	if DEATH in names:
		anim.get_animation(DEATH).loop_mode = Animation.LOOP_NONE
	_apply_anim_rate()

## 复制材质并随机染色，让尸群出现不同腐烂程度/尸变阶段的色差
func _vary_materials(node: Node) -> void:
	# 四档色调：参考图尸群是低饱和的灰褐皮肉，这里只留极轻的青/黄偏差，避免绿紫糖豆感
	var tints: Array[Color] = [
		Color(0.80, 0.78, 0.76),
		Color(0.84, 0.80, 0.72),
		Color(0.86, 0.79, 0.68),
		Color(0.70, 0.67, 0.63),
	]
	var tint: Color
	if kind == Kind.RUNNER:
		tint = Color(0.90, 0.75, 0.70)   # 疾行者：新鲜尸变，泛血红
	elif kind == Kind.BRUTE:
		tint = Color(0.72, 0.73, 0.68)   # 巨尸：干瘪灰绿
	elif kind == Kind.SCREAMER:
		tint = Color(0.86, 0.82, 0.66)   # 尖叫者：尸斑蜡黄，远看最扎眼
	elif kind == Kind.BLOATER:
		tint = Color(0.80, 0.78, 0.56)   # 臃肿爆尸：病态黄绿，腹部泛亮
	elif kind == Kind.CHIEF:
		tint = Color(0.74, 0.26, 0.22)   # 尸潮首领：静脉血红，尸群里第一眼认出来
	else:
		tint = tints.pick_random()
	# 衣料色：参考图尸群是一件件脏旧外套而不是统一肉色。源 atlas 的灰布区由 shader
	# 按低饱和+中高亮自动识别，这里只给染色倍率（乘在灰白布料上，数值不宜高）。
	var cloth_palette: Array[Color] = [
		Color(0.32, 0.40, 0.48),   # 褪色工装蓝灰
		Color(0.46, 0.33, 0.24),   # 旧褐夹克
		Color(0.33, 0.37, 0.25),   # 暗橄榄工装
		Color(0.22, 0.22, 0.25),   # 炭黑外套
		Color(0.44, 0.41, 0.33),   # 卡其旧衫
	]
	var cloth: Color
	match kind:
		Kind.RUNNER:
			cloth = Color(0.42, 0.28, 0.22)   # 脏锈红褐衫
		Kind.BRUTE:
			cloth = Color(0.27, 0.30, 0.23)   # 暗橄榄厚工装
		Kind.SCREAMER:
			cloth = Color(0.40, 0.38, 0.30)   # 灰黄破衫
		Kind.BLOATER:
			cloth = Color(0.30, 0.30, 0.21)   # 霉黄绿围裙
		Kind.CHIEF:
			cloth = Color(0.17, 0.16, 0.19)   # 焦黑长外套，和血红皮肉拉开
		_:
			cloth = cloth_palette.pick_random()
	var brightness := randf_range(0.85, 1.05)
	for c in node.get_children():
		if c is MeshInstance3D:
			var mi := c as MeshInstance3D
			_tint_mesh(mi, tint * brightness, cloth * brightness)
			mi.visibility_range_end = RENDER_DISTANCE
			_meshes.append(mi)
		_vary_materials(c)

func _tint_mesh(mi: MeshInstance3D, tint: Color, cloth_tint: Color) -> void:
	if mi.mesh == null:
		return
	if _skin_shader == null:
		_skin_shader = Shader.new()
		_skin_shader.code = SKIN_SHADER
	if _white_tex == null:
		var img := Image.create(1, 1, false, Image.FORMAT_RGBA8)
		img.fill(Color(1, 1, 1, 1))
		_white_tex = ImageTexture.create_from_image(img)
	for si in mi.mesh.get_surface_count():
		var src: Material = mi.mesh.surface_get_material(si)
		var tex: Texture2D = _white_tex
		if src is StandardMaterial3D:
			var st_src := src as StandardMaterial3D
			if st_src.albedo_texture != null:
				tex = st_src.albedo_texture
		var m := ShaderMaterial.new()
		m.shader = _skin_shader
		m.set_shader_parameter("albedo_tex", tex)
		m.set_shader_parameter("tint", tint)
		m.set_shader_parameter("cloth_tint", cloth_tint)
		m.set_shader_parameter("desat", 0.9)
		mi.set_surface_override_material(si, m)

## 类型剪影配件：不依赖外部 glb，用少量低模把行为差异延伸到远距轮廓上。
## 头部、肩甲、胸甲、背心和爆尸鼓腹均挂到对应骨骼；不要挂模型根节点，
## 否则脊柱前倾或动画时配件会留在原地/掉到腿边。
func _add_silhouette_props() -> void:
	var visual := _find_visual_root()
	if visual == null:
		return
	visual.force_update_transform()
	var skeleton := _find_skeleton()
	var head_idx := _find_bone_index(skeleton, ["humanhead_0", "head_0", "head"])
	var head := _attachment_for_bone(skeleton, head_idx, visual)
	match kind:
		Kind.RUNNER:
			var cap := SphereMesh.new()
			cap.radius = 0.19
			cap.height = 0.24
			cap.radial_segments = 12
			cap.rings = 6
			# 不用圆柱头带：ripper 头骨轴向不同，圆柱会转成正对镜头的圆片；扁球帽在任意轴向下都成立。
			_add_prop(head, cap, Vector3(0.0, 0.115, 0.0), Color(0.43, 0.16, 0.13), Vector3(1.04, 0.62, 1.04))
		Kind.BRUTE:
			var dome := SphereMesh.new()
			dome.radius = 0.215
			dome.height = 0.43
			dome.radial_segments = 12
			dome.rings = 6
			_add_prop(head, dome, Vector3(0.0, 0.125, 0.0), Color(0.62, 0.47, 0.18), Vector3(1.08, 0.72, 1.12))
			var brim := BoxMesh.new()
			brim.size = Vector3(0.48, 0.035, 0.46)
			_add_prop(head, brim, Vector3(0.0, 0.055, 0.035), Color(0.48, 0.36, 0.14))
		Kind.SCREAMER:
			var hood := SphereMesh.new()
			hood.radius = 0.225
			hood.height = 0.45
			hood.radial_segments = 12
			hood.rings = 7
			_add_prop(head, hood, Vector3(0.0, 0.115, -0.01), Color(0.36, 0.34, 0.29), Vector3(1.08, 1.06, 1.05))
		Kind.BLOATER:
			# 鼓腹挂 Abdomen 脊柱骨骼，配合头骨脓包和黄绿染色，避免只靠放大体型。
			var bloat_fit := 1.18
			_bloater_belly = _add_bloater_belly(skeleton, bloat_fit)
			if _bloater_belly != null:
				_bloater_belly_base_scale = _bloater_belly.scale
				_bloater_belly_mat = _bloater_belly.get_active_material(0) as ShaderMaterial
			_add_head_growth(head, Vector3(0.145, -0.020, 0.105), 0.060, bloat_fit, true)
			_add_head_growth(head, Vector3(-0.132, -0.060, 0.108), 0.052, bloat_fit, true)
			_add_head_growth(head, Vector3(0.030, 0.172, 0.030), 0.058, bloat_fit, true)
		Kind.CHIEF:
			# 首领已有 1.55 倍体型、血红染色和名牌；暗色钢盔让它在尸群里再多一层硬轮廓。
			# 配件按米制作且会逆掉骨骼/模型缩放，因此首领放大要在这里单独补 fit，
			# 否则钢盔会按普通头颅尺寸嵌进放大后的脑袋里。
			var chief_fit := 1.38
			var helm := SphereMesh.new()
			helm.radius = 0.235
			helm.height = 0.35
			helm.radial_segments = 12
			helm.rings = 7
			_add_prop(head, helm, Vector3(0.0, 0.132 * chief_fit, -0.006 * chief_fit),
				Color(0.115, 0.125, 0.132), Vector3(1.12 * chief_fit, 0.82 * chief_fit, 1.14 * chief_fit), 0.52)
			var helm_lip := BoxMesh.new()
			helm_lip.size = Vector3(0.35, 0.038, 0.17)
			_add_prop(head, helm_lip, Vector3(0.0, 0.078 * chief_fit, 0.142 * chief_fit),
				Color(0.085, 0.092, 0.098), Vector3(chief_fit, chief_fit, chief_fit), 0.48)
			_add_chief_shoulder_guards(skeleton, chief_fit)
			_add_chief_chest_armor(skeleton, chief_fit)
		Kind.SHAMBLER:
			_add_shambler_vest(skeleton)
		_:
			pass

## 爆尸爆炸范围环使用共享的 XZ 平面环形网格；材质按个体独立，便于引信阶段单独淡入。
static func _get_fuse_ring_mesh() -> ArrayMesh:
	if _fuse_ring_mesh != null:
		return _fuse_ring_mesh
	const segments := 72
	const inner_ratio := 0.935
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for i in segments + 1:
		var angle := TAU * float(i) / float(segments)
		var direction := Vector3(cos(angle), 0.0, sin(angle))
		vertices.append(direction)
		vertices.append(direction * inner_ratio)
		normals.append(Vector3.UP)
		normals.append(Vector3.UP)
		uvs.append(Vector2(0.5 + direction.x * 0.5, 0.5 + direction.z * 0.5))
		uvs.append(Vector2(0.5 + direction.x * inner_ratio * 0.5, 0.5 + direction.z * inner_ratio * 0.5))
	for i in segments:
		var outer0 := i * 2
		var inner0 := outer0 + 1
		var outer1 := outer0 + 2
		var inner1 := outer0 + 3
		indices.append_array(PackedInt32Array([outer0, inner0, outer1, inner0, inner1, outer1]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	_fuse_ring_mesh = ArrayMesh.new()
	_fuse_ring_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return _fuse_ring_mesh

## 警戒环挂僵尸根节点而不是骨骼：它是贴地世界标记，不应跟随鼓腹/脊柱动画摆动。
func _build_fuse_ring() -> void:
	if kind != Kind.BLOATER:
		return
	_fuse_ring_mat = StandardMaterial3D.new()
	_fuse_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_fuse_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_fuse_ring_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_fuse_ring_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_fuse_ring_mat.render_priority = 4
	_fuse_ring_mat.albedo_color = Color(1.0, 0.30, 0.08, 0.0)
	_fuse_ring_mat.emission_enabled = true
	_fuse_ring_mat.emission = Color(1.0, 0.18, 0.04)
	_fuse_ring_mat.emission_energy_multiplier = 1.5
	_fuse_ring = MeshInstance3D.new()
	_fuse_ring.name = "BloaterFuseRing"
	_fuse_ring.mesh = _get_fuse_ring_mesh()
	_fuse_ring.set_surface_override_material(0, _fuse_ring_mat)
	_fuse_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fuse_ring.visibility_range_end = RENDER_DISTANCE
	_fuse_ring.position.y = 0.045
	_fuse_ring.scale = Vector3.ONE * BLOATER_RADIUS
	_fuse_ring.visible = false
	add_child(_fuse_ring)

func _add_head_growth(parent: Node3D, pos: Vector3, radius: float, fit := 1.0,
		hide_on_death := false) -> void:
	var blob := SphereMesh.new()
	blob.radius = radius
	blob.height = radius * 1.28
	blob.radial_segments = 8
	blob.rings = 5
	_add_prop(parent, blob, pos * fit, Color(0.58, 0.59, 0.32),
		Vector3(fit, fit * 0.86, fit * 1.08), 0.96, hide_on_death)

## 爆尸鼓腹使用 Abdomen 插槽：球体后半嵌入躯干，只把前侧和下摆撑出衣服轮廓，
## 避免完整圆球像外挂货箱；低分段控制额外顶点和移动端阴影成本。
## 不在腹前对称放脓包，否则静帧会误读成第二张脸；脓包保留在头部不对称分布。
func _add_bloater_belly(skeleton: Skeleton3D, fit: float) -> MeshInstance3D:
	var belly_idx := _find_bone_index(skeleton, ["abdomen", "pelvis", "hips", "spine"])
	if belly_idx < 0:
		return null
	var belly := _attachment_for_bone(skeleton, belly_idx, null)
	if belly == null:
		return null
	var mesh := SphereMesh.new()
	mesh.radius = 0.265
	mesh.height = 0.50
	mesh.radial_segments = 10
	mesh.rings = 6
	# 爆尸死亡必走 _detonate()：鼓腹属于最显眼的外挂低模件，爆炸当帧随脓包一起隐藏，
	# 避免火球结束后仍有完整硬球/脓包挂在尸体上。
	return _add_prop(belly, mesh, Vector3(0.0, -0.078 * fit, 0.205 * fit),
		Color(0.315, 0.335, 0.190), Vector3(1.20 * fit, 0.92 * fit, 1.00 * fit), 1.0, true)

## 首领肩甲挂在上臂根骨骼，而不是模型根节点：三套模型的躯干原点/缩放不一致，
## 但肩、头骨这类关节骨骼的 BoneAttachment 已在头部配件上验证可跟随。
func _add_chief_shoulder_guards(skeleton: Skeleton3D, fit: float) -> void:
	for left_side in [true, false]:
		var arm_idx := _find_upper_arm_bone(skeleton, left_side)
		if arm_idx < 0:
			continue
		var shoulder := _attachment_for_bone(skeleton, arm_idx, null)
		if shoulder == null:
			continue
		var pad := SphereMesh.new()
		pad.radius = 0.165
		pad.height = 0.15
		pad.radial_segments = 10
		pad.rings = 5
		_add_prop(shoulder, pad, Vector3(0.0, 0.025 * fit, 0.0),
			Color(0.105, 0.115, 0.122), Vector3(1.32 * fit, 0.72 * fit, 1.12 * fit), 0.50)

## 首领胸甲挂在 Torso/Chest 脊柱骨骼上：肩甲已经验证关节 BoneAttachment 能跟随挥臂，
## 胸甲不能挂模型根节点，否则尸群奔跑/转身时会与脊柱错位。
func _add_chief_chest_armor(skeleton: Skeleton3D, fit: float) -> void:
	var chest_idx := _find_bone_index(skeleton, ["torso", "chest", "spine2", "upperchest"])
	if chest_idx < 0:
		return
	var chest := _attachment_for_bone(skeleton, chest_idx, null)
	if chest == null:
		return
	# G 系胸腔宽且前倾，整块盒甲会像挂在身前的货箱；左右两片折角胸甲顺着胸腔摆放，
	# 中间留缝给压条，远距阵容里读成护甲结构而不是额外箱子。
	for side in [-1.0, 1.0]:
		var plate := BoxMesh.new()
		plate.size = Vector3(0.235, 0.205, 0.07)
		var plate_mi := _add_prop(chest, plate, Vector3(0.15 * fit * side, -0.075 * fit, 0.325 * fit),
			Color(0.25, 0.255, 0.24), Vector3(fit, fit, fit), 0.58)
		plate_mi.rotation.y = side * 0.16
	var ridge := BoxMesh.new()
	ridge.size = Vector3(0.052, 0.22, 0.035)
	_add_prop(chest, ridge, Vector3(0.0, -0.075 * fit, 0.382 * fit),
		Color(0.15, 0.155, 0.15), Vector3(fit, fit, fit), 0.52)

## 蹒跚者的旧工装背心：下摆加左右襟合成一个 mesh，避免整块方盒像挂牌。
## 合并后仍只有一个 surface/draw call；SHAMBLER 是尸潮基础数量，不复制首领多甲片结构。
func _add_shambler_vest(skeleton: Skeleton3D) -> void:
	var chest_idx := _find_bone_index(skeleton, ["chest", "torso", "spine2", "upperchest", "spine1", "spine"])
	if chest_idx < 0:
		return
	var chest := _attachment_for_bone(skeleton, chest_idx, null)
	if chest == null:
		return
	var bone_name := skeleton.get_bone_name(chest_idx).to_lower()
	var human_rig := "human" in bone_name
	# G 系躯干骨近似世界朝向；Human/ripper 骨的 X/Y/Z 分别对应上/前/侧，偏移轴要换序。
	var pos := Vector3(0.08, 0.18, 0.0) if human_rig else Vector3(0.0, -0.18, 0.218)
	var fit := Vector3.ONE if human_rig else Vector3(1.12, 1.04, 1.0)
	# 动态截帧里旧青灰在正午光下偏亮蓝，压低饱和与明度，避免像高亮护甲/挂牌。
	var mi := _add_prop(chest, _make_shambler_vest_mesh(), pos, Color(0.18, 0.245, 0.25), fit, 1.0, true)
	if human_rig:
		# 盒体宽/高/厚从 mesh X/Y/Z 重映射到 Human 骨的侧/上/前轴，并保留 _add_prop 的逆缩放。
		var orient := Basis(Vector3(0.0, 0.0, 1.0), Vector3(1.0, 0.0, 0.0), Vector3(0.0, 1.0, 0.0))
		mi.basis = orient * Basis.from_scale(mi.scale)
	else:
		mi.rotation.y = 0.03


func _make_shambler_vest_mesh() -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	# 语义坐标：X 左右、Y 上下、Z 身前；下摆略前压，避免与左右襟重叠面 z-fight。
	var pieces := [
		[Vector3(0.0, -0.10, 0.006), Vector3(0.34, 0.15, 0.05)],
		[Vector3(-0.105, 0.085, 0.0), Vector3(0.13, 0.20, 0.05)],
		[Vector3(0.105, 0.085, 0.0), Vector3(0.13, 0.20, 0.05)],
	]
	for piece in pieces:
		var box := BoxMesh.new()
		box.size = piece[1]
		var src: Array = box.get_mesh_arrays()
		var base := verts.size()
		var src_verts: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
		var src_normals: PackedVector3Array = src[Mesh.ARRAY_NORMAL]
		var src_uvs: PackedVector2Array = src[Mesh.ARRAY_TEX_UV]
		var src_indices: PackedInt32Array = src[Mesh.ARRAY_INDEX]
		for v in src_verts:
			verts.append(v + piece[0])
		for n in src_normals:
			normals.append(n)
		for uv in src_uvs:
			uvs.append(uv)
		for idx in src_indices:
			indices.append(idx + base)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

func _find_upper_arm_bone(skeleton: Skeleton3D, left_side: bool) -> int:
	if skeleton == null:
		return -1
	skeleton.force_update_transform()
	if skeleton.has_method("force_update_all_dirty_bones"):
		skeleton.force_update_all_dirty_bones()
	for i in skeleton.get_bone_count():
		var raw := skeleton.get_bone_name(i).to_lower()
		if not ("upperarm" in raw or "armupper" in raw):
			continue
		var compact := raw.replace(".", "").replace("_", "").replace("-", "").replace(" ", "")
		# 不能用裸 "larm"/"rarm"：upperarm 末尾的 r + arm 本身就包含 "rarm"。
		# ripper 骨骼是 HumanLArmUpperarm/HumanRArmUpperarm，普通模型是 UpperArm.L/R。
		var is_left := "left" in compact or "larmupper" in compact or compact.ends_with("l")
		var is_right := "right" in compact or "rarmupper" in compact or compact.ends_with("r")
		if left_side and is_left and not is_right:
			return i
		if not left_side and is_right and not is_left:
			return i
	return -1

func _find_visual_root() -> Node3D:
	for c in get_children():
		if c is Node3D and c != _agent and not (c is CollisionShape3D) \
				and not c.find_children("*", "MeshInstance3D", true, false).is_empty():
			return c as Node3D
	return self

func _find_skeleton() -> Skeleton3D:
	var nodes := find_children("*", "Skeleton3D", true, false)
	if nodes.is_empty():
		return null
	return nodes[0] as Skeleton3D

func _find_bone_index(skeleton: Skeleton3D, keys: Array) -> int:
	if skeleton == null:
		return -1
	skeleton.force_update_transform()
	if skeleton.has_method("force_update_all_dirty_bones"):
		skeleton.force_update_all_dirty_bones()
	for key in keys:
		for i in skeleton.get_bone_count():
			var bone_name := skeleton.get_bone_name(i).to_lower()
			if key in bone_name and not ("jaw" in bone_name or "eyelid" in bone_name or "eye" in bone_name):
				return i
	return -1

func _attachment_for_bone(skeleton: Skeleton3D, bone_idx: int, fallback: Node3D) -> Node3D:
	if skeleton != null and bone_idx >= 0:
		var att := BoneAttachment3D.new()
		att.bone_name = skeleton.get_bone_name(bone_idx)
		skeleton.add_child(att)
		# 不同 glb 的根节点/骨骼导入缩放不一致，立刻用绑定姿态初始化，避免首帧按错误缩放生成巨物。
		att.transform = skeleton.get_bone_global_pose(bone_idx)
		att.force_update_transform()
		return att
	if fallback is Node3D:
		(fallback as Node3D).force_update_transform()
	return fallback

## 配件原始 Mesh 按“米”制作；模型根可能带 0.01 或上百倍导入缩放，
## 这里换算成父节点局部缩放，使最终世界尺寸/偏移保持一致。
func _prop_parent_axis_scale(parent: Node3D) -> Vector3:
	var s := parent.global_transform.basis.get_scale()
	return Vector3(maxf(absf(s.x), 0.0001), maxf(absf(s.y), 0.0001), maxf(absf(s.z), 0.0001))

func _add_prop(parent: Node3D, mesh: Mesh, pos: Vector3, color: Color,
		prop_scale := Vector3.ONE, rough := 0.88, hide_on_death := false) -> MeshInstance3D:
	if _prop_shader == null:
		_prop_shader = Shader.new()
		_prop_shader.code = PROP_SHADER
	var axis := _prop_parent_axis_scale(parent)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = Vector3(pos.x / axis.x, pos.y / axis.y, pos.z / axis.z)
	mi.scale = Vector3(prop_scale.x / axis.x, prop_scale.y / axis.y, prop_scale.z / axis.z)
	var mat := ShaderMaterial.new()
	mat.shader = _prop_shader
	mat.set_shader_parameter("albedo", color)
	mat.set_shader_parameter("rough", rough)
	mi.set_surface_override_material(0, mat)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if _shadows_on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = RENDER_DISTANCE
	mi.set_meta("silhouette_prop", true)
	if hide_on_death:
		mi.set_meta("death_hide", true)
		_death_hide_props.append(mi)
	parent.add_child(mi)
	_meshes.append(mi)
	return mi

## 低模硬表面配件不随死亡动画变形；背心在倒地后段会像横置盒片穿在胸前。
## 死亡刚开始时仍保留，避免站立倒地前凭空消失；动画越过中段阈值后再隐藏。
func _update_death_prop_hide() -> void:
	if _death_props_hidden or _death_hide_props.is_empty():
		return
	if anim == null or not anim.has_animation(DEATH):
		_hide_death_props()
		return
	if anim.current_animation != DEATH:
		return
	var length := maxf(anim.current_animation_length, 0.001)
	if anim.current_animation_position / length >= DEATH_PROP_HIDE_PHASE:
		_hide_death_props()

func _hide_death_props() -> void:
	if _death_props_hidden:
		return
	_death_props_hidden = true
	for mi in _death_hide_props:
		if is_instance_valid(mi):
			mi.visible = false

## 爆尸近身引信的低成本预警：鼓腹随剩余时间膨胀并高频脉动，PROP shader 给橙色自发光。
## 不新增灯光/粒子，避免尸潮中多只 BLOATER 时抬高移动端 GPU 成本。
## 阵容截帧钩子：AI 物理已停，直接把引信推进到指定比例并刷新一次鼓胀/发光。
func preview_fuse(charge: float) -> void:
	if kind != Kind.BLOATER or dead:
		return
	_fuse_started = true
	_fuse_t = clampf(charge, 0.01, 0.99) * BLOATER_FUSE_TIME
	_update_fuse_visual(0.0)
	_show_fuse_warning(true)

func _update_fuse_visual(_delta: float) -> void:
	if kind != Kind.BLOATER or dead:
		return
	_update_bloater_belly_fuse()
	_update_bloater_fuse_ring()

func _update_bloater_belly_fuse() -> void:
	if not is_instance_valid(_bloater_belly):
		return
	if not _fuse_started or _fuse_t <= 0.0:
		_bloater_belly.scale = _bloater_belly_base_scale
		if _bloater_belly_mat != null:
			_bloater_belly_mat.set_shader_parameter("fuse_glow", 0.0)
		return
	var charge := clampf(_fuse_t / BLOATER_FUSE_TIME, 0.0, 1.0)
	var pulse_hz := lerpf(7.0, 19.0, charge)
	var pulse := 0.5 + 0.5 * sin(_fuse_t * pulse_hz)
	var swell := 1.0 + 0.075 * charge + 0.035 * charge * pulse
	_bloater_belly.scale = _bloater_belly_base_scale * Vector3(swell, 1.0 + 0.045 * charge * pulse, swell)
	if _bloater_belly_mat != null:
		# 峰值仍压住自发光强度，避免变成亮橙气球；主要靠鼓胀缩放和快速脉动读秒。
		_bloater_belly_mat.set_shader_parameter("fuse_glow", charge * (0.22 + 0.38 * pulse))

## 地面环固定表示 BLOATER_RADIUS 的真实伤害边界，只做淡入/脉动，不随引信“扩张到”伤害半径，
## 避免玩家误判早期爆炸范围更小。脱战、死亡和引爆都会立即隐藏。
func _update_bloater_fuse_ring() -> void:
	if not is_instance_valid(_fuse_ring) or _fuse_ring_mat == null:
		return
	if not _fuse_started or _fuse_t <= 0.0:
		_fuse_ring.visible = false
		return
	var charge := clampf(_fuse_t / BLOATER_FUSE_TIME, 0.0, 1.0)
	var pulse_hz := lerpf(7.0, 19.0, charge)
	var pulse := 0.5 + 0.5 * sin(_fuse_t * pulse_hz)
	var appear := smoothstep(0.0, 0.16, charge)
	var alpha := appear * (0.30 + 0.26 * pulse)
	var green := lerpf(0.46, 0.16, charge)
	var ring_color := Color(1.0, green, 0.075, alpha)
	_fuse_ring.visible = true
	_fuse_ring_mat.albedo_color = ring_color
	_fuse_ring_mat.emission = Color(1.0, green * 0.72, 0.035)
	_fuse_ring_mat.emission_energy_multiplier = 1.25 + 0.55 * pulse * charge
	var radius_scale := BLOATER_RADIUS * (1.0 + 0.012 * pulse * charge)
	_fuse_ring.scale = Vector3(radius_scale, 1.0, radius_scale)

func _hide_bloater_fuse_ring() -> void:
	if is_instance_valid(_fuse_ring):
		_fuse_ring.visible = false

## 多只 BLOATER 同时起引信时只保留一条警告，避免 toast 互相覆盖；截帧预览可强制显示。
func _show_fuse_warning(force := false) -> void:
	if main_node == null or main_node.get("hud") == null:
		return
	var now_msec := Time.get_ticks_msec()
	if not force and now_msec - _last_bloater_warn_msec < 3500:
		return
	_last_bloater_warn_msec = now_msec
	main_node.hud.toast("爆尸即将自爆 · 立刻离开红圈", true)

## 引信滴答节奏：间隔从约 0.27s 加速到 0.075s，音高和音量随 charge 抬升。
## 不使用 sfx 的全局 HORDE_INTERVAL，否则固定限流会抹掉末段加速读秒。
func _update_bloater_fuse_audio() -> void:
	if not _fuse_started or dead or _fuse_t <= 0.0:
		return
	if _fuse_t < _next_fuse_tick:
		return
	play_fuse_tick()
	var charge := clampf(_fuse_t / BLOATER_FUSE_TIME, 0.0, 1.0)
	var interval := lerpf(0.27, 0.075, pow(charge, 1.35))
	_next_fuse_tick = _fuse_t + interval

func play_fuse_tick() -> void:
	if main_node == null or main_node.get("sfx") == null:
		return
	var charge := clampf(_fuse_t / BLOATER_FUSE_TIME, 0.0, 1.0)
	var pitch := lerpf(0.82, 1.32, charge)
	var volume := lerpf(3.5, 6.5, charge)
	main_node.sfx.play3d("bloater_tick", global_position, pitch, 0.015, volume)

func _find_anim_player(node: Node) -> AnimationPlayer:
	for c in node.get_children():
		if c is AnimationPlayer:
			return c
		var r := _find_anim_player(c)
		if r != null:
			return r
	return null

func _physics_process(delta: float) -> void:
	if main_node == null or rv == null:
		return
	_update_hit_flash(delta)
	if dead:
		death_t -= delta
		_update_death_prop_hide()
		if death_t <= 0.0:
			should_free = true
		return
	# 首领半血：吼一次召小怪（只吼一次，逼玩家把它和其他丧尸一起处理）
	if kind == Kind.CHIEF and not _roar_done and hp > 0.0 and hp <= max_hp * CHIEF_ROAR_HP:
		_roar_done = true
		stagger_t = 0.6
		main_node.on_chief_roar(self)
	# 掉出世界 / 被甩到车后视野外 → 回收
	if global_position.y < -8.0 or global_position.z > rv.global_position.z + 40.0:
		should_free = true
		return
	if flung_t > 0.0:
		flung_t -= delta
		if flung_t <= 0.0:
			var local := rv.to_local(global_position)
			if absf(local.x) < _rv_escape_half_w() and absf(local.z) < _rv_escape_half_l():
				global_position = rv.to_global(_rv_escape(local))
			set_collision_mask_value(2, true)  # 先脱离重叠再恢复车身碰撞，避免把丧尸弹入地下或留在车厢
		return
	if stagger_t > 0.0:
		stagger_t -= delta
		_agent.velocity = Vector3.ZERO
		linear_velocity = Vector3(0, linear_velocity.y, 0)
		return
	# 地面贴合：活体（非撞飞/硬直）若因地形重建等原因离地或陷入，拉回地形高度
	var gy: float = main_node.ground_height(global_position.x, global_position.z)
	if absf(global_position.y - gy) > GROUND_SNAP_TOL:
		global_position.y = gy
	var rv_dist_sq := global_position.distance_squared_to(rv.global_position)
	# 人海档：停车迎战时有上百只同时在场，阴影/动画/RVO 的距离门槛临时收紧，先保帧率再保细节
	var crowd: bool = main_node.horde_surge_on()
	var lod: Vector3 = main_node.horde_surge_lod() if crowd else Vector3.ONE
	var shadow_d := SHADOW_DISTANCE * lod.x
	var anim_d := ANIM_DISTANCE * lod.y
	var shadows_on := shadow_d > 0.0 and rv_dist_sq < shadow_d * shadow_d
	if shadows_on != _shadows_on:
		_shadows_on = shadows_on
		for mi in _meshes:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows_on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if anim != null:
		var should_animate := rv_dist_sq < anim_d * anim_d
		if anim.active != should_animate:
			anim.active = should_animate
	# RVO 性能门控：只有近身的冲锋丧尸才参与局部避让计算，远处游荡者关闭，减少尸群导航开销
	var rvo_d := RVO_DISTANCE * lod.z
	var want_rvo := state == St.CHASE and rv_dist_sq < rvo_d * rvo_d
	if _agent.avoidance_enabled != want_rvo:
		_agent.avoidance_enabled = want_rvo
	_ai_accum += delta
	var far_ai_interval := FAR_AI_INTERVAL * (2.0 if crowd else 1.0)
	if rv_dist_sq > FAR_AI_DISTANCE * FAR_AI_DISTANCE and _ai_accum < far_ai_interval:
		return
	var ai_delta := _ai_accum
	_ai_accum = 0.0
	_ai(ai_delta)

## 原生 RVO 避让只接管追逐/游荡的水平速度；撞飞、硬直和死亡仍由刚体物理接管
func _on_velocity_computed(safe_velocity: Vector3) -> void:
	if dead or flung_t > 0.0 or stagger_t > 0.0 or main_node.game_over:
		return
	linear_velocity.x = safe_velocity.x
	linear_velocity.z = safe_velocity.z

# ---------- 声音感知 ----------

## 枪声：全向大半径，听到立即狂暴
func on_hear_gunshot(pos: Vector3) -> void:
	if state == St.CHASE:
		return
	if global_position.distance_to(pos) < 85.0:
		_enter_chase()

## 引擎声：房车每物理帧推送，半径随车速；停车时只有贴脸才惊动
func on_engine_noise(pos: Vector3, radius: float) -> void:
	if state == St.CHASE:
		return
	if global_position.distance_to(pos) < radius:
		_enter_chase()

func _enter_chase() -> void:
	state = St.CHASE
	bite_t = 0.0
	# 尖叫者：发现目标先来一嗓子，声源会顺着 main 的成群判定把附近游荡者一起拉进冲锋
	if kind == Kind.SCREAMER and not dead:
		play_screech()

## 尖叫者专属嘶叫：sfx 内按 2.4s/单声道限流，尸群连锁冲锋时不会几十只同帧叠加。
func play_screech() -> void:
	if main_node == null or main_node.sfx == null or dead:
		return
	main_node.sfx.play3d("screamer_screech", global_position,
		randf_range(0.97, 1.05), 0.05, 3.0)

## 同伴呼叫：附近的游荡丧尸被卷入冲锋（main 判定成群半径后调用）
func alert_horde() -> void:
	if not dead:
		_enter_chase()

## 视觉感知：朝向目标、半径内且大致同高时发现目标（白天 40m / 夜间 15m）
func _can_see_target() -> bool:
	var pb: Node3D = main_node.get_player_body()
	var tgt: Node3D = rv
	if not main_node.rv_walk_active and is_instance_valid(pb) and int(pb.get("mode")) == 0:
		tgt = pb
	var to := tgt.global_position - global_position
	to.y = 0.0
	var d := to.length()
	if d < 0.01 or d > vision_radius:
		return false
	var fwd := Vector3(sin(rotation.y), 0.0, cos(rotation.y))
	return fwd.dot(to / d) >= vision_cos

## 是否正在狂暴冲锋（供音乐/氛围状态判定）
func is_hunting() -> bool:
	return state == St.CHASE and not dead

# ---------- 状态机 ----------

func _ai(delta: float) -> void:
	if main_node.game_over:
		_agent.velocity = Vector3.ZERO
		linear_velocity = Vector3(0, linear_velocity.y, 0)
		return
	# 视觉发现：朝向玩家/房车且进入视野半径，直接进入冲锋（听觉仍由 main 推送）
	if state != St.CHASE and _can_see_target():
		_enter_chase()
	state_t -= delta
	match state:
		St.IDLE:
			_agent.velocity = Vector3.ZERO
			linear_velocity = Vector3(0, linear_velocity.y, 0)
			if anim != null:
				anim.speed_scale = 1.0
			if state_t <= 0.0:
				state = St.WANDER
				_agent.avoidance_enabled = true
				state_t = randf_range(3.0, 8.0)
				_pick_wander_target()
		St.WANDER:
			_wander(delta)
		St.CHASE:
			_chase(delta)

## 踱步：朝附近随机点慢走，到点或超时就停下发呆
func _wander(delta: float) -> void:
	var to := wander_target - global_position
	to.y = 0.0
	if to.length() < 1.5 or state_t <= 0.0:
		state = St.IDLE
		_agent.avoidance_enabled = false
		state_t = randf_range(1.5, 5.0)
		_agent.velocity = Vector3.ZERO
		linear_velocity = Vector3(0, linear_velocity.y, 0)
		return
	var dir := to.normalized()
	_agent.velocity = dir * wander_speed
	rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), delta * 4.0)
	if anim != null:
		anim.speed_scale = 0.7

func _pick_wander_target() -> void:
	# 只在自己当前位置周围踱步，不主动朝路/车靠拢
	var ang := randf() * TAU
	var r := randf_range(3.0, 14.0)
	wander_target = global_position + Vector3(cos(ang) * r, 0.0, sin(ang) * r)
	wander_target.y = global_position.y
	_agent.target_position = wander_target

## 与车壳重叠时沿最近侧面撤到车外；居中固定向正侧脱离，避免 signf(0) 原地停留
func _rv_escape_half_w() -> float:
	return main_node.RV_HALF_WIDTH + 0.45

func _rv_escape_half_l() -> float:
	return main_node.RV_HALF_LENGTH + 0.45

func _rv_escape(local: Vector3) -> Vector3:
	var gap_x := _rv_escape_half_w() - absf(local.x)
	var gap_z := _rv_escape_half_l() - absf(local.z)
	if gap_x < gap_z:
		local.x = (1.0 if local.x >= 0.0 else -1.0) * _rv_escape_half_w()
	else:
		local.z = (1.0 if local.z >= 0.0 else -1.0) * _rv_escape_half_l()
	return local

## 狂暴冲锋：玩家下车优先追玩家，否则追房车，贴身啃咬
func _chase(delta: float) -> void:
	# 追击嘶吼：随机间隔，3D 方位衰减
	growl_t -= delta
	if growl_t <= 0.0:
		growl_t = randf_range(4.0, 9.0)
		main_node.sfx.play3d("zombie_growl", global_position, 1.0, 0.15)
	var target_pos: Vector3 = rv.global_position
	# 车内行走玩家不是可啃咬目标：追车外壳，不能穿过车厢追人
	var player: Node3D = null if main_node.rv_walk_active else main_node.get_player_body()
	if is_instance_valid(player) and int(player.get("mode")) == PLAYER_SUNROOF \
			and player.global_position.y - global_position.y > ROOF_SAFE_DY:
		# 玩家在车顶天窗守卫位、垂直高差超出丧尸可达范围：够不到，改为围车
		player = null
	var hunt: Node3D = hunt_target if is_instance_valid(hunt_target) else null
	if hunt != null:
		target_pos = hunt.global_position
	elif is_instance_valid(player):
		target_pos = player.global_position
	var bite_range := BITE_RANGE
	if hunt == null and not is_instance_valid(player):
		# 房车是 3.8×10m 长方体（含整车缩放）：重叠时先强制退出车壳，正常追击仍只贴外表面
		var local := rv.to_local(global_position)
		if absf(local.x) < _rv_escape_half_w() and absf(local.z) < _rv_escape_half_l():
			target_pos = rv.to_global(_rv_escape(local))
			bite_range = 0.0
		else:
			var surface := Vector2(
				clampf(local.x, -main_node.RV_HALF_WIDTH + 0.05, main_node.RV_HALF_WIDTH - 0.05),
				clampf(local.z, -main_node.RV_HALF_LENGTH + 0.05, main_node.RV_HALF_LENGTH - 0.05))
			target_pos = rv.to_global(Vector3(surface.x, 0.0, surface.y))
			bite_range = RV_BITE_RANGE
	var to_t := target_pos - global_position
	var d_xz := Vector2(to_t.x, to_t.z).length()
	# 首领的专属招式：贴到 10m 内先停住蓄力 1s（玩家能看见它弓身），然后以 11.5m/s 撞上车身
	if kind == Kind.CHIEF and hunt == null:
		if _ram_charge > 0.0:
			_ram_charge -= delta
			_agent.velocity = Vector3.ZERO
			linear_velocity = Vector3(0, linear_velocity.y, 0)
			rotation.y = lerp_angle(rotation.y, atan2(to_t.x, to_t.z), delta * 7.0)
			if anim != null:
				anim.speed_scale = 1.4
			if _ram_charge <= 0.0:
				_ram_dir = Vector3(to_t.x, 0.0, to_t.z).normalized()
				_ram_dash = CHIEF_RAM_DASH
				_play(WALK)
			return
		if _ram_dash > 0.0:
			_ram_dash -= delta
			_agent.velocity = _ram_dir * CHIEF_RAM_SPEED
			if anim != null:
				anim.speed_scale = 2.6
			if _rv_surface_dist() <= CHIEF_RAM_HIT or _ram_dash <= 0.0:
				_ram_dash = 0.0
				_ram_cd = CHIEF_RAM_CD
				stagger_t = 0.9          # 撞完自己也要喘一下，玩家有反击窗口
				main_node.on_chief_ram(self)
			return
		_ram_cd = maxf(0.0, _ram_cd - delta)
		if _ram_cd <= 0.0 and d_xz < CHIEF_RAM_RANGE:
			_ram_charge = CHIEF_RAM_CHARGE
			main_node.sfx.play3d("zombie_growl", global_position, 2.2, 0.03)
			main_node.hud.toast("首领弓身蓄力 · 把车开走或倒车")
			return
	# 臃肿爆尸：不啃咬，贴近到引信距离后停下倒数，给玩家拉开距离的最后窗口
	if kind == Kind.BLOATER:
		if d_xz <= BLOATER_FUSE_RANGE:
			_agent.velocity = Vector3.ZERO
			linear_velocity = Vector3(0, linear_velocity.y, 0)
			if not _fuse_started:
				_fuse_started = true
				_fuse_t = 0.0
				_next_fuse_tick = 0.0
				main_node.sfx.play3d("zombie_growl", global_position, 2.0, 0.04, 9.0)
				_show_fuse_warning()
			if anim != null:
				anim.speed_scale = 1.6
			_fuse_t += delta
			_update_bloater_fuse_audio()
			if _fuse_t >= BLOATER_FUSE_TIME:
				_detonate()
		else:
			_fuse_t = 0.0
			_fuse_started = false
			_next_fuse_tick = 0.0
			var dir := Vector3(to_t.x, 0.0, to_t.z).normalized()
			_agent.velocity = dir * speed
			rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), delta * 4.0)
			_play(WALK)
			if anim != null:
				anim.speed_scale = 0.8
		_update_fuse_visual(delta)
		return
	if d_xz > bite_range:
		var dir := Vector3(to_t.x, 0.0, to_t.z).normalized()
		# 扑击节奏：远距离先冲刺 0.85s，再踉跄 0.45s（速度掉到三成），贴脸后恢复全速
		lunge_t += delta
		var mult := 1.0
		if d_xz > bite_range + 3.0:
			var cyc := fmod(lunge_t, 1.30)
			mult = 1.30 if cyc < 0.85 else 0.32
		else:
			lunge_t = 0.0
		_agent.velocity = dir * speed * mult
		rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), delta * 8.0)
		_play(WALK)
		if anim != null:
			anim.speed_scale = clampf(speed * 0.45 * mult, 1.0, 2.8)
	else:
		# 贴身啃咬：猎杀目标有自卫钩子则交给它（幸存者反杀），玩家由 main 结算，否则啃车
		_agent.velocity = Vector3.ZERO
		linear_velocity = Vector3(0, linear_velocity.y, 0)
		if anim != null:
			anim.speed_scale = 1.0
		bite_t += delta
		if bite_t >= BITE_INTERVAL:
			bite_t = 0.0
			if hunt != null and hunt.has_method("on_bitten"):
				hunt.on_bitten(self)
			elif is_instance_valid(player):
				main_node.on_player_bitten(self)
			else:
				main_node.zombie_bite(bite_mul)
			main_node.sfx.play3d("zombie_bite", global_position, 1.0, 0.1)
			_play_once(ATTACK)

## 到房车外壳表面的水平距离（壳内为 0）：撞车判定用，不受车身缩放影响
func _rv_surface_dist() -> float:
	var local := rv.to_local(global_position)
	var dx := maxf(absf(local.x) - main_node.RV_HALF_WIDTH, 0.0)
	var dz := maxf(absf(local.z) - main_node.RV_HALF_LENGTH, 0.0)
	return Vector2(dx, dz).length()

func on_hit_by_rv(speed_kmh: float, _normal: Vector3) -> void:
	if dead:
		return
	# 车身撞击按相对速度造成钝击伤害；重装/首领有伤害减免，但高速仍能撞穿尸群
	var impact := maxf(0.0, speed_kmh - 10.0)
	var dealt := impact * 1.25
	match kind:
		Kind.BRUTE:
			dealt *= 0.72
		Kind.BLOATER:
			dealt *= 0.85
		Kind.CHIEF:
			dealt *= 0.42
	hp -= dealt
	_trigger_flash()
	if dealt >= 1.0:
		_spawn_damage_number(dealt, false)
	var killed := hp <= 0.0
	if killed:
		# 统一走死亡入口：爆尸引爆、首领击杀奖励、死亡音效/动画和尸体 mask 都不能绕过
		_die()
		if kind == Kind.BLOATER:
			return
	else:
		_update_hp_bar()
		stagger_t = maxf(stagger_t, 0.38)
	set_collision_mask_value(2, false)  # 撞飞后不再与房车碰撞，避免尸体挡车顿帧
	var dir := global_position - rv.global_position
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.01 else Vector3.BACK
	var v := 5.0 + speed_kmh * 0.16
	apply_central_impulse((dir + Vector3.UP * 0.55).normalized() * mass * v)
	flung_t = 1.3
	if not killed:
		_stop_anim()

## 被玩家武器击中：爆头伤害 ×2；每次命中触发红闪/血条/伤害数字/硬直，血量耗尽则死亡
func on_shot(dmg: float, headshot: bool, dir: Vector3) -> bool:
	if dead:
		return true
	var dealt := dmg * (2.0 if headshot else 1.0)
	hp -= dealt
	_trigger_flash()
	_spawn_damage_number(dealt, headshot)
	if hp > 0.0:
		_update_hp_bar()
		stagger_t = 0.22 if kind == Kind.BRUTE else (0.26 if kind == Kind.RUNNER else 0.32)
		var push := Vector3(dir.x, 0.0, dir.z)
		if push.length() > 0.01:
			apply_central_impulse(push.normalized() * mass * (0.55 if kind == Kind.BRUTE else 0.9))
			rotation.y += randf_range(-0.22, 0.22)   # 踉跄偏转：命中方向读得出来
		return false
	return _die()

## 死亡公共路径：尸体不挡车、停 AI、播死亡音效与动画，返回 true 供调用方做击杀反馈
func _die() -> bool:
	if kind == Kind.BLOATER:
		_detonate()
		return true
	set_collision_mask_value(2, false)
	dead = true
	death_t = 1.5
	_agent.velocity = Vector3.ZERO
	linear_velocity = Vector3(0, linear_velocity.y, 0)
	if _hp_bar != null:
		_hp_bar.visible = false
		_hp_bar_bg.visible = false
	# 普通死亡不在起手瞬间隐藏背心，交给 _physics_process 按死亡动画相位处理。
	main_node.sfx.play3d("zombie_die", global_position, 1.0, 0.12)
	_play_once(DEATH)
	if kind == Kind.CHIEF:
		main_node.on_chief_killed(global_position)
	return true

## 臃肿爆尸自爆：停止 AI、造成范围伤害，尸体短暂停留后回收
func _detonate() -> void:
	if dead:
		return
	set_collision_mask_value(2, false)
	dead = true
	death_t = 0.8
	_agent.velocity = Vector3.ZERO
	linear_velocity = Vector3(0, linear_velocity.y, 0)
	if _hp_bar != null:
		_hp_bar.visible = false
		_hp_bar_bg.visible = false
	# BLOATER 的鼓腹/脓包标记为死亡隐藏；爆尸没有普通倒地延迟，立即收起这些刚性配件。
	_hide_death_props()
	_hide_bloater_fuse_ring()
	main_node.sfx.play3d("zombie_die", global_position, 1.2, 0.08)
	main_node.zombie_explode(global_position, BLOATER_RADIUS, BLOATER_DMG)
	_play_once(DEATH)

## 类型名 → 枚举；未知类型退回蹒跚者
func _kind_from_name(n: String) -> int:
	match n:
		"RUNNER":
			return Kind.RUNNER
		"BRUTE":
			return Kind.BRUTE
		"SCREAMER":
			return Kind.SCREAMER
		"BLOATER":
			return Kind.BLOATER
		"CHIEF":
			return Kind.CHIEF
		_:
			return Kind.SHAMBLER

# ---------- 命中反馈 ----------

## 受击红闪：尸群统一走 SKIN_SHADER（f958217 起不再是 StandardMaterial3D），
## 直接把各表面的 hit_flash uniform 拉满，由 _update_hit_flash 在 FLASH_TIME 内衰减回 0。
## 不替换材质，因此衣/皮分色、tint、首领血红等参数都不会被一份红材质覆盖丢失。
func _trigger_flash() -> void:
	_flash_t = FLASH_TIME
	if _flash_mats.is_empty():
		for mi in _meshes:
			if mi.mesh == null:
				continue
			for si in mi.mesh.get_surface_count():
				var m: Material = mi.get_surface_override_material(si)
				if m is ShaderMaterial:
					_flash_mats.append(m)
	_set_flash(1.0)

func _set_flash(amount: float) -> void:
	for m in _flash_mats:
		if is_instance_valid(m):
			(m as ShaderMaterial).set_shader_parameter("hit_flash", amount)

func _update_hit_flash(delta: float) -> void:
	if _flash_t <= 0.0:
		return
	_flash_t -= delta
	var amount := clampf(maxf(_flash_t, 0.0) / FLASH_TIME, 0.0, 1.0)
	_set_flash(amount)
	if _flash_t <= 0.0:
		_set_flash(0.0)

## 头顶血条：受损后才懒构建，Sprite3D 自带 billboard 始终面向相机
func _build_hp_bar() -> void:
	var tex := _white_texture()
	_hp_bar_bg = Sprite3D.new()
	_hp_bar_bg.texture = tex
	_hp_bar_bg.modulate = Color(0.12, 0.05, 0.05, 0.92)
	_hp_bar_bg.pixel_size = 1.0   # 1×1 白纹理：pixel_size=1 时 scale 直接就是米，血条才看得见
	_hp_bar_bg.scale = Vector3(_hp_bar_w + 0.08, 0.16, 1.0)
	_hp_bar_bg.no_depth_test = true
	_hp_bar_bg.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_hp_bar_bg.visible = false
	add_child(_hp_bar_bg)
	_hp_bar = Sprite3D.new()
	_hp_bar.texture = tex
	_hp_bar.modulate = Color(0.25, 0.9, 0.3)
	_hp_bar.pixel_size = 1.0
	_hp_bar.scale = Vector3(_hp_bar_w, 0.1, 1.0)
	_hp_bar.no_depth_test = true
	_hp_bar.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_hp_bar.visible = false
	add_child(_hp_bar)

func _update_hp_bar() -> void:
	if _hp_bar == null:
		_build_hp_bar()
	var ratio: float = clampf(hp / max_hp, 0.0, 1.0)
	_hp_bar.visible = true
	_hp_bar_bg.visible = true
	_hp_bar_bg.position.y = _bar_h
	# 前景左对齐缩窄：中心随宽度左移，保持左端固定
	_hp_bar.scale.x = _hp_bar_w * ratio
	_hp_bar.position = Vector3(-_hp_bar_w * (1.0 - ratio) * 0.5, _bar_h, 0.0)
	_hp_bar.modulate = _bar_fixed if _bar_fixed.a > 0.0 else (Color(0.25, 0.9, 0.3) if ratio > 0.5 else (Color(1.0, 0.75, 0.2) if ratio > 0.25 else Color(1.0, 0.25, 0.2)))

## 伤害数字：挂到 main 下（尸体 queue_free 不影响飘字），上浮淡出后自动释放
func _spawn_damage_number(amount: float, headshot: bool) -> void:
	var label := Label3D.new()
	label.text = "爆头 " + str(int(round(amount))) if headshot else str(int(round(amount)))
	label.font_size = 48
	label.pixel_size = 0.006
	label.outline_size = 10
	label.modulate = Color(1.0, 0.3, 0.25) if headshot else Color(1.0, 0.95, 0.7)
	label.outline_modulate = Color(0.05, 0.02, 0.02)
	label.no_depth_test = true
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = global_position + Vector3(randf_range(-0.2, 0.2), HP_BAR_HEIGHT + 0.25, randf_range(-0.2, 0.2))
	main_node.add_child(label)
	var tw := main_node.create_tween()
	tw.set_parallel(true)
	tw.tween_property(label, "position:y", label.position.y + 0.9, 0.7)
	tw.tween_property(label, "modulate:a", 0.0, 0.7)
	tw.chain().tween_callback(label.queue_free)

## 1×1 白纹理（血条底图，靠 modulate 染色 + scale 成条）
func _white_texture() -> Texture2D:
	var img := Image.create(1, 1, false, Image.FORMAT_RGBA8)
	img.set_pixel(0, 0, Color.WHITE)
	return ImageTexture.create_from_image(img)

func _apply_anim_rate() -> void:
	if anim != null:
		anim.speed_scale = 1.0

func _play(anim_name: StringName) -> void:
	if anim != null and anim_name in anim.get_animation_list() and anim.current_animation != String(anim_name):
		anim.play(anim_name)

func _play_once(anim_name: StringName) -> void:
	if anim != null and anim_name in anim.get_animation_list():
		anim.play(anim_name)

func _stop_anim() -> void:
	if anim != null:
		anim.stop()
