extends CharacterBody3D
## 沈蔓下车战斗：第三人称肩后视角，鼠标瞄准，左键射击。
## 车顶天窗模式：身体固定在 RV 顶部，只能转身开火（行车中也能用）。
## W/A/S/D 地面移动，Shift 奔跑，Space 跳跃，C 下蹲，R 换弹，1-4 换枪，G 回到驾驶座结束模式。
## 武器数据驱动（res://data/guns.json）：模型/缩放/朝向/射速/弹匣/后坐全在 JSON。

const WALK_SPEED := 4.2
const RUN_SPEED := 6.8
const MOUSE_SENS := 0.0026
const RAY_DIST := 90.0
const GRAVITY := 18.0
const JUMP_VEL := 7.2
const CROUCH_MUL := 0.45
const GUN_POS := Vector3(-0.12, 1.30, 0.33)   # 枪挂点基准（第三人称/车内基准，下蹲时随手下放）
const GUN_POS_PRONE := Vector3(-0.3043, 0.1447, 0.4909)   # 免费卧姿第 0 帧右手 grip 关节实测位置
const FPS_EYE := 1.62        # 站立眼高
const FPS_EYE_CROUCH := 1.05 # 下蹲眼高
const FPS_EYE_PRONE := 0.56  # 与站立视角一致：相机高于 M4 枪线约 0.16m
const FPS_ARM_STRETCH := 1.10  # 第一人称轻微补臂展；过大非均匀缩放会让前臂/手变形

enum Mode { ON_FOOT, SUNROOF, RV_WALK }

var main_node: Node   # duck-typed：调用 main/hud 上动态解析的方法
var mode: int = Mode.ON_FOOT
var aim_yaw := 0.0
var aim_pitch := -0.32   # 高位俯视默认下压枪口，准星落在地面战场
var fire_cd := 0.0
var reload_t := 0.0
var hp := 100.0
var model_root: Node3D
var _body_meshes: Array[MeshInstance3D] = []
var muzzle: Node3D
var gun: Node3D          # 当前枪的挂点（grip 对齐点），俯仰/后坐作用在它身上
var _fps_support: Node3D
var _fps_support_pos := Vector3.ZERO
var _fps_gun_pos := GUN_POS
var _fps_left_hand := -1
var _fps_right_hand := -1
var _fps_right_ref := Transform3D.IDENTITY
var _fps_left_ref := Transform3D.IDENTITY
var _fps_arm_refs: Dictionary = {}
var _fps_finger_pose: Dictionary = {}
var _head_meshes: Array[MeshInstance3D] = []   # Hair/Face：第一人称隐藏，避免头发糊在镜头前
var _suppressed := false                        # 车内端枪自动加装消音器
var _cam_bob := Vector2.ZERO                    # 第一人称步伐上下/左右浮动
var _cam_roll := 0.0
var cam: Camera3D
var _camera_arm: SpringArm3D
var _anim: AnimationPlayer
var _cur_anim := ""

## 武器系统：JSON 数据 + 每枪独立余弹
var _guns: Dictionary = {}       # id -> 配置
var _gun_order: Array = []
var _gun_idx := 0
var _ammo_map: Dictionary = {}   # id -> 余弹
var _firing := false             # 左键按住（全自动连发用）
var _grenade_cfg: Dictionary = {}  # guns.json "grenade" 节
var _grenades := 0               # 剩余手雷数

var _r_down := false
var _recoil := 0.0
var fps := false             # 第一人称视角（V / HUD 视角按钮）
var _skel: Skeleton3D        # hero 骨架（FPS 时缩 Head 骨隐头）
var _head_bone := -1
var _hood_bones: Array[int] = []   # 兜帽骨骼：第一人称一并缩零，否则大兜帽会罩住镜头
# 独立 FPS 视角模型：挂在相机下的程序化双臂 + 枪，第一人称替代完整人物手臂（无拉伸、无身体遮挡）
var _fps_rig: Node3D
var _vm_upper: float = 0.28   # 上臂长（_ready 时用 hero 实测骨长覆盖）
var _vm_lower: float = 0.26   # 前臂长
var _vm_r_upper: MeshInstance3D
var _vm_r_lower: MeshInstance3D
var _vm_r_hand: MeshInstance3D
var _vm_l_upper: MeshInstance3D
var _vm_l_lower: MeshInstance3D
var _vm_l_hand: MeshInstance3D
var _vm_coat_mat: StandardMaterial3D
var _vm_skin_mat: StandardMaterial3D
var _vm_active := false
var touch_move := Vector2.ZERO   # HUD 虚拟摇杆输入（-1..1），与键盘并存
var _airborne := false           # 跳跃滞空中（落地才恢复贴地）
var _crouching := false
var _space_down := false
var _c_down := false

## 持枪晃动（sway）：呼吸 + 步伐 bob + 视角惯性滞后，参数见 guns.json "sway" 节
var _sway_cfg: Dictionary = {}
var _sway_t := 0.0
var _look_sway := Vector2.ZERO
var _prev_yaw := 0.0
var _prev_pitch := 0.0
var _bob_phase := 0.0
var _bob_amp := 0.0
var _bob_x := 0.0
var _bob_y := 0.0
var _bob_roll := 0.0
var _breath_y := 0.0
var _breath_roll := 0.0
var _move_speed := 0.0
## 地面手感：柏油/碎石/草地不同的步伐幅度与脚下沉降
var _ground_bob := 1.0
var _ground_sink := 0.0
var _ground_sink_target := 0.0
## 静止手持飘移（低频平滑漂移，区别于呼吸）
var _drift_t := 0.0
var _hand_drift := Vector2.ZERO
## 武器惯性：急停/转向时枪身慢半拍
var _inertia := Vector2.ZERO
var _prev_local_vel := Vector3.ZERO
## 拉栓/套筒行程与开火屏幕冲击
var _bolt_t := 0.0
var _bolt_dur := 0.0
var _cam_kick := 0.0
var _cam_kick_vel := 0.0
var _fov_kick := 0.0

## 瞄准与动作表现（参数见 guns.json ads/anim 节）：右键 ADS、开火上抬、换弹/换枪程序动画、抛壳
var _ads_cfg: Dictionary = {}
var _anim_cfg: Dictionary = {}
var _ads := false
var _ads_t := 0.0        # 0..1 ADS 过渡（线性时间）
var _ads_raw := 0.0      # 线性插值进度，_ads_t 为曲线缓动后的可视值
var _kick := 0.0         # 开火累积上抬（弧度），指数回正
var _fire_shake := 0.0   # 开火瞬间镜头轻抖
var _switch_t := 0.0     # 换枪动作剩余时间
var _reload_p := 0.0     # 换弹进度 0..1，sin 包络驱动枪身下沉
var _eject_t := 0.0
var _shells: Array = []
var _shell_mat: StandardMaterial3D

func setup(main: Node, m: int) -> void:
	main_node = main
	mode = m

func _ready() -> void:
	# 车内/车顶玩家不参与房车碰撞，避免房车把自己的玩家胶囊当障碍；车内只检测独立内饰层
	collision_layer = 1 if mode == Mode.ON_FOOT else 0
	collision_mask = main_node.INTERIOR_COLLISION_LAYER if mode == Mode.RV_WALK else 1
	floor_snap_length = 0.5
	if mode == Mode.RV_WALK:
		# 玩家已作为房车子节点随父节点移动，不能再叠加移动平台速度
		platform_floor_layers = 0
	# 车内胶囊略收窄，保证中央过道可通行；车外与丧尸同款尺寸
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.24 if mode == Mode.RV_WALK else 0.35
	cap.height = 1.5
	col.shape = cap
	col.position.y = 0.75
	add_child(col)
	# 主角 GLB（脚底 y=0，真实米数 scale=1）；战斗态自管 aim/walk/run，关掉活感插播
	var made := CharUtil.instantiate("hero", "aim", {}, false)
	model_root = made["node"]
	_anim = made["anim"]
	for a in ["aim", "walk", "run", "crouch", "prone"]:
		_anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	_anim.get_animation("jump").loop_mode = Animation.LOOP_NONE
	add_child(model_root)
	# 第三人称保留完整服装；车顶第一人称再统一隐藏自身网格，避免低机位穿模
	for mesh in model_root.find_children("*", "MeshInstance3D", true, false):
		_body_meshes.append(mesh)
		if (mesh as Node).name in ["Hair", "Face"]:
			_head_meshes.append(mesh)
	# 武器数据
	var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://data/guns.json"))
	_guns = parsed["guns"]
	_gun_order = parsed["order"]
	_sway_cfg = parsed.get("sway", {})
	_ads_cfg = parsed.get("ads", {})
	_anim_cfg = parsed.get("anim", {})
	_grenade_cfg = parsed.get("grenade", {})
	_grenades = int(_grenade_cfg.get("count", 0))
	for id in _gun_order:
		_ammo_map[id] = int(_guns[id]["mag_size"])
	# 枪挂点：位置按 aim 动作双手实测对位；grip 点对齐到这里
	gun = Node3D.new()
	gun.position = GUN_POS
	model_root.add_child(gun)
	# FPS 全身：记录 Head 骨，第一人称时缩零隐藏头/发（身体与持枪手臂保持可见）
	var skels := model_root.find_children("*", "Skeleton3D", true, false)
	if not skels.is_empty():
		_skel = skels[0]
		_head_bone = _skel.find_bone("J_Bip_C_Head")
		for bi in _skel.get_bone_count():
			if String(_skel.get_bone_name(bi)).contains("Hood"):
				_hood_bones.append(bi)
		_skel.pose_updated.connect(_on_pose_updated)
		# 复用同一人物骨架的 drive 指骨屈曲；记录 aim 手骨基准供 FPS 双手贴枪
		var drive_pose: Dictionary = {}
		_anim.play("drive")
		_anim.advance(0.0)
		for side in ["L", "R"]:
			for finger in ["Index", "Middle", "Ring", "Little", "Thumb"]:
				for joint in [1, 2, 3]:
					var bone := _skel.find_bone("J_Bip_%s_%s%d" % [side, finger, joint])
					drive_pose[bone] = _skel.get_bone_pose_rotation(bone)
		_anim.play("aim")
		_anim.advance(0.0)
		for bone in drive_pose:
			var aim_rot := _skel.get_bone_pose_rotation(bone)
			var delta: Quaternion = aim_rot.inverse() * drive_pose[bone]
			_fps_finger_pose[bone] = (aim_rot * delta * Quaternion().slerp(delta, 0.6)).normalized()
		_skel.force_update_all_bone_transforms()
		_fps_left_hand = _skel.find_bone("J_Bip_L_Hand")
		_fps_right_hand = _skel.find_bone("J_Bip_R_Hand")
		_fps_left_ref = model_root.global_transform.affine_inverse() * _skel.global_transform * _skel.get_bone_global_pose(_fps_left_hand)
		_fps_right_ref = model_root.global_transform.affine_inverse() * _skel.global_transform * _skel.get_bone_global_pose(_fps_right_hand)
		for side in ["L", "R"]:
			var upper := _skel.find_bone("J_Bip_%s_UpperArm" % side)
			var lower := _skel.find_bone("J_Bip_%s_LowerArm" % side)
			var hand := _fps_left_hand if side == "L" else _fps_right_hand
			var model_inv := model_root.global_transform.affine_inverse()
			var upper_ref := model_inv * _skel.global_transform * _skel.get_bone_global_pose(upper)
			var lower_ref := model_inv * _skel.global_transform * _skel.get_bone_global_pose(lower)
			var hand_ref := _fps_left_ref if side == "L" else _fps_right_ref
			_fps_arm_refs[side] = {
				"upper": upper, "lower": lower, "hand": hand,
				"upper_ref": upper_ref, "lower_ref": lower_ref,
				"upper_axis": (upper_ref.basis.inverse() * (lower_ref.origin - upper_ref.origin)).normalized(),
				"lower_axis": (lower_ref.basis.inverse() * (hand_ref.origin - lower_ref.origin)).normalized(),
				"upper_length": upper_ref.origin.distance_to(lower_ref.origin),
				"lower_length": lower_ref.origin.distance_to(hand_ref.origin),
			}
	# 用 hero 实测骨长驱动独立 FPS 手臂，保证比例与角色一致
	if _fps_arm_refs.has("R"):
		_vm_upper = float(_fps_arm_refs["R"]["upper_length"])
		_vm_lower = float(_fps_arm_refs["R"]["lower_length"])
	_equip_current()
	cam = Camera3D.new()
	cam.fov = 68.0
	cam.near = 0.16   # 第一人称裁掉贴脸的兜帽/衣领内壁，枪与手在 0.3m 外不受影响
	cam.current = false
	add_child(cam)
	_build_fps_viewmodel()
	# 下车第三人称使用原生伸缩臂；相机仍由玩家脚本控制，车内/车顶专用机位不受影响
	_camera_arm = SpringArm3D.new()
	_camera_arm.spring_length = 4.5
	_camera_arm.margin = 0.2
	_camera_arm.collision_mask = 1
	_camera_arm.add_excluded_object(get_rid())
	var arm_shape := SphereShape3D.new()
	arm_shape.radius = 0.2
	_camera_arm.shape = arm_shape
	add_child(_camera_arm)

## 当前枪配置
func _cfg() -> Dictionary:
	return _guns[_gun_order[_gun_idx]]

func ammo() -> int:
	return _ammo_map[_gun_order[_gun_idx]]

## 装备当前枪：清旧模型，按 JSON 实例化 GLB（grip 对齐挂点、muzzle 定位）
func _equip_current() -> void:
	for c in gun.get_children():
		c.queue_free()
	var cfg := _cfg()
	var packed: PackedScene = load(cfg["model"])
	var wm: Node3D = packed.instantiate()
	var sc: float = cfg["scale"]
	wm.scale = Vector3.ONE * sc
	var rd: Array = cfg["rot_deg"]
	wm.rotation_degrees = Vector3(rd[0], rd[1], rd[2])
	var grip: Array = cfg["grip"]
	wm.position = -(Basis.from_euler(wm.rotation) * Vector3(grip[0], grip[1], grip[2])) * sc
	gun.add_child(wm)
	muzzle = Node3D.new()
	var mz: Array = cfg["muzzle"]
	var mz_v := Vector3(mz[0], mz[1], mz[2])
	muzzle.position = mz_v
	wm.add_child(muzzle)
	# 车内端枪加装消音器：沿枪管方向套在枪口，出膛点顺延到消音器前端
	_suppressed = mode == Mode.RV_WALK
	if _suppressed:
		# 所有枪械在挂点空间里枪管都朝 +Z（模型自带旋转已在 wm 上抵消）
		var barrel := Vector3(0, 0, 1)
		var sup_len := 1.8
		var sup := MeshInstance3D.new()
		var sup_mesh := CylinderMesh.new()
		sup_mesh.top_radius = 0.26
		sup_mesh.bottom_radius = 0.26
		sup_mesh.height = sup_len
		sup.mesh = sup_mesh
		var sup_mat := StandardMaterial3D.new()
		sup_mat.albedo_color = Color(0.09, 0.09, 0.10)
		sup_mat.metallic = 0.55
		sup_mat.roughness = 0.45
		sup.material_override = sup_mat
		sup.basis = Basis(Vector3.RIGHT, PI * 0.5)
		sup.position = mz_v + barrel * (sup_len * 0.5 - 0.25)
		wm.add_child(sup)
		muzzle.position = mz_v + barrel * (sup_len - 0.25)
	# 去掉模型自带的 GPS/弹药箱/弹链等外挂杂物，只保留枪体与瞄具
	for p in ["gps", "bullets", "belt"]:
		var part := wm.find_child(p, true, false)
		if part is Node3D:
			part.visible = false
	# 完整人物双手跟随枪挂点：右手保持原生握把关系，左手对齐护木
	_fps_support = Node3D.new()
	var support_pos: Array = cfg["fps_support"]
	_fps_support_pos = Vector3(support_pos[0], support_pos[1], support_pos[2])
	_fps_support.position = _fps_support_pos
	var fps_pos: Array = cfg.get("fps_pos", [GUN_POS.x, GUN_POS.y, GUN_POS.z])
	_fps_gun_pos = Vector3(fps_pos[0], fps_pos[1], fps_pos[2])
	gun.add_child(_fps_support)
	_fps_support.basis = gun.global_transform.basis.inverse() * model_root.global_transform.basis * _fps_left_ref.basis
	main_node.hud.set_combat_gun(cfg["name"], ammo(), int(cfg["mag_size"]))
	main_node.hud.set_combat_grenades(_grenades)

## 切换武器（数字键直选 / HUD 按钮循环）
func switch_gun(idx: int) -> void:
	if idx == _gun_idx or idx < 0 or idx >= _gun_order.size():
		return
	_gun_idx = idx
	reload_t = 0.0
	_switch_t = float(_anim_cfg.get("switch_time", 0.16))
	_equip_current()
	main_node.sfx.play("reload", 1.3)
	main_node.hud.toast(_cfg()["name"])

func switch_gun_next() -> void:
	switch_gun((_gun_idx + 1) % _gun_order.size())

func _enter() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_crouching = false
	_airborne = false
	cam.current = true
	if mode == Mode.RV_WALK:
		cam.fov = 86.0   # 车内广角：狭长空间显大
		_set_head_visible(false)
		main_node.hud.set_rv_walk_active(true)
	else:
		main_node.hud.set_combat_active(true, ammo(), hp)
	_equip_current()
	_sync_fps_visibility()

func _exit() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	cam.current = false
	cam.fov = 68.0
	_firing = false
	_ads = false
	_ads_t = 0.0
	_ads_raw = 0.0
	_kick = 0.0
	_fire_shake = 0.0
	_cam_kick = 0.0
	_cam_kick_vel = 0.0
	_fov_kick = 0.0
	_bolt_t = 0.0
	if fps:
		toggle_fps()
	if mode == Mode.RV_WALK:
		_set_head_visible(true)
		if _skel != null:
			_skel.set_bone_pose_scale(_head_bone, Vector3.ONE)
		main_node.hud.set_rv_walk_active(false)
	else:
		main_node.hud.set_combat_active(false, ammo(), hp)

## 第一/第三人称切换：FPS 沿用完整人物，仅隐藏头/发，避免切到独立手臂模型
func toggle_fps(force := false) -> void:
	if mode == Mode.RV_WALK and not force:
		return
	fps = not fps
	if fps:
		aim_pitch = 0.0
	_skel.set_bone_pose_scale(_head_bone, Vector3.ZERO if fps else Vector3.ONE)
	if not fps:
		_skel.clear_bones_global_pose_override()
	for mesh in _body_meshes:
		mesh.visible = not (fps and mode == Mode.SUNROOF)
	_set_head_visible(not fps)
	main_node.hud.toast("第一人称" if fps else "第三人称")
	_sync_fps_visibility()

## 车内行走强制第一人称；第一人称统一隐藏头发/面部并压低头部
func _first_person() -> bool:
	return fps or mode == Mode.RV_WALK

func _set_head_visible(v: bool) -> void:
	for mesh in _head_meshes:
		mesh.visible = v

## FPS 期间每帧覆盖头骨与指骨（动画会重写 pose，须在 pose_updated 后处理）
func _on_pose_updated() -> void:
	if not _first_person():
		return
	_skel.set_bone_pose_scale(_head_bone, Vector3.ZERO)
	for hb in _hood_bones:
		_skel.set_bone_pose_scale(hb, Vector3.ZERO)
	for bone in _fps_finger_pose:
		_skel.set_bone_pose_rotation(bone, _fps_finger_pose[bone])

func _unhandled_input(event: InputEvent) -> void:
	var pitch_hi := 1.35 if fps else 0.35   # FPS 允许抬头看天
	var pitch_lo := -0.55 if mode == Mode.SUNROOF else -1.35   # 车顶卧姿压低枪口有下限，防穿车顶
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		aim_yaw -= event.relative.x * MOUSE_SENS
		aim_pitch = clampf(aim_pitch - event.relative.y * MOUSE_SENS, pitch_lo, pitch_hi)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_firing = event.pressed
		if event.pressed:
			_try_fire()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		set_ads(event.pressed)
	elif event is InputEventScreenDrag:
		# 触屏右半屏拖动瞄准（摇杆区事件已被 HUD 消费，到不了这里）
		aim_yaw -= event.relative.x * MOUSE_SENS * 1.6
		aim_pitch = clampf(aim_pitch - event.relative.y * MOUSE_SENS * 1.6, pitch_lo, pitch_hi)
	elif event is InputEventKey and event.pressed and not event.echo:
		# 数字键 1-4 直选武器
		if event.keycode >= KEY_1 and event.keycode <= KEY_4:
			switch_gun(int(event.keycode - KEY_1))
		elif event.keycode == KEY_V:
			toggle_fps()
		elif event.keycode == KEY_X:
			throw_grenade()

## HUD 开火按钮：按下开火（半自动单发、全自动按住连发），松开停火
func press_fire() -> void:
	_firing = true
	_try_fire()

func release_fire() -> void:
	_firing = false

## HUD 换弹按钮（R 键路径复用）
func reload() -> void:
	if ammo() < int(_cfg()["mag_size"]) and reload_t == 0.0:
		reload_t = float(_cfg()["reload_time"])
		main_node.sfx.play("reload", 1.05)
		main_node.hud.toast("换弹中……")

func _physics_process(delta: float) -> void:
	if main_node == null or main_node.game_over:
		return
	fire_cd = maxf(0.0, fire_cd - delta)
	reload_t = maxf(0.0, reload_t - delta)
	if reload_t == 0.0 and ammo() == 0 and fire_cd == 0.0:
		_finish_reload()
	# 动作表现：ADS 过渡、后坐回正、换枪计时、换弹包络、抛壳飞行
	_switch_t = maxf(0.0, _switch_t - delta)
	_ads_raw = move_toward(_ads_raw, 1.0 if _ads else 0.0, delta / maxf(0.01, float(_ads_cfg.get("in" if _ads else "out", 0.15))))
	_ads_t = _ads_ease(_ads_raw)
	_kick = lerpf(_kick, 0.0, clampf(delta * float(_anim_cfg.get("kick_recover", 7.0)), 0.0, 1.0))
	_fire_shake = maxf(0.0, _fire_shake - delta * 4.5)
	# 开火屏幕冲击：短促后退位移 + 阻尼回弹 + 轻微广角
	_cam_kick_vel += (-_cam_kick * 120.0 - _cam_kick_vel * 18.0) * delta
	_cam_kick = maxf(0.0, _cam_kick + _cam_kick_vel * delta)
	_fov_kick = lerpf(_fov_kick, 0.0, clampf(delta * 9.0, 0.0, 1.0))
	_bolt_t = maxf(0.0, _bolt_t - delta)
	_reload_p = (1.0 - reload_t / maxf(0.01, float(_cfg()["reload_time"]))) if reload_t > 0.0 else 0.0
	_eject_t = maxf(0.0, _eject_t - delta)
	_update_shells(delta)
	# 全自动：按住左键持续开火
	if _firing and bool(_cfg()["auto"]):
		_try_fire()
	# G/T 撤离由 main 统一处理（同时负责开关）；R：换弹
	var rk := _key_down(KEY_R)
	if rk and not _r_down:
		reload()
	_r_down = rk
	var sk := _key_down(KEY_SPACE)
	if sk and not _space_down:
		jump()
	_space_down = sk
	var ck := _key_down(KEY_C)
	if ck and not _c_down:
		toggle_crouch()
	_c_down = ck
	if mode == Mode.RV_WALK:
		_move_rv(delta)
		main_node.hud.set_rv_walk_fire_enabled(_near_rv_port())
	elif mode == Mode.ON_FOOT:
		_move_foot(delta)
	else:
		# 房车先完成物理移动，再在同一物理帧锚定车顶并更新相机，避免渲染帧二次改位置
		position = main_node.rv.to_global(main_node.ROOF_ACCESS_POS)
		_move_speed = 0.0
		velocity = Vector3.ZERO
		move_and_slide()
		if _cur_anim != "prone":
			_cur_anim = "prone"
			_anim.play("prone", 0.15)
	_update_sway(delta)
	_aim_and_camera(delta)

## 物理键位 + 逻辑键位双通道：远程串流注入的键事件通常只带逻辑键码
static func _key_down(k: int) -> bool:
	return Input.is_physical_key_pressed(k) or Input.is_key_pressed(k)

## 右键 ADS：收窄视野、枪身向中线靠、晃动与移速衰减；车内行走禁用
func set_ads(v: bool) -> void:
	if mode == Mode.RV_WALK:
		return
	_ads = v

## 车内行走：输入在 rv 本地空间解算，转换成世界速度后由物理引擎碰撞；地板顶 y=-0.4，车头 -Z
func _move_rv(delta: float) -> void:
	var input := Vector2.ZERO
	if _key_down(KEY_W) or _key_down(KEY_UP):
		input.y -= 1.0
	if _key_down(KEY_S) or _key_down(KEY_DOWN):
		input.y += 1.0
	if _key_down(KEY_A) or _key_down(KEY_LEFT):
		input.x -= 1.0
	if _key_down(KEY_D) or _key_down(KEY_RIGHT):
		input.x += 1.0
	input += touch_move
	var yaw_basis := Basis(Vector3.UP, aim_yaw)
	var dir := yaw_basis * Vector3(input.x, 0, input.y)
	_move_speed = WALK_SPEED * 0.55 if dir.length() > 0.01 else 0.0
	var local_velocity := dir.normalized() * _move_speed if dir.length() > 0.01 else Vector3.ZERO
	var world_velocity: Vector3 = main_node.rv.global_transform.basis * local_velocity
	velocity.x = world_velocity.x
	velocity.z = world_velocity.z
	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= GRAVITY * delta
	move_and_slide()
	# 车内行走恒第一人称：锁端枪姿势，避免手臂摆动脱离枪挂点
	if _cur_anim != "aim":
		_cur_anim = "aim"
		_anim.play("aim", 0.15)

## 跳跃（Space / HUD 跳跃按钮）：滞空期间禁用下蹲
func jump() -> void:
	if mode != Mode.ON_FOOT or _airborne:
		return
	_crouching = false
	_airborne = true
	velocity.y = JUMP_VEL

## 下蹲切换（C / HUD 下蹲按钮）
func toggle_crouch() -> void:
	if mode != Mode.ON_FOOT or _airborne:
		return
	_crouching = not _crouching

func _move_foot(delta: float) -> void:
	var input := Vector2.ZERO
	if _key_down(KEY_W) or _key_down(KEY_UP):
		input.y -= 1.0
	if _key_down(KEY_S) or _key_down(KEY_DOWN):
		input.y += 1.0
	if _key_down(KEY_A) or _key_down(KEY_LEFT):
		input.x -= 1.0
	if _key_down(KEY_D) or _key_down(KEY_RIGHT):
		input.x += 1.0
	# 触屏摇杆输入叠加，推满自动奔跑（下蹲时强制慢走；ADS 禁冲刺）
	input += touch_move
	var sprinting := (_key_down(KEY_SHIFT) or touch_move.length() > 0.85) and not _crouching and _ads_t < 0.5
	var spd := RUN_SPEED if sprinting else WALK_SPEED
	if _crouching:
		spd *= CROUCH_MUL
	spd *= lerpf(1.0, float(_ads_cfg.get("move_mul", 0.62)), _ads_t)
	var yaw_basis := Basis(Vector3.UP, aim_yaw)
	var dir := yaw_basis * Vector3(input.x, 0, input.y)
	_move_speed = spd if dir.length() > 0.01 else 0.0
	if dir.length() > 0.01:
		dir = dir.normalized()
	velocity.x = dir.x * spd
	velocity.z = dir.z * spd
	if is_on_floor() and not _airborne:
		velocity.y = 0.0
	else:
		velocity.y -= GRAVITY * delta
	move_and_slide()
	# 落地完全由 CharacterBody3D 碰撞判定；走离实体边缘时保留重力自然下落
	if _airborne and is_on_floor():
		velocity.y = 0.0
		_airborne = false
	# 下蹲时枪挂点下放在 _apply_gun 统一处理
	# 模型朝瞄准方向（GLB 正面朝 +Z，瞄准基准是 -Z，故补 180°）
	model_root.rotation.y = aim_yaw + PI
	# 动画优先级：跳跃 > 下蹲 > 走/跑 > 端枪戒备（变化才播，0.15s 融合）；第一人称锁端枪避免手离枪
	var want := "aim"
	if not fps:
		if dir.length() > 0.01:
			want = "run" if sprinting else "walk"
		if _crouching:
			want = "crouch"
		if _airborne:
			want = "jump"
	if want != _cur_anim:
		_cur_anim = want
		_anim.play(want, 0.15)

## ADS 曲线：线性进度映射为 S 形缓动，起手快、收束稳；curve 0 保留线性
func _ads_ease(t: float) -> float:
	var k := clampf(float(_ads_cfg.get("curve", 1.0)), 0.0, 1.0)
	var s := t * t * (3.0 - 2.0 * t)
	return lerpf(t, s, k)

## 脚下地面判定：柏油 / 碎石路肩 / 草地各自有不同的 bob 幅度与下沉量（边界平滑混合）
func _update_ground_feel(delta: float) -> void:
	var d: float = absf(global_position.x - float(main_node.road_x(global_position.z)))
	var road_half := float(main_node.ROAD_HALF)
	var asphalt := 1.0 - smoothstep(road_half - 0.8, road_half + 1.2, d)
	var grass := smoothstep(20.0, 23.5, d)
	var gravel := clampf(1.0 - asphalt - grass, 0.0, 1.0)
	var gcfg: Dictionary = _sway_cfg.get("ground", {})
	var a: Dictionary = gcfg.get("asphalt", {})
	var g: Dictionary = gcfg.get("gravel", {})
	var s: Dictionary = gcfg.get("grass", {})
	var bob_target := asphalt * float(a.get("bob", 0.82)) + gravel * float(g.get("bob", 1.0)) + grass * float(s.get("bob", 1.18))
	var sink_target := asphalt * float(a.get("sink", 0.004)) + gravel * float(g.get("sink", 0.010)) + grass * float(s.get("sink", 0.016))
	_ground_bob = lerpf(_ground_bob, bob_target, clampf(delta * 7.0, 0.0, 1.0))
	_ground_sink_target = lerpf(_ground_sink_target, sink_target, clampf(delta * 7.0, 0.0, 1.0))

## 持枪晃动解算：呼吸（双频正弦）+ 步伐 bob（Lissajous）+ 视角惯性滞后 + 静止手持飘移
func _update_sway(delta: float) -> void:
	_sway_t += delta
	_drift_t += delta
	_update_ground_feel(delta)
	# 步伐幅度按移动速度渐变（起跑快淡入、停下慢淡出）
	var target_amp := clampf(_move_speed / WALK_SPEED, 0.0, 1.0)
	_bob_amp = lerpf(_bob_amp, target_amp, delta * (5.0 if target_amp > _bob_amp else 3.0))
	var freq := 1.55 + 0.85 * clampf(_move_speed / RUN_SPEED, 0.0, 1.0)
	_bob_phase += delta * TAU * freq
	_bob_x = cos(_bob_phase) * float(_sway_cfg.get("bob_x", 0.0075)) * _bob_amp * _ground_bob
	_bob_y = sin(_bob_phase * 2.0) * float(_sway_cfg.get("bob_y", 0.006)) * _bob_amp * _ground_bob
	_bob_roll = cos(_bob_phase) * float(_sway_cfg.get("bob_roll", 0.008)) * _bob_amp * _ground_bob
	# 呼吸：移动时减弱 70%，原地端枪时最明显
	var br := (sin(_sway_t * 1.35) * 0.6 + sin(_sway_t * 2.13 + 1.7) * 0.4) * (1.0 - _bob_amp * 0.7)
	_breath_y = br * float(_sway_cfg.get("breath_y", 0.004))
	_breath_roll = br * float(_sway_cfg.get("breath_roll", 0.0015))
	# 静止手持飘移：低频双正弦，无规律但不抖，移动时淡出
	var idle := clampf(1.0 - _bob_amp * 1.6, 0.0, 1.0)
	var dx := sin(_drift_t * 0.57) * 0.6 + sin(_drift_t * 1.13 + 2.0) * 0.4
	var dy := sin(_drift_t * 0.71 + 1.1) * 0.6 + sin(_drift_t * 1.47 + 0.3) * 0.4
	_hand_drift = Vector2(dx, dy) * idle
	# 武器惯性：按相机朝向把速度变化分解为左右/前后滞后，急停时枪先向前冲再回位
	var local_vel: Vector3 = Basis(Vector3.UP, aim_yaw).inverse() * velocity
	var acc := (local_vel - _prev_local_vel) / maxf(delta, 0.001)
	_prev_local_vel = local_vel
	var icfg: Dictionary = _sway_cfg.get("inertia", {})
	var lag_target := Vector2(-acc.x, -acc.z) * float(icfg.get("pos", 0.004))
	var lag_max := float(icfg.get("max", 0.05))
	lag_target = lag_target.clamp(Vector2(-lag_max, -lag_max), Vector2(lag_max, lag_max))
	_inertia = _inertia.lerp(lag_target, clampf(delta * float(icfg.get("recover", 9.0)), 0.0, 1.0))
	# 视角惯性：枪滞后于视线，转头/抬枪时枪口先甩后收
	var dyaw := aim_yaw - _prev_yaw
	var dpitch := aim_pitch - _prev_pitch
	_prev_yaw = aim_yaw
	_prev_pitch = aim_pitch
	_look_sway.x = clampf(_look_sway.x - dyaw * float(_sway_cfg.get("look_yaw", 0.9)), -float(_sway_cfg.get("look_max_x", 0.07)), float(_sway_cfg.get("look_max_x", 0.07)))
	_look_sway.y = clampf(_look_sway.y + dpitch * float(_sway_cfg.get("look_pitch", 0.7)), -float(_sway_cfg.get("look_max_y", 0.05)), float(_sway_cfg.get("look_max_y", 0.05)))
	_look_sway = _look_sway.lerp(Vector2.ZERO, delta * float(_sway_cfg.get("look_recover", 8.0)))
	# ADS 时晃动整体收敛，瞄准更稳
	var sway_mul := lerpf(1.0, float(_ads_cfg.get("sway_scale", 0.28)), _ads_t)
	_bob_x *= sway_mul
	_bob_y *= sway_mul
	_bob_roll *= sway_mul
	_breath_y *= sway_mul
	_breath_roll *= sway_mul
	_hand_drift *= sway_mul
	_inertia *= sway_mul
	_look_sway *= sway_mul
	# 第一人称步伐浮动：镜头上下起伏 + 轻微侧移与翻滚，和枪身 bob 同相位；不同地面下沉量不同
	var cam_on := 1.0 if _first_person() else 0.0
	_ground_sink = _ground_sink_target * _bob_amp * cam_on * maxf(0.0, -sin(_bob_phase * 2.0))
	_cam_bob.y = sin(_bob_phase * 2.0) * _bob_amp * 0.016 * cam_on - _ground_sink
	_cam_bob.x = cos(_bob_phase) * _bob_amp * 0.010 * cam_on
	_cam_roll = cos(_bob_phase) * _bob_amp * 0.007 * cam_on

## 0..1 区间内的单峰包络（用于换弹/拉栓分阶段动作）
func _window(p: float, a: float, b: float) -> float:
	if p <= a or p >= b or b <= a:
		return 0.0
	return sin(PI * (p - a) / (b - a))

## 换弹节奏：先压枪下沉、中段换弹匣、末段拉栓/推套筒，三个阶段分开驱动
func _reload_pose() -> Dictionary:
	var p := clampf(_reload_p, 0.0, 1.0)
	return {
		"env": smoothstep(0.0, 0.16, p) * (1.0 - smoothstep(0.78, 1.0, p)),
		"mag": _window(p, 0.36, 0.64),
		"bolt": _window(p, 0.66, 0.94),
	}

## 统一写枪挂点姿态：后坐 + 开火上抬 + sway + ADS 靠中 + 换弹/换枪/跑动程序动画
func _apply_gun(delta: float) -> void:
	_recoil = maxf(0.0, _recoil - delta * 6.0)
	var view_pitch := aim_pitch + _kick
	var base_pos: Vector3 = GUN_POS_PRONE if mode == Mode.SUNROOF else GUN_POS
	if _first_person() and mode != Mode.SUNROOF:
		base_pos = _fps_gun_pos
	if mode == Mode.ON_FOOT and _ads_t > 0.0:
		var ap: Array = _ads_cfg.get("pos", [-0.10, 1.24, 0.24])
		base_pos = base_pos.lerp(Vector3(ap[0], ap[1], ap[2]), _ads_t)
	# 换弹分阶段：整体下沉 → 换弹匣顿挫 → 拉栓/套筒行程；换枪起手重压后抬回；跑动低持侧倾
	var rp := _reload_pose()
	var reload_env: float = rp["env"]
	var mag_env: float = rp["mag"]
	var bolt_env: float = rp["bolt"]
	if _fps_support != null:
		_fps_support.position = _fps_support_pos + Vector3(-0.02, -0.15, 0.07) * reload_env + Vector3(0.0, -0.035, 0.05) * mag_env
	var switch_env := 0.0
	var switch_time := float(_anim_cfg.get("switch_time", 0.16))
	if _switch_t > 0.0 and switch_time > 0.0:
		switch_env = _switch_t / switch_time
	var run_env := 0.0
	if mode == Mode.ON_FOOT:
		run_env = clampf((_move_speed - WALK_SPEED * 1.05) / maxf(0.01, RUN_SPEED - WALK_SPEED * 1.05), 0.0, 1.0) * (1.0 - _ads_t)
	var dip := reload_env * float(_anim_cfg.get("reload_dip", 0.16)) + mag_env * float(_anim_cfg.get("mag_bump", 0.035)) + switch_env * 0.22 + run_env * float(_anim_cfg.get("run_drop", 0.10))
	# 拉栓/套筒：开火后的短促行程，以及换弹末段的手动上膛
	var bolt_cfg: Dictionary = _cfg().get("bolt", {})
	var bolt_shot := 0.0
	if _bolt_dur > 0.0 and _bolt_t > 0.0:
		bolt_shot = _bolt_t / _bolt_dur
	var bolt_dist := float(bolt_cfg.get("pull", _anim_cfg.get("bolt_pull", 0.03)))
	var bolt_pull := (bolt_shot + bolt_env) * bolt_dist
	gun.rotation.x = -view_pitch - _recoil * 0.22 + _look_sway.y + run_env * 0.25 + bolt_env * 0.04
	# 第一人称枪在视线右侧，向内收敛少量，让枪口对齐准星而不是平行外偏
	gun.rotation.y = _look_sway.x + (0.19 if _first_person() and mode != Mode.SUNROOF else 0.0)
	gun.rotation.z = _bob_roll + _look_sway.x * 0.3 + _breath_roll + reload_env * float(_anim_cfg.get("reload_roll", 0.55)) + mag_env * 0.16 + bolt_env * 0.06 + run_env * float(_anim_cfg.get("run_tilt", 0.30)) + _hand_drift.x * float(_sway_cfg.get("hand_drift_roll", 0.005)) + _inertia.x * 0.8
	gun.position.x = base_pos.x + _bob_x + _look_sway.x * 0.35 + _hand_drift.x * float(_sway_cfg.get("hand_drift_x", 0.0035)) + _inertia.x * 0.5
	gun.position.z = base_pos.z - _recoil * 0.03 + bolt_pull + _inertia.y * 1.6
	var base_y := base_pos.y
	if mode == Mode.ON_FOOT and _crouching:
		base_y = minf(base_y, 0.99)
	var target_y := base_y + _bob_y + _breath_y - dip - _ground_sink + _hand_drift.y * float(_sway_cfg.get("hand_drift_y", 0.003))
	if mode == Mode.RV_WALK:
		target_y -= 0.21   # 车内把枪与手沉到画面底缘，让出前方过道视野（弹道从相机出，不影响瞄准）
	if mode == Mode.ON_FOOT:
		gun.position.y = lerpf(gun.position.y, target_y, delta * 10.0)
	else:
		gun.position.y = target_y
	_align_fps_hands()
	_update_fps_viewmodel(delta)

## 完整人物双手对齐枪挂点，后坐、换弹和 ADS 时仍保持握把/护木接触（独立 viewmodel 激活时跳过）
func _align_fps_hands() -> void:
	if _vm_active or not _first_person() or mode == Mode.SUNROOF:
		return
	var right_pose := gun.global_transform * Transform3D(Basis(), -GUN_POS) * _fps_right_ref
	_pose_fps_arm("R", right_pose)
	_pose_fps_arm("L", _fps_support.global_transform)

## 两段手臂保持原骨长，只旋转肩/肘/腕，避免直接移动腕骨造成袖口拉皮
func _pose_fps_arm(side: String, target: Transform3D) -> void:
	var ref: Dictionary = _fps_arm_refs[side]
	var root := model_root.global_transform
	var upper_ref: Transform3D = root * ref["upper_ref"]
	var lower_ref: Transform3D = root * ref["lower_ref"]
	var shoulder := upper_ref.origin
	var to_target := target.origin - shoulder
	var upper_length: float = float(ref["upper_length"]) * FPS_ARM_STRETCH
	var lower_length: float = float(ref["lower_length"]) * FPS_ARM_STRETCH
	var dist := clampf(to_target.length(), absf(upper_length - lower_length) + 0.001, upper_length + lower_length - 0.001)
	var dir := to_target.normalized()
	var pole := lower_ref.origin - shoulder
	var bend := (pole - dir * pole.dot(dir)).normalized()
	var along := (upper_length * upper_length + dist * dist - lower_length * lower_length) / (2.0 * dist)
	var height := sqrt(maxf(0.0, upper_length * upper_length - along * along))
	var elbow := shoulder + dir * along + bend * height
	var upper_axis: Vector3 = ref["upper_axis"]
	var lower_axis: Vector3 = ref["lower_axis"]
	var upper_dir := (upper_ref.basis * upper_axis).normalized()
	var lower_dir := (lower_ref.basis * lower_axis).normalized()
	var upper_basis := _stretch_basis((Basis(Quaternion(upper_dir, dir)) * upper_ref.basis).orthonormalized(), upper_axis, FPS_ARM_STRETCH)
	var lower_basis := _stretch_basis((Basis(Quaternion(lower_dir, (target.origin - elbow).normalized())) * lower_ref.basis).orthonormalized(), lower_axis, FPS_ARM_STRETCH)
	var skel_inv := _skel.global_transform.affine_inverse()
	_skel.set_bone_global_pose_override(ref["upper"], skel_inv * Transform3D(upper_basis, shoulder), 1.0, true)
	_skel.set_bone_global_pose_override(ref["lower"], skel_inv * Transform3D(lower_basis, elbow), 1.0, true)
	_skel.set_bone_global_pose_override(ref["hand"], skel_inv * target, 1.0, true)

## 沿骨骼自身轴向拉长（保持粗细），用于第一人称补足握枪臂展
static func _stretch_basis(b: Basis, axis: Vector3, s: float) -> Basis:
	var k := s - 1.0
	var n := axis.normalized()
	var sm := Basis(
		Vector3(1.0 + k * n.x * n.x, k * n.x * n.y, k * n.x * n.z),
		Vector3(k * n.y * n.x, 1.0 + k * n.y * n.y, k * n.y * n.z),
		Vector3(k * n.z * n.x, k * n.z * n.y, 1.0 + k * n.z * n.z))
	return b * sm

## 构建独立 FPS 视角模型：挂在相机下的程序化双臂（第一人称替代完整人物手臂）
func _build_fps_viewmodel() -> void:
	_fps_rig = Node3D.new()
	_fps_rig.name = "fps_rig"
	cam.add_child(_fps_rig)
	_vm_coat_mat = StandardMaterial3D.new()
	_vm_coat_mat.albedo_color = Color(0.07, 0.07, 0.08)
	_vm_coat_mat.roughness = 0.72
	_vm_skin_mat = StandardMaterial3D.new()
	_vm_skin_mat.albedo_color = Color(0.79, 0.63, 0.51)
	_vm_skin_mat.roughness = 0.85
	var mk_limb := func(radius: float, height: float, mat: Material) -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		var cm := CapsuleMesh.new()
		cm.radius = radius
		cm.height = height
		mi.mesh = cm
		mi.material_override = mat
		mi.visible = false
		_fps_rig.add_child(mi)
		return mi
	var mk_hand := func() -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.042
		sm.height = 0.084
		mi.mesh = sm
		mi.material_override = _vm_skin_mat
		mi.visible = false
		_fps_rig.add_child(mi)
		return mi
	_vm_r_upper = mk_limb.call(0.047, _vm_upper, _vm_coat_mat)
	_vm_r_lower = mk_limb.call(0.041, _vm_lower, _vm_coat_mat)
	_vm_r_hand = mk_hand.call()
	_vm_l_upper = mk_limb.call(0.047, _vm_upper, _vm_coat_mat)
	_vm_l_lower = mk_limb.call(0.041, _vm_lower, _vm_coat_mat)
	_vm_l_hand = mk_hand.call()

## 两骨 IK：返回肘位置（肩 S、腕 W、上长 Lu、下长 Ll、pole 弯曲方向）
func _ik_elbow(s: Vector3, w: Vector3, lu: float, ll: float, pole: Vector3) -> Vector3:
	var to := w - s
	var dist := clampf(to.length(), absf(lu - ll) + 0.001, lu + ll - 0.001)
	if dist < 0.001:
		return s
	var dir := to / dist
	var along := (lu * lu + dist * dist - ll * ll) / (2.0 * dist)
	var h := sqrt(maxf(0.0, lu * lu - along * along))
	var proj := pole - dir * pole.dot(dir)
	if proj.length() < 0.001:
		proj = Vector3.UP - dir * dir.y
	proj = proj.normalized()
	return s + dir * along + proj * h

## 每帧把 FPS 双臂对齐到枪（右手握把、左手护木），手臂从相机肩部伸出、无拉伸
func _update_fps_viewmodel(_delta: float) -> void:
	if not _vm_active or _fps_rig == null or gun == null:
		return
	var cam_inv := _fps_rig.global_transform.affine_inverse()
	# 右手腕 = 枪挂点（grip 已对齐到 gun 原点）；左手腕 = 护木 support
	var wr := cam_inv * gun.global_transform
	var wl := wr
	if _fps_support != null:
		wl = cam_inv * _fps_support.global_transform
	var pole := _fps_rig.global_transform.basis.inverse() * Vector3.DOWN
	# 肩部锚点：下压外移，让出画面中央视野；略前伸缩短到枪的距离
	# 车内 fov=86 近处物体显大，肩部再下压让上臂沉到画面底缘外，只露前臂与手
	var in_rv := mode == Mode.RV_WALK
	var sh_y := -0.56 if in_rv else -0.42
	var sh_x := 0.22 if in_rv else 0.24
	var sh_z := -0.10 if in_rv else -0.04
	var sr := Vector3(sh_x, sh_y, sh_z)
	var sl := Vector3(-sh_x, sh_y, sh_z)
	var er := _ik_elbow(sr, wr.origin, _vm_upper, _vm_lower, pole)
	var el := _ik_elbow(sl, wl.origin, _vm_upper, _vm_lower, pole)
	var place := func(mi: MeshInstance3D, a: Vector3, b: Vector3) -> void:
		mi.position = (a + b) * 0.5
		var d := b - a
		if d.length() > 0.001:
			mi.basis = Basis(Quaternion(Vector3.UP, d.normalized()))
	place.call(_vm_r_upper, sr, er)
	place.call(_vm_r_lower, er, wr.origin)
	_vm_r_hand.position = wr.origin
	_vm_r_hand.basis = _vm_r_lower.basis
	place.call(_vm_l_upper, sl, el)
	place.call(_vm_l_lower, el, wl.origin)
	_vm_l_hand.position = wl.origin
	_vm_l_hand.basis = _vm_l_lower.basis

## 第一/第三人称显隐切换：viewmodel 激活时隐藏 hero 全身，反之恢复原逻辑
func _sync_fps_visibility() -> void:
	var use_vm := _first_person() and mode != Mode.SUNROOF
	_vm_active = use_vm
	if _fps_rig != null:
		_fps_rig.visible = use_vm
		for m in [_vm_r_upper, _vm_r_lower, _vm_r_hand, _vm_l_upper, _vm_l_lower, _vm_l_hand]:
			if m != null:
				m.visible = use_vm
	if use_vm:
		for m in _body_meshes:
			m.visible = false
		_set_head_visible(false)
		if _skel != null and _head_bone >= 0:
			_skel.set_bone_pose_scale(_head_bone, Vector3.ZERO)
	else:
		var body_visible := not (fps and mode == Mode.SUNROOF)
		for m in _body_meshes:
			m.visible = body_visible
		_set_head_visible(not fps)
		if _skel != null and _head_bone >= 0:
			_skel.set_bone_pose_scale(_head_bone, Vector3.ONE if not fps else Vector3.ZERO)

## 抛壳：轻量弹壳按抛物线飞出，落地即消失（不用刚体，避免每发创建物理体）
func _eject_shell() -> void:
	if not bool(_anim_cfg.get("eject", true)) or _eject_t > 0.0:
		return
	_eject_t = 0.09
	if _shell_mat == null:
		_shell_mat = StandardMaterial3D.new()
		_shell_mat.albedo_color = Color(0.72, 0.52, 0.2)
		_shell_mat.metallic = 0.35
		_shell_mat.roughness = 0.5
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.007, 0.007, 0.022)
	mi.mesh = bm
	mi.material_override = _shell_mat
	main_node.add_child(mi)
	var right := global_transform.basis.x
	var back := global_transform.basis.z
	mi.global_position = muzzle.global_position + right * 0.12 + Vector3.UP * -0.02 + back * -0.1
	_shells.append({
		"node": mi,
		"vel": right * randf_range(1.6, 2.4) + Vector3.UP * randf_range(1.2, 1.8) + back * randf_range(0.4, 0.9),
		"t": 0.0,
	})

func _update_shells(delta: float) -> void:
	for i in range(_shells.size() - 1, -1, -1):
		var s: Dictionary = _shells[i]
		var node: MeshInstance3D = s["node"]
		var vel: Vector3 = s["vel"]
		s["t"] = float(s["t"]) + delta
		vel.y -= 9.8 * delta
		s["vel"] = vel
		node.global_position += vel * delta
		node.rotate_x(delta * 9.0)
		var gy: float = main_node.ground_height(node.global_position.x, node.global_position.z)
		if node.global_position.y <= gy + 0.02 or float(s["t"]) > 1.6:
			node.queue_free()
			_shells.remove_at(i)

func _aim_and_camera(delta: float) -> void:
	# 身体随瞄准转身（GLB 正面朝 +Z，瞄准基准是 -Z，故补 180°）
	model_root.rotation.y = aim_yaw + PI
	model_root.rotation.x = 0.0
	model_root.position.y = 0.0
	if mode == Mode.RV_WALK:
		# 车内：aim_yaw 是 rv 本地朝向，相机直接用本地变换（车转弯不甩视角）+ 步伐浮动
		var eye := Vector3(_cam_bob.x, FPS_EYE + _cam_bob.y + _breath_y * 1.5, 0)
		var head_basis := Basis(Vector3.UP, aim_yaw) * Basis(Vector3.RIGHT, aim_pitch) * Basis(Vector3.BACK, _cam_roll + _breath_roll)
		cam.transform = Transform3D(head_basis, eye)
		_apply_gun(delta)
		return
	var view_pitch := aim_pitch + _kick
	var cam_basis := Basis(Vector3.UP, aim_yaw)
	var right := cam_basis.x
	var back := cam_basis.z   # 瞄准基准 -Z，+Z 即玩家身后
	if fps:
		# 第一人称：相机贴眼位（下蹲降眼高；车顶卧姿眼位移到前伸的头部），全身可见仅头骨缩零
		var eye_h := FPS_EYE_CROUCH if _crouching else FPS_EYE
		var eye_back := -0.12   # 眼位略前于躯干，避免自己的领口/兜帽挡住镜头（视角模型）
		if mode == Mode.SUNROOF:
			eye_h = FPS_EYE_PRONE
			eye_back = -0.30   # 与站立视角保持相同的枪后距离
		cam.global_position = global_position + Vector3(0, eye_h, 0) + back * eye_back + right * _cam_bob.x + Vector3.UP * (_cam_bob.y + _breath_y * 1.5)
	else:
		if mode == Mode.ON_FOOT:
			# 原生形状扫掠同时处理墙体与身后上坡，命中后自动缩短肩后距离
			_camera_arm.global_transform = Transform3D(cam_basis, global_position + Vector3(0, 3.6, 0))
			cam.global_position = _camera_arm.global_position + back * _camera_arm.get_hit_length()
		else:
			# 车顶卧姿：保留贴近车顶的专用跟拍机位
			cam.global_position = global_position + Vector3(0, 2.2, 0) + back * 3.6
			cam.global_position.y = maxf(cam.global_position.y, main_node.ground_height(cam.global_position.x, cam.global_position.z) + 0.35)
	# 开火冲击：先给相机一点短促后退和上扬，再按弹簧回位（走位时不改变瞄准基准）
	if _cam_kick > 0.0001:
		cam.global_position += back * _cam_kick + Vector3.UP * _cam_kick * 0.3
	var look_dir := (cam_basis * Vector3(0, 0, -1)).rotated(right, view_pitch)
	cam.look_at(cam.global_position + look_dir * 10.0, Vector3.UP)
	if fps and (_cam_roll != 0.0 or _breath_roll != 0.0):
		cam.rotate_object_local(Vector3.FORWARD, _cam_roll + _breath_roll)
	# ADS 收窄视野（S 形曲线）；开火瞬间轻微广角冲击 + 小幅旋转抖动
	cam.fov = lerpf(68.0, float(_ads_cfg.get("fov", 52.0)), _ads_t) + _fov_kick
	if _fire_shake > 0.001:
		cam.rotate_object_local(Vector3.RIGHT, randf_range(-1.0, 1.0) * _fire_shake * 0.4)
		cam.rotate_object_local(Vector3.FORWARD, randf_range(-1.0, 1.0) * _fire_shake * 0.35)
	# 受击/爆炸 trauma 抖动（main 在战斗态持续衰减），平方曲线让轻伤不晃、重伤明显
	var shake: float = main_node.trauma * main_node.trauma
	if shake > 0.0001:
		cam.global_position += Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), 0.0) * 0.03 * shake
		cam.rotate_object_local(Vector3.FORWARD, randf_range(-1.0, 1.0) * 0.035 * shake)
	# 准星扩散：移动晃动与后坐放大，ADS 收拢
	var spread := 1.0 + (_bob_amp * 0.22 + _recoil * 0.22) * (1.0 - _ads_t * 0.6)
	main_node.hud.set_crosshair_spread(spread * lerpf(1.0, 0.7, _ads_t))
	# 枪身随俯仰角指向瞄点，开火瞬间后坐上抬；sway/蹲姿下放统一在 _apply_gun
	_apply_gun(delta)
	main_node.hud.set_combat_aim(look_dir, cam.global_position)

func _near_rv_port() -> bool:
	for p in main_node.RV_PORT_POINTS:
		if position.distance_squared_to(p) <= main_node.RV_PORT_RANGE * main_node.RV_PORT_RANGE:
			return true
	return false

func _try_fire() -> void:
	if mode == Mode.RV_WALK and not _near_rv_port():
		main_node.hud.toast("靠近窗射孔或尾射孔开枪")
		fire_cd = 0.8
		return
	if fire_cd > 0.0 or _switch_t > 0.0:
		return
	var cfg := _cfg()
	if ammo() == 0:
		if reload_t == 0.0:
			reload_t = float(cfg["reload_time"])
			main_node.sfx.play("reload")
			main_node.hud.toast("弹匣空了，换弹……")
		return
	if reload_t > 0.0:
		return
	_ammo_map[_gun_order[_gun_idx]] -= 1
	fire_cd = float(cfg["fire_interval"])
	_recoil = float(cfg["recoil"])
	# 开火上抬累积 + 镜头轻抖 + 抛壳
	_kick = minf(_kick + float(_anim_cfg.get("kick_pitch", 0.018)), float(_anim_cfg.get("kick_max", 0.10)))
	_fire_shake = float(_anim_cfg.get("fire_shake", 0.06))
	# 短促屏幕冲击：相机后坐位移 + 轻微广角，随后弹簧回位
	_cam_kick = maxf(_cam_kick, float(_anim_cfg.get("fire_punch", 0.045)))
	_cam_kick_vel = 0.0
	_fov_kick = maxf(_fov_kick, float(_anim_cfg.get("fire_fov", 1.4)))
	# 半自动枪每发套筒/枪机后坐行程
	var bolt_cfg: Dictionary = _cfg().get("bolt", {})
	if not bool(_cfg()["auto"]):
		_bolt_dur = float(bolt_cfg.get("time", 0.12))
		_bolt_t = _bolt_dur
	_eject_shell()
	main_node.sfx.play("gunshot", 0.9 if _suppressed else 1.0, 0.05, -10.0 if _suppressed else 2.0)
	# 准星收敛弹道：先求相机中心射线目标点，实弹从枪口朝该点飞（排除自身与房车）
	var exclude := [self.get_rid(), main_node.rv.get_rid()]
	var aim_from := cam.global_position
	var aim_dir := -cam.global_transform.basis.z
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(aim_from, aim_from + aim_dir * RAY_DIST)
	q.collide_with_areas = false
	q.exclude = exclude
	var hit := space.intersect_ray(q)
	var target: Vector3 = hit["position"] if hit else aim_from + aim_dir * RAY_DIST
	var muzzle_ws := muzzle.global_position
	var dir := (target - muzzle_ws).normalized()
	# 相机在身后：俯角大时目标点可能落在枪口后方，导致弹道反向，直接沿瞄准方向打
	if dir.dot(aim_dir) < 0.5:
		dir = aim_dir
	main_node.spawn_bullet(muzzle_ws, dir, float(cfg["bullet_speed"]), exclude, float(cfg.get("damage", 1)))
	# 枪声惊动周围尸群
	main_node.alert_gunshot(muzzle_ws)
	main_node.spawn_muzzle_flash(muzzle_ws)
	main_node.hud.set_combat_ammo(ammo(), int(reload_t > 0.0), int(main_node.ammo_reserve))

## X：投掷手雷（抛物线 + 引信爆炸，AOE 杀伤；HUD 余量拼在枪名行尾）
func throw_grenade() -> void:
	if mode == Mode.RV_WALK:
		main_node.hud.toast("车内无法投掷，Q 回驾驶座后下车作战")
		return
	if _grenades <= 0:
		main_node.hud.toast("手雷用完了")
		return
	_grenades -= 1
	# 出手点取枪口，方向沿瞄准、略抬抛角
	var from := muzzle.global_position
	var dir := (-cam.global_transform.basis.z + Vector3.UP * 0.18).normalized()
	main_node.throw_grenade(from, dir, _grenade_cfg)
	main_node.sfx.play("reload", 1.6)   # 拔销脆响
	main_node.hud.set_combat_grenades(_grenades)
	main_node.hud.toast("手雷投出！剩余 %d" % _grenades)

func _finish_reload() -> void:
	var mag := int(_cfg()["mag_size"])
	if ammo() == mag:
		return
	# 从共享备弹领取：有多少装多少，备弹 0 则保持空仓停火
	var take := mini(mag - ammo(), int(main_node.ammo_reserve))
	main_node.ammo_reserve -= float(take)
	_ammo_map[_gun_order[_gun_idx]] = ammo() + take
	main_node.hud.set_combat_ammo(ammo(), 0, int(main_node.ammo_reserve))
	if take <= 0:
		main_node.hud.toast("备弹打光了，回营地复装或搜刮弹药箱")

func take_damage(amount: float, from := Vector3.ZERO) -> void:
	hp = maxf(0.0, hp - amount)
	main_node.add_trauma(0.35)
	main_node.hud.set_combat_hp(hp)
	main_node.hud.flash_damage(amount, from, aim_yaw, global_position)
	if hp <= 0.0:
		main_node.on_player_dead()
