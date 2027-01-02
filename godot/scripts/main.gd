extends Node3D
## 末世：我要当救世主 —— Godot 版主场景（全代码构建，零编辑器依赖）
## 线性驾驶生存：无限公路、丧尸围攻、障碍撞击、物资收集、幸存者招募、昼夜循环。

const RV_SCENE := preload("res://assets/rv/gs_001.glb")
## 灰白装甲 + 金腰线的车壳重绘贴图（离线烘焙，见 tools/bake_grey_hull.gd）
const HULL_SKIN := "res://assets/rv/gs001_hull_grey.png"
const RV_INTERIOR_SCENE := preload("res://assets/rv_interior.glb")
const ZMB_SCENE := preload("res://assets/props/zmb_stand.glb")
const ZMB_SCENE_G := preload("res://assets/props/zmb_stand_g.glb")
const ZMB_SCENE_R := preload("res://assets/props/zmb_ripper.glb")
const WCAR_SCENE := preload("res://assets/props/wcar.glb")
const WTRUCK_SCENE := preload("res://assets/props/wtruck.glb")
const BARRIERS_SCENE := preload("res://assets/props/barriers.glb")
const BARRICADE_SCENE := preload("res://assets/props/barricade.glb")
const FOOD_CRATE_SCENE := preload("res://assets/props/pickup_food.glb")
const SOLAR_PANEL_SCENE := preload("res://assets/props/solar_panel.glb")
const RV_SCRIPT := preload("res://scripts/rv.gd")
const TERRAIN_SCRIPT := preload("res://scripts/terrain.gd")
const ZOMBIE_SCRIPT := preload("res://scripts/zombie.gd")
const RAIDER_SCRIPT := preload("res://scripts/raider.gd")
const HUD_SCRIPT := preload("res://scripts/hud.gd")
const PICKUP_SCRIPT := preload("res://scripts/pickup.gd")
const LOOT_SCRIPT := preload("res://scripts/loot_point.gd")
const SURVIVOR_SCRIPT := preload("res://scripts/survivor.gd")
const ANIMAL_SCRIPT := preload("res://scripts/animal.gd")
const PET_PROP_SCRIPT := preload("res://scripts/pet_prop.gd")
const STORY_SCRIPT := preload("res://scripts/story.gd")
const QUEST_SCRIPT := preload("res://scripts/quest.gd")
const PLAYER_SCRIPT := preload("res://scripts/player.gd")
const MATE_SCRIPT := preload("res://scripts/mate.gd")
const BUILDING_SCENE := preload("res://assets/props/scene_models/building/scene.gltf")
const TREE_SCENE := preload("res://assets/props/scene_models/tree/scene.gltf")
const JUNK_SCENE := preload("res://assets/props/scene_models/container/scene.gltf")
# 工程里早已下好但一直没用的 CC0 实景素材（Poly Haven 1k）：灌木/岩石/枯木/散件
const SHRUB_SCENES := [
	preload("res://assets/sample_road/shrub_03/shrub_03_1k.gltf"),
	preload("res://assets/sample_road/shrub_02/shrub_02_1k.gltf"),
	preload("res://assets/sample_road/shrub_04/shrub_04_1k.gltf"),
]
const ROCK_SCENES := [
	preload("res://assets/sample_road/rock_07/rock_07_1k.gltf"),
	preload("res://assets/sample_road/boulder_01/boulder_01_1k.gltf"),
]
const DEADTRUNK_SCENE := preload("res://assets/sample_road/dead_tree_trunk/dead_tree_trunk_1k.gltf")
const CRATE_SCENE := preload("res://assets/sample_road/wooden_crate_01/wooden_crate_01_1k.gltf")
const BARREL_SCENE := preload("res://assets/sample_road/wooden_barrels_01/wooden_barrels_01_1k.gltf")
const TYRE_SCENE := preload("res://assets/sample_road/old_tyre/old_tyre_1k.gltf")
const TRASHBAG_SCENE := preload("res://assets/sample_road/trashbag/trashbag_1k.gltf")
const COVERED_CAR_SCENE := preload("res://assets/sample_road/covered_car/covered_car_1k.gltf")
const BARRIER_SCENE := preload("res://assets/sample_road/concrete_road_barrier/concrete_road_barrier_1k.gltf")

const GROUND_Y := -1.56
const KMH_FACTOR := 250.0   # 世界米 → 里程公里（1440 旧值，调快后一局实际驾驶 ~15 分钟走完序章的 680km 目标）
const GOAL_KM := 680.0      # 方舟集结点里程，抵达触发终章
const SAVE_PATH := "user://save.json"
const SAVE_INTERVAL := 40.0  # 自动存档间隔（秒）
const SETTINGS_PATH := "user://settings.cfg"
## 可重绑定键位：驾驶/步行共用同一套方向键，动作键按上下文生效
const DEFAULT_KEYS := {
	"forward": KEY_W, "back": KEY_S, "left": KEY_A, "right": KEY_D,
	"park": KEY_F, "combat": KEY_G, "roof": KEY_T, "interact": KEY_E,
	"crouch": KEY_C, "rvwalk": KEY_Q, "reload": KEY_R, "jump": KEY_SPACE,
	"sprint": KEY_SHIFT, "grenade": KEY_X, "first_person": KEY_V,
}
const ROAD_HALF := 7.0
const MAX_KMH := 140.0
const VIEW_AHEAD := 260.0
const LANDMARK_VIEW_AHEAD := 700.0  # 大型固定地标提前出现，承担远距离方向引导
const VIEW_BEHIND := 40.0
const RV_MODEL_FOOT := 1.557   # GLB 轮底到模型原点的距离
const RV_SCALE := 1.12         # 房车整体等比放大：根节点缩放，碰撞/内饰/车顶件/上下车点全部同步
const RV_HALF_WIDTH := 1.9 * RV_SCALE    # 碰撞盒半宽 3.8/2 乘整车缩放，丧尸脱壳判定用
const RV_HALF_LENGTH := 5.0 * RV_SCALE   # 碰撞盒半长 10/2 乘整车缩放，丧尸脱壳判定用
const RV_ROOF_Y := 1.51        # 实测 gs_001.glb 主车顶平面局部高度（物理射线），天窗/平顶哨位用
const RV_RAISED_ROOF_Y := 2.04 # 车顶中部凸起舱顶（rv z≈0.55）实测高度
const INTERIOR_SCALE := Vector3(1.18, 1.0, 1.55)  # 10 米车壳内约 8.4 米有效舱长，30 人编制
const INTERIOR_COLLISION_LAYER := 8  # 仅供车内玩家碰撞，避免与房车外壳互相推挤
const ROOF_ACCESS_POS := Vector3(-0.53, RV_ROOF_Y, 3.95)  # 尾舱左侧实体舱口，位于太阳能棚尾端之后
const VIADUCT_OFFSET := 44.0  # 右侧高架桥距路中线横向偏移（art-direction 第四节体量对齐，原 56m 过远显细）
const ROOF_CANOPY_DROP := 0.26  # 太阳能棚/车顶工事整体降高：旧顶梁 2.77 悬空于立柱顶 2.50，降后落回且压低剪影
const ROOF_RETURN_POS := Vector3(-0.45, -0.4, 2.22) * INTERIOR_SCALE
const CREW_ORDER := ["lin_wan", "erin", "shen_man", "ye_lan", "tang_tang", "ivory"]
const CREW_MAX := 30
const ARMED_STATIONS := 10   # 前 10 槽为战斗编制：1 个副驾瞭望 + 9 个固定射手，其余为舱内生活位
const RV_PORT_POINTS := [
	Vector3(-1.08, -0.4, -2.55),
	Vector3(1.08, -0.4, -2.55),
	Vector3(0.0, -0.4, 2.45) * INTERIOR_SCALE,
	Vector3(1.05, -0.4, 0.85),
]
const RV_PORT_RANGE := 0.85

# 路边救助小动物：物种表、即时士气收益、车内宠物持续慰藉（每只）与上限
const ANIMAL_SPECIES := ["dog", "cat", "rabbit"]
const ANIMAL_RESCUE_MORALE := 8.0
const PET_COMFORT_PER := 0.04
const PET_COMFORT_CAP := 6

# 场景音乐（六种处境各一首，交叉淡入淡出切换）
const MUSIC_TRACKS := {
	"drive": "res://assets/music/Daylight Drive.mp3",
	"combat": "res://assets/music/Gunfire at Dawn.mp3",
	"camp": "res://assets/music/Embers Tonight.mp3",
	"story": "res://assets/music/The Long Quiet.mp3",
	"danger": "res://assets/music/They Are Coming.mp3",
	"death": "res://assets/music/Last Light Fades.mp3",
}
const MUSIC_VOLUME := -10.0

var rv: CharacterBody3D
var rv_model: Node3D
var roof_rig: Node3D   # 车顶护栏/踏板挂点：跟 rv_model 一起俯仰侧倾，避免与车壳分离悬空
var interior: Node3D
var cam: Camera3D
var _cam_attrs: CameraAttributesPractical   # 轻景深（远景柔化），主相机与战斗相机共用
var sun: DirectionalLight3D
var sky_fill: DirectionalLight3D  # 冷色天空补光，压住卡通明暗的暗部
var sky_mat: ProceduralSkyMaterial
var env: Environment
var cloud_dome: MeshInstance3D
var cloud_mat: ShaderMaterial
var _skyline: MeshInstance3D        # 远景城市视差层（程序化天际线）
var _skyline_mat: ShaderMaterial
var hud: CanvasLayer
var terrain: MeshInstance3D
var rain: CPUParticles3D
var snow: CPUParticles3D
var motes: CPUParticles3D   # 晴天空气漂浮光点（花粉/尘光）
var splash: CPUParticles3D  # 雨滴落地溅射（相机周围地面）
var dust: CPUParticles3D    # 车尾扬尘 / 雨天轮胎水雾
var _dust_cloud: CPUParticles3D  # 贴地扩散的粗尘团，和细水雾分层
var _dust_mat: StandardMaterial3D
var _dust_cloud_mat: StandardMaterial3D
var _dust_ring: CPUParticles3D  # 第三层：停车迎战时绕车一圈的贴地尘环
var _dust_ring_mat: StandardMaterial3D
var cabin_motes: CPUParticles3D  # 车内阳光尘光
var _pendant: Node3D             # 车顶悬挂摆件（随加减速与转向摆动）
var _skids: Array = []           # 急刹胎痕 {mesh, mat, life}
var _skid_prev_speed := 0.0
var _skid_last := Vector3.ZERO
var _pend_ang := Vector2.ZERO    # 摆件当前角（x 前后 / y 侧向）
var _pend_vel := Vector2.ZERO
var _pend_last_speed := 0.0
var _pend_last_yaw := 0.0
var _road_bump_pos := Vector3.ZERO
var _road_bump_rot := Vector3.ZERO
var _road_bump_energy := 0.0
var _road_feel_log := 0.0
var _birds: Array = []           # 路边鸟群，房车靠近惊飞
var bird_z := -180.0             # 鸟群生成前沿
var _litter: Array = []          # 路面飘动的塑料袋
var _litter_z := -90.0           # 垃圾生成前沿
var _smoke_z := -260.0           # 远景烟柱生成前沿
var _sky_flock_z := -340.0       # 高空过境鸟群生成前沿
var _sky_flocks: Array = []      # 高空飞鸟群
var _smoke_tex: Texture2D        # 软烟粒子贴图（缓存）
var _wet := 0.0             # 路面湿度 0..1，雨天缓动升高驱动材质与 SSR
var headlight: SpotLight3D
var headlight_fill: OmniLight3D

# ---- 游戏状态 ----
var durability := 100.0
var fuel := 60.0
var battery := 70.0
var food := 10.0
var water := 10.0        # 饮水：营地每日消耗，灶台做饭也要用
var materials := 4.0     # 建材：建造/升级房车设施
var morale := 70.0
var parts := 3.0
var ammo_reserve := 0   # 共享备弹（发，不含枪内弹匣）：所有火力统一消耗，0 则停火等补给
var _ammo_cfg: Dictionary = {}   # guns.json "ammo" 节：初始量/复装配方/拾取量
var crew := 0
var story_active := false
var dist_km := 0.0
var day := 1
var hour := 9.0
var game_over := false
var won := false
var dying := false
var story: Node
var quest: Node

var zombies: Array = []
var raiders: Array = []          # 邪恶人类掠夺者小队（路边袭击，80km 后出现）
var raider_timer := 30.0         # 下一支掠夺者小队倒计时
var raider_atk_cd := 0.0         # 掠夺者命中房车的全局冷却，防多人点射秒杀
var props: Array = []
var zombie_timer := 2.0
var obs_z := -30.0
var pick_z := -20.0
var surv_z := -180.0
var animal_z := -120.0        # 路边待救助小动物生成游标
var pets_rescued := 0         # 已救上车的小动物数量（车内温馨慰藉来源）
var pet_species: Array = []   # 已救上车宠物的物种序列（dog/cat/rabbit），驱动车内宠物角摆件
var terrain_front := 0.0
var trauma := 0.0
var _horde_banner_t := 0.0
# ---- 尸潮：同一次成群只结算一次，两条路各有明确收益差（AGENTS.md：不做必死局）----
var horde_active := false
var horde_count := 0        # 这次尸潮的规模（成群那一刻的猎手+被拉起的游荡者）
var horde_left := 0         # 还在追的（每帧按 80m 内的猎手重算）
var _horde_esc_km := 0.0    # 起势时的里程，用于判定"跑掉了"
var _horde_t := 0.0         # 尸潮持续最长秒数，超时自动散去（避免无限追）
var horde_chief_dead := true   # 本次尸潮的首领是否已被打死（起势时重置）
var hit_cd := 0.0
var bite_cd := 0.0
var last_z := 0.0
var cam_pos: Vector3
var weather := "clear"
var weather_timer := 45.0
var _sun_tick := 0.0
var lamp_mat: StandardMaterial3D
var lamp_z := -30.0
var lamp_side := 1.0
var view_mode := 0   # 0 追尾 / 1 驾驶舱 / 2 车内
var _c_down := false
var _fv_yaw := 0.0     # 车内自由视角：右键拖动环顾的偏航/俯仰偏移
var _fv_pitch := 0.0
var combat_active := false
var rv_walk_active := false   # 车内行走中（驻车起身 / 队友代驾巡航）
var crew_driving := false     # 首位队友是否已坐到主驾（驻车后也用于恢复原岗位）
var _zones: Array = []        # 固定景观段（data/terrain_zones.json）
var _route: Array = []        # 固定道路中心线与海拔控制点（km 升序）
var _wrecks: Array = []       # 撞飞后待落地冻结的障碍残骸
var scenery_z := -20.0
var _clutter_z := -14.0              # 近景小杂物生成前沿（纸箱/锥桶/垃圾/油桶）
var sign_z := -50.0 * KMH_FACTOR   # 里程碑路牌：首块在 50km 处
var _detour_z := -JUNCTION_EVERY   # 可探索支路扫描游标（对齐 -n*JUNCTION_EVERY 岔路网格）
var pole_z := -40.0                # 电线杆生成前沿
var grass_front := 30.0            # 草丛 MultiMesh 条带前沿（每条 50m，consumable 回收）
var _pole_prev: Array = []         # 上一根电线杆两侧挂线点（世界坐标）
var _world_seed := 1               # 确定性世界种子（data/world.json）
var _places: Array = []            # 沿途地点（km 升序，data/world.json）
var _settlement_centers: Array = [] # 已生成聚落的局部刷怪密度场 {x,z,r,mult,kind}
var _detours: Array = []           # 可探索支路 POI 类型表（data/world.json）
var _vignettes_cfg: Dictionary = {}  # 叙事小场景配置（data/vignettes.json）
var _vignette_km := 2.2            # 下一个叙事场景里程游标
var _vignette_idx := 0             # 叙事场景类型序号（循环取 entries）
var _vignette_live: Array = []     # 在场叙事场景 [{node, entry, shown}]，驶近触发一句旁白
var _hamlet_cfg: Dictionary = {}   # 小聚落填充配置（data/world.json hamlets）
var _atmo_cfg: Dictionary = {}     # 三层空气透视（data/world.json atmosphere）
var _time_rates := Vector2(0.03, 0.15)  # 时间流速（现实秒→游戏小时）：x=行驶 y=驻车（data/world.json time）
var _rv_growl_attenuation_db := 0.0     # 车内丧尸叫声衰减（data/world.json audio）
var _hamlet_km := 0.0              # 下一个小聚落里程（0=未初始化/已结束）
var _place_idx := 0                # 下一个待生成地点
var _place_sign_idx := 0           # 下一个待出预告牌的地点（预告牌在地点前 1.5km）
var _g_down := false
var _t_down := false
var parked := false
var _park_brake := false  # 驻车自动刹车中：F 超速时按下即重刹，停稳自动完成驻车
var _talk_brake := false  # 招募卡打开时轻刹：不能在 72km/h 上一边弹卡一边冲过她
var _f_down := false
var _e_down := false
var facilities_visible := false
var facilities_data := {}
var credits_data := {}
var facility_levels := {}   # 设施 id → 当前等级（0 起）
var _starving := false
var _low_morale_warned := false
var ark_spawned := false
var survivors_data := {}
var crew_members: Array = []
var bonds: Dictionary = {}   # 幸存者 id → 羁绊值 0..100（每 15 一颗心，3 心满）
var crew_roles: Dictionary = {}      # 幸存者 id → 岗位 id（driver/mechanic/medic/cook/marksman）
var _roles_def: Array = []           # roles.json 的岗位定义（首次用到时加载）
var crew_figures: Array = []
var crew_fatigue: Dictionary = {}   # 幸存者 id → 疲劳 0..100；战斗积累、坐姿生活位恢复
var _fatigue_cfg: Dictionary = {}
var _hybrid_cfg: Dictionary = {}
var _survival_cfg: Dictionary = {}   # world.json survival：初始资源 / 营地每日消耗 / 搜刮耗时
var _threat_cfg: Dictionary = {}     # world.json threat：区域与昼夜刷怪密度 / 视觉感知 / 成群警报
var _loot_cfg: Dictionary = {}       # world.json loot：搜刮点物资表
var looting := false                 # 搜索面板打开中（世界不暂停，丧尸仍会靠近）
var _loot_target = null              # 当前搜刮点（loot_point.gd，动态属性）
var _loot_e := false                 # 下车搜刮 E 键边沿检测
var _loot_head := ""                 # 搜刮面板标题（拿取后保持）
# ---- 玩法：搜刮读条 / 负重 / 岔路抉择 ----
const LOOT_HOLD := 3.0               # 按住 E 读条满所需秒数（读条期间持续出声，代价是时间与暴露）
const LOOT_NOISE_STEP := 0.6         # 读条期间每隔这么久发出一道噪音脉冲（引怪）
var _loot_hold := 0.0                # 当前读条进度（秒），松手按 2 倍速回退
var _loot_noise_t := 0.0             # 读条噪音脉冲计时
var _loot_noise_ff := false          # 上一物理帧的 E 状态（读条取边沿，避免按住即进面板）
const WEIGHT_PER := {"food": 1.0, "water": 1.0, "materials": 3.0, "parts": 2.0, "ammo": 0.05}
var move_mult := 1.0                 # 步行/冲刺速度倍率（超重时下降，player.gd 读取）
var _over_carry := false             # 短片：是否超重（缓存给 HUD 与提示用）
var risk_mult := 1.0                 # 遇袭风险倍率（抄近路升高、走主路回落），作用于丧尸密度与掠夺者间隔
var _risk_t := 0.0                   # 风险倍率剩余时间
var _junction_done: Dictionary = {}  # 已抉择过的岔口 z（避免同一岔口反复弹提示）
var _branch_trails_marked: Dictionary = {}  # 已生成步行引导桩的土路岔口 id
var _branch_supply_spawned: Dictionary = {}  # 已生成终点营地/搜刮点的荒野支路 id
var _branch_supply_depleted: Dictionary = {}  # 已拿空物资并熄灭信标的荒野支路 id
var _junction_cur := 0.0             # 当前待抉择岔口的 z（0 = 无）
var _j_down := false                 # 数字键边沿检测
var _junction_dbg := false           # --junctiondbg：打印岔口探测结果（无头验收用）
var _jdbg_t := 0.0
var _loot_autohold := false          # --loottest：无人值守自动按住 E，验收读条→面板全链路
var _junction_pick := 0              # --junctionpick=1|2：无人值守自动做一次岔路抉择（验收补给点/风险倍率）
var _parked_branch_hint_id := ""     # 驻车步行探索提示当前绑定的岔口，避免每帧重复打印
var _return_hint_active := false     # 下车走远后的“返回房车”方向提示是否正在显示
var _shift_cd := 0.0
var _npc_gun_cfg: Dictionary = {}   # guns.json "npc_gunner" 节：射手弹匣/换弹/射界（首次用到时加载）
var driver_figure: Node3D   # 主角驾驶位模型（坐姿 + 双手 IK 握方向盘）
var crew_font: SystemFont
var _furn_cache: Dictionary = {}

var music_a: AudioStreamPlayer
var music_b: AudioStreamPlayer
var music_layer: AudioStreamPlayer   # 威胁氛围层：随战斗/尸群/低车况渐入
var music_key := ""
var music_tween: Tween
var sfx: Sfx

var banter_t := 9.0
var banter_busy := false

var _wander_t := 8.0   # 舱内闲置队员随机漫游计时（仅非战斗的生活位）
var _idle_motion_t := 5.0  # 岗位微动作计时：坐姿聊谈 / 站立张望 / 伸懒腰，用现成动画

var _shot_at := -1.0  # --shot=路径 命令行截帧：启动后计时保存并退出
var _shot_path := ""
var _shot_t := 0.0
var _shot_walk := false  # --shotrvwalk：截帧前先进车内行走
var _shot_combat := false  # --shotcombat：截帧前先进下车战斗
var _shot_return_hint := false  # --returnhint：下车后把玩家移远，验收返回房车提示
var _shot_banner := false  # --banner：截帧瞬间强制显示尸潮横幅（验收红条+骷髅图标）
var _shot_recruit := false # --shotrecruit：截帧瞬间弹出艾琳招募卡（验收参考图第 4 格）
var _shot_sunroof := false # --shotsunroof：截帧前进车顶卧姿射击
var _gunner_test := false  # --gunnertest：驻车在射手射界内持续补怪，自动验证打空→换弹→复火
var _gt_t := 0.0
var _gt_supply := 0.0
var _gt_parked := false
var _gt_state: Dictionary = {}  # 射手figure -> {prev_ammo,fired,reloaded,refired,was_reloading,passed}
var _gt_log := 0.0
var _drive_test := false   # --drive：无头行驶 soak，首帧注入 W 油门保持按下
var _drive_started := false
var _drive_log := 0.0
var _shot_fps := false     # --fps：配合 --shotcombat 切第一人称截帧
var _shot_credits := false  # --shotcredits：截帧前先打开署名面板
var _shot_settings := false  # --shotsettings：截帧前先打开设置面板
var _shot_fac := false       # --shotfac：截帧前驻车并打开设施面板（验收装甲板条目）
var _shot_cab := false      # --shotcab：截帧前切车内视角看驾驶座
var _shot_cab_cam := false  # --shotcab：截帧专用近距离侧拍驾驶座相机
var _shot_seat := false     # --shotseat：截帧前切车内视角看副驾队友
var _shot_cabin := false    # --shotcabin：截帧前切车内视角整舱俯拍（验收岗位布局）
var _shot_seat_cam := false # --shotseat：截帧专用近距离侧拍副驾相机
var _shot_bunk_cam := false # --shotbunk：截帧专用后舱床铺隔间相机
var _shot_pet_cam := false  # --shotpet：截帧专用宠物角相机（验收软垫/食盆/项圈）
var _shot_story_id := ""    # --shotstory=ID：截帧前打开指定剧情事件
var _shot_story_shown := false
var _shot_quest := false    # --shotquest：截帧前打开任务日志
var _shot_crew := false     # --shotcrew：截帧前打开队伍面板（注入演示羁绊阶梯值）
var _jump_km := 0.0         # --jump=KM：直达指定里程（配合 --shot 截帧验收）
var _debug_crew := 0        # --crew=N：调试直接补 N 名队友（配合截帧验收座位角色）
var _dump := false          # --dump：截帧时刻打印房车周边节点并退出（验收定位异常物）
var _save_t := 0.0          # 自动存档计时
var _saved_parked := false  # 上次存档时的驻车状态（变化即存）
var _no_save := false       # 从头开始重载时禁止旧实例在 _exit_tree 回写存档
static var _skip_start_menu := false  # new_game 重载后的新实例直接进游戏，不再弹开始菜单
var _no_story := false      # --nostory：截帧验收时禁用剧情触发，避免冻结战斗准备
var _no_hud := false        # --nohud：截帧对比时隐藏 HUD
var _no_vsync := false      # --novsync：性能采样时关闭垂直同步
var _tutorial_enabled := false  # 仅全新存档且非调试启动时显示开局引导
var _tutorial_step := 0
var _tutorial_t := 0.0
var _tutorial_shown_step := -1
var _tutorial_km0 := 0.0
var _tutorial_looted := false
var _tutorial_done := false
var _tut_skip_down := false
var _shot_ads := false      # --ads：截帧验收时强制 ADS 瞄准
var _shot_fire := false     # --fire：截帧当帧开一枪，验收枪口闪焰
var _shot_hurt := false     # --hurt：截帧前受一次假伤，验收受击红晕与方向条
var _shot_city := false     # --shotcity：截帧机位落到城区/聚落街道
var _shot_skyline := false # --shotskyline：截帧机位看向远景天际线
var _veg_probe := false    # --vegprobe：把新增/替换的实景素材并排摆在车前逐个验收
var _camp_probe := false   # --campprobe：直接生成支路尽头营地并近距离验收
var _camp_probe_depleted := false  # --depletecamp：营地验收帧直接呈现物资拿空、信标熄灭
var _shot_loot := ""        # --shotloot[=store|house]：截帧前站到搜刮点前保留 E 提示
var _shot_loot_bar := 0.0   # --lootbar=0.6：截帧时把搜刮读条固定在 60%（验收提示条，不弹面板）
var _shot_over := false     # --overweight：截帧时把物资堆到超重（验收负重守卫/掉速）
var _shot_armor := -1       # --armor=0..3：截帧时强制装甲等级（验收车尾装甲逐段可见）
var _shot_roof_lv := -1     # --roof=0..3：截帧时强制车顶堡垒等级（验收工事逐段长出来）
var _shot_roof_cam := false # --shotroof：截帧专用车顶俯视角（看整片车顶工事）
var _shot_flag_cam := false # --shotflag：截帧专用车尾侧拍（看黑旗与车顶货箱）
var _shot_bus_cam := false  # --shotbus：3/4 侧前方整车涂装机位（验收灰白装甲 + 金腰线）
var _shot_storage := false  # --shotstorage：截帧时开物资明细（配 --shotfac）
var _shot_roof_card := false # --shotroofcard：截帧时打开车顶堡垒升级大卡（配 --shotfac）
var _shot_dispatch := false # --shotdispatch：截帧时开派遣卡并把读条推到一半（配 --shotfac）
var _debug_dispatch := ""   # --dispatch=<id>：开局自动派一队人出门（验收用）
var _dispatch_fast := 1.0   # --dispatchtest：读条按 8 倍速跑，无人值守验收结算分支
var _horde_surge_t := 0.0          # 停车迎战的人海刷怪节拍
var _horde_surge_forced := false   # --hordesurge：强制人海（性能与人头验收）
var _horde_surge_told := false     # 本次尸潮有没有已经提示过"涌上来了"
var _horde_surge_spawned := 0      # 本次尸潮人海一共刷出多少只（日志口径）
var _shot_horde_cam := false       # --shothorde：车后上方俯拍人海
var _shot_op := false              # --shotop：摆场后切高空视角（验收参考图第 2 格）
var _shot_horde_pose := false      # --shothorde 的一次性摆场（驻车 + 刷满人海）
var _shot_pets: Array = []  # --pets=dog,cat,rabbit：截帧时按空格塞入宠物（验收宠物角/食盆/项圈）
var _debug_touch_ui := false  # --touchui：桌面按手机版排布跑（触屏键 + 安全区 + 人海上限）
var _debug_notch := 0.0       # --notch=NN：假装顶部有 NN 逻辑像素挖孔（配合 --touchui 验收）
var _shot_menu := false       # --shotmenu：截帧时走一次"HUD 菜单键 → 暂停菜单"
var _shot_keyart := false     # --shotkeyart：对齐参考图第 1 格（低机位 3/4 车前 + 车顶开火 + 人海压到镜头前）
var _shot_keyart_cam := false
var _shot_keyart_pose := false
var _keyart_hold := false     # 摆场之后让车顶射手持续开火，保证静帧里有枪口焰
var _shot_zombies := 0      # --shotzombies=N：截帧前在玩家面前补 N 只丧尸（交火/ADS 验收）
var _shot_zombie_lineup := false  # --shotzombiekinds：六种丧尸各摆一只，验收体型与剪影配件
var _shot_zombie_pose := ""       # --zombiepose=Attack|Walk|Death|Fuse|Detonate：阵容帧冻结姿势或触发爆尸状态
var _shot_zombie_phase := -1.0    # --zombiephase=0.0..1.0：未指定时 Attack/Walk=0.45、Death=0.82
var _shot_zombie_model := ""      # --zombiemodel=r|g|std：阵容帧强制 SHAMBLER 基础模型，覆盖随机池
var _shot_zombie_kind := ""       # --zombiekind=SHAMBLER：阵容只摆指定类型，便于近景抽查
var _shot_zombie_dist := 8.6      # --zombiedist=N：阵容距离玩家的米数
var _shot_chief := false    # --chief：截帧前放一只尸潮首领（体型/名牌/血条验收）
var _horde_chief_test := false   # --hordetest：顺带真打一只首领，验证击杀奖励
var _shot_dur := -1.0            # --dur=NN：强制车况，验收车身战损档位
var _chief_ai_test := false      # --chieftest：驻车让首领跑一遍撞车 + 吼叫
var _recruit_test_t := -1.0      # --recruittest：倒计时到点弹招募卡并确认
var _recruit_test_sv: Node3D
var _chief_dbg: Node3D = null
var _chief_dbg_t := 0.0
var _perf := false          # --perf：截帧延后到 10s，跳过启动着色器编译采稳定帧率
var _perf_t := 0.0
var _shot_cam := false      # 截帧专用机位覆盖：稳定后按固定机位截帧
var _shot_cam_pos := Vector3.ZERO
var _shot_cam_look := Vector3.ZERO
var _shot_cam_fov := 60.0
var _shot_ft_acc := 0.0
var _shot_ft_n := 0
var _skyline_amt := 0.62    # 远景天际线当前不透明度（按景观带淡入淡出）
var _viaduct: Node3D = null      # 参考图第 1 格右侧那道高架桥（挂在路右远处，按跨长量化锚点）
var _heli_root: Node3D = null    # 天空巡检直升机（两只，绕车慢慢兜圈）
var _helis: Array = []           # 每只：[节点, 半径, 高度, 角速度, 起始角, 旋翼节点]
var _heli_ang := 0.0
var settings: Dictionary = {"master": 1.0, "music": 0.85, "sfx": 1.0, "fullscreen": false, "res_w": 1600, "res_h": 900}
var keymap: Dictionary = DEFAULT_KEYS.duplicate()
var menu_open := false   # 开始菜单打开中：世界暂停，不写档

func _ready() -> void:
	_init_settings()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			_shot_path = a.trim_prefix("--shot=")
			_shot_at = 3.0
		elif a == "--shotrvwalk":
			_shot_walk = true
		elif a == "--shotcombat":
			_shot_combat = true
		elif a == "--returnhint":
			_shot_return_hint = true
		elif a == "--banner":
			_shot_banner = true
		elif a == "--shotrecruit":
			_shot_recruit = true
		elif a == "--shotsunroof":
			_shot_sunroof = true
		elif a == "--gunnertest":
			_gunner_test = true
		elif a == "--drive":
			_drive_test = true
		elif a == "--fps":
			_shot_fps = true
		elif a == "--shotcredits":
			_shot_credits = true
		elif a == "--shotsettings":
			_shot_settings = true
		elif a == "--shotfac":
			_shot_fac = true
		elif a == "--shotcab":
			_shot_cab = true
		elif a == "--shotseat":
			_shot_seat = true
		elif a == "--shotcabin":
			_shot_cabin = true
		elif a == "--shotbunk":
			_shot_bunk_cam = true
		elif a == "--shotpet":
			_shot_pet_cam = true
			_shot_cabin = true
		elif a == "--shotroof":
			_shot_roof_cam = true
		elif a == "--shotflag":
			_shot_flag_cam = true
		elif a == "--shotbus":
			_shot_bus_cam = true
		elif a == "--shotstorage":
			_shot_storage = true
		elif a == "--shotroofcard":
			_shot_roof_card = true
		elif a == "--shotdispatch":
			_shot_dispatch = true
		elif a.begins_with("--dispatch="):
			_debug_dispatch = a.trim_prefix("--dispatch=")
		elif a == "--dispatchtest":
			_debug_dispatch = "gas"
			_dispatch_fast = 8.0
			_shot_at = 12.0   # 留够时间让读条跑完，日志里能看到结算结果
		elif a == "--shothorde":
			_shot_horde_cam = true
			_shot_horde_pose = true
		elif a == "--shotop":
			# 对齐 key art 第 2 格：同样的驻车迎战摆场，但走高空视角（游戏内 V 也能切到）
			_shot_op = true
			_shot_horde_pose = true
		elif a == "--shotkeyart":
			# 对齐 key art 第 1 格：驻车迎战 + 人海 + 低位 3/4 车前机位 + 车顶持续开火
			_shot_keyart = true
			_shot_keyart_cam = true
			_shot_keyart_pose = true
		elif a == "--hordesurge":
			_horde_surge_forced = true
			_shot_at = 8.0
		elif a == "--touchui":
			# --touchui：桌面上按手机口径跑（触屏键 + 安全区 + 人海上限 44），做 20:9 验收
			_debug_touch_ui = true
		elif a.begins_with("--screen="):
			# --screen=WxH：强制窗口尺寸（配 --touchui 验 20:9 手机画布，会盖掉设置里的分辨率）
			var wh := a.trim_prefix("--screen=").split("x")
			if wh.size() == 2 and int(wh[0]) > 0 and int(wh[1]) > 0:
				DisplayServer.window_set_size(Vector2i(int(wh[0]), int(wh[1])))
		elif a.begins_with("--notch="):
			_debug_notch = float(a.trim_prefix("--notch="))
		elif a == "--shotmenu":
			_shot_menu = true
		elif a.begins_with("--shotstory="):
			_shot_story_id = a.trim_prefix("--shotstory=")
		elif a == "--shotquest":
			_shot_quest = true
		elif a == "--shotcrew":
			_shot_crew = true
		elif a.begins_with("--jump="):
			_jump_km = float(a.trim_prefix("--jump="))
		elif a.begins_with("--hour="):
			# --hour=H：设定开局时刻（截帧验收昼夜光照）
			hour = float(a.trim_prefix("--hour="))
		elif a.begins_with("--weather="):
			# --weather=rain/heavy_rain/snow/fog：固定天气用于截帧验收
			weather = a.trim_prefix("--weather=")
			weather_timer = 9999.0
		elif a.begins_with("--crew="):
			_debug_crew = int(a.trim_prefix("--crew="))
		elif a == "--dump":
			_dump = true
			_shot_at = 3.0
		elif a == "--nostory":
			_no_story = true
		elif a == "--nohud":
			_no_hud = true
		elif a == "--novsync":
			_no_vsync = true
		elif a == "--ads":
			_shot_ads = true
		elif a == "--fire":
			_shot_fire = true
		elif a == "--hurt":
			_shot_hurt = true
		elif a == "--shotcity":
			_shot_city = true
		elif a == "--shotskyline":
			_shot_skyline = true
		elif a.begins_with("--shotloot"):
			_shot_loot = a.get_slice("=", 1) if a.contains("=") else "store"
		elif a.begins_with("--shotzombies="):
			_shot_zombies = int(a.trim_prefix("--shotzombies="))
		elif a == "--shotzombiekinds":
			_shot_zombie_lineup = true
		elif a.begins_with("--zombiepose="):
			_shot_zombie_pose = a.trim_prefix("--zombiepose=")
		elif a.begins_with("--zombiephase="):
			_shot_zombie_phase = float(a.trim_prefix("--zombiephase="))
		elif a.begins_with("--zombiemodel="):
			_shot_zombie_model = a.trim_prefix("--zombiemodel=")
		elif a.begins_with("--zombiekind="):
			_shot_zombie_kind = a.trim_prefix("--zombiekind=")
		elif a.begins_with("--zombiedist="):
			_shot_zombie_dist = float(a.trim_prefix("--zombiedist="))
		elif a.begins_with("--lootbar="):
			_shot_loot_bar = clampf(float(a.trim_prefix("--lootbar=")), 0.05, 0.95)
		elif a.begins_with("--armor="):
			_shot_armor = clampi(int(a.trim_prefix("--armor=")), 0, 3)
		elif a.begins_with("--roof="):
			_shot_roof_lv = clampi(int(a.trim_prefix("--roof=")), 0, 3)
		elif a.begins_with("--pets="):
			_shot_pets.clear()
			for sp in a.trim_prefix("--pets=").split(",", false):
				_shot_pets.append(sp.strip_edges())
		elif a == "--overweight":
			_shot_over = true
		elif a == "--junctiondbg":
			_junction_dbg = true
		elif a == "--loottest":
			_loot_autohold = true
		elif a == "--hordetest":
			# 无人值守验收：直接起一次尸潮（周围没有追兵 → 第一帧就按"迎战"结算），读日志确认奖励落账
			horde_active = true
			horde_count = 4
			horde_left = 4
			_horde_esc_km = dist_km
			_horde_t = 3.0
			horde_chief_dead = false
			_horde_chief_test = true
		elif a == "--chief":
			# 截帧验收：单独放一只尸潮首领到车前，检查体型/名牌/血条是否读得出来
			horde_chief_dead = false
			_shot_chief = true
		elif a == "--chieftest":
			# 无人值守验收：驻车，把首领摆在车前 9m，跑一遍"蓄力→撞车→半血吼叫召小怪"
			horde_chief_dead = false
			_chief_ai_test = true
		elif a == "--recruittest":
			# 无人值守验收：车边放一名幸存者 → 弹招募卡 → 确认入队 → 打印艾琳的每日被动
			_recruit_test_t = 0.8
		elif a.begins_with("--dur="):
			# 截帧验收：强制车况，检查车身战损（补丁/挂铁皮/冒烟）分档
			_shot_dur = float(a.trim_prefix("--dur="))
		elif a.begins_with("--junctionpick="):
			_junction_pick = int(a.trim_prefix("--junctionpick="))
		elif a == "--vegprobe":
			_veg_probe = true
		elif a == "--campprobe":
			_camp_probe = true
		elif a == "--depletecamp":
			_camp_probe_depleted = true
		elif a == "--perf":
			_perf = true
	if _perf:
		_shot_at = 10.0
	_load_survivors()
	# 有存档则续档：里程直接走 --jump 同一套游标对齐逻辑，数值在初始化末尾恢复（调试命令行/无头回归不读写档）
	var sv := {} if not OS.get_cmdline_user_args().is_empty() or DisplayServer.get_name() == "headless" else _read_save()
	_tutorial_enabled = sv.is_empty() and OS.get_cmdline_user_args().is_empty() \
		and DisplayServer.get_name() != "headless"
	if _jump_km <= 0.0:
		_jump_km = float(sv.get("dist_km", 0.0))
	_load_facilities()
	var guns_parsed = JSON.parse_string(FileAccess.get_file_as_string("res://data/guns.json"))
	if guns_parsed is Dictionary:
		_ammo_cfg = guns_parsed.get("ammo", {})
		_npc_gun_cfg = guns_parsed.get("npc_gunner", {})
	ammo_reserve = float(_ammo_cfg.get("start", 0))
	if _gunner_test:
		ammo_reserve = 240.0   # 4 哨各领 60（首匣 30 + 换弹 30），用于验证打光停火
	_load_zones()
	_load_world()
	_load_credits()
	_build_sky()
	_build_terrain()
	_build_rv()
	_build_driver()
	_build_camera()
	_build_city_backdrop()
	_build_viaduct()
	_build_helis()
	_build_weather()
	_build_hud()
	if _no_hud:
		hud.visible = false
	if _no_vsync:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_build_music()
	# --crew=N 调试补员：配合截帧验收座位角色
	if _gunner_test:
		_debug_crew = maxi(_debug_crew, 5)   # gunnertest 需 5 名队友：岗位顺序副驾/做饭/收拾/左枪/右枪，满员才有双射手
	if _debug_crew > 0:
		for i in _debug_crew:
			var m := _next_crew_member()
			if m.is_empty():
				break
			crew_members.append(m)
			crew += 1
		_sync_crew()
		hud.set_crew(crew_members)
	sfx = Sfx.new()
	sfx.rv_growl_attenuation_db = _rv_growl_attenuation_db
	add_child(sfx)
	_spawn_initial_scenery()
	if weather == "clear":
		hud.set_weather(weather)
	else:
		_apply_weather()
	# 车载电台剧情管理器
	story = Node.new()
	story.set_script(STORY_SCRIPT)
	add_child(story)
	story.setup(self)
	if _no_story:
		story.set_process(false)
	hud.story_node = story
	quest = Node.new()
	quest.set_script(QUEST_SCRIPT)
	add_child(quest)
	quest.setup(self)
	hud.quest_node = quest
	hud.refresh_quests()
	last_z = rv.global_position.z
	terrain_front = rv.global_position.z + 100.0
	bird_z = rv.global_position.z - 180.0
	_litter_z = rv.global_position.z - 90.0
	_smoke_z = rv.global_position.z - 260.0
	_sky_flock_z = rv.global_position.z - 340.0
	# --jump 直达：同步里程与房车位置，跳过已走过的生成游标，避免一帧补刷全程
	if _jump_km > 0.0:
		var rvz0 := rv.global_position.z
		rv.global_position.z = rvz0 - (_jump_km - dist_km) * KMH_FACTOR
		rv.global_position.x = road_x(rv.global_position.z)
		# 海拔同步：高程段（山区 20m+）不抬 y 会把整车埋进地形，相机跟到地底
		rv.global_position.y = ground_y(rv.global_position.z) + 1.0
		dist_km = _jump_km
		last_z = rv.global_position.z
		terrain_front = rv.global_position.z + 100.0
		terrain.rebuild(terrain_front, true)   # jump 后原条带留在原地，必须按新位置同步重建
		obs_z = rv.global_position.z - 30.0
		pick_z = rv.global_position.z - 20.0
		surv_z = rv.global_position.z - 180.0
		animal_z = rv.global_position.z - 120.0
		lamp_z = rv.global_position.z - 30.0
		scenery_z = rv.global_position.z - 20.0
		_clutter_z = rv.global_position.z - 14.0
		pole_z = rv.global_position.z - 40.0
		bird_z = rv.global_position.z - 60.0
		_litter_z = rv.global_position.z - 90.0
		_smoke_z = rv.global_position.z - 260.0
		_sky_flock_z = rv.global_position.z - 340.0
		# 草丛条带对齐 GRASS_LEN 绝对网格：同一世界位置无论是否跳转都重建出相同草丛
		grass_front = -float(floori(-(rv.global_position.z + 30.0) / GRASS_LEN)) * GRASS_LEN
		_pole_prev.clear()
		# 支路游标对齐 -n*JUNCTION_EVERY 绝对网格（与 terrain 支路条带同源，不可随 rvz 偏移）
		_detour_z = -float(maxi(int(ceil(-(rv.global_position.z - 30.0) / JUNCTION_EVERY)), 1)) * JUNCTION_EVERY
		while _place_idx < _places.size() and float(_places[_place_idx].get("km", 0.0)) <= _jump_km:
			_place_idx += 1
		while _place_sign_idx < _places.size() and float(_places[_place_sign_idx].get("km", 0.0)) - 1.5 <= _jump_km:
			_place_sign_idx += 1
		# 小聚落游标同步（带 180m 预告牌提前量，跳过牌身位已在身后的点）
		while _hamlet_km > 0.0 and _hamlet_km - DETOUR_SIGN_LEAD / KMH_FACTOR <= _jump_km:
			_hamlet_km = _next_hamlet_km(_hamlet_km)
	_apply_save(sv)
	# 正常启动先进开始菜单（命令行截帧/无头回归/自动驾驶不经过菜单）
	var skip_menu := _skip_start_menu
	_skip_start_menu = false
	if not skip_menu and OS.get_cmdline_user_args().is_empty() and DisplayServer.get_name() != "headless":
		menu_open = true
		get_tree().paused = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		hud.show_start_menu(not sv.is_empty())

## 手机没有 Esc 键：HUD 顶部「菜单」调这里，把开始/暂停菜单当暂停页用
func open_pause_menu() -> void:
	if menu_open or game_over:
		return
	menu_open = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.show_start_menu(true)

## 关闭开始菜单：恢复世界并从驾驶视角开始
func close_start_menu() -> void:
	menu_open = false
	get_tree().paused = false
	hud.hide_start_menu()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

## 物理键位 + 逻辑键位双通道：远程串流工具注入的键事件通常只带逻辑键码
static func _key_down(k: int) -> bool:
	return Input.is_physical_key_pressed(k) or Input.is_key_pressed(k)

## 可重绑定动作键：读取 settings.cfg 中的键码，rv/player 通过 main_node 共用
func is_key(action: String) -> bool:
	var k := int(keymap.get(action, 0))
	return k != 0 and (Input.is_physical_key_pressed(k) or Input.is_key_pressed(k))

func key_match(event: InputEventKey, action: String) -> bool:
	var k := int(keymap.get(action, 0))
	return k != 0 and (event.physical_keycode == k or event.keycode == k)

func set_key(action: String, keycode: int) -> void:
	if keymap.has(action):
		keymap[action] = keycode

func reset_keys() -> void:
	keymap = DEFAULT_KEYS.duplicate()

func key_name(action: String) -> String:
	var k := int(keymap.get(action, 0))
	return "未绑定" if k == 0 else OS.get_keycode_string(k)

func _physics_process(delta: float) -> void:
	_update_time(delta)
	# 太阳与天气光照变化很慢，10Hz 更新足够平滑，避免每物理帧重复写渲染属性
	_sun_tick -= delta
	if _sun_tick <= 0.0:
		_sun_tick = 0.1
		_update_sun()
	if game_over:
		if _key_down(KEY_R):
			get_tree().reload_current_scene()
		return
	_update_drive_fx(delta)
	_update_ambient_fx(delta)
	# 自动存档：定时 + 驻车状态变化即存
	_save_t += delta
	if _save_t >= SAVE_INTERVAL or parked != _saved_parked:
		_save_t = 0.0
		_saved_parked = parked
		save_game()
	# 剧情对话框打开：冻结世界逻辑（时间/太阳继续走，车由 rv.gd 自动刹停）
	if story_active:
		return
	_update_tutorial(delta)
	_update_resources(delta)
	_update_crew_fatigue(delta)
	_update_weather(delta)
	_update_zombies(delta)
	_update_raiders(delta)
	_update_bullets(delta)
	_update_grenades(delta)
	# 驻车自动刹车：停稳即完成驻车（复用正常驻车路径）
	_talk_brake = hud != null and hud.recruit_open and not parked
	if _park_brake and rv.speed_kmh <= 0.5:
		_park_brake = false
		_toggle_park()
	_update_frontier()
	_update_vignettes()
	_recycle_world()
	# 终点前 8km 方舟营地进入视野
	if not ark_spawned and dist_km >= GOAL_KM - 8.0:
		ark_spawned = true
		_spawn_ark_camp()
	hit_cd = maxf(0.0, hit_cd - delta)
	bite_cd = maxf(0.0, bite_cd - delta)
	raider_atk_cd = maxf(0.0, raider_atk_cd - delta)
	# 撞飞的残骸落到当地地面后冻结留作路障（平面碰撞只有最低海拔，高海拔段会沉穿）
	for i in range(_wrecks.size() - 1, -1, -1):
		var w = _wrecks[i]
		if not is_instance_valid(w):
			_wrecks.remove_at(i)
		elif w.global_position.y <= ground_height(w.global_position.x, w.global_position.z) + 0.35:
			w.freeze = true
			_wrecks.remove_at(i)

func _load_survivors() -> void:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://data/survivors.json"))
	if parsed is Dictionary:
		survivors_data = parsed

func _load_facilities() -> void:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://data/facilities.json"))
	if parsed is Dictionary:
		facilities_data = parsed
		for f in parsed.get("facilities", []):
			facility_levels[f.get("id", "")] = 0

func _load_credits() -> void:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://data/credits.json"))
	if parsed is Dictionary:
		credits_data = parsed

func _load_zones() -> void:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://data/terrain_zones.json"))
	if parsed is Dictionary:
		_zones = parsed.get("zones", [])
		_route = parsed.get("route", [])

func _load_world() -> void:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json"))
	if parsed is Dictionary:
		_world_seed = int(parsed.get("world_seed", 1))
		_places = parsed.get("places", [])
		_detours = parsed.get("detours", [])
		var vg = JSON.parse_string(FileAccess.get_file_as_string("res://data/vignettes.json"))
		if vg is Dictionary:
			_vignettes_cfg = vg
		_hamlet_cfg = parsed.get("hamlets", {})
		var tm: Dictionary = parsed.get("time", {})
		_time_rates = Vector2(float(tm.get("drive_rate", 0.03)), float(tm.get("park_rate", 0.15)))
		var audio: Dictionary = parsed.get("audio", {})
		_rv_growl_attenuation_db = float(audio.get("rv_growl_attenuation_db", 0.0))
		_fatigue_cfg = parsed.get("crew_fatigue", {})
		_hybrid_cfg = parsed.get("hybrid", {})
		_atmo_cfg = parsed.get("atmosphere", {})
		_survival_cfg = parsed.get("survival", {})
		_threat_cfg = parsed.get("threat", {})
		_loot_cfg = parsed.get("loot", {})
		# 初始资源也数据驱动；随后 _apply_save 会用存档值覆盖
		var st: Dictionary = _survival_cfg.get("start", {})
		fuel = float(st.get("fuel", fuel))
		food = float(st.get("food", food))
		water = float(st.get("water", water))
		materials = float(st.get("materials", materials))
		parts = float(st.get("parts", parts))
		battery = float(_hybrid_cfg.get("battery_start", battery))
		if not _hamlet_cfg.is_empty():
			var kr: Array = _hamlet_cfg.get("km_range", [3.0, 5.0])
			_hamlet_km = lerpf(float(kr[0]), float(kr[1]), _jh(31))

## 三层空气透视取色（world.json atmosphere.<layer>.color）
func _atmo_col(layer: String, fallback: Color) -> Color:
	var c: Array = _atmo_cfg.get(layer, {}).get("color", [])
	if c.size() < 3:
		return fallback
	return Color(float(c[0]), float(c[1]), float(c[2]))

## 储物架等级决定燃料上限
func fuel_cap() -> float:
	for f in facilities_data.get("facilities", []):
		if f.get("id", "") == "storage":
			var caps: Array = f.get("fuel_cap", [100.0])
			return float(caps[facility_levels["storage"]])
	return 100.0

func battery_cap() -> float:
	return float(_hybrid_cfg.get("battery_capacity", 100.0))

## 设施定义
func _facility(id: String) -> Dictionary:
	for f in facilities_data.get("facilities", []):
		if f.get("id", "") == id:
			return f
	return {}

# ---------- 音乐 ----------
func _build_music() -> void:
	music_a = AudioStreamPlayer.new()
	music_b = AudioStreamPlayer.new()
	music_a.bus = "Music"
	music_b.bus = "Music"
	music_a.volume_db = -60.0
	music_b.volume_db = -60.0
	add_child(music_a)
	add_child(music_b)
	# 低频脉冲氛围层：无外部素材，随威胁强度从静音渐入，叠在原场景音乐之下
	if DisplayServer.get_name() != "headless":
		music_layer = AudioStreamPlayer.new()
		music_layer.bus = "Music"
		music_layer.stream = _make_tension_loop()
		music_layer.volume_db = -60.0
		add_child(music_layer)
		music_layer.play()

## 4 秒低频脉冲循环：46Hz 心跳 + 低通噪声床，首尾交叉淡化防爆音
func _make_tension_loop() -> AudioStreamWAV:
	var rate := 22050
	var total := int(rate * 4.0)
	var fade := int(rate * 0.35)
	var buf := PackedFloat32Array()
	buf.resize(total + fade)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77123
	var low := 0.0
	for i in total + fade:
		var t := float(i) / rate
		low += 0.02 * (rng.randf_range(-1.0, 1.0) - low)
		var env := exp(-fmod(t, 1.0) * 7.0)
		buf[i] = sin(TAU * 46.0 * t) * env * 0.55 + sin(TAU * 92.0 * t) * env * 0.18 + low * 0.35
	for i in fade:
		var f := float(i) / float(fade)
		buf[i] = buf[i] * f + buf[total + i] * (1.0 - f)
	buf.resize(total)
	var data := PackedByteArray()
	data.resize(total * 2)
	for i in total:
		data.encode_s16(i * 2, int(clampf(buf[i], -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = data
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = total
	return w

## 双播放器交叉淡入淡出切换场景音乐
func play_music(key: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if key == music_key or not MUSIC_TRACKS.has(key):
		return
	var stream: AudioStream = load(MUSIC_TRACKS[key])
	if stream == null:
		return
	stream.loop = key != "death"
	music_key = key
	var old_p := music_a if music_a.playing else music_b
	var new_p := music_b if old_p == music_a else music_a
	if music_tween != null and music_tween.is_valid():
		music_tween.kill()
	new_p.stream = stream
	new_p.volume_db = -45.0
	new_p.play()
	music_tween = create_tween()
	music_tween.set_parallel(true)
	music_tween.tween_property(new_p, "volume_db", MUSIC_VOLUME, 1.0)
	music_tween.tween_property(old_p, "volume_db", -60.0, 1.0)
	music_tween.set_parallel(false)
	music_tween.tween_callback(old_p.stop)

## 退出时释放音轨引用，避免根部残留资源
func _exit_tree() -> void:
	save_game()
	save_settings()
	music_a.stop()
	music_b.stop()
	music_a.stream = null
	music_b.stream = null
	if music_layer != null:
		music_layer.stop()
		music_layer.stream = null

## 优先级：结局 > 剧情 > 战斗 > 丧尸逼近 > 驻车 > 行驶；威胁越高氛围层越响
func _update_music(delta: float) -> void:
	var tension := 0.0
	if game_over:
		play_music("story" if won else "death")
	elif story_active:
		play_music("story")
		tension = 0.1
	elif combat_active:
		play_music("combat")
		tension = 1.0
	elif _zombies_hunting():
		play_music("danger")
		tension = 0.72
	else:
		play_music("camp" if parked else "drive")
		if durability < 35.0:
			tension = 0.45
		elif is_night():
			tension = 0.22
		elif parked:
			tension = 0.12
	if music_layer != null:
		music_layer.volume_db = lerpf(music_layer.volume_db, -60.0 + tension * 46.0,
			1.0 - exp(-delta * 1.6))

## 附近是否有丧尸进入冲锋状态
func _zombies_hunting() -> bool:
	for z in zombies:
		if is_instance_valid(z) and z.is_hunting():
			if z.global_position.distance_to(rv.global_position) < 55.0:
				return true
	return false

# ---------- 设置 ----------
## 音频独立总线（Master 总音量 / Music 音乐 / SFX 音效）+ ConfigFile 持久化
func _init_settings() -> void:
	for bn in ["Music", "SFX"]:
		if AudioServer.get_bus_index(bn) == -1:
			AudioServer.add_bus()
			var idx := AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, bn)
			AudioServer.set_bus_send(idx, "Master")
	# 枪声专用总线：空间混响给街谷/车厢里的枪响一点尾音，其它音效不受影响
	if AudioServer.get_bus_index("Gunshot") == -1:
		AudioServer.add_bus()
		var gidx := AudioServer.bus_count - 1
		AudioServer.set_bus_name(gidx, "Gunshot")
		AudioServer.set_bus_send(gidx, "SFX")
		var rev := AudioEffectReverb.new()
		rev.room_size = 0.72
		rev.damping = 0.55
		rev.spread = 1.0
		rev.wet = 0.22
		rev.dry = 0.92
		rev.predelay_msec = 30.0
		AudioServer.add_bus_effect(gidx, rev)
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH)
	for k in ["master", "music", "sfx"]:
		settings[k] = clampf(float(cfg.get_value("audio", k, settings[k])), 0.0, 1.0)
	settings["fullscreen"] = bool(cfg.get_value("video", "fullscreen", false))
	settings["res_w"] = int(cfg.get_value("video", "res_w", 1600))
	settings["res_h"] = int(cfg.get_value("video", "res_h", 900))
	for action in DEFAULT_KEYS:
		keymap[action] = int(cfg.get_value("keys", action, DEFAULT_KEYS[action]))
	_apply_volume("master")
	_apply_volume("music")
	_apply_volume("sfx")
	_apply_video_settings()

func _apply_volume(key: String) -> void:
	var bus: String = {"master": "Master", "music": "Music", "sfx": "SFX"}[key]
	var idx := AudioServer.get_bus_index(bus)
	if idx == -1:
		return
	var v := float(settings[key])
	AudioServer.set_bus_mute(idx, v <= 0.01)
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(v, 0.01)))

func _apply_video_settings() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if bool(settings["fullscreen"]):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	var ws := Vector2i(int(settings["res_w"]), int(settings["res_h"]))
	# 低于 1600×900 一律抬到 1600×900（并受屏幕可用区限制），保证至少 900p 采样后再放大到窗口
	var screen := DisplayServer.screen_get_usable_rect()
	if ws.x < 1600 or ws.y < 900:
		ws = Vector2i(mini(1600, screen.size.x), mini(900, screen.size.y))
		settings["res_w"] = ws.x
		settings["res_h"] = ws.y
	ws = Vector2i(mini(ws.x, screen.size.x), mini(ws.y, screen.size.y))
	DisplayServer.window_set_size(ws)
	DisplayServer.window_set_position(screen.position + (screen.size - ws) / 2)

## HUD 设置面板即时生效；落盘在面板关闭与退出游戏时
func apply_setting(key: String, value: Variant) -> void:
	settings[key] = value
	if key in ["master", "music", "sfx"]:
		_apply_volume(key)
	else:
		_apply_video_settings()

func save_settings() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var cfg := ConfigFile.new()
	for k in ["master", "music", "sfx"]:
		cfg.set_value("audio", k, settings[k])
	cfg.set_value("video", "fullscreen", settings["fullscreen"])
	cfg.set_value("video", "res_w", settings["res_w"])
	cfg.set_value("video", "res_h", settings["res_h"])
	for action in keymap:
		cfg.set_value("keys", action, int(keymap[action]))
	cfg.save(SETTINGS_PATH)

# ---------- 相机（追尾 / 驾驶舱 / 车内） ----------
func _process(delta: float) -> void:
	_update_clouds(delta)
	_update_city_backdrop(delta)
	_update_viaduct()
	_update_helis(delta)
	_update_dispatch(delta)
	if _drive_test and not _drive_started:
		_drive_started = true
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_W
		ev.pressed = true
		Input.parse_input_event(ev)
	if _drive_test:
		_drive_log += delta
		if _drive_log >= 60.0:
			_drive_log = 0.0
			print("DRIVE dist=", snappedf(dist_km, 0.01), "km speed=", snappedf(rv.speed_kmh, 0.1),
				" weather=", weather, " zombies=", zombies.size(), " durability=", durability)
	if _gunner_test:
		_gunner_test_tick(delta)
	if _perf:
		_perf_t += delta
		if _perf_t >= 1.0:
			_perf_t = 0.0
			print("PERF fps=", Engine.get_frames_per_second(),
				" process_ms=", snappedf(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, 0.1),
				" children=", get_child_count(), " props=", props.size(),
				" zombies=", zombies.size(), " objects=",
				int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)))
	if _shot_at > 0.0:
		_shot_t += delta
		if _shot_cam:
			_shot_ft_acc += delta
			_shot_ft_n += 1
		if _shot_t >= _shot_at:
			_shot_at = -1.0
			if _dump:
				_dump_nodes()
				get_tree().quit()
				return
			if _shot_walk and not rv_walk_active:
				# --shotrvwalk：先驻车再起身车内行走，稳定 1.5s 后截帧
				_shot_walk = false
				parked = true
				rv.parked = true
				rv.speed_kmh = 0.0
				set_facilities_ui(false)
				start_rv_walk()
				_shot_at = 1.5
				_shot_t = 0.0
				return
			if _shot_combat and not combat_active:
				# --shotcombat：先驻车再下车战斗，稳定 1.5s 后截帧
				_shot_combat = false
				parked = true
				rv.parked = true
				rv.speed_kmh = 0.0
				set_facilities_ui(false)
				start_combat(0)
				if _shot_fps:
					get_player_body().toggle_fps()
				if _shot_ads:
					get_player_body().set_ads(true)
				if _shot_zombies > 0:
					# 先让玩家离开车门/车顶棚，再摆好丧尸；丧尸冻结 AI，稳定入镜且不会贴身抓伤
					_push_shot_player_forward(8.0)
					_spawn_shot_zombies(_shot_zombies)
					_shot_zombies = 0
				if _shot_zombie_lineup:
					_shot_zombie_lineup = false
					_push_shot_player_forward(8.0)
					_spawn_shot_zombie_lineup()
				if _shot_chief:
					_shot_chief = false
					var chief := _make_zombie_body("CHIEF")
					# 摆在玩家正前方 9m（战斗镜头的中轴上），速度归零让它站着不动，截帧位置可复现
					chief.position = get_player_body().global_position + Vector3(0.0, 0.6, -2.8)
					add_child(chief)
					chief.setup(self)
					chief.set("speed", 0.0)
					chief.set("wander_speed", 0.0)
					chief.alert_horde()
					print("CHIEFSPAWN ", chief.global_position)
				if _shot_return_hint:
					_shot_return_hint = false
					# 沿玩家面朝方向移出车门 46m，稳定后由真实步行交互更新距离/方向提示。
					_push_shot_player_forward(46.0)
					var return_pb := get_player_body()
					if return_pb != null and rv != null:
						print("[RETURNHINT] setup dist=%.1f" % rv.global_position.distance_to(return_pb.global_position))
				if _shot_loot != "":
					_setup_shot_loot(_shot_loot)
				# 等入场 toast 淡出，避免文字盖住画面；--loottest 要留够 3s 读条时间再截面板。
				# Fuse 帧要保留刚触发的红色撤离 toast，缩短摆场后的等待。
				var combat_shot_delay := 2.2
				if _shot_ads:
					combat_shot_delay = 2.6
				if _shot_zombie_pose == "Fuse":
					combat_shot_delay = 0.9
				_shot_at = 6.0 if _loot_autohold else combat_shot_delay
				_shot_t = 0.0
				return
			if _shot_sunroof and not combat_active:
				# --shotsunroof：驻车进车顶卧姿射击，稳定 1.5s 后截帧
				_shot_sunroof = false
				parked = true
				rv.parked = true
				rv.speed_kmh = 0.0
				set_facilities_ui(false)
				start_combat(1)
				if _shot_fps:
					get_player_body().toggle_fps()
				_shot_at = 1.5
				_shot_t = 0.0
				return
			if _shot_credits:
				# --shotcredits：打开署名面板，稳定 1.5s 后截帧
				_shot_credits = false
				hud.set_credits_visible(true)
				_shot_at = 1.5
				_shot_t = 0.0
				return
			if _shot_settings:
				# --shotsettings：打开设置面板，稳定 1.5s 后截帧
				_shot_settings = false
				hud.set_settings_visible(true)
				_shot_at = 1.5
				_shot_t = 0.0
				return
			if _shot_fac:
				# --shotfac：把车停稳后打开设施面板（验收装甲板条目），稳定 1.5s 后截帧
				_shot_fac = false
				parked = true
				hud.set_facilities_visible(true)
				if _shot_storage:
					hud.show_storage_panel(true)
				if _shot_roof_card:
					hud.open_roof_card()
				if _shot_dispatch:
					# 派遣卡：先把人派出去，再把读条推到 55%，让进度条在画面里是"走到一半"
					rv.parked = true
					rv.speed_kmh = 0.0
					dispatch_start("gas")
					if not dispatch_state.is_empty():
						dispatch_state["t"] = float(dispatch_state["dur"]) * 0.55
					hud.open_dispatch_panel()
				_shot_at = 1.5
				_shot_t = 0.0
				return
			if _shot_keyart_pose:
				# --shotkeyart：驻车迎战拉满人海，再往镜头前压三只"前景尸"，把参考图的前后层次补回来
				_shot_keyart_pose = false
				parked = true
				rv.parked = true
				rv.speed_kmh = 0.0
				set_facilities_ui(false)
				_horde_surge_forced = true
				horde_active = true
				_horde_t = 9999.0
				while zombies.size() < horde_surge_cap():
					_spawn_surge_cluster()
					if zombies.size() > 400:
						break
				_keyart_hold = true
				var cam_l := Vector3(6.2, 0.0, -10.5)
				var look_l := Vector3(0.2, 2.2, 1.0)
				var dir_l: Vector3 = (look_l - cam_l).normalized()
				var right_l: Vector3 = dir_l.cross(Vector3.UP).normalized()
				for i in 3:
					var p_l: Vector3 = cam_l + dir_l * (2.1 + float(i) * 0.9) + right_l * (1.2 - float(i) * 1.1)
					var pos: Vector3 = rv.to_global(p_l)
					pos.y = ground_height(pos.x, pos.z) + 0.03
					var fg := _make_zombie_body()
					fg.position = pos
					fg.scale = Vector3.ONE * 1.28
					add_child(fg)
					fg.setup(self)
					fg.set_physics_process(false)
					fg.set("speed", 0.0)
					fg.set("wander_speed", 0.0)
					zombies.append(fg)
				_shot_at = 3.5
				_shot_t = 0.0
				return
			if _shot_horde_pose:
				# --shothorde：驻车迎战，把尸潮人海拉满，稳定 3s 后从车后上方俯拍
				_shot_horde_pose = false
				parked = true
				rv.parked = true
				rv.speed_kmh = 0.0
				_horde_surge_forced = true
				horde_active = true
				_horde_t = 9999.0
				while zombies.size() < horde_surge_cap():
					_spawn_surge_cluster()
					if zombies.size() > 400:
						break
				if _shot_op:
					view_mode = 3
				_shot_at = 3.0
				_shot_t = 0.0
				return
			if _shot_cab:
				# --shotcab：切车内视角看驾驶座，稳定 1.5s 后截帧
				_shot_cab = false
				view_mode = 2
				_shot_cab_cam = true
				_shot_at = 1.5
				_shot_t = 0.0
				return
			if _shot_seat:
				# --shotseat：切车内视角看副驾队友，稳定 1.5s 后截帧
				_shot_seat = false
				view_mode = 2
				_shot_seat_cam = true
				_shot_at = 1.5
				_shot_t = 0.0
				return
			if _shot_cabin:
				# --shotcabin：切车内视角整舱俯拍，稳定 1.5s 后截帧
				_shot_cabin = false
				view_mode = 2
				_shot_at = 1.5
				_shot_t = 0.0
				return
			if _shot_story_id != "":
				# --shotstory=ID：驻车打开指定剧情，打字机直接出全文露出选项，稳定 1s 截帧
				var sid := _shot_story_id
				_shot_story_id = ""
				parked = true
				rv.parked = true
				rv.speed_kmh = 0.0
				story.set_process(false)
				story._open(sid)
				hud._shown = hud._full_text.length()
				hud.story_text.text = hud._full_text
				hud._show_options()
				_shot_story_shown = true
				_shot_at = 1.0
				_shot_t = 0.0
				return
			if _shot_quest:
				# --shotquest：打开任务日志，稳定 0.5s 截帧
				_shot_quest = false
				hud.set_quest_log_visible(true)
				_shot_at = 0.5
				_shot_t = 0.0
				return
			if _shot_crew:
				# --shotcrew：注入演示羁绊阶梯值（3/2/1/0 心），打开队伍面板；空车时先塞 4 名命名队友
				_shot_crew = false
				if crew_members.is_empty():
					for id in CREW_ORDER:
						var d: Dictionary = survivors_data.get(id, {})
						if d.is_empty():
							continue
						crew_members.append(d)
						if crew_members.size() >= 4:
							break
					crew = crew_members.size()
				var demo_b := [45.0, 30.0, 15.0, 0.0, 0.0]
				for i in crew_members.size():
					bonds[String(crew_members[i].get("id", ""))] = demo_b[i]
				hud.set_crew(crew_members)
				hud.update_stats(self)
				hud.crew_visible = true
				hud.crew_panel.visible = true
				_shot_at = 0.5
				_shot_t = 0.0
				return
			if _shot_city:
				# --shotcity：机位落进最近镇区支路，验收街道楼群/店铺/道具
				_shot_city = false
				_shot_city_pose()
				_shot_at = 0.8
				_shot_t = 0.0
				return
			if _shot_skyline:
				# --shotskyline：站在路面上平视远景天际线
				_shot_skyline = false
				_shot_skyline_pose()
				_shot_at = 0.8
				_shot_t = 0.0
				return
			if _veg_probe:
				# --vegprobe：把新素材并排摆在车前，逐件验收尺寸/朝向/贴图
				_veg_probe = false
				_veg_probe_setup()
				_shot_at = 1.2
				_shot_t = 0.0
				return
			if _camp_probe:
				# --campprobe：生成支路尽头营地并近距离验收陈设与火光
				_camp_probe = false
				var deplete_probe := _camp_probe_depleted
				_camp_probe_depleted = false
				_camp_probe_setup(deplete_probe)
				_shot_at = 1.2
				_shot_t = 0.0
				return
			# 剧情可能在截帧准备阶段再次触发，保存前始终收起，避免挡住验收画面
			if story != null and not _shot_story_shown:
				story.set_process(false)
				story.active = false
				story_active = false
				hud.hide_story()
			if _shot_fire and get_player_body() != null:
				get_player_body()._try_fire()
			if _shot_banner and hud != null:
				_shot_banner = false
				hud.force_horde_banner("尸潮来袭！")
			if _shot_recruit and hud != null:
				_shot_recruit = false
				hud.show_recruit_card(survivors_data.get("erin", {}), 78, 3, true,
					"res://assets/portraits/erin.png", func() -> void: pass, func() -> void: pass)
			if _shot_menu and hud != null:
				_shot_menu = false
				open_pause_menu()
			if _shot_hurt and get_player_body() != null:
				var pb := get_player_body()
				pb.take_damage(12.0, pb.global_position + Vector3(3.0, 0.0, 4.0))
			print("SHOTSTAT ", _shot_path.get_file(), " draw_calls=",
				int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
				" fps=", Engine.get_frames_per_second(),
				" avg_ms=", snappedf(_shot_ft_acc / maxf(_shot_ft_n, 1) * 1000.0, 0.1),
				" prims=", int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
				" vram_mb=", snappedf(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, 0.1),
				" process_ms=", snappedf(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, 0.1),
				" physics_ms=", snappedf(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, 0.1),
				" gpu=", RenderingServer.get_video_adapter_name(),
				" focused=", DisplayServer.window_is_focused())
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(_shot_path)
			get_tree().quit()
			return
	if rv == null:
		return
	_update_music(delta)
	sfx.set_engine(clampf(rv.speed_kmh / 55.0, 0.0, 1.0))
	# 驾驶舱/车厢/车内行走隔音；下车与车顶战斗保持原音量
	sfx.set_rv_interior(_inside_view() and not combat_active)
	# G：驻车时下车战斗 / 战斗中回到驾驶座或车内走动（player.gd 内部也处理结束）
	var gk := is_key("combat")
	if gk and not _g_down and not game_over and not story_active:
		if combat_active:
			end_combat()
		elif rv_walk_active:
			# 驻车时车内按 G 的目标是下车：直接结束车内行走并生成地面玩家，避免“先回座、再按一次”。
			end_rv_walk()
			if parked:
				start_combat(0)
		elif parked:
			start_combat(0)
	_g_down = gk
	# T：天窗/车顶守卫（行驶中也可探身开火）；车内走动中按 T = 队友继续代驾，自己爬车顶
	var tk := is_key("roof")
	if tk and not _t_down and not game_over and not story_active:
		if combat_active or rv_walk_active:
			end_combat()
		else:
			start_combat(1)
	_t_down = tk
	# 车顶/射孔/遇袭生活位射手在行驶/驻车/战斗/玩家车内走动时都持续自动射击
	_update_auto_gunners(delta)
	_update_sit_crew_animations(delta)
	_update_cabin_fx(delta)
	_update_hull_damage()
	_update_carry()
	_update_junction_choice(delta)
	if _horde_banner_t > 0.0:
		_horde_banner_t -= delta
	if _recruit_test_t > 0.0:
		if _recruit_test_sv == null:
			# 车边摆一名幸存者（艾琳），端到端跑"靠近→弹卡→确认入队→每日被动"
			var s := CharacterBody3D.new()
			s.set_script(SURVIVOR_SCRIPT)
			add_child(s)
			s.setup("erin")
			s.position = rv.global_position + Vector3(2.4, 0.0, 3.0)
			_recruit_test_sv = s
		_recruit_test_t -= delta
		if _recruit_test_t <= 0.0:
			var sv := _recruit_test_sv
			if is_instance_valid(sv):
				request_recruit(sv)
				print("RECRUITCARD open=%s name=%s" % [str(hud.recruit_open), String(survivors_data.get("erin", {}).get("name", ""))])
				hud.recruit_accept()
				print("RECRUITOK crew=%d last=%s" % [crew, String(crew_members[crew_members.size() - 1].get("name", ""))])
				var d0 := durability
				var m0 := morale
				durability = 88.0
				d0 = 88.0
				_on_day_passed()
				print("RECRUITPASSIVE dur %.0f->%.0f morale %.0f->%.0f" % [d0, durability, m0, morale])
			get_tree().quit()
	# --chieftest：驻车 + 车前 9m 摆一只首领，让它自己跑完蓄力/撞车/半血吼叫
	if _chief_ai_test and rv != null:
		_chief_ai_test = false
		parked = true
		rv.parked = true
		var cz := _make_zombie_body("CHIEF")
		cz.position = rv.global_position + Vector3(0.0, 1.2, -9.0)
		add_child(cz)
		cz.setup(self)
		zombies.append(cz)
		cz.alert_horde()
		cz.set("_ram_cd", 0.0)
		_chief_dbg = cz
		_chief_dbg_t = 5.0
	if _chief_dbg_t > 0.0 and _chief_dbg != null and is_instance_valid(_chief_dbg):
		_chief_dbg_t -= delta
		# 2s 后把它打到 45% 血，触发半血吼叫
		if _chief_dbg_t < 3.0 and not _chief_dbg.get("_roar_done"):
			_chief_dbg.set("hp", float(_chief_dbg.get("max_hp")) * 0.45)
		if _chief_dbg_t <= 0.0:
			print("CHIEFDBG end dur=%.0f parts=%.0f" % [durability, parts])
	# --hordetest 第二步：真放一只首领并真把它打死，验证"击杀首领 → 单独一笔奖励"这条回路
	if _horde_chief_test and rv != null:
		_horde_chief_test = false
		var ch := _spawn_horde_chief()
		if ch != null:
			print("CHIEFSPAWN ", ch.global_position)
			var killed = ch.on_shot(99999.0, false, Vector3.FORWARD)
			print("CHIEFSHOT killed=", killed)
	_update_horde(delta)
	if combat_active:
		trauma = maxf(0.0, trauma - delta * 1.4)
		_update_loot_interaction(delta)
		return
	# 驻车（F）与设施（E）：车内行走时也必须响应（驻车键=出发），故在行走提前 return 之前读
	var f := is_key("park")
	if f and not _f_down and not game_over:
		_toggle_park()
	_f_down = f
	var e := is_key("interact")
	if e and not _e_down and parked and not game_over:
		set_facilities_ui(not facilities_visible)
	_e_down = e
	_update_parked_branch_hint()
	if rv_walk_active:
		# 车内行走：相机由玩家节点接管，显隐在 start/end 里一次性设好
		return
	var pressed := is_key("crouch")
	if pressed and not _c_down:
		view_mode = (view_mode + 1) % 4
		_fv_yaw = 0.0
		_fv_pitch = 0.0
		hud.toast(["车外视角", "驾驶位视角 · 第一人称", "车厢视角 · 按住右键环顾", "高空视角 · 看整车与绕车尸潮"][view_mode])
	_c_down = pressed
	# 追尾/高空视角只看 GLB 车壳；车内/驾驶舱视角隐藏车壳、显示程序化内饰与队友
	rv_model.visible = _ext_view()
	interior.visible = _inside_view()
	for i in crew_figures.size():
		# 车顶哨随外露车壳一起可见（外部视角）；舱内槽位在驾驶舱/车厢视角可见
		var on_roof: bool = crew_figures[i].get_meta("exterior", false)
		crew_figures[i].visible = i < crew_members.size() and ((on_roof and _ext_view()) or (not on_roof and _inside_view()))
	if driver_figure != null:
		driver_figure.visible = view_mode == 2 and not combat_active and not crew_driving
	# 内饰前挡比车壳碰撞盒更靠前：车内视角隐藏贴在这一带之外的丧尸，避免看起来钻进驾驶室
	for zb in zombies:
		if not is_instance_valid(zb):
			continue
		var lz := rv.to_local((zb as Node3D).global_position).z
		(zb as Node3D).visible = _ext_view() or lz <= -6.6 or lz >= -4.5
	_update_banter(delta)
	_update_crew_wander(delta)
	_update_idle_motions(delta)
	_update_road_bump(delta)
	if view_mode == 1:
		cam.global_position = rv.to_global(Vector3(-0.55, 1.2, -3.05) * INTERIOR_SCALE)
		cam.look_at(rv.to_global(Vector3(-0.55, 0.9, -30.0) * INTERIOR_SCALE))
		cam.fov = 82.0
		_apply_road_bump_to_cam(0.55, 1.0)
	elif view_mode == 2:
		# 后铺上方俯拍：餐桌当前景，灶台/货架队友为中景，副驾在车头；后移+抬视线+宽 fov 保证后舱两人完整入镜
		cam.global_position = rv.to_global(Vector3(0.0, 1.66, 2.6) * INTERIOR_SCALE)
		# 自由视角：按住右键拖动环顾舱内（默认朝车头的略俯视线为基准）
		var base_dir := Vector3(0.0, -0.148, -0.989)
		var look_dir := Basis(Vector3.UP, _fv_yaw) * Basis(Vector3.RIGHT, _fv_pitch) * base_dir
		cam.look_at(cam.global_position + rv.global_transform.basis * look_dir * 5.0, Vector3.UP)
		cam.fov = 78.0
		_apply_road_bump_to_cam(0.42, 0.72)
		if _shot_cab_cam:
			# --shotcab：主驾正侧面近拍，验收坐姿穿模
			cam.global_position = rv.to_global(Vector3(0.5, 0.95, -3.05) * INTERIOR_SCALE)
			cam.look_at(rv.to_global(Vector3(-0.55, 0.5, -3.05) * INTERIOR_SCALE), Vector3.UP)
			cam.fov = 55.0
		if _shot_seat_cam:
			# --shotseat：副驾正侧面近拍，验收座位队友
			cam.global_position = rv.to_global(Vector3(-0.5, 0.95, -3.05) * INTERIOR_SCALE)
			cam.look_at(rv.to_global(Vector3(0.55, 0.5, -3.05) * INTERIOR_SCALE), Vector3.UP)
			cam.fov = 55.0
		if _shot_bunk_cam:
			# --shotbunk：床尾高位越过半墙俯拍，两层铺/枕头/布帘同框
			cam.global_position = rv.to_global(Vector3(-0.20, 1.90, 0.90) * INTERIOR_SCALE)
			cam.look_at(rv.to_global(Vector3(-1.05, 0.30, 2.20) * INTERIOR_SCALE), Vector3.UP)
			cam.fov = 72.0
		if _shot_pet_cam:
			# --shotpet：从过道低机位正对尾舱长椅宠物窝，软垫/宠物/食盆/墙面项圈同框
			cam.global_position = rv.to_global(Vector3(0.28, 0.98, 1.05) * INTERIOR_SCALE)
			cam.look_at(rv.to_global(Vector3(0.02, 0.62, 2.55) * INTERIOR_SCALE), Vector3.UP)
			cam.fov = 60.0
	elif _shot_keyart_cam:
		# --shotkeyart：参考图第 1 格的低位 3/4 车前机位（机高 1.6m，仰角带出车顶射手与旗）
		cam.global_position = rv.to_global(Vector3(6.2, 1.6, -10.5))
		cam.look_at(rv.to_global(Vector3(0.2, 2.2, 1.0)), Vector3.UP)
		cam.fov = 46.0
	elif _shot_cam:
		cam.global_position = _shot_cam_pos
		cam.look_at(_shot_cam_look, Vector3.UP)
		cam.fov = _shot_cam_fov
	elif _shot_roof_cam:
		# --shotroof：右后上斜俯拍整片车顶（工事裙板/沙袋/指挥塔同框）
		cam.global_position = rv.to_global(Vector3(5.6, 6.4, 7.8))
		cam.look_at(rv.to_global(Vector3(0.0, 2.1, 0.2)), Vector3.UP)
		cam.fov = 44.0
	elif _shot_flag_cam:
		# --shotflag：车尾正后上方平拍黑旗（验收参考图第 1 格的旗面与车头货箱）
		cam.global_position = rv.to_global(Vector3(0.8, 3.6, 10.4))
		cam.look_at(rv.to_global(Vector3(-0.8, 2.45, 3.6)), Vector3.UP)
		cam.fov = 42.0
	elif _shot_bus_cam:
		# --shotbus：参考图第 1 格那种 3/4 侧前方机位，整车涂装 + 车顶件一起看
		cam.global_position = rv.to_global(Vector3(7.6, 3.1, -11.2))
		cam.look_at(rv.to_global(Vector3(0.0, 1.55, 0.4)), Vector3.UP)
		cam.fov = 38.0
	elif _shot_horde_cam:
		# --shothorde：参考图第 2 格那种车后上方俯拍，整车 + 人海同框
		cam.global_position = rv.to_global(Vector3(0.0, 13.0, 7.0))
		cam.look_at(rv.to_global(Vector3(0.0, 0.4, -14.0)), Vector3.UP)
		cam.fov = 62.0
	elif view_mode == 3:
		# 高空视角（V 键第四档）：吊在车后上方俯视，整车 + 绕车尸潮 + 路面一起看（参考图第 2 格的取景）
		var aerial := rv.to_global(Vector3(0.0, 11.0, 13.5))
		aerial.y = maxf(aerial.y, ground_height(aerial.x, aerial.z) + 5.0)
		cam_pos = cam_pos.lerp(aerial, 1.0 - exp(-4.5 * delta))
		cam.global_position = cam_pos
		cam.look_at(rv.to_global(Vector3(0.0, 0.4, -8.0)), Vector3.UP)
		cam.fov = 62.0 + (rv.speed_kmh / MAX_KMH) * 8.0
		_apply_road_bump_to_cam(0.22, 0.35)
	else:
		var target := rv.global_position + Vector3(0, 3.5, 11.0)
		cam_pos = cam_pos.lerp(target, 1.0 - exp(-5.0 * delta))
		cam.global_position = cam_pos
		var shake := trauma * trauma
		cam.global_position += Vector3(
			randf_range(-1, 1) * 0.5 * shake,
			randf_range(-1, 1) * 0.4 * shake,
			0)
		cam.look_at(rv.global_position + Vector3(0, 1.3, -12.0))
		cam.fov = 58.0 + (rv.speed_kmh / MAX_KMH) * 12.0
		_apply_road_bump_to_cam(0.85, 0.82)
	trauma = maxf(0.0, trauma - delta * 1.4)

## 路面颠簸只做反馈，不替玩家限速：山路高频、乡镇补丁中等、城区近乎抹平；车速起来后才出现。
func _update_road_bump(delta: float) -> void:
	if rv == null or not is_instance_valid(rv):
		return
	var profile := road_profile_at(rv.global_position.z)
	var roughness := clampf(
		float(profile.get("mountain", 0.0)) * 0.95
		+ float(profile.get("town", 0.0)) * 0.34
		+ float(profile.get("city", 0.0)) * 0.08,
		0.0, 1.0)
	var speed_gain := smoothstep(8.0, 76.0, float(rv.speed_kmh))
	var high_speed_gain := lerpf(0.82, 1.22, smoothstep(45.0, 140.0, float(rv.speed_kmh)))
	_road_bump_energy = lerpf(_road_bump_energy, roughness * speed_gain * high_speed_gain, 1.0 - exp(-7.0 * delta))

	var z_phase := -rv.global_position.z
	# 空间频率按重车悬架节奏取 1~4Hz（140km/h），避免逐帧白噪声式抖动。
	var wave_y := (sin(z_phase * 0.16) + 0.55 * sin(z_phase * 0.34 + 1.7) + 0.28 * sin(z_phase * 0.67 + 4.2)) / 1.83
	var wave_x := (sin(z_phase * 0.13 + 2.4) + 0.45 * sin(z_phase * 0.29 + 0.6)) / 1.45
	var wave_pitch := (sin(z_phase * 0.22 + 0.8) + 0.40 * sin(z_phase * 0.52 + 2.2)) / 1.40
	var wave_roll := (sin(z_phase * 0.19 + 1.1) + 0.50 * sin(z_phase * 0.43 + 3.4)) / 1.50
	# 波形本身随里程连续；只平滑能量淡入淡出，不再低通位移，否则高频颠簸会被相机插值吃掉。
	_road_bump_pos = Vector3(wave_x * 0.040, wave_y * 0.070, 0.0) * _road_bump_energy
	_road_bump_rot = Vector3(wave_pitch * 0.0065, 0.0, wave_roll * 0.0075) * _road_bump_energy
	if _drive_test:
		_road_feel_log += delta
		if _road_feel_log >= 1.0:
			_road_feel_log = 0.0
			print("ROADFEEL class=", profile.get("class", "?"),
				" speed=", snappedf(float(rv.speed_kmh), 0.1),
				" rough=", snappedf(roughness, 0.01),
				" energy=", snappedf(_road_bump_energy, 0.01),
				" pos_y=", snappedf(_road_bump_pos.y, 0.001),
				" roll=", snappedf(_road_bump_rot.z, 0.001))

func _apply_road_bump_to_cam(pos_gain: float, rot_gain: float) -> void:
	if cam == null or _road_bump_energy < 0.002:
		return
	cam.global_position += rv.global_transform.basis * (_road_bump_pos * pos_gain)
	cam.rotate_x(_road_bump_rot.x * rot_gain)
	cam.rotate_z(_road_bump_rot.z * rot_gain)

## 外部视角（追尾 0 / 高空 3）：车壳与外露构件可见、内饰隐藏
func _ext_view() -> bool:
	return view_mode == 0 or view_mode == 3

## 舱内视角（驾驶位 1 / 车厢 2）：内饰可见、车壳隐藏
func _inside_view() -> bool:
	return view_mode == 1 or view_mode == 2

func add_trauma(amount: float) -> void:
	trauma = minf(1.0, trauma + amount)

## 截帧：城区段直接站路中看楼群峡谷；其他区域找路两侧都有楼的聚落，找不到再摆一段小镇街
func _shot_city_pose() -> void:
	if zone_at(rv.global_position.z) == "city":
		var cz := rv.global_position.z - 10.0
		var ccx := road_x(cz)
		var lz2 := cz - 70.0
		_shot_cam_pos = Vector3(ccx, ground_height(ccx, cz) + 2.0, cz)
		_shot_cam_look = Vector3(road_x(lz2), ground_height(road_x(lz2), lz2) + 2.4, lz2)
		_shot_cam_fov = 62.0
		_shot_cam = true
		_shot_ft_acc = 0.0
		_shot_ft_n = 0
		return
	var left: Array[float] = []
	var right: Array[float] = []
	for n in get_children():
		var n3 := n as Node3D
		if n3 == null or n3.scene_file_path != BUILDING_SCENE.resource_path:
			continue
		var bz := n3.global_position.z
		if bz > rv.global_position.z + 20.0 or bz < rv.global_position.z - 420.0:
			continue
		if n3.global_position.x < road_x(bz) - 12.0:
			left.append(bz)
		elif n3.global_position.x > road_x(bz) + 12.0:
			right.append(bz)
	var best_z := INF
	var best_score := 0
	for lz in left:
		var lcount := 0
		var rcount := 0
		for z2 in left:
			if absf(z2 - lz) < 45.0:
				lcount += 1
		var rz_near := INF
		for rz in right:
			if absf(rz - lz) < 45.0:
				rcount += 1
				if absf(rz - lz) < absf(rz_near - lz):
					rz_near = rz
		var score := mini(lcount, rcount)
		if score > best_score:
			best_score = score
			best_z = (lz + rz_near) * 0.5
	if best_score >= 2:
		var cam_z := best_z + 26.0
		var cx := road_x(cam_z)
		var ahead := best_z - 34.0
		_shot_cam_pos = Vector3(cx, ground_height(cx, cam_z) + 2.0, cam_z)
		_shot_cam_look = Vector3(road_x(ahead), ground_height(road_x(ahead), ahead) + 2.2, ahead)
		_shot_cam_fov = 62.0
		_shot_cam = true
		return
	# 附近没有天然双面街道：用同一套聚落生成器在车前固定摆一段小镇街，验收镇区画面
	var zc := rv.global_position.z - 150.0
	_wseed(zc, 11)
	_hamlet_town(zc)
	var cam_z := zc + 55.0
	var cx := road_x(cam_z)
	var look_z := zc - 25.0
	_shot_cam_pos = Vector3(cx, ground_height(cx, cam_z) + 2.0, cam_z)
	_shot_cam_look = Vector3(road_x(look_z), ground_height(road_x(look_z), look_z) + 2.2, look_z)
	_shot_cam_fov = 62.0
	_shot_cam = true

## 截帧：站在右车道看向地平线，验收远景天际线与空气透视
func _shot_skyline_pose() -> void:
	var cz := rv.global_position.z - 12.0
	var cx := road_x(cz) + 3.0
	var lz := cz - 260.0
	var lx := road_x(lz)
	_shot_cam_pos = Vector3(cx, ground_height(cx, cz) + 2.6, cz)
	_shot_cam_look = Vector3(lx, ground_height(lx, lz) + 4.2, lz)
	_shot_cam_fov = 50.0
	_shot_cam = true
	_shot_ft_acc = 0.0
	_shot_ft_n = 0

## --campprobe：在下一个岔口支路尽头生成营地，机位贴近验收陈设/火光/落地
func _camp_probe_setup(depleted := false) -> void:
	var n := int(floor(-rv.global_position.z / JUNCTION_EVERY)) + 1
	var jid := "grid:%d" % n
	var e := _branch_end(n)
	if not _in_water(e.x, e.z):
		_update_branch_trails()
		_ensure_branch_supply(jid, e, false)
		if depleted:
			var loot := _find_branch_loot_point(jid)
			if loot != null:
				# 走真实“全部拿取”结算，而不是只隐藏箱子，顺带验证灯杆联动。
				looting = true
				_loot_target = loot
				take_loot_all()
			else:
				_mark_branch_supply_depleted(jid)
	_shot_cam_pos = Vector3(e.x + 7.5, ground_height(e.x + 7.5, e.z + 8.0) + 2.3, e.z + 8.0)
	_shot_cam_look = Vector3(e.x + 1.0, ground_height(e.x, e.z) + 1.0, e.z - 1.0)
	_shot_cam_fov = 58.0
	_shot_cam = true
	_shot_ft_acc = 0.0
	_shot_ft_n = 0

## --vegprobe：把新素材按真实生成参数并排摆两排，近距离验收尺寸/朝向/贴图/落地
func _veg_probe_setup() -> void:
	var cz := rv.global_position.z - 20.0
	var cx := road_x(cz)
	var items := [
		[SHRUB_SCENES[0], 1.0, false], [SHRUB_SCENES[1], 1.0, false], [SHRUB_SCENES[2], 1.0, false],
		[DEADTRUNK_SCENE, 4.0, true], [ROCK_SCENES[0], 2.4, true], [ROCK_SCENES[1], 2.4, true],
		[CRATE_SCENE, 0.7, false], [BARREL_SCENE, 0.9, false], [TYRE_SCENE, 0.42, false],
		[TRASHBAG_SCENE, 0.7, false], [COVERED_CAR_SCENE, 4.6, true], [BARRIER_SCENE, 0.9, false],
	]
	for i in items.size():
		var col := i % 6
		var row := i / 6
		var x: float = cx - 6.0 + float(col) * 2.4
		var z: float = cz - float(row) * 5.0
		_place_scenery(items[i][0], x, z, items[i][1], items[i][2])
	_shot_cam_pos = Vector3(cx, ground_height(cx, cz + 9.0) + 1.5, cz + 9.0)
	_shot_cam_look = Vector3(cx, ground_height(cx, cz) + 0.9, cz - 2.0)
	_shot_cam_fov = 55.0
	_shot_cam = true
	_shot_ft_acc = 0.0
	_shot_ft_n = 0

## 截帧：把玩家沿视线方向前移，离开车侧/棚顶的遮挡
func _push_shot_player_forward(dist: float) -> void:
	var pb := get_player_body()
	if pb == null:
		return
	var fwd := Basis(Vector3.UP, float(pb.get("aim_yaw"))) * Vector3(0.0, 0.0, -1.0)
	var p: Vector3 = pb.global_position + fwd * dist
	pb.global_position = Vector3(p.x, ground_height(p.x, p.z), p.z)

## 截帧：在玩家正前方补生成 N 只丧尸，验收交火/ADS 画面
func _spawn_shot_zombies(n: int) -> void:
	var pb := get_player_body()
	if pb == null:
		return
	var yaw_basis := Basis(Vector3.UP, float(pb.get("aim_yaw")))
	var fwd := yaw_basis * Vector3(0.0, 0.0, -1.0)
	var right := yaw_basis * Vector3(1.0, 0.0, 0.0)
	for i in n:
		var off := right * (float(i) - float(n - 1) * 0.5) * 2.5
		var pos := pb.global_position + fwd * 7.0 + off
		pos.y = ground_height(pos.x, pos.z) + 0.03
		var zb := _make_zombie_body()
		zb.position = pos
		add_child(zb)
		zb.setup(self)
		zb.set_physics_process(false)
		zombies.append(zb)

## 截帧：单排摆开六种丧尸，专门验收类型体型与低成本剪影配件。
func _spawn_shot_zombie_lineup() -> void:
	var pb := get_player_body()
	if pb == null:
		return
	# 阵容帧不与自然刷怪/尸潮横幅互相干扰，避免镜头被抓伤红屏和额外尸群挡住。
	for old in zombies:
		if is_instance_valid(old):
			old.queue_free()
	zombies.clear()
	horde_active = false
	_horde_banner_t = 0.0
	var all_kinds := ["RUNNER", "BRUTE", "CHIEF", "BLOATER", "SCREAMER", "SHAMBLER"]
	var kinds := []
	if _shot_zombie_kind != "":
		for only_kind in all_kinds:
			if only_kind == _shot_zombie_kind:
				kinds.append(only_kind)
	if kinds.is_empty():
		kinds = all_kinds
	var spacing := 1.54
	var fwd := Basis(Vector3.UP, float(pb.get("aim_yaw"))) * Vector3(0.0, 0.0, -1.0)
	for i in kinds.size():
		# 六类横排时间距 1.54m；单类型近景抽查可用 --zombiekind + --zombiedist。
		var x_offset := (float(i) - float(kinds.size() - 1) * 0.5) * spacing
		var pos: Vector3 = pb.global_position + fwd * _shot_zombie_dist + pb.global_basis.x * x_offset
		pos.y = ground_height(pos.x, pos.z) + 0.03
		var kind: String = String(kinds[i])
		var force_model := _shot_zombie_model if kind == "SHAMBLER" else ""
		var zb := _make_zombie_body(kind, force_model)
		zb.position = pos
		add_child(zb)
		zb.setup(self)
		zb.rotation.y = atan2(pb.global_position.x - pos.x, pb.global_position.z - pos.z)
		zb.set_physics_process(false)
		if _shot_zombie_pose != "":
			_freeze_shot_zombie_pose(zb, _shot_zombie_pose)
		if kind == "CHIEF":
			# 阵容帧只验收模型/配件；放大后的首领名牌和血条会压住头盔，截帧时隐藏。
			for label_node in zb.find_children("*", "Label3D", true, false):
				label_node.visible = false
			for sprite_node in zb.find_children("*", "Sprite3D", true, false):
				sprite_node.visible = false
		zombies.append(zb)
		var prop_count := 0
		for n in zb.find_children("*", "MeshInstance3D", true, false):
			if n.has_meta("silhouette_prop"):
				prop_count += 1
		print("ZOMBIELINEUP kind=", kind, " props=", prop_count, " pos=", pos)
	print("ZOMBIELINEUP spawned=", kinds.size())

## 阵容帧冻结到指定动画相位：AI 已停，但 BoneAttachment/骨骼仍按该姿势求值，
## 用来验收背心、肩甲、鼓腹等挂骨配件在攻击/行走/倒地姿态下是否漂移或穿模。
func _freeze_shot_zombie_pose(zb: Node3D, pose_name: String) -> void:
	var ap: AnimationPlayer = zb.get("anim")
	if ap == null:
		return
	if pose_name == "Scream":
		if zb.has_method("play_screech"):
			zb.call("play_screech")
		var screech_registered := sfx != null and sfx.is_stream_registered("screamer_screech")
		print("ZOMBIESCREAM kind=", zb.get("kind_name"),
			" called=", zb.has_method("play_screech"), " registered=", screech_registered)
		return
	if pose_name == "Fuse":
		if zb.has_method("preview_fuse") and String(zb.get("kind_name")) == "BLOATER":
			var fuse_charge := clampf(_shot_zombie_phase if _shot_zombie_phase >= 0.0 else 0.82, 0.01, 0.99)
			zb.call("preview_fuse", fuse_charge)
			if zb.has_method("play_fuse_tick"):
				zb.call("play_fuse_tick")
			var tick_registered := sfx != null and sfx.is_stream_registered("bloater_tick")
			var walk_name := StringName("Walk")
			if ap.has_animation(walk_name):
				var walk_anim := ap.get_animation(walk_name)
				ap.play(walk_name)
				ap.seek(walk_anim.length * 0.45, true)
				ap.speed_scale = 0.0
			print("ZOMBIEFUSE kind=", zb.get("kind_name"), " charge=", snappedf(fuse_charge, 0.01),
				" tick_registered=", tick_registered)
		else:
			print("ZOMBIEFUSE unsupported kind=", zb.get("kind_name"))
		return
	if pose_name == "Detonate":
		# BLOATER 正常死亡会立即走爆炸路径；冻结到死亡后段，验收鼓腹/脓包是否已随爆炸隐藏。
		if zb.has_method("_detonate"):
			zb.call("_detonate")
		var death_name := StringName("Death")
		if ap.has_animation(death_name):
			var death_anim := ap.get_animation(death_name)
			var det_phase := clampf(_shot_zombie_phase if _shot_zombie_phase >= 0.0 else 0.82, 0.01, 0.99)
			ap.play(death_name)
			ap.seek(death_anim.length * det_phase, true)
			ap.speed_scale = 0.0
		var visible_props := 0
		var hidden_props := 0
		for n in zb.find_children("*", "MeshInstance3D", true, false):
			if n.has_meta("silhouette_prop"):
				if n.visible:
					visible_props += 1
				else:
					hidden_props += 1
		var blast_registered := sfx != null and sfx.is_stream_registered("explosion_blast")
		print("ZOMBIEDETONATE kind=", zb.get("kind_name"), " hidden=", hidden_props,
			" visible=", visible_props, " blast_registered=", blast_registered)
		return
	var anim_name := StringName(pose_name)
	if not ap.has_animation(anim_name):
		print("ZOMBIEPOSE missing=", pose_name, " kind=", zb.get("kind_name"))
		return
	var anim := ap.get_animation(anim_name)
	var phase := _shot_zombie_phase
	if phase < 0.0:
		# 死亡动画通常最后才完全倒地；默认 0.82，避免停在刚开始屈膝的站姿。
		phase = 0.82 if pose_name == "Death" else 0.45
	phase = clampf(phase, 0.01, 0.99)
	var seek_t := anim.length * phase
	ap.play(anim_name)
	ap.seek(seek_t, true)
	ap.speed_scale = 0.0
	if pose_name == "Death" and zb.has_method("_update_death_prop_hide"):
		# 与真实死亡推进一致：越过倒地中段才隐藏刚性前襟，早段冻结帧仍保留配件。
		zb.call("_update_death_prop_hide")
	print("ZOMBIEPOSE kind=", zb.get("kind_name"), " anim=", pose_name, " phase=", snappedf(phase, 0.01), " t=", snappedf(seek_t, 0.01))

## 截帧：把玩家站到最近的目标类型搜刮点前，保留 E 搜刮提示（不弹面板挡陈设）
func _setup_shot_loot(kind: String) -> void:
	var target: Node3D = null
	var best_d := INF
	for p in get_tree().get_nodes_in_group("loot_point"):
		if String(p.get("kind")) != kind:
			continue
		var d: float = (p as Node3D).global_position.distance_to(rv.global_position)
		if d < best_d:
			best_d = d
			target = p
	var pb := get_player_body()
	if target == null or pb == null:
		return
	var g := target.global_position
	# 镇内丧尸凑在搜刮点旁会立刻抓伤玩家，验收画面先清掉近身威胁
	for i in range(zombies.size() - 1, -1, -1):
		if is_instance_valid(zombies[i]) and (zombies[i] as Node3D).global_position.distance_to(g) < 16.0:
			zombies[i].queue_free()
			zombies.remove_at(i)
	# 从店铺正面右前方 3/4 角取景：能看到货架、冰柜和收银台，不被背板/柜台挡死
	# 站位要落在 search.radius（4.5m）内，否则验收帧里 E 提示不出现
	var pos := g + Vector3(-1.9, 0.0, 2.1)
	var to_target := (g - pos).normalized()
	pb.global_position = Vector3(pos.x, ground_height(pos.x, pos.z), pos.z)
	pb.set("aim_yaw", atan2(-to_target.x, -to_target.z))
	pb.set("aim_pitch", -0.22)
	if _shot_over:
		# 截帧验收负重：建材堆到超限，HUD 出现"负重 xx/xx 超重"，搜刮提示转为不可读条
		materials = maxf(materials, 60.0)
		_update_carry()

## 车内自由视角：PC 按住右键拖动 / 手机单指拖动环顾（不捕获鼠标，左键仍可点设施 UI）
func _unhandled_input(event: InputEvent) -> void:
	# 招募卡（参考图第 4 格）打开时吃掉输入：E/回车 入队，Esc/Q 先放着
	if hud != null and hud.recruit_open:
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode == KEY_E or event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
				hud.recruit_accept()
				get_viewport().set_input_as_handled()
			elif event.keycode == KEY_ESCAPE or event.keycode == KEY_Q:
				hud.recruit_decline()
				get_viewport().set_input_as_handled()
		return
	# Z：主动招募身边的路边幸存者（徒步也能招；被"稍后再说"过的也靠这个再问）
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_Z:
		if not game_over and not story_active and not combat_active:
			var sv := _nearest_survivor(4.5)
			if sv != null:
				request_recruit(sv)
				get_viewport().set_input_as_handled()
	# Q 走离散事件，短按在同一帧按下/释放也不会漏检
	if event is InputEventKey and key_match(event, "rvwalk"):
		if event.pressed and not event.echo and not game_over and not story_active and not combat_active:
			if rv_walk_active:
				end_rv_walk()
			else:
				start_rv_walk()
		return
	if view_mode != 2 or rv_walk_active:
		return
	if event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		_fv_yaw -= event.relative.x * 0.0032
		_fv_pitch = clampf(_fv_pitch - event.relative.y * 0.0032, -0.9, 0.75)
	elif event is InputEventScreenDrag:
		_fv_yaw -= event.relative.x * 0.005
		_fv_pitch = clampf(_fv_pitch - event.relative.y * 0.005, -0.9, 0.75)

## 驻车休整：按一下即可——超速时自动重刹，停稳即驻车；车内行走中按 F 刹车/回座；在驾驶座再按 F 出发
func _toggle_park() -> void:
	if story_active:
		return   # 剧情弹窗期间不响应：防止 parked 隐形翻转（start_rv_walk 会被 story 拦截）
	if _park_brake:
		return   # 自动刹车中：停稳自动完成驻车（不允许取消，连按 F 不会误退出刹车）
	if rv_walk_active:
		if not parked:
			# 代驾巡航中按驻车键 = 驻车：超速先自动刹车（停稳后经 _park_brake 闭环回本分支），低速立即停稳
			if rv.speed_kmh > 6.0:
				_park_brake = true
				hud.toast("自动刹车中，停稳即驻车")
			else:
				parked = true
				rv.parked = true
				rv.speed_kmh = 0.0
				_starving = false
				set_facilities_ui(true)
				hud.toast("已驻车 · 再按驻车键出发")
			return
		end_rv_walk()   # 驻车行走中按驻车键 = 回座保持驻车（不直接出发，防误触闪退）
		hud.toast("已回座 · 再按驻车键出发")
		return
	if not parked:
		if rv.speed_kmh > 6.0:
			_park_brake = true
			hud.toast("自动刹车中，停稳即驻车")
			return
		parked = true
		rv.parked = true
		rv.speed_kmh = 0.0
		_starving = false
		start_rv_walk()   # 主角起身，驾驶位空出（起身 toast 含走动/设施/出发提示）
	else:
		parked = false
		rv.parked = false
		view_mode = 0
		hud.set_drive_buttons_visible(true)
		set_facilities_ui(false)
		hud.toast("出发")

## 设施面板开关（剧情对话时强制隐藏，避免遮挡与误点）
func set_facilities_ui(v: bool) -> void:
	facilities_visible = v and parked and not story_active
	hud.set_facilities_visible(facilities_visible)

## 推进若干小时（与驻车同倍率无关：直接结算干活花掉的时间）
func _advance_hours(h: float) -> void:
	var day0 := day
	hour += h
	while hour >= 24.0:
		hour -= 24.0
		day += 1
	if day != day0:
		_on_day_passed()

## 每日营地消耗：食物与饮水常驻，燃料只在驻车（营地）时结算；不足扣士气
func _on_day_passed() -> void:
	var up: Dictionary = _survival_cfg.get("camp_upkeep", {})
	if up.is_empty():
		return
	var food_cost := float(up.get("food", 0.0)) + float(crew) * float(up.get("crew_food", 0.0))
	var water_cost := float(up.get("water", 0.0)) + float(crew) * float(up.get("crew_water", 0.0))
	var fuel_cost := 0.0
	if parked:
		fuel_cost = float(up.get("fuel", 0.0)) + float(crew) * float(up.get("crew_fuel", 0.0))
	var short := food < food_cost or water < water_cost or fuel < fuel_cost
	food = maxf(0.0, food - food_cost)
	water = maxf(0.0, water - water_cost)
	fuel = maxf(0.0, fuel - fuel_cost)
	if short:
		# 医护在车上：断粮的伤痛减半（short_relief），否则按原值扣
		var pain := float(up.get("short_morale", 6.0)) * (1.0 - role_short_relief())
		morale = maxf(0.0, morale - pain)
		hud.toast("营地补给不足 · 士气 -%d%s" % [int(round(pain)), "（医护压住一半）" if role_short_relief() > 0.0 else ""])
	else:
		# 同车安顿的一天：每个人羁绊 +2（吃饱睡稳才会聊两句），补给不足的当天不加
		for m in crew_members:
			add_bond(String(m.get("id", "")), 2.0)
		# 兔子是纯慰藉型宠物：每天固定回一点士气
		var rabbit_n := pet_kind_count("rabbit")
		if rabbit_n > 0:
			morale = minf(100.0, morale + float(rabbit_n))
		# 医护在车上：每天固定把人"收拾一遍"，士气常驻 +2/人（封顶 2 人）
		var med := role_daily_morale()
		if med > 0.0:
			morale = minf(100.0, morale + med)
		# 艾琳（医疗/治疗与支援）：每天把车壳的伤口重新包一遍，车况 +3、士气 +2
		if _has_passive("erin"):
			durability = minf(100.0, durability + 3.0)
			morale = minf(100.0, morale + 2.0)
		hud.toast("第 %d 天 · 营地消耗 食物 %d · 水 %d%s" % [
			day, int(food_cost), int(water_cost),
			(" · 燃料 %d" % int(fuel_cost)) if fuel_cost > 0.0 else ""])
	hud.update_stats(self)

## 营地面板副标题：按当前队伍换算的每日消耗
func camp_upkeep_text() -> String:
	var up: Dictionary = _survival_cfg.get("camp_upkeep", {})
	if up.is_empty():
		return ""
	var food_cost := float(up.get("food", 0.0)) + float(crew) * float(up.get("crew_food", 0.0))
	var water_cost := float(up.get("water", 0.0)) + float(crew) * float(up.get("crew_water", 0.0))
	var fuel_cost := float(up.get("fuel", 0.0)) + float(crew) * float(up.get("crew_fuel", 0.0))
	return "每日消耗 · 食物 %d · 水 %d · 驻车燃料 %d" % [int(food_cost), int(water_cost), int(fuel_cost)]

# ---- 派遣：驻车时派一个人出门，按真实秒数读条，回来把东西放上桌（参考图第 3 格左侧那颗「派遣」）----
var dispatch_state: Dictionary = {}   # {site,t,dur,crew,name}；空字典=没人外出
var _dispatch_cfg: Dictionary = {}

func _load_dispatch() -> void:
	if not _dispatch_cfg.is_empty():
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://data/dispatch.json"))
	if parsed is Dictionary:
		_dispatch_cfg = parsed

func dispatch_sites() -> Array:
	_load_dispatch()
	return _dispatch_cfg.get("sites", [])

func dispatch_site(id: String) -> Dictionary:
	for s in dispatch_sites():
		if String(s.get("id", "")) == id:
			return s
	return {}

func dispatch_active() -> bool:
	return not dispatch_state.is_empty()

## 读条进度 0..1（HUD 派遣卡与圆钮角标都吃这个）
func dispatch_progress() -> float:
	if dispatch_state.is_empty():
		return 0.0
	return clampf(float(dispatch_state.get("t", 0.0)) / maxf(0.01, float(dispatch_state.get("dur", 1.0))), 0.0, 1.0)

## 还能派几个人：车上的人除正在外面的都算
func dispatch_free_count() -> int:
	return maxi(0, crew_members.size() - (1 if dispatch_active() else 0))

## 编制上限（HUD 显示 队伍 N/上限 用）
func crew_cap() -> int:
	return CREW_MAX

## 出发前把所有拦路条件一次性说清（返回空字符串=可以出发）
func dispatch_block_reason(site_id: String) -> String:
	if game_over:
		return "车已经停在半路了"
	if dispatch_active():
		return "已经有一队人在外面"
	var s := dispatch_site(site_id)
	if s.is_empty():
		return "没有这个地点"
	if not parked:
		return "先驻车再派人"
	if dispatch_free_count() <= 0:
		return "车上没人可派"
	var cost: Dictionary = s.get("cost", {})
	if food < float(cost.get("food", 0.0)):
		return "食物不够（要 %d）" % int(cost.get("food", 0.0))
	if water < float(cost.get("water", 0.0)):
		return "饮水不够（要 %d）" % int(cost.get("water", 0.0))
	return ""

func dispatch_start(site_id: String) -> void:
	var why := dispatch_block_reason(site_id)
	if why != "":
		hud.toast(why)
		return
	var s := dispatch_site(site_id)
	var cost: Dictionary = s.get("cost", {})
	food -= float(cost.get("food", 0.0))
	water -= float(cost.get("water", 0.0))
	# 派谁：默契最低的那个。新来的先出去跑一趟，回来才有共同经历可聊
	var pick: Dictionary = {}
	var low := 99.0
	for m in crew_members:
		var h := bond_hearts(String(m.get("id", "")))
		if h < low:
			low = h
			pick = m
	dispatch_state = {
		"site": site_id,
		"t": 0.0,
		"dur": float(s.get("secs", 40.0)),
		"crew": String(pick.get("id", "")),
		"name": String(pick.get("name", "队友")),
	}
	hud.toast("%s 背着包出发：%s" % [String(dispatch_state["name"]), String(s.get("name", ""))])
	hud.refresh_dispatch_card()
	hud.update_stats(self)

func _update_dispatch(delta: float) -> void:
	if _debug_dispatch != "" and dispatch_state.is_empty():
		# 验收路径要走完整条读条，所以自己先把车停稳，不依赖 --shotfac 的截帧时机
		if not parked:
			parked = true
			rv.parked = true
			rv.speed_kmh = 0.0
			return
		var want := _debug_dispatch
		_debug_dispatch = ""
		dispatch_start(want)
	if dispatch_state.is_empty():
		return
	dispatch_state["t"] = float(dispatch_state.get("t", 0.0)) + delta * _dispatch_fast
	if float(dispatch_state["t"]) >= float(dispatch_state.get("dur", 1.0)):
		_dispatch_resolve()
	elif hud != null and hud.dispatch_panel_visible():
		hud.refresh_dispatch_card()

func _dispatch_resolve() -> void:
	var s := dispatch_site(String(dispatch_state.get("site", "")))
	var cid := String(dispatch_state.get("crew", ""))
	var nm := String(dispatch_state.get("name", "队友"))
	var dur := float(dispatch_state.get("dur", 0.0))
	dispatch_state = {}
	if s.is_empty():
		return
	var fail: Dictionary = _dispatch_cfg.get("fail", {})
	var risky := float(s.get("risk", 0.2))
	# 夜里出去的风险按 1.8 倍算（丧尸视野和刷新密度本来就按昼夜分开）
	if is_night():
		risky = minf(0.9, risky * 1.8)
	var rolled := randf() < risky
	var mult := 1.0 if not rolled else float(fail.get("loss", 0.45))
	var gains: Array = []
	var names := {"food": "食物", "water": "饮水", "materials": "建材", "parts": "零件",
		"ammo": "备弹", "fuel": "燃料"}
	for k in (s.get("loot", {}) as Dictionary).keys():
		var r: Array = s["loot"][k]
		var amount := maxi(0, roundi(lerpf(float(r[0]), float(r[1]), randf()) * mult * bond_work_mult()))
		if amount <= 0:
			continue
		match String(k):
			"food":
				food += float(amount)
			"water":
				water += float(amount)
			"materials":
				materials += float(amount)
			"parts":
				parts += float(amount)
			"ammo":
				ammo_reserve += amount
			"fuel":
				fuel = minf(fuel_cap(), fuel + float(amount))
		gains.append("%s +%d" % [String(names.get(String(k), String(k))), amount])
	# 出去一趟要花时间：66 秒的诊所 ≈ 1.1 小时，跟设施干活同一套时钟
	_advance_hours(dur / 60.0)
	var gain_txt := " · ".join(gains) if not gains.is_empty() else "什么都没带回来"
	if rolled:
		var pain := float(fail.get("morale", 8.0))
		morale = maxf(0.0, morale - pain)
		durability = clampf(durability + float(fail.get("dur", 0.0)), 0.0, 100.0)
		add_bond(cid, 1.0)
		hud.toast("%s 回来了，带着伤：%s（士气 -%d · 车况 -%d）" % [nm, gain_txt, int(pain), int(absf(float(fail.get("dur", 0.0))))])
	else:
		morale = minf(100.0, morale + float(s.get("morale", 1)))
		add_bond(cid, float(s.get("bond", 1)))
		hud.toast("%s 回来了：%s（士气 +%d）" % [nm, gain_txt, int(s.get("morale", 1))])
	print("DISPATCH done site=", s.get("id", ""), " crew=", nm, " fail=", rolled,
		" gains=", gain_txt, " morale=", snappedf(morale, 0.1), " dur=", snappedf(durability, 0.1))
	hud.refresh_dispatch_card()
	hud.refresh_facilities()
	hud.update_stats(self)
	if _dispatch_fast > 1.0:
		get_tree().quit()   # --dispatchtest：结算出来就退出，无人值守

## 当前是否夜间（丧尸视觉与刷新密度用）
func is_night() -> bool:
	var ns := float(_threat_cfg.get("night_start", 19.0))
	var ds := float(_threat_cfg.get("day_start", 6.0))
	return hour >= ns or hour < ds

## 丧尸视觉参数：白天看得远，夜间大幅缩短；返回 (半径, 前向点积阈值)
func zombie_vision() -> Vector2:
	var r := float(_threat_cfg.get("vision_night" if is_night() else "vision_day", 30.0))
	var half := deg_to_rad(float(_threat_cfg.get("vision_fov", 140.0)) * 0.5)
	return Vector2(r, cos(half))

## HUD：执行设施主动动作（做饭 / 深度检修）
func facility_action(id: String) -> void:
	if not parked or game_over:
		return
	var f := _facility(id)
	var act: Dictionary = f.get("action", {})
	if act.is_empty():
		return
	var lv := int(facility_levels.get(id, 0))
	var need_food := float(act.get("food", 0))
	var need_water := float(act.get("water", 0))
	var need_parts := float(act.get("parts", 0))
	if food < need_food:
		hud.toast("食物不足")
		return
	if water < need_water:
		hud.toast("饮水不足")
		return
	if parts < need_parts:
		hud.toast("零件不足")
		return
	food -= need_food
	water -= need_water
	parts -= need_parts
	_advance_hours(float(act.get("hours", 0)))
	# 默契加成：同车相处越久，干活越顺手（每 1 心 +4%，HUD 队伍卡有读数）
	var bond_m := bond_work_mult()
	var bond_pct := int(round((bond_m - 1.0) * 100.0))
	# 厨子加成：灶台（受影响的是饭）与菜圃（受影响的是菜），检修与拆解不吃这个加成
	var kitchen_m := role_kitchen_mult()
	var kitchen_pct := int(round((kitchen_m - 1.0) * 100.0))
	if act.has("fx_morale"):
		var gains: Array = act["fx_morale"]
		morale = minf(100.0, morale + float(gains[lv]) * bond_m * kitchen_m)
		hud.toast("热饭下肚，士气 +%d%s%s" % [int(float(gains[lv]) * bond_m * kitchen_m),
			("（默契 +%d%%）" % bond_pct) if bond_pct > 0 else "",
			("（厨子 +%d%%）" % kitchen_pct) if kitchen_pct > 0 else ""])
	if act.has("fx_dur"):
		var reps: Array = act["fx_dur"]
		durability = minf(100.0, durability + float(reps[lv]) * bond_m)
		hud.toast("深度检修完成，车况 +%d%s" % [int(float(reps[lv]) * bond_m), ("（默契 +%d%%）" % bond_pct) if bond_pct > 0 else ""])
	if act.has("fx_food"):
		var crops: Array = act["fx_food"]
		food += float(crops[lv]) * bond_m * kitchen_m
		hud.toast("收获了一箱速生菜，食物 +%d%s%s" % [int(float(crops[lv]) * bond_m * kitchen_m),
			("（默契 +%d%%）" % bond_pct) if bond_pct > 0 else "",
			("（厨子 +%d%%）" % kitchen_pct) if kitchen_pct > 0 else ""])
	if act.has("fx_parts"):
		var scraps: Array = act["fx_parts"]
		parts += float(scraps[lv]) * bond_m
		hud.toast("拆出能用的零件，零件 +%d%s" % [int(float(scraps[lv]) * bond_m), ("（默契 +%d%%）" % bond_pct) if bond_pct > 0 else ""])
	if act.has("fx_ammo"):
		var rounds: Array = act["fx_ammo"]
		ammo_reserve += float(rounds[lv]) * bond_m
		hud.toast("复装子弹完成，备弹 +%d%s" % [int(float(rounds[lv]) * bond_m), ("（默契 +%d%%）" % bond_pct) if bond_pct > 0 else ""])
	hud.update_stats(self)
	hud.refresh_facilities()

## HUD：升级设施（消耗零件）
func facility_upgrade(id: String) -> void:
	if not parked or game_over:
		return
	var f := _facility(id)
	var up: Dictionary = f.get("upgrade", {})
	if up.is_empty():
		return
	var lv := int(facility_levels.get(id, 0))
	if lv >= int(f.get("max_level", 1)) - 1:
		return
	var costs: Array = up.get("materials", [])
	var cost := float(costs[lv])
	if materials < cost:
		hud.toast("建材不足（需要 %d）" % int(cost))
		return
	materials -= cost
	facility_levels[id] = lv + 1
	# 装甲板是"看得见"的升级：焊完立刻在车身两侧长出新钢板
	if id == "armor":
		_refresh_hull_armor()
	# 车顶堡垒同理：升级后工事立刻补一段上去
	if id == "roof":
		_refresh_roof_works()
	hud.toast("%s 已升级" % String(f.get("name", "")))
	hud.update_stats(self)
	hud.refresh_facilities()
	hud.refresh_roof_card()

# ---------- 数值 ----------
## 士气系数：50 为中轴，高士气增益、低士气惩罚（0.8 ~ 1.2）
func morale_factor() -> float:
	return clampf(1.0 + (morale - 50.0) / 250.0, 0.8, 1.2)

## 车体装甲减伤系数：装甲板每升一级减 8% 车身伤害，3 级封顶 24%
func armor_mult() -> float:
	return 1.0 - 0.08 * float(facility_levels.get("armor", 0))

## 车顶堡垒火力系数：站在车顶（SUNROOF 卧姿哨位）开枪时每级 +10% 伤害，3 级 +30%
func roof_combat_mult() -> float:
	return 1.0 + 0.10 * float(facility_levels.get("roof", 0))

## 车顶堡垒射速系数：哨位每级快 6%，3 级 +18%（只用开火间隔缩小实现，地面/车内不吃）
func roof_rate_mult() -> float:
	return 1.0 + 0.06 * float(facility_levels.get("roof", 0))

## 车顶堡垒护板减伤：站在车顶时每级少挨 5% 伤害，3 级 15%（护板把你半挡住）
func roof_cover_mult() -> float:
	return 1.0 - 0.05 * float(facility_levels.get("roof", 0))

## 三行升级数值的百分比（HUD 大卡直接显示这三个数，改系数只改这里）
func roof_atk_pct(lv: int) -> int:
	return int(round(10.0 * float(lv)))

func roof_rate_pct(lv: int) -> int:
	return int(round(6.0 * float(lv)))

func roof_cover_pct(lv: int) -> int:
	return int(round(5.0 * float(lv)))

## 开局引导：驾驶 → 驻车 → 下车搜刮 → 回营地休整，每步等到玩家动作或超时兜底
func _update_tutorial(delta: float) -> void:
	if not _tutorial_enabled or _tutorial_done:
		return
	var hk := _key_down(KEY_H)
	if hk and not _tut_skip_down:
		_tut_skip_down = true
		_tutorial_done = true
		hud.hide_tutorial()
		return
	_tut_skip_down = hk
	_tutorial_t += delta
	if _tutorial_step != _tutorial_shown_step:
		_tutorial_shown_step = _tutorial_step
		_tutorial_t = 0.0
		match _tutorial_step:
			0:
				hud.set_tutorial("驾驶：W 加速 · S 刹车/倒车 · A/D 转向。沿公路向南，目标 680km。（H 跳过引导）")
			1:
				hud.set_tutorial("需要休整或搜刮时按 F 驻车，停稳后按 G 下车。")
			2:
				hud.set_tutorial("走近路边闪光的物资点按 E 搜刮；听到尸吼就尽快回到车上。")
			3:
				_tutorial_km0 = dist_km
				hud.set_tutorial("按 G 回车上，再按 F 出发。驻车时按 E 打开营地设施：做饭、修车、复装弹药。")
			_:
				_tutorial_done = true
				hud.hide_tutorial()
	match _tutorial_step:
		0:
			if dist_km >= 0.4 or _tutorial_t >= 14.0:
				_advance_tutorial()
		1:
			if parked or combat_active or _tutorial_t >= 18.0:
				_advance_tutorial()
		2:
			if _tutorial_looted or _tutorial_t >= 20.0:
				_advance_tutorial()
		3:
			if dist_km - _tutorial_km0 >= 0.3 or _tutorial_t >= 22.0:
				_advance_tutorial()

func _advance_tutorial() -> void:
	_tutorial_step += 1
	_tutorial_t = 0.0
	_tutorial_shown_step = -1
	if _tutorial_step > 3:
		_tutorial_done = true
		hud.hide_tutorial()

func _update_resources(delta: float) -> void:
	var z := rv.global_position.z
	# 里程只记录向前推进，倒车调整位置不回滚旅程进度
	dist_km += maxf(last_z - z, 0.0) / KMH_FACTOR
	last_z = z
	if parked:
		# 驻车休整：全员检修（2.5 倍速度），持续消耗食物；吃饱时士气回升
		if food > 0.0:
			food = maxf(0.0, food - delta * 0.1)
			_starving = false
			# 驻车闲聊只缓慢回暖；想要快速恢复士气，得用灶台做热饭
			morale = minf(100.0, morale + delta * 0.3)
			if durability < 100.0:
				var rate := crew * 0.12
				if _has_passive("lin_wan"):
					rate += 0.35
				durability = minf(100.0, durability + rate * 2.5 * morale_factor() * delta)
		else:
			morale = maxf(0.0, morale - delta * 0.8)
			if not _starving:
				_starving = true
				hud.toast("食物耗尽，检修停摆")
	else:
		# 行驶中的精神消耗：缓慢但持续，事件与驻车是主要士气来源
		if rv.speed_kmh > 1.0:
			# 车内宠物的温馨慰藉：每只小幅回春，上限 6 只，部分抵消旅途精神消耗
			var comfort := minf(pets_rescued, PET_COMFORT_CAP) * PET_COMFORT_PER
			morale = clampf(morale - delta * 0.05 + delta * comfort, 0.0, 100.0)
		# 混动行驶同时消耗燃料与电量（沈蔓·驾驶：油耗 -25%；高士气开车更稳更省）
		if rv.speed_kmh > 1.0:
			var burn: float = rv.speed_kmh * delta * float(_hybrid_cfg.get("fuel_burn_per_speed", 0.0014))
			if _has_passive("shen_man"):
				burn *= 0.75
			burn *= 2.0 - morale_factor()
			burn *= role_fuel_mult()
			fuel = maxf(0.0, fuel - burn)
			battery = maxf(0.0, battery - rv.speed_kmh * delta * float(_hybrid_cfg.get("battery_burn_per_speed", 0.0018)))
		# 队友修车（林晚·急救：额外 +0.35/s；士气影响干劲）
		if rv.speed_kmh > 5.0 and durability < 100.0:
			var repair := crew * 0.12 + role_repair_bonus()
			if _has_passive("lin_wan"):
				repair += 0.35
			durability = minf(100.0, durability + repair * morale_factor() * delta)
	# 车载设备待机耗电；日照和天气决定车顶太阳能回充，燃料与电量同时耗尽才失去动力
	battery = maxf(0.0, battery - delta * float(_hybrid_cfg.get("standby_drain_per_second", 0.008)))
	var sunrise := float(_hybrid_cfg.get("sunrise", 6.0))
	var sunset := float(_hybrid_cfg.get("sunset", 18.0))
	var daylight := clampf(sin((hour - sunrise) / (sunset - sunrise) * PI), 0.0, 1.0)
	var solar_weather: Dictionary = _hybrid_cfg.get("solar_weather", {})
	var solar := float(_hybrid_cfg.get("solar_charge_per_second", 0.16)) * daylight * float(solar_weather.get(weather, 1.0))
	battery = minf(battery_cap(), battery + solar * delta)
	rv.engine_dead = fuel <= 0.0 and battery <= 0.0
	# 低士气一次性警告（士气回升到 40 以上后可再次触发）
	if morale < 25.0 and not _low_morale_warned:
		_low_morale_warned = true
		hud.toast("士气低落：队伍沉默寡言，操作开始走形")
	elif morale >= 40.0:
		_low_morale_warned = false
	hud.update_stats(self)
	if durability > 0.0:
		dying = false
	elif not dying:
		# 垂死选择：车辆损毁前先进入剧情（抢修可续命），而非立刻结算
		dying = true
		add_trauma(1.0)
		story._open("deathbed")

## 战斗位积累疲劳，生活位恢复；疲劳到阈值后与低疲劳的坐姿队员换班，岗位弹匣不随人转移
func _update_crew_fatigue(delta: float) -> void:
	_shift_cd = maxf(0.0, _shift_cd - delta)
	var combat_rate := float(_fatigue_cfg.get("combat_rate", 0.35))
	var rest_rate := float(_fatigue_cfg.get("rest_rate", 1.0))
	var shift_at := float(_fatigue_cfg.get("shift_at", 80.0))
	var tired := -1
	var count := mini(crew_members.size(), crew_figures.size())
	for i in count:
		var sid := String(crew_members[i].get("id", ""))
		var f: Node3D = crew_figures[i]
		var active: bool = i < ARMED_STATIONS or bool(f.get_meta("life_combat", false))
		var value := float(crew_fatigue.get(sid, 0.0))
		value = clampf(value + delta * (combat_rate if active else -rest_rate), 0.0, 100.0)
		crew_fatigue[sid] = value
		if tired < 0 and active and value >= shift_at:
			tired = i
	if tired < 0 or _shift_cd > 0.0:
		return
	var replacement_below := float(_fatigue_cfg.get("replacement_below", 30.0))
	var replacement := -1
	var lowest := 101.0
	for i in range(ARMED_STATIONS, count):
		var f: Node3D = crew_figures[i]
		if String(f.get_meta("duty", "")) != "sit" or bool(f.get_meta("life_combat", false)) or bool(f.get_meta("wandering", false)):
			continue
		var value := float(crew_fatigue.get(String(crew_members[i].get("id", "")), 0.0))
		if value <= replacement_below and value < lowest:
			lowest = value
			replacement = i
	if replacement < 0:
		return
	var tired_name := String(crew_members[tired].get("name", ""))
	var relief_name := String(crew_members[replacement].get("name", ""))
	var member: Dictionary = crew_members[tired]
	crew_members[tired] = crew_members[replacement]
	crew_members[replacement] = member
	_shift_cd = float(_fatigue_cfg.get("shift_cooldown", 4.0))
	_sync_crew()
	hud.set_crew(crew_members)
	hud.toast("%s 接替 %s · 疲劳队员回座休整" % [relief_name, tired_name])

func _do_game_over() -> void:
	game_over = true
	rv.engine_dead = true
	trauma = 1.0
	hud.show_game_over(self)

## 抵达 680km 方舟集结点：通关
func _do_win() -> void:
	game_over = true
	won = true
	rv.engine_dead = true
	_delete_save()   # 通关清档：下次启动不再停在终点前
	hud.show_victory(self)

# ---------- 存档 ----------
## 自动存档：只存生存/车辆/队伍/剧情进度，战斗与丧尸等瞬时状态不入档
func save_game() -> void:
	# 截帧/调试命令行/无头回归不写档，避免污染玩家存档
	if menu_open or game_over or story == null or quest == null or _no_save \
			or not OS.get_cmdline_user_args().is_empty() or DisplayServer.get_name() == "headless":
		return
	var ids: Array = []
	for m in crew_members:
		ids.append(String(m.get("id", "")))
	var mags: Array = []
	for f in crew_figures:
		mags.append(int(f.get_meta("npc_ammo", -1)))
	var data := {
		"version": 1,
		"durability": durability, "fuel": fuel, "battery": battery, "food": food,
		"water": water, "materials": materials,
		"morale": morale, "parts": parts, "ammo": ammo_reserve, "crew": crew,
		"dist_km": dist_km, "day": day, "hour": hour,
		"crew_ids": ids,
		"npc_mags": mags,
		"fatigue": crew_fatigue,
		"facility_levels": facility_levels,
		"story_fired": story.fired,
		"quests": quest.save_state(),
		"bonds": bonds,
		"roles": crew_roles,
		"pets": pets_rescued,
		"pet_species": pet_species,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(data))
	f.close()

func _read_save() -> Dictionary:
	if not FileAccess.file_exists(SAVE_PATH):
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if parsed is Dictionary and int(parsed.get("version", 0)) == 1:
		return parsed
	return {}

func _apply_save(sv: Dictionary) -> void:
	if sv.is_empty():
		return
	durability = float(sv.get("durability", durability))
	fuel = float(sv.get("fuel", fuel))
	battery = float(sv.get("battery", battery))
	food = float(sv.get("food", food))
	water = float(sv.get("water", water))
	materials = float(sv.get("materials", materials))
	morale = float(sv.get("morale", morale))
	parts = float(sv.get("parts", parts))
	ammo_reserve = float(sv.get("ammo", _ammo_cfg.get("start", 0)))
	crew = int(sv.get("crew", crew))
	day = int(sv.get("day", day))
	hour = float(sv.get("hour", hour))
	for id in sv.get("crew_ids", []):
		var sid := String(id)
		var d: Dictionary = survivors_data.get(sid, {})
		if d.is_empty() and sid.begins_with("gen"):
			d = _make_generic_member(int(sid.trim_prefix("gen")))
		if not d.is_empty():
			crew_members.append(d)
	var saved_fatigue: Dictionary = sv.get("fatigue", {})
	for m in crew_members:
		var sid := String(m.get("id", ""))
		crew_fatigue[sid] = clampf(float(saved_fatigue.get(sid, 0.0)), 0.0, 100.0)
	var mags: Array = sv.get("npc_mags", [])
	for i in mini(mags.size(), crew_figures.size()):
		if int(mags[i]) >= 0:
			crew_figures[i].set_meta("npc_ammo", int(mags[i]))
	var fl: Dictionary = sv.get("facility_levels", {})
	for k in fl:
		if facility_levels.has(k):
			facility_levels[k] = int(fl[k])
	story.fired = sv.get("story_fired", [])
	quest.load_state(sv.get("quests", {}))
	var bd: Dictionary = sv.get("bonds", {})
	for k in bd:
		bonds[String(k)] = float(bd[k])
	# 岗位也随存档走：读档后每个人都回到玩家原来安排的位置
	var rl: Dictionary = sv.get("roles", {})
	for k in rl:
		crew_roles[String(k)] = String(rl[k])
	pets_rescued = int(sv.get("pets", 0))
	var saved_species: Array = sv.get("pet_species", [])
	pet_species.clear()
	for sp in saved_species:
		pet_species.append(String(sp))
	_refresh_pet_corner()   # 读档时内饰已先构建，这里按存档物种重摆宠物角
	_sync_crew()
	hud.set_crew(crew_members)
	hud.update_stats(self)
	hud.refresh_quests()

## 从头开始：清档后重载场景（暂停菜单/结算界面共用）
func new_game() -> void:
	_no_save = true
	_skip_start_menu = true
	menu_open = false
	get_tree().paused = false
	_delete_save()
	get_tree().reload_current_scene()

func _delete_save() -> void:
	var d := DirAccess.open("user://")
	if d != null and d.file_exists("save.json"):
		d.remove("save.json")

# ---------- 昼夜 ----------
func _build_sky() -> void:
	sky_mat = ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.27, 0.5, 0.82)
	sky_mat.sky_horizon_color = Color(0.62, 0.78, 0.92)
	sky_mat.ground_bottom_color = Color(0.16, 0.22, 0.12)
	sky_mat.ground_horizon_color = Color(0.55, 0.66, 0.52)
	sky_mat.sun_angle_max = 45.0
	sky_mat.sun_curve = 0.13
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 0.45
	environment.fog_enabled = true
	environment.fog_light_color = _atmo_col("near", Color(0.60, 0.70, 0.79))
	environment.fog_density = float(_atmo_cfg.get("near", {}).get("density", 0.00034))
	environment.fog_sky_affect = 0.34
	environment.glow_enabled = true
	environment.glow_intensity = 0.62
	environment.glow_bloom = 0.06
	environment.glow_hdr_threshold = 0.92
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	environment.tonemap_exposure = 0.96
	# 卡通明暗保留接触阴影与间接光，用清晰色块而不是灰雾统一环境
	environment.ssao_enabled = true
	environment.ssao_radius = 1.4
	environment.ssao_intensity = 3.0
	environment.ssao_power = 1.8
	environment.ssao_detail = 0.7
	environment.ssao_horizon = 0.06
	environment.ssao_sharpness = 0.85
	# SSIL 补暗部间接光：车辆/街道阴影里保留色相层次，不再死黑或死灰
	environment.ssil_enabled = true
	environment.ssil_radius = 3.0
	environment.ssil_intensity = 1.6
	environment.ssil_sharpness = 0.9
	environment.ssil_normal_rejection = 1.0
	# SDFGI：开放世界实时间接光，驾驶视角的树荫/街谷阴影里有天光与地面反弹
	if RenderingServer.get_current_rendering_method() == "forward_plus":
		environment.sdfgi_enabled = true
		environment.sdfgi_use_occlusion = true
		environment.sdfgi_read_sky_light = true
		environment.sdfgi_cascades = 3
		environment.sdfgi_min_cell_size = 0.5
		environment.sdfgi_bounce_feedback = 0.55
		environment.sdfgi_energy = 0.9
		environment.sdfgi_normal_bias = 1.1
		environment.sdfgi_probe_bias = 1.5
	environment.adjustment_enabled = true
	environment.adjustment_saturation = 1.0
	environment.adjustment_contrast = 1.12
	# SSR 仅雨天由 _update_sun 开启：晴天关闭省性能
	environment.ssr_enabled = false
	environment.ssr_max_steps = 48
	environment.ssr_fade_in = 0.15
	environment.ssr_fade_out = 2.0
	environment.ssr_depth_tolerance = 0.2
	# 体积雾默认关，晨昏与雨雾天气才开（正午晴天保持清澈）
	environment.volumetric_fog_enabled = false
	environment.volumetric_fog_length = 150.0
	environment.volumetric_fog_temporal_reprojection_enabled = true
	self.env = environment
	get_viewport().world_3d.environment = environment
	sun = DirectionalLight3D.new()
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
	# 冷色天空补光：与低角度暖阳形成冷暖对照，给卡通暗部一点天光
	sky_fill = DirectionalLight3D.new()
	sky_fill.light_color = Color(0.38, 0.55, 0.92)
	sky_fill.light_energy = 0.24
	sky_fill.rotation_degrees = Vector3(-28, 18, 0)
	sky_fill.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(sky_fill)
	# 路灯灯头共享材质：夜间开自发光，靠 glow 发亮，不用真实光源
	lamp_mat = StandardMaterial3D.new()
	lamp_mat.albedo_color = Color(0.25, 0.22, 0.18)
	lamp_mat.emission_enabled = true
	lamp_mat.emission = Color(1.0, 0.72, 0.38)
	lamp_mat.emission_energy_multiplier = 0.0
	_build_clouds()

## 软云：跟随相机的天空穹，shader 内 3D FBM 按视线方向生成云团（无球面 UV 拉伸），
## 只在地平线以上显示、随风漂移；昼夜与天气在 _update_sun 里染色
func _build_clouds() -> void:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_disabled, depth_draw_never, unshaded;
uniform vec4 cloud_color : source_color = vec4(1.0);
uniform float opacity = 0.85;
uniform float coverage = 0.5;
float hash(vec3 p) {
	p = fract(p * 0.31831 + vec3(0.1, 0.2, 0.3));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}
float vnoise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i + vec3(0,0,0)), hash(i + vec3(1,0,0)), f.x),
	               mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y),
	           mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x),
	               mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y), f.z);
}
float fbm(vec3 p) {
	float a = 0.5, s = 0.0;
	for (int k = 0; k < 5; k++) {
		s += a * vnoise(p);
		p *= 2.03;
		a *= 0.5;
	}
	return s;
}
void fragment() {
	vec3 dir = normalize(VERTEX);
	// 仰角遮罩：地平线附近淡、高空略收，避免地平白雾带与头顶盖满
	float ang = smoothstep(0.05, 0.3, dir.y);
	ang *= mix(0.7, 1.0, smoothstep(0.12, 0.45, dir.y));
	ang *= 1.0 - smoothstep(0.9, 1.0, dir.y) * 0.3;
	vec3 wind = vec3(TIME * 0.004, 0.0, TIME * 0.0015);
	// 低频大团定云形，高频细节在团块上撕出棉絮边缘与破洞
	float base = fbm(dir * 1.5 + wind);
	float detail = fbm(dir * 4.3 - wind * 1.7);
	float n = base * 0.72 + detail * 0.28;
	// 陡阈值把云切成团块：云芯实、缝隙透出蓝天，coverage 平移阈值
	float lo = 0.62 - coverage * 0.34;
	float mask = smoothstep(lo, lo + 0.2, n);
	float a = mask * ang * opacity;
	if (a < 0.01) discard;
	// 云缘略压暗，给白色团块一点厚度层次
	ALBEDO = cloud_color.rgb * mix(0.82, 1.0, mask);
	ALPHA = a;
}
"""
	cloud_mat = ShaderMaterial.new()
	cloud_mat.shader = sh
	cloud_mat.set_shader_parameter("cloud_color", Color(1.0, 0.99, 0.97))
	cloud_mat.set_shader_parameter("opacity", 0.78)
	cloud_mat.set_shader_parameter("coverage", 0.42)
	var dome := SphereMesh.new()
	dome.radius = 760.0
	dome.height = 1520.0
	dome.radial_segments = 32
	dome.rings = 24
	dome.material = cloud_mat
	cloud_dome = MeshInstance3D.new()
	cloud_dome.mesh = dome
	cloud_dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cloud_dome)

## 云穹水平跟随相机（漂移与流动由 shader TIME 驱动）；每帧调用
func _update_clouds(_delta: float) -> void:
	if cloud_dome == null:
		return
	cloud_dome.global_position = Vector3(cam.global_position.x, 0.0, cam.global_position.z)

## 远景城市视差层：三层程序化天际线随相机位移产生视差，避免远城像一张贴纸
func _build_city_backdrop() -> void:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform vec4 far_col : source_color = vec4(0.66, 0.74, 0.80, 1.0);
uniform vec4 mid_col : source_color = vec4(0.54, 0.63, 0.70, 1.0);
uniform vec4 near_col : source_color = vec4(0.42, 0.51, 0.58, 1.0);
uniform float amount = 0.62;
varying vec3 lpos;

float hash1(float n) {
	return fract(sin(n * 127.1) * 43758.5453);
}
float hash2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1.0, 0.0)), f.x),
	           mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), f.x), f.y);
}
// 分块楼群：cell 宽窄随机，楼顶在块内起伏，偶发一栋高楼打破均匀锯齿
float skyline(float a, float freq, float seed) {
	float s = a * freq + seed;
	float cell = floor(s);
	float f = fract(s);
	float h = 0.18 + hash1(cell) * 0.28;
	h += step(0.87, hash1(cell + 5.0)) * 0.09;
	float roof = vnoise(vec2(cell * 0.7 + seed, 3.0)) * 0.06;
	return h + roof + (0.5 - abs(f - 0.5)) * 0.02;
}
void vertex() {
	lpos = VERTEX;
}
void fragment() {
	float ang = atan(lpos.x, lpos.z);
	float y = lpos.y / 420.0 + 0.5;
	// 相机世界位移制造层间视差：近层移动快、远层几乎不动
	float pan = CAMERA_POSITION_WORLD.x * 0.00042 + CAMERA_POSITION_WORLD.z * 0.00026;
	float far_top = skyline(ang, 5.0, 2.0) + pan * 0.16;
	float mid_top = skyline(ang * 1.17, 8.5, 11.0) + pan * 0.32;
	float near_top = skyline(ang * 1.31, 13.0, 23.0) + pan * 0.55;
	float far_m = smoothstep(far_top + 0.004, far_top - 0.004, y) * step(0.001, y);
	float mid_m = smoothstep(mid_top + 0.004, mid_top - 0.004, y) * step(0.001, y);
	float near_m = smoothstep(near_top + 0.004, near_top - 0.004, y) * step(0.001, y);
	// 竖向明暗：每栋楼按哈希微调亮度，底部受霾压暗，避免三层楼群各是一整片纯色
	float tone = 0.92 + hash1(floor(ang * 40.0) * 1.7) * 0.16;
	float body = mix(0.88, 1.0, smoothstep(0.12, 0.55, y));
	// 楼层横带：细水平线让楼体有竖向分层的体积感
	float floors = 0.94 + 0.06 * smoothstep(0.25, 0.75, fract(y * 150.0));
	vec3 far_c = far_col.rgb * tone * body;
	vec3 mid_c = mid_col.rgb * tone * body * floors;
	vec3 near_c = near_col.rgb * tone * body * floors;
	// 稀疏亮窗：只在中近层，密度很低，像废墟里残留的几盏灯
	vec2 wcell = floor(vec2(ang * 220.0, y * 170.0));
	float win = step(0.975, hash2(wcell + vec2(3.0, 7.0)));
	float win2 = step(0.988, hash2(wcell + vec2(19.0, 5.0)));
	vec3 col = mix(far_c, mid_c, mid_m);
	col = mix(col, near_c, near_m);
	col += vec3(0.78, 0.62, 0.34) * win * mid_m * 0.32;
	col += vec3(0.88, 0.70, 0.38) * win2 * near_m * 0.45;
	// 近层轮廓顶受光边：把天际线从天空里"拎"出来，不再糊成一条线
	col = mix(col, min(col * 1.28 + vec3(0.03), vec3(1.0)),
		(1.0 - smoothstep(0.0, 0.007, abs(y - near_top))) * near_m * 0.55);
	float alpha = max(far_m * 0.55, max(mid_m * 0.68, near_m * 0.86));
	// 贴近地面的霾带：底部渐隐，接上地形雾；顶部由天际线自身裁切
	alpha *= smoothstep(0.0, 0.08, y);
	ALBEDO = col;
	ALPHA = clamp(alpha * amount, 0.0, 1.0);
}
"""
	_skyline_mat = ShaderMaterial.new()
	_skyline_mat.shader = sh
	_skyline_mat.set_shader_parameter("amount", 0.62)
	var cyl := CylinderMesh.new()
	cyl.top_radius = 850.0
	cyl.bottom_radius = 850.0
	cyl.height = 420.0
	cyl.radial_segments = 120
	cyl.rings = 1
	cyl.cap_top = false
	cyl.cap_bottom = false
	cyl.material = _skyline_mat
	_skyline = MeshInstance3D.new()
	_skyline.name = "CityBackdrop"
	_skyline.mesh = cyl
	_skyline.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_skyline.extra_cull_margin = 900.0
	add_child(_skyline)

func _update_city_backdrop(delta: float) -> void:
	if _skyline == null:
		return
	_skyline.global_position = Vector3(rv.global_position.x, ground_y(rv.global_position.z) + 115.0, rv.global_position.z)
	# 山脊/丘陵近景会遮住 850m 外的远景层，只露出楼顶就会像悬空：按景观带淡出
	var target := 0.62
	match zone_at(rv.global_position.z):
		"mountain":
			target = 0.0
		"hills":
			target = 0.16
		"forest":
			target = 0.4
		"coast":
			target = 0.5
	_skyline_amt = lerpf(_skyline_amt, target, 1.0 - exp(-1.6 * delta))
	_skyline_mat.set_shader_parameter("amount", _skyline_amt)

# ---------- 参考图第 1 格的"世界层"：右侧高架桥 + 天空直升机 ----------
## 高架桥：一跨 32m、共 10 跨 ≈ 320m，挂在路右侧 VIADUCT_OFFSET 外。锚点按跨长量化，
## 玩家前进时接缝始终对齐（看起来是桥在等距后退，而不是跟着车整体平移）。
func _build_viaduct() -> void:
	if _viaduct != null:
		return
	_viaduct = Node3D.new()
	_viaduct.name = "Viaduct"
	add_child(_viaduct)
	var deck_mat := _mat(Color(0.31, 0.31, 0.32))
	deck_mat.roughness = 0.94
	var pier_mat := _mat(Color(0.33, 0.32, 0.30))
	pier_mat.roughness = 0.95
	var rail_mat := _mat(Color(0.23, 0.23, 0.24))
	rail_mat.roughness = 0.9
	var fascia_mat := _mat(Color(0.25, 0.25, 0.26))
	fascia_mat.roughness = 0.95
	var girder_mat := _mat(Color(0.27, 0.27, 0.28))
	girder_mat.roughness = 0.96
	var asphalt_mat := _mat(Color(0.16, 0.16, 0.17))
	asphalt_mat.roughness = 1.0
	var joint_mat := _mat(Color(0.10, 0.10, 0.11))
	joint_mat.roughness = 1.0
	var seg_len := 32.0
	var n := 10
	var deck_y := 14.0
	var total := seg_len * float(n)
	# 厚箱梁：1.7m 梁高 + 两侧封板 + 三道下腹纵梁，远景不再是一条薄纸片
	var deck := MeshInstance3D.new()
	deck.mesh = BoxMesh.new()
	(deck.mesh as BoxMesh).size = Vector3(11.6, 1.7, total)
	deck.material_override = deck_mat
	deck.position = Vector3(0.0, deck_y, total * 0.5)
	_viaduct.add_child(deck)
	var asphalt := MeshInstance3D.new()
	asphalt.mesh = BoxMesh.new()
	(asphalt.mesh as BoxMesh).size = Vector3(10.9, 0.08, total)
	asphalt.material_override = asphalt_mat
	asphalt.position = Vector3(0.0, deck_y + 0.89, total * 0.5)
	_viaduct.add_child(asphalt)
	for side in [-1.0, 1.0]:
		var fascia := MeshInstance3D.new()
		fascia.mesh = BoxMesh.new()
		(fascia.mesh as BoxMesh).size = Vector3(0.24, 1.34, total)
		fascia.material_override = fascia_mat
		fascia.position = Vector3(side * 5.72, deck_y - 0.18, total * 0.5)
		_viaduct.add_child(fascia)
		var par := MeshInstance3D.new()
		par.mesh = BoxMesh.new()
		(par.mesh as BoxMesh).size = Vector3(0.42, 1.25, total)
		par.material_override = rail_mat
		par.position = Vector3(side * 5.45, deck_y + 1.22, total * 0.5)
		_viaduct.add_child(par)
	for gx in [-3.6, 0.0, 3.6]:
		var girder := MeshInstance3D.new()
		girder.mesh = BoxMesh.new()
		(girder.mesh as BoxMesh).size = Vector3(0.8, 0.7, total)
		girder.material_override = girder_mat
		girder.position = Vector3(gx, deck_y - 1.05, total * 0.5)
		_viaduct.add_child(girder)
	# 跨间伸缩缝：桥面每隔一跨一道深色横线，高空/追尾视角能读出桥跨节奏
	for ji in range(1, n):
		var joint := MeshInstance3D.new()
		joint.mesh = BoxMesh.new()
		(joint.mesh as BoxMesh).size = Vector3(10.8, 0.024, 0.22)
		joint.material_override = joint_mat
		joint.position = Vector3(0.0, deck_y + 0.94, seg_len * float(ji))
		_viaduct.add_child(joint)
	for i in n:
		var zz := seg_len * (float(i) + 0.5)
		# 双柱式桥墩加粗到 1.25~1.55m，配大尺寸盖梁，支撑关系与厚箱梁对齐
		for side in [-1.0, 1.0]:
			var pier := MeshInstance3D.new()
			pier.mesh = CylinderMesh.new()
			(pier.mesh as CylinderMesh).top_radius = 1.25
			(pier.mesh as CylinderMesh).bottom_radius = 1.55
			(pier.mesh as CylinderMesh).height = 24.0
			(pier.mesh as CylinderMesh).radial_segments = 12
			pier.material_override = pier_mat
			pier.position = Vector3(side * 3.5, 0.5, zz)
			_viaduct.add_child(pier)
		var cap := MeshInstance3D.new()
		cap.mesh = BoxMesh.new()
		(cap.mesh as BoxMesh).size = Vector3(10.6, 1.15, 3.0)
		cap.material_override = pier_mat
		cap.position = Vector3(0.0, deck_y - 1.75, zz)
		_viaduct.add_child(cap)

func _update_viaduct() -> void:
	if _viaduct == null:
		return
	var seg_len := 32.0
	var total := seg_len * 10.0
	var az: float = floorf((rv.global_position.z - total * 0.5) / seg_len) * seg_len
	var ax: float = road_x(az) + VIADUCT_OFFSET
	_viaduct.global_position = Vector3(ax, ground_height(ax, az), az)
	# 桥轴顺着路的切线，不顺着世界 Z，弯道上桥才不会斜插进路面
	var ahead: float = az + 64.0
	_viaduct.rotation.y = atan2(road_x(ahead) - ax, ahead - az)

## 直升机：两只绕车兜圈，远的一只更高，旋翼常转。低模拼装，距离 100m+ 只读剪影。
func _build_helis() -> void:
	if _heli_root != null:
		return
	_heli_root = Node3D.new()
	_heli_root.name = "Helis"
	add_child(_heli_root)
	var body_mat := _mat(Color(0.21, 0.22, 0.23))
	body_mat.metallic = 0.45
	body_mat.roughness = 0.55
	var glass_mat := _mat(Color(0.10, 0.13, 0.16))
	glass_mat.metallic = 0.7
	glass_mat.roughness = 0.22
	var rotor_mat := _mat(Color(0.13, 0.13, 0.14))
	rotor_mat.metallic = 0.5
	rotor_mat.roughness = 0.5
	for spec in [[128.0, 44.0, 0.030, 1.45, 1.0], [176.0, 62.0, -0.022, 2.15, 1.25]]:
		var node := Node3D.new()
		node.scale = Vector3.ONE * float(spec[4])
		var body := MeshInstance3D.new()
		body.mesh = CapsuleMesh.new()
		(body.mesh as CapsuleMesh).radius = 1.05
		(body.mesh as CapsuleMesh).height = 3.6
		body.rotation.x = PI * 0.5
		body.material_override = body_mat
		node.add_child(body)
		var canopy := MeshInstance3D.new()
		canopy.mesh = BoxMesh.new()
		(canopy.mesh as BoxMesh).size = Vector3(1.5, 0.9, 1.3)
		canopy.position = Vector3(0.0, 0.35, -1.45)
		canopy.material_override = glass_mat
		node.add_child(canopy)
		var boom := MeshInstance3D.new()
		boom.mesh = CylinderMesh.new()
		(boom.mesh as CylinderMesh).top_radius = 0.16
		(boom.mesh as CylinderMesh).bottom_radius = 0.30
		(boom.mesh as CylinderMesh).height = 4.2
		boom.rotation.x = PI * 0.5
		boom.position = Vector3(0.0, 0.18, 3.5)
		boom.material_override = body_mat
		node.add_child(boom)
		var fin := MeshInstance3D.new()
		fin.mesh = BoxMesh.new()
		(fin.mesh as BoxMesh).size = Vector3(0.12, 1.1, 0.7)
		fin.position = Vector3(0.0, 0.85, 5.4)
		fin.material_override = body_mat
		node.add_child(fin)
		for sd in [-1.0, 1.0]:
			var skid := MeshInstance3D.new()
			skid.mesh = BoxMesh.new()
			(skid.mesh as BoxMesh).size = Vector3(0.10, 0.10, 3.0)
			skid.position = Vector3(sd * 0.85, -1.15, 0.0)
			skid.material_override = rotor_mat
			node.add_child(skid)
		var mast := MeshInstance3D.new()
		mast.mesh = CylinderMesh.new()
		(mast.mesh as CylinderMesh).top_radius = 0.10
		(mast.mesh as CylinderMesh).bottom_radius = 0.13
		(mast.mesh as CylinderMesh).height = 0.55
		mast.position = Vector3(0.0, 1.15, 0.0)
		mast.material_override = rotor_mat
		node.add_child(mast)
		var rotor := Node3D.new()
		rotor.position = Vector3(0.0, 1.42, 0.0)
		for bl in 2:
			var blade := MeshInstance3D.new()
			blade.mesh = BoxMesh.new()
			(blade.mesh as BoxMesh).size = Vector3(0.18, 0.035, 8.2)
			blade.rotation.y = float(bl) * PI * 0.5
			blade.material_override = rotor_mat
			rotor.add_child(blade)
		node.add_child(rotor)
		_heli_root.add_child(node)
		_helis.append([node, float(spec[0]), float(spec[1]), float(spec[2]), float(spec[3]), rotor])

func _update_helis(delta: float) -> void:
	if _heli_root == null or _helis.is_empty():
		return
	_heli_ang += delta
	var base := rv.global_position
	for h in _helis:
		var node: Node3D = h[0]
		var a: float = float(h[4]) + float(h[3]) * _heli_ang
		var r: float = h[1]
		var gh: float = ground_height(base.x + cos(a) * r, base.z + sin(a) * r)
		node.global_position = Vector3(base.x + cos(a) * r, gh + float(h[2]), base.z + sin(a) * r)
		# 机头朝切线方向：绕车飞是"兜圈"而不是平移
		node.rotation.y = -a - PI * 0.5 * signf(float(h[3]))
		(h[5] as Node3D).rotate_y(delta * 26.0 * signf(float(h[3])))

func _update_time(delta: float) -> void:
	var day0 := day
	hour += delta * (_time_rates.y if parked else _time_rates.x)
	if hour >= 24.0:
		hour -= 24.0
		day += 1
	if day != day0:
		_on_day_passed()

func _update_sun() -> void:
	# 太阳 24h 连续转一整圈：6 点日出、12 点正午、18 点日落、0 点午夜（hour 回绕无跳变）
	var deg := 90.0 - hour * 15.0
	sun.rotation_degrees = Vector3(deg, 24, 0)
	# 太阳高度 elev=-sin(deg)：rotation.x=-90 正午直射为 1，0/180 地平线为 0，90 午夜为 -1；晨昏带 ±0.12（约 55 游戏分钟）内昼夜平滑过渡
	var elev := -sin(deg_to_rad(deg))
	var day_t := smoothstep(-0.12, 0.12, elev)
	var noon := clampf(elev, 0.0, 1.0)  # 正午度：日色在晨昏暖橙与正午蓝白间插值
	var sun_t := smoothstep(-0.08, 0.05, elev)
	# 低角度暖阳也要够亮：地平线附近保留 1 以上的直射，正午再抬到峰值
	sun.light_energy = lerpf(0.1, 1.1 + noon * 0.25, sun_t)
	sun.light_color = Color(0.5, 0.58, 0.8).lerp(Color(1.0, 0.77, 0.52).lerp(Color(1.0, 0.94, 0.82), noon), sun_t)
	if sky_fill != null:
		sky_fill.light_energy = 0.06 + 0.28 * day_t
	# 明媚末日：正午清澈蓝天，晨昏暖橙，深夜墨蓝——随太阳高度连续过渡
	sky_mat.sky_top_color = Color(0.04, 0.05, 0.1).lerp(Color(0.42, 0.34, 0.32).lerp(Color(0.16, 0.46, 0.84), noon), day_t)
	sky_mat.sky_horizon_color = Color(0.1, 0.11, 0.16).lerp(Color(0.92, 0.58, 0.36).lerp(Color(0.56, 0.78, 0.95), noon), day_t)
	# 天气调制：雾=白茫茫能见度低，雨=阴沉，雪=明亮冷色
	match weather:
		"fog":
			sky_mat.sky_top_color = sky_mat.sky_top_color.lerp(Color(0.5, 0.52, 0.53), 0.55)
			sky_mat.sky_horizon_color = sky_mat.sky_horizon_color.lerp(Color(0.66, 0.67, 0.67), 0.65)
			env.fog_density = 0.013
			env.fog_light_color = Color(0.62, 0.63, 0.63)
			sun.light_energy *= 0.65
		"rain":
			sky_mat.sky_top_color = sky_mat.sky_top_color.lerp(Color(0.13, 0.16, 0.2), 0.6)
			sky_mat.sky_horizon_color = sky_mat.sky_horizon_color.lerp(Color(0.3, 0.33, 0.36), 0.6)
			env.fog_density = 0.0028
			env.fog_light_color = Color(0.4, 0.43, 0.46)
			sun.light_energy *= 0.55
		"heavy_rain":
			sky_mat.sky_top_color = sky_mat.sky_top_color.lerp(Color(0.1, 0.13, 0.17), 0.75)
			sky_mat.sky_horizon_color = sky_mat.sky_horizon_color.lerp(Color(0.25, 0.29, 0.33), 0.7)
			env.fog_density = 0.0042
			env.fog_light_color = Color(0.32, 0.36, 0.4)
			sun.light_energy *= 0.38
		"snow":
			sky_mat.sky_top_color = sky_mat.sky_top_color.lerp(Color(0.5, 0.57, 0.65), 0.65)
			sky_mat.sky_horizon_color = sky_mat.sky_horizon_color.lerp(Color(0.76, 0.8, 0.84), 0.7)
			env.fog_density = 0.0040
			env.fog_light_color = Color(0.67, 0.72, 0.78)
			sun.light_energy *= 0.6
		_:
			env.fog_density = float(_atmo_cfg.get("near", {}).get("density", 0.00034))
			env.fog_light_color = _atmo_col("near", Color(0.60, 0.70, 0.79))
	# 夜间/低能见度天气自动开灯：聚光远照 + 近场补光，亮度按能见度分级
	# 以太阳高度判夜，避免 17 点太阳仍高挂却提前切夜景光
	var dark := elev < -0.06
	var beams := 1.0 if dark else (0.8 if weather == "fog" else (0.55 if weather in ["heavy_rain", "snow"] else (0.35 if weather == "rain" else 0.0)))
	headlight.light_energy = 30.0 * beams
	if rv.has_node("HeadlightNear"):
		(rv.get_node("HeadlightNear") as SpotLight3D).light_energy = 15.0 * beams
	headlight_fill.light_energy = 6.0 * beams
	lamp_mat.emission_energy_multiplier = 3.2 if dark else (1.2 if weather != "clear" else 0.0)
	for l in get_tree().get_nodes_in_group("lamp_light"):
		(l as OmniLight3D).light_energy = 4.0 if dark else 0.0
	if dark:
		# 夜色：雾色压暗，改用月光色环境光保证剪影可辨
		env.fog_light_color = Color(0.07, 0.09, 0.13)
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color(0.09, 0.12, 0.18)
		env.ambient_light_energy = 0.65
	else:
		env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		env.ambient_light_energy = 0.45
	# 云色随昼夜：深夜暗蓝稀薄、晨昏暖粉、正午亮白；阴雨压成厚重乌云
	var cc := Color(0.26, 0.31, 0.4).lerp(Color(1.0, 0.85, 0.72).lerp(Color(1.0, 0.99, 0.97), noon), day_t)
	var cop := lerpf(0.45, 0.72, day_t)
	var cov := lerpf(0.28, 0.42, day_t)
	match weather:
		"rain", "heavy_rain":
			cc = Color(0.42, 0.45, 0.5)
			cop = 1.0
			cov = 0.8
		"fog":
			cc = Color(0.72, 0.73, 0.74)
			cov = 0.66
		"snow":
			cc = Color(0.82, 0.86, 0.9)
			cop = maxf(cop, 0.85)
			cov = 0.7
	if cloud_mat != null:
		cloud_mat.set_shader_parameter("cloud_color", cc)
		cloud_mat.set_shader_parameter("opacity", cop)
		cloud_mat.set_shader_parameter("coverage", cov)
	# 湿路面 + 雨天 SSR；体积雾只在晨昏与雨雾天气开，正午晴天保持清澈蓝天
	_wet = move_toward(_wet, 1.0 if weather in ["rain", "heavy_rain"] else 0.0, 0.05)
	if terrain != null and terrain.has_method("set_wetness"):
		terrain.set_wetness(_wet)
	env.ssr_enabled = _wet > 0.2
	var dusk := elev > -0.02 and elev < 0.18
	var misty := weather in ["fog", "rain", "heavy_rain"]
	env.volumetric_fog_enabled = dusk or misty
	if dusk and weather == "clear":
		# 黄昏定版：低角度暖阳 + 冷色天空补光，暖色体积雾拉开前后景
		env.ambient_light_energy = 0.45
		env.fog_light_color = Color(0.80, 0.55, 0.39)
		env.fog_density = 0.00085
		env.glow_intensity = 0.64
		env.glow_bloom = 0.05
		env.volumetric_fog_density = 0.0022
		env.volumetric_fog_albedo = Color(1.0, 0.78, 0.60)
		env.volumetric_fog_anisotropy = 0.42
		env.volumetric_fog_ambient_inject = 0.14
		# 参考图顶格的天空：靠近地平线是橙金，往上是灰蓝；过渡要快，中间不能拉出一条紫粉带
		sky_mat.sky_top_color = Color(0.36, 0.42, 0.52)
		sky_mat.sky_horizon_color = Color(0.95, 0.58, 0.30)
		sky_mat.ground_horizon_color = Color(0.42, 0.31, 0.24)
		sky_mat.ground_bottom_color = Color(0.09, 0.10, 0.08)
		sky_mat.sky_curve = 0.85
		sky_mat.sun_angle_max = 3.0
		sky_mat.sun_curve = 0.18
	else:
		env.glow_intensity = 0.62
		env.glow_bloom = 0.06
		sky_mat.ground_horizon_color = Color(0.55, 0.66, 0.52)
		sky_mat.ground_bottom_color = Color(0.16, 0.22, 0.12)
		sky_mat.sky_curve = 0.15
		sky_mat.sun_angle_max = 45.0
		sky_mat.sun_curve = 0.13
		if env.volumetric_fog_enabled:
			env.volumetric_fog_density = 0.012
			env.volumetric_fog_albedo = Color(0.82, 0.86, 0.9)
			env.volumetric_fog_anisotropy = 0.35
			env.volumetric_fog_ambient_inject = 0.2
			env.fog_density *= 0.65
	# 地平线霾色独立着色：晴天由 atmosphere.horizon 调，恶劣天气沿用天气色
	if weather == "clear" and not dusk:
		var hz := _atmo_col("horizon", Color(0.70, 0.79, 0.88))
		var hz_w := clampf(float(_atmo_cfg.get("horizon", {}).get("sky", 0.35)), 0.0, 1.0)
		sky_mat.sky_horizon_color = sky_mat.sky_horizon_color.lerp(hz, hz_w)

# ---------- 地形（无限重建） ----------
func _build_terrain() -> void:
	terrain = MeshInstance3D.new()
	terrain.set_script(TERRAIN_SCRIPT)
	terrain.name = "Terrain"
	add_child(terrain)
	terrain.rebuild(100.0)
	terrain.set_atmosphere(_atmo_cfg)
	_build_grass_asset()

func _recycle_world() -> void:
	var rvz := rv.global_position.z
	# 地形重建：覆盖区间 [terrain_front-SPAN, terrain_front]（碰撞高度图另向后延 40m）
	# 前进时可视前沿接近末端重建；倒车时接近后沿也重建，否则会撞上隐形高度图后沿
	if not terrain._build_active and (rvz - VIEW_AHEAD < terrain_front - terrain.SPAN + 60.0 or rvz + 20.0 > terrain_front):
		terrain_front = rvz + 100.0
		terrain.rebuild(terrain_front)
	# 路肩景物回收：原地反向清理，避免每帧 filter 分配新数组
	for i in range(props.size() - 1, -1, -1):
		var p = props[i]
		if not is_instance_valid(p):
			props.remove_at(i)
			continue
		if p.global_position.z > rvz + 30.0:
			var nz: float = p.global_position.z - 700.0
			if p.has_meta("on_road"):
				var nx := road_x(nz) + randf_range(-5.5, 5.5)
				p.global_position = Vector3(nx, ground_height(nx, nz) + 0.012, nz)
			else:
				var side := 1.0 if randf() > 0.5 else -1.0
				# 按生成时记录的横向距离带重放：高楼永远 105m 外，不会被回收贴到路边
				var band: Vector2 = p.get_meta("x_band", Vector2(ROAD_HALF + 3.0, ROAD_HALF + 29.0))
				var nx: float = road_x(nz) + side * randf_range(band.x, band.y)
				p.global_position = Vector3(
					nx,
					ground_height(nx, nz) + float(p.get_meta("y_off", 0.0)),
					nz)

# ---------- 草丛（MultiMesh 条带，近景丰茂） ----------
const GRASS_LEN := 50.0       # 每条草带沿 z 长度
const GRASS_NEAR := 9.5       # 草丛离路心最小距离（越过护栏 8.9）
const GRASS_FAR := 46.0       # 草丛离路心最大距离
var _blade_mesh: ArrayMesh
var _grass_mat: ShaderMaterial
var _wind_tex_shader: Shader   # 树风摆：贴图枯枝版（GLB 枯树包）
var _wind_solid_shader: Shader # 树风摆：纯色版（程序化叶冠/松塔/灌木）
var _wind_tri_shader: Shader   # 树风摆：世界三平面贴图版（程序化树干/叶冠用 PBR 贴图）

## 一丛草 = 三片放射交叉的尖叶（根部暗、尖部亮的顶点色），全部草丛共享一份网格
func _build_grass_asset() -> void:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var blades := [0.0, TAU / 5.0, TAU * 2.0 / 5.0, TAU * 3.0 / 5.0, TAU * 4.0 / 5.0]
	var bends := [0.05, -0.045, 0.06, -0.05, 0.04]   # 各片沿叶面方向的前倾量，避免完全对称的尖锥感
	var hts := [0.85, 1.0, 0.72, 0.92, 0.78]         # 单丛内长短参差，成簇而非一排等高的棍子
	var bw := 0.17
	var tw := bw * 0.5                  # 叶尖保留一半宽度：宽叶草丛而非针尖
	for bi in blades.size():
		var a: float = blades[bi]
		var dx := cos(a)
		var dz := sin(a)
		var bend: float = bends[bi]
		var h: float = hts[bi]
		var base := verts.size()
		verts.append(Vector3(-dx * bw, 0.0, -dz * bw))
		verts.append(Vector3(dx * bw, 0.0, dz * bw))
		verts.append(Vector3(dx * (bend + tw), h, dz * (bend + tw)))
		verts.append(Vector3(dx * (bend - tw), h, dz * (bend - tw)))
		var n := Vector3(-dz, 0.0, dx)
		for k in 4:
			normals.append(n)
		for k in 2:
			colors.append(Color(0.55, 0.62, 0.48))
		for k in 2:
			colors.append(Color(0.82, 0.9, 0.74))
		indices.append(base); indices.append(base + 1); indices.append(base + 3)
		indices.append(base + 1); indices.append(base + 2); indices.append(base + 3)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normals
	arr[Mesh.ARRAY_COLOR] = colors
	arr[Mesh.ARRAY_INDEX] = indices
	_blade_mesh = ArrayMesh.new()
	_blade_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_disabled, diffuse_toon, specular_toon;
// 草叶风摆：阵风沿世界 xz 传播，叶尖摆幅大、根部不动，实例相位打散避免齐摆
void vertex() {
	float h = clamp(VERTEX.y, 0.0, 1.0);
	float bend = h * h;
	vec3 wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float ph = wpos.x * 0.35 + wpos.z * 0.22 + float(INSTANCE_ID) * 0.61;
	float gust = sin(TIME * 1.7 + ph) * 0.5 + sin(TIME * 0.6 + ph * 1.7) * 0.5;
	vec3 woff = vec3(gust * 0.12, 0.0, cos(TIME * 1.3 + ph) * 0.07) * bend;
	VERTEX += (inverse(MODEL_MATRIX) * vec4(woff, 0.0)).xyz;
}
void fragment() {
	// use_colors 的实例色与网格顶点色由引擎相乘后送入 COLOR
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 1.0;
}
"""
	_grass_mat = ShaderMaterial.new()
	_grass_mat.shader = sh
	_blade_mesh.surface_set_material(0, _grass_mat)

## 树风摆 shader：阵风沿世界 xz 传播（同草叶机制），顶点色 r 编码风摆权重（根/干 0、枝梢/叶球 1）
func _wind_shader_code(textured: bool) -> String:
	return """
shader_type spatial;
render_mode cull_disabled, diffuse_toon, specular_toon;
uniform vec4 tint : source_color = vec4(1.0);
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float amp = 0.8;
void vertex() {
	float w = COLOR.r;
	vec3 wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float ph = wpos.x * 0.35 + wpos.z * 0.22;
	float gust = sin(TIME * 1.4 + ph) * 0.5 + sin(TIME * 0.55 + ph * 1.6) * 0.5;
	vec3 woff = vec3(gust, 0.0, cos(TIME * 1.1 + ph)) * (amp * w);
	VERTEX += (inverse(MODEL_MATRIX) * vec4(woff, 0.0)).xyz;
}
void fragment() {
	ALBEDO = %s * tint.rgb;
	ROUGHNESS = 0.9;
}
""" % ("texture(albedo_tex, UV).rgb" if textured else "vec3(1.0)")

## 纯色树风材质（程序化叶冠/松塔/灌木/枯枝）
func _wind_solid_mat(col: Color, amp: float) -> ShaderMaterial:
	if _wind_solid_shader == null:
		_wind_solid_shader = Shader.new()
		_wind_solid_shader.code = _wind_shader_code(false)
	var m := ShaderMaterial.new()
	m.shader = _wind_solid_shader
	m.set_shader_parameter("tint", col)
	m.set_shader_parameter("amp", amp)
	return m

## 贴图树风材质（GLB 枯树包，沿用原 StandardMaterial 的树皮贴图）
func _wind_textured_mat(src: StandardMaterial3D, amp: float) -> ShaderMaterial:
	if _wind_tex_shader == null:
		_wind_tex_shader = Shader.new()
		_wind_tex_shader.code = _wind_shader_code(true)
	var m := ShaderMaterial.new()
	m.shader = _wind_tex_shader
	m.set_shader_parameter("albedo_tex", src.albedo_texture)
	m.set_shader_parameter("amp", amp)
	return m

## 世界三平面贴图 + 风摆：程序化树的树皮/叶冠换成 PBR 贴图，按世界坐标铺，不吃球体/圆柱 UV 的极区拉伸
func _wind_tri_mat(tex_base: String, tint: Color, amp: float, tile: float) -> ShaderMaterial:
	if _wind_tri_shader == null:
		_wind_tri_shader = Shader.new()
		_wind_tri_shader.code = """
shader_type spatial;
render_mode cull_disabled, diffuse_toon, specular_toon;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float amp = 0.8;
uniform float tile = 0.8;
varying vec3 v_wpos;
varying vec3 v_wnrm;
void vertex() {
	float w = COLOR.r;
	vec3 wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float ph = wpos.x * 0.35 + wpos.z * 0.22;
	float gust = sin(TIME * 1.4 + ph) * 0.5 + sin(TIME * 0.55 + ph * 1.6) * 0.5;
	vec3 woff = vec3(gust, 0.0, cos(TIME * 1.1 + ph)) * (amp * w);
	VERTEX += (inverse(MODEL_MATRIX) * vec4(woff, 0.0)).xyz;
	v_wpos = wpos;
	v_wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 n = abs(v_wnrm);
	n = n / max(n.x + n.y + n.z, 0.001);
	vec3 p = v_wpos * tile;
	vec3 cx = texture(albedo_tex, p.zy).rgb;
	vec3 cy = texture(albedo_tex, p.xz).rgb;
	vec3 cz = texture(albedo_tex, p.xy).rgb;
	ALBEDO = (cx * n.x + cy * n.y + cz * n.z) * tint.rgb;
	ROUGHNESS = 0.95;
}
"""
	var m := ShaderMaterial.new()
	m.shader = _wind_tri_shader
	m.set_shader_parameter("albedo_tex", _load_tex(tex_base + "_diffuse.jpg"))
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("amp", amp)
	m.set_shader_parameter("tile", tile)
	return m

## 静态树干部件的贴图材质：世界三平面 + 卡通明暗，跟叶冠的取光方式保持一致
func _tri_std_mat(tex_base: String, tint: Color, tile: float, rough := 0.95) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = _load_tex(tex_base + "_diffuse.jpg")
	m.albedo_color = tint
	m.roughness = rough
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_TOON
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * tile
	m.uv1_triplanar_sharpness = 4.0
	return m

var _tex_cache: Dictionary = {}

func _load_tex(path: String) -> Texture2D:
	if _tex_cache.has(path):
		return _tex_cache[path]
	var t := load(path) as Texture2D
	if t != null:
		_tex_cache[path] = t
	return t


## 把 PrimitiveMesh 烤成带顶点色的 ArrayMesh：顶点色 r = 风摆权重。
## full=true 全部权重 1（叶冠球/松塔整体摇）；false 按高度渐变（下部不动、枝梢满摆）
func _wind_weighted(mesh: PrimitiveMesh, full := true) -> ArrayMesh:
	var arr: Array = mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ab := mesh.get_aabb()
	var y0: float = ab.position.y + ab.size.y * 0.15
	var y1: float = ab.position.y + ab.size.y * 0.95
	var cols := PackedColorArray()
	cols.resize(verts.size())
	for i in verts.size():
		var w: float = 1.0 if full else smoothstep(y0, y1, verts[i].y)
		cols[i] = Color(w, 1.0, 1.0)
	arr[Mesh.ARRAY_COLOR] = cols
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return am

## GLB 枯树包：逐片网格按各自树高写风摆顶点色，并换成贴图风材质（只改本实例，不动共享导入资源）
func _apply_glb_tree_wind(root: Node3D) -> void:
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var to_root := Transform3D.IDENTITY
		var n: Node = mi
		while n != root and n is Node3D:
			to_root = (n as Node3D).transform * to_root
			n = n.get_parent()
		var src_mesh: Mesh = mi.mesh
		var new_mesh := ArrayMesh.new()
		for si in src_mesh.get_surface_count():
			var arr: Array = src_mesh.surface_get_arrays(si)
			var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var ymin := INF
			var ymax := -INF
			for v in verts:
				var wy: float = (to_root * v).y
				ymin = minf(ymin, wy)
				ymax = maxf(ymax, wy)
			var y0: float = ymin + (ymax - ymin) * 0.22
			var y1: float = ymin + (ymax - ymin) * 0.9
			var cols := PackedColorArray()
			cols.resize(verts.size())
			for i in verts.size():
				cols[i] = Color(smoothstep(y0, y1, (to_root * verts[i]).y), 1.0, 1.0)
			arr[Mesh.ARRAY_COLOR] = cols
			new_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			var src := mi.get_active_material(si) as StandardMaterial3D
			if src != null:
				new_mesh.surface_set_material(new_mesh.get_surface_count() - 1, _wind_textured_mat(src, 0.8))
		mi.mesh = new_mesh

## 生成一条 z ∈ [front-GRASS_LEN, front] 的草丛 MultiMesh；成簇散布，密度/大小随景观段与位置起伏
func _spawn_grass_patch(front: float) -> void:
	var xforms: Array[Transform3D] = []
	var cols: Array[Color] = []
	var rows := int(GRASS_LEN / 2.0)
	for i in rows:
		var lz := front - (float(i) + 0.5) * GRASS_LEN / rows
		_wseed(lz, 11)
		var rx: float = road_x(lz)
		var gy: float = ground_y(lz)
		var zone: String = zone_at(lz)
		var density: float = {"forest": 1.0, "plain": 0.85, "hills": 0.82, "mountain": 0.6, "lake": 0.75, "coast": 0.3, "city": 0.22}.get(zone, 0.65)
		# 注意：Color 数值按线性空间解释，直接写视觉色会严重泛白，这里取约 0.4 倍的线性值
		var base_col: Color = {"forest": Color(0.060, 0.070, 0.036), "plain": Color(0.074, 0.076, 0.036), "hills": Color(0.068, 0.072, 0.038), "mountain": Color(0.060, 0.066, 0.044), "lake": Color(0.068, 0.072, 0.038), "coast": Color(0.090, 0.080, 0.042), "city": Color(0.066, 0.062, 0.036)}.get(zone, Color(0.070, 0.074, 0.036))
		# 低频密度带：成片茂密与裸露地面交替，避免沿路均匀铺满
		var band := 0.5 + 0.5 * sin(lz * 0.041 + 1.3) * 0.6 + 0.5 * sin(lz * 0.017 - 0.7) * 0.4
		var patch_p := density * (0.28 + band * 0.95)
		for side in [-1.0, 1.0]:
			if zone == "coast" and side > 0.0:
				continue
			if randf() > patch_p:
				continue
			var clumps := 2 + int(randf() * 3.0)
			for _c in clumps:
				var center_d: float = GRASS_NEAR + randf() * (GRASS_FAR - GRASS_NEAR)
				var center_z: float = lz + randf_range(-1.4, 1.4)
				var spread := randf_range(0.4, 1.5)
				var tufts := 6 + int(randf() * 8.0)
				var clump_tint := randf_range(0.88, 1.08)
				for k in tufts:
					var x: float = rx + side * (center_d + randf_range(-spread, spread))
					var zz: float = center_z + randf_range(-spread, spread)
					if loop_road_distance(x, zz) < 10.0:
						continue
					var wgt := randf_range(0.7, 1.5) * (0.9 + spread * 0.15)
					var hgt := randf_range(0.24, 0.62)
					var t := Transform3D(Basis(Vector3.UP, randf() * TAU).scaled(Vector3(wgt, hgt, wgt)), Vector3(x, ground_height_c(x, zz, gy, rx, zone) - 0.02, zz - front))
					xforms.append(t)
					cols.append(base_col * Color(clump_tint * randf_range(0.9, 1.05), clump_tint * randf_range(0.95, 1.12), clump_tint * randf_range(0.85, 1.0)))
	if xforms.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _blade_mesh
	mm.use_colors = true
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
		mm.set_instance_color(i, cols[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position.z = front
	mi.add_to_group("consumable")
	add_child(mi)

# ---------- 房车 ----------
func _build_rv() -> void:
	rv = CharacterBody3D.new()
	rv.name = "RV"
	rv.set_script(RV_SCRIPT)
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(3.8, 3.9, 10.0)
	col.shape = box
	# 碰撞盒底与轮底对齐，地形和障碍统一由 CharacterBody3D 处理
	col.position = Vector3(0, box.size.y * 0.5 - RV_MODEL_FOOT, 0)
	rv.add_child(col)
	rv_model = RV_SCENE.instantiate()
	_style_env_model(rv_model)
	_apply_hull_skin()
	rv_model.rotation.y = PI   # GLB 车头朝 +Z，翻转对齐行进方向 -Z
	# 装甲裙边/后保险杠比车壳宽一圈且颜色不搭，斜上方看像穿模，直接隐藏
	for n in rv_model.find_children("*skirt*", "Node3D", true, false) + rv_model.find_children("*bumper*", "Node3D", true, false):
		n.visible = false
	rv.add_child(rv_model)
	# 整车等比放大：根节点缩放连带碰撞盒、内饰、车顶件与所有子节点局部坐标
	rv.scale = Vector3.ONE * RV_SCALE
	# 车顶件挂到 rv_model 下：车壳加速俯仰/转向侧倾时护栏踏板随车一起动
	roof_rig = Node3D.new()
	roof_rig.name = "RoofRig"
	roof_rig.rotation.y = PI   # 抵消 rv_model 的 y=PI，子件仍用 rv 本地坐标（护栏 z 不对称），只继承 x/z 倾斜
	rv_model.add_child(roof_rig)
	# 尾门自带的窗面是一块纯黑贴图，白天看就是"车尾开了个洞"：改成装甲双开门 + 窄观察窗，读成封闭车尾
	var tail_frame_mat := _mat(Color(0.24, 0.23, 0.21))
	for spec in [
		[Vector3(1.30, 0.06, 0.05), Vector3(0.0, 0.96, -4.78)],
		[Vector3(1.30, 0.06, 0.05), Vector3(0.0, -0.02, -4.78)],
		[Vector3(0.06, 1.04, 0.05), Vector3(-0.62, 0.47, -4.78)],
		[Vector3(0.06, 1.04, 0.05), Vector3(0.62, 0.47, -4.78)],
	]:
		var bar := MeshInstance3D.new()
		bar.mesh = BoxMesh.new()
		(bar.mesh as BoxMesh).size = spec[0]
		bar.material_override = tail_frame_mat
		bar.position = spec[1]
		rv_model.add_child(bar)
	# 两块门板故意错开几厘米：像被撞过、没关严的装甲尾门，而不是一块贴纸
	# 颜色跟车壳新涂装走（灰白装甲），原来的橙黄门板在新车身上会读成一块塑料板
	var tail_panels := [
		[Vector3(0.60, 0.96, 0.06), Vector3(0.315, 0.47, -4.79), Color(0.66, 0.65, 0.62)],
		[Vector3(0.60, 0.96, 0.06), Vector3(-0.318, 0.49, -4.76), Color(0.58, 0.57, 0.545)],
	]
	for tp in tail_panels:
		var pn := MeshInstance3D.new()
		pn.mesh = BoxMesh.new()
		(pn.mesh as BoxMesh).size = tp[0]
		var pmat := _mat(tp[2])
		pmat.roughness = 0.62
		pmat.metallic = 0.25
		pn.material_override = pmat
		pn.position = tp[1]
		rv_model.add_child(pn)
	# 门板横筋 + 中缝压条：给尾门一点结构感，避免大片纯色
	for rib in [
		[Vector3(0.58, 0.05, 0.03), Vector3(0.315, 0.72, -4.75)],
		[Vector3(0.58, 0.05, 0.03), Vector3(0.315, 0.22, -4.75)],
		[Vector3(0.58, 0.05, 0.03), Vector3(-0.318, 0.74, -4.72)],
		[Vector3(0.58, 0.05, 0.03), Vector3(-0.318, 0.24, -4.72)],
		[Vector3(0.05, 0.99, 0.04), Vector3(0.0, 0.47, -4.73)],
	]:
		var rb := MeshInstance3D.new()
		rb.mesh = BoxMesh.new()
		(rb.mesh as BoxMesh).size = rib[0]
		rb.material_override = _mat(Color(0.11, 0.11, 0.10))
		rb.position = rib[1]
		rv_model.add_child(rb)
	# 两扇门各一个小观察窗（深色玻璃 + 内侧微亮，读成有玻璃而不是黑洞）
	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color(0.07, 0.09, 0.11, 1.0)
	glass_mat.roughness = 0.12
	glass_mat.metallic = 0.30
	glass_mat.metallic_specular = 0.85
	for gw in [Vector3(0.26, 0.20, 0.02), Vector3(0.24, 0.18, 0.02)]:
		var tail_glass := MeshInstance3D.new()
		tail_glass.mesh = BoxMesh.new()
		(tail_glass.mesh as BoxMesh).size = gw
		tail_glass.material_override = glass_mat
		rv_model.add_child(tail_glass)
		if gw.x > 0.25:
			tail_glass.position = Vector3(0.315, 0.80, -4.75)
		else:
			tail_glass.position = Vector3(-0.318, 0.82, -4.72)
	# 门铰链：左右各两枚
	for hx in [-0.60, 0.60]:
		for hy in [0.32, 0.72]:
			var hg := MeshInstance3D.new()
			hg.mesh = BoxMesh.new()
			(hg.mesh as BoxMesh).size = Vector3(0.07, 0.12, 0.10)
			hg.material_override = tail_frame_mat
			hg.position = Vector3(hx, hy, -4.74)
			rv_model.add_child(hg)
	rv.position = Vector3(0, GROUND_Y + RV_MODEL_FOOT, 0)
	headlight = SpotLight3D.new()
	headlight.light_color = Color(1.0, 0.93, 0.78)
	headlight.light_energy = 0.0
	headlight.spot_range = 105.0
	headlight.spot_angle = 62.0
	headlight.spot_attenuation = 0.45
	headlight.position = Vector3(0, 1.95, -4.5)
	headlight.rotation_degrees = Vector3(-6.5, 0, 0)
	rv.add_child(headlight)
	# 近场补光：照亮车头正前方路面，避免聚光灯在近距离只有掠过角而看不清
	headlight_fill = OmniLight3D.new()
	headlight_fill.light_color = Color(1.0, 0.9, 0.72)
	headlight_fill.light_energy = 0.0
	headlight_fill.omni_range = 24.0
	headlight_fill.omni_attenuation = 1.0
	headlight_fill.position = Vector3(0, 1.2, -6.5)
	rv.add_child(headlight_fill)
	# 近场宽角补光：78° 短射程，把车头前 30m 路面整体提亮，远光聚光负责远处
	var headlight_near := SpotLight3D.new()
	headlight_near.name = "HeadlightNear"
	headlight_near.light_color = Color(1.0, 0.92, 0.78)
	headlight_near.light_energy = 0.0
	headlight_near.spot_range = 34.0
	headlight_near.spot_angle = 78.0
	headlight_near.spot_attenuation = 0.55
	headlight_near.position = Vector3(0, 1.9, -4.4)
	headlight_near.rotation_degrees = Vector3(-17, 0, 0)
	rv.add_child(headlight_near)
	_build_interior()
	_build_underbody_storage()
	_build_crew()
	add_child(rv)

## 驾驶舱 + 生活舱共用的精模内饰（仅车内/驾驶舱视角可见）
func _build_interior() -> void:
	# 精模内饰 GLB（Blender 建模，rv 本地空间：地板顶 y=-0.4、车头 -Z）；队友站位兼容见 _build_crew
	interior = RV_INTERIOR_SCENE.instantiate()
	interior.name = "Interior"
	interior.scale = INTERIOR_SCALE
	# GLB 里 steer_col 生成的 StaticBody 与房车碰撞盒重叠会把车头顶走：内饰纯装饰，剥掉物理体
	for n in interior.find_children("*", "CollisionObject3D", true, false):
		n.free()  # 未入树，立即删除避免延迟一帧的推挤
	rv.add_child(interior)
	# 地板 / 天花板换成 Poly Haven CC0 的 1k PBR 贴图（GLB 自带的木纹是低分辨率平涂，近看是波浪花纹）
	# 走世界坐标三平面投影，避免非等比缩放把 UV 拉花
	_retile_interior(interior, "floor", "res://assets/textures/interior/old_wooden_floor_02", 0.45, 0.78, Color(0.85, 0.82, 0.78))
	_retile_interior(interior, "ceiling", "res://assets/textures/interior/plywood", 0.42, 0.92, Color(0.76, 0.73, 0.68))
	# kitchen_top / dash_top 两节点没有可覆盖表面，覆盖会刷 material is null，本轮不动
	# 仪表与灯具保持清晰可读，但不用高自发光代替实际照明
	var glow_levels := {"gauge_strip": 0.22, "gauges_face": 0.14, "nav_screen": 0.22, "lamp0": 0.16, "lamp1": 0.16}
	for glow_name in glow_levels:
		var glow_mesh := interior.find_child(glow_name, true, false) as MeshInstance3D
		if glow_mesh != null:
			var glow_mat := glow_mesh.get_active_material(0) as StandardMaterial3D
			if glow_mat != null:
				glow_mat.emission_energy_multiplier = glow_levels[glow_name]
	# 驾驶室顶灯直接复用内饰 GLB 的灯具，与原生活舱两盏灯形成分区照明
	var source_lamp := interior.find_child("lamp0", true, false) as Node3D
	var source_base := interior.find_child("lamp_base0", true, false) as Node3D
	if source_lamp != null and source_base != null:
		var cab_lamp := source_lamp.duplicate() as Node3D
		cab_lamp.position.z = -2.65
		interior.add_child(cab_lamp)
		var cab_base := source_base.duplicate() as Node3D
		cab_base.position.z = -2.65
		interior.add_child(cab_base)
	var cab_light := OmniLight3D.new()
	cab_light.light_color = Color(1.0, 0.86, 0.68)
	cab_light.light_energy = 0.46
	cab_light.omni_range = 5.8
	cab_light.position = Vector3(0, 1.30, -2.65)
	interior.add_child(cab_light)
	for lp in [Vector3(0, 1.42, -1.2), Vector3(0, 1.42, 1.6)]:
		var lamp := OmniLight3D.new()
		lamp.light_color = Color(1.0, 0.82, 0.60)
		lamp.light_energy = 0.42
		lamp.omni_range = 5.6
		lamp.position = lp
		interior.add_child(lamp)
	# 顶棚两侧连续灯带：发光条可见，独立弱补光避免局部过曝（灯位下移、拉远射程，避免只烤亮天花板）
	var strip_mat := _emis_mat(Color(1.0, 0.82, 0.54), 0.18)
	for side in [-1.0, 1.0]:
		var strip := MeshInstance3D.new()
		var strip_mesh := BoxMesh.new()
		strip_mesh.size = Vector3(0.035, 0.025, 4.8)
		strip.mesh = strip_mesh
		strip.material_override = strip_mat
		strip.position = Vector3(side * 1.18, 1.92, 0.20)
		interior.add_child(strip)
		var fill := OmniLight3D.new()
		fill.light_color = Color(1.0, 0.86, 0.68)
		fill.light_energy = 0.42
		fill.omni_range = 5.6
		fill.position = Vector3(side * 0.92, 1.32, 0.20)
		interior.add_child(fill)
	# 车厢中部顶光：右侧座椅与床架背光面在纯天光下会发黑发蓝，补一盏暖色柔和光
	var mid_fill := OmniLight3D.new()
	mid_fill.light_color = Color(1.0, 0.88, 0.72)
	mid_fill.light_energy = 0.38
	mid_fill.omni_range = 5.2
	mid_fill.position = Vector3(0.0, 1.05, 0.9)
	interior.add_child(mid_fill)
	# 右侧座椅/床架面向过道的一侧背对车窗，单靠顶光仍偏冷，补一盏贴右墙的暖光
	var right_fill := OmniLight3D.new()
	right_fill.light_color = Color(1.0, 0.85, 0.66)
	right_fill.light_energy = 0.34
	right_fill.omni_range = 4.0
	right_fill.position = Vector3(0.75, 0.95, 1.3)
	interior.add_child(right_fill)
	# 两侧窗下护墙板与头顶行李架底面常年背光，靠窗中部补一盏暖光，从下往上压掉大片蓝黑面
	for side in [-1.0, 1.0]:
		var sill_fill := OmniLight3D.new()
		sill_fill.light_color = Color(1.0, 0.86, 0.68)
		sill_fill.light_energy = 0.55
		sill_fill.omni_range = 3.2
		sill_fill.position = Vector3(side * 0.82, 0.95, 0.6)
		sill_fill.shadow_enabled = false
		interior.add_child(sill_fill)
	# 导入的蓝色连排座椅/头枕：已被程序化长椅与真皮座椅替换，直接按名隐藏，避免与长椅叠成深蓝大块
	for sn in ["seat_c0", "seat_c1", "seat_b0", "seat_b1", "headrest0", "headrest1"]:
		var seat_mesh: Node3D = interior.find_child(sn, true, false)
		if seat_mesh != null:
			seat_mesh.visible = false
	# 导入方向盘总成：与 drive 动画腕部高度对齐；自带细转向杆与轮盘脱节，隐藏后由程序化转向柱连接
	var wheel_pivot: Node3D = interior.find_child("wheel_pivot", true, false)
	if wheel_pivot != null:
		wheel_pivot.position.y -= 0.115
		wheel_pivot.position.z += 0.16
	var steer_col: Node3D = interior.find_child("steer_col", true, false)
	if steer_col != null:
		steer_col.visible = false
	# 生活舱由 _build_life_props 统一布局；隐藏旧床、宽柜台、落地货架、餐桌及依附摆件，避免两套家具叠在一起
	for part_name in [
		"bed", "bed_pad", "blanket", "pillow", "roll",
		"kitchen", "kitchen_top", "wall_cab", "curtain1", "rug",
		"shelf", "shelf_b0", "shelf_b1", "shelf_b2",
		"book0", "book1", "book2", "bottle0", "bottle1", "foodbag",
		"can1", "can2", "can3", "crate1", "crate2",
		"table", "tleg00", "tleg01", "tleg10", "tleg11", "stool_top", "stool_leg",
		"cup", "plate", "wine", "wine_neck", "photo0", "photo0_f",
	]:
		var old_part: Node3D = interior.find_child(part_name, true, false)
		if old_part != null:
			old_part.visible = false
	# 驾驶位前挡：车壳在车内视角隐藏，因此玻璃与窗框必须由内饰层提供
	var glass_mat := StandardMaterial3D.new()
	glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_mat.albedo_color = Color(0.52, 0.76, 0.86, 0.05)
	glass_mat.roughness = 0.35
	glass_mat.metallic = 0.0
	# 前挡正对低角度阳光时的高光会把整个驾驶视角洗白，玻璃不再产生镜面反射
	glass_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	var frame_mat := StandardMaterial3D.new()
	frame_mat.albedo_color = Color(0.12, 0.14, 0.15)
	frame_mat.metallic = 0.35
	frame_mat.roughness = 0.55
	var windshield_part := func(size: Vector3, pos: Vector3, mat: Material) -> void:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = size
		mi.mesh = bm
		mi.material_override = mat
		mi.position = pos
		interior.add_child(mi)
	windshield_part.call(Vector3(2.42, 1.20, 0.02), Vector3(0, 1.05, -4.15), glass_mat)
	for y in [0.41, 1.69]:
		windshield_part.call(Vector3(2.62, 0.08, 0.08), Vector3(0, y, -4.15), frame_mat)
	for x in [-1.27, 1.27]:
		windshield_part.call(Vector3(0.08, 1.36, 0.08), Vector3(x, 1.05, -4.15), frame_mat)
	# 车内代理碰撞与车壳隔离：驾驶室与生活舱贯通，前墙位于真实前挡处
	_add_interior_collision(Vector3(2.72, 0.16, 7.15), Vector3(0, -0.48, -0.67))
	for side in [-1.0, 1.0]:
		_add_interior_collision(Vector3(0.12, 2.30, 7.15), Vector3(side * 1.36, 0.75, -0.67))
	_add_interior_collision(Vector3(2.72, 2.30, 0.12), Vector3(0, 0.75, -4.18))
	_add_interior_collision(Vector3(2.72, 2.30, 0.12), Vector3(0, 0.75, 2.85))
	_build_cabin_fx()

## 车内氛围：车顶手工挂饰（随加减速/转向摆动）+ 窗光里的空气微尘
func _build_cabin_fx() -> void:
	# 挂在 rv 而非内饰节点：内饰为非均匀缩放，直接挂会被拉伸变形
	_pendant = Node3D.new()
	_pendant.name = "CabinPendant"
	_pendant.position = Vector3(-0.58, 1.92, 1.02)
	rv.add_child(_pendant)
	var cord_mat := StandardMaterial3D.new()
	cord_mat.albedo_color = Color(0.30, 0.24, 0.18)
	cord_mat.roughness = 0.9
	var cord := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.008
	cm.bottom_radius = 0.008
	cm.height = 0.42
	cord.mesh = cm
	cord.position.y = -0.21
	cord.material_override = cord_mat
	_pendant.add_child(cord)
	var wood_mat := StandardMaterial3D.new()
	wood_mat.albedo_color = Color(0.62, 0.46, 0.28)
	wood_mat.roughness = 0.78
	var ring := MeshInstance3D.new()
	var rm := TorusMesh.new()
	rm.inner_radius = 0.055
	rm.outer_radius = 0.085
	ring.mesh = rm
	ring.rotation.x = PI * 0.5   # 环面竖起，行进方向能看到整圈
	ring.position.y = -0.48
	ring.material_override = wood_mat
	_pendant.add_child(ring)
	# 三根垂下的羽饰，错位悬挂成手工捕梦网的样子
	var feather_cols := [Color(0.90, 0.85, 0.74), Color(0.74, 0.60, 0.42), Color(0.86, 0.80, 0.66)]
	for i in 3:
		var f := MeshInstance3D.new()
		var fm := BoxMesh.new()
		fm.size = Vector3(0.022, 0.20, 0.012)
		f.mesh = fm
		var fmat := StandardMaterial3D.new()
		fmat.albedo_color = feather_cols[i]
		fmat.roughness = 1.0
		f.material_override = fmat
		f.position = Vector3(-0.045 + 0.045 * i, -0.60, 0.0)
		f.rotation = Vector3(0.0, 0.5 * i, -0.12 + 0.12 * i)
		_pendant.add_child(f)
	# 舱内尘光：跟随车辆（local_coords），只在车内/驾驶舱视角发射
	cabin_motes = CPUParticles3D.new()
	cabin_motes.amount = 44
	cabin_motes.lifetime = 9.0
	cabin_motes.preprocess = 3.0
	cabin_motes.local_coords = true
	cabin_motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	cabin_motes.emission_box_extents = Vector3(1.0, 0.85, 2.9)
	cabin_motes.direction = Vector3(0, 1, 0)
	cabin_motes.spread = 180.0
	cabin_motes.gravity = Vector3(0.01, 0.015, 0.0)
	cabin_motes.initial_velocity_min = 0.02
	cabin_motes.initial_velocity_max = 0.10
	cabin_motes.scale_amount_min = 0.4
	cabin_motes.scale_amount_max = 1.0
	var dq := QuadMesh.new()
	dq.size = Vector2(0.055, 0.055)
	var dimg := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	for py in 16:
		for px in 16:
			var dd: float = Vector2(px - 7.5, py - 7.5).length() / 7.5
			dimg.set_pixel(px, py, Color(1, 1, 1, clampf(1.0 - smoothstep(0.0, 1.0, dd), 0.0, 1.0)))
	var dmat := StandardMaterial3D.new()
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dmat.albedo_color = Color(1.0, 0.92, 0.72, 0.55)
	dmat.albedo_texture = ImageTexture.create_from_image(dimg)
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	dq.material = dmat
	cabin_motes.mesh = dq
	cabin_motes.position = Vector3(0, 0.55, 0.15)
	cabin_motes.emitting = false
	rv.add_child(cabin_motes)

## 车尾扬尘 / 轮胎水雾：细雾 + 贴地尘团两层，颜色随天气切换，粒子留在世界空间形成拖尾
func _build_dust() -> void:
	var soft_tex := func(res: int) -> ImageTexture:
		var img := Image.create(res, res, false, Image.FORMAT_RGBA8)
		for py in res:
			for px in res:
				var d: float = Vector2(px - float(res) * 0.5 + 0.5, py - float(res) * 0.5 + 0.5).length() / (float(res) * 0.5)
				var a: float = clampf(1.0 - smoothstep(0.0, 1.0, d), 0.0, 1.0)
				img.set_pixel(px, py, Color(1, 1, 1, a * a))
		return ImageTexture.create_from_image(img)
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.12, 0.55, 1.0])
	fade.colors = PackedColorArray([
		Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.40), Color(1, 1, 1, 0.18), Color(1, 1, 1, 0.0),
	])
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.45))
	grow.add_point(Vector2(1.0, 1.7))
	var make_mat := func(img: ImageTexture) -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(0.72, 0.64, 0.50, 0.10)
		m.albedo_texture = img
		# 不启用 vertex_color_use_as_albedo：粒子顶点色（color_ramp）在部分驱动下会被当成纯黑直接乘到反照率上，
		# 结果车尾扬尘不是暖土色而是一团黑洞；改用贴图 alpha 控制淡出，颜色只由 albedo_color 决定
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		return m
	var make_emitter := func(amount: int, life: float, ext: Vector3, v0: float, v1: float,
			s0: float, s1: float, quad: float, mat: StandardMaterial3D) -> CPUParticles3D:
		var p := CPUParticles3D.new()
		p.amount = amount
		p.lifetime = life
		p.preprocess = 0.3
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		p.emission_box_extents = ext
		p.spread = 26.0
		p.initial_velocity_min = v0
		p.initial_velocity_max = v1
		p.scale_amount_min = s0
		p.scale_amount_max = s1
		p.scale_amount_curve = grow
		p.color_ramp = fade
		p.damping_min = 0.25
		p.damping_max = 0.7
		var q := QuadMesh.new()
		q.size = Vector2(quad, quad)
		q.material = mat
		p.mesh = q
		# 扬尘用的是透明 billboard，若参与阴影投射会在车尾糊出一块纯黑椭圆（贴地尘团正对车尾门）
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.emitting = false
		return p
	# 细雾：贴着后轮扬起、快速散开淡出
	_dust_mat = make_mat.call(soft_tex.call(32))
	dust = make_emitter.call(40, 1.1, Vector3(1.15, 0.06, 0.20), 1.2, 2.0, 0.28, 0.58, 0.70, _dust_mat)
	dust.direction = Vector3(0, 0.45, 1)
	dust.spread = 26.0
	dust.gravity = Vector3(0, 0.6, 0)
	dust.position = Vector3(0, 0.05, 6.00)
	rv.add_child(dust)
	# 粗尘团：更低更慢、更大更淡，补出贴地翻滚的体积感
	_dust_cloud_mat = make_mat.call(soft_tex.call(48))
	_dust_cloud = make_emitter.call(16, 2.8, Vector3(1.05, 0.10, 0.30), 0.5, 1.1, 1.4, 2.6, 1.35, _dust_cloud_mat)
	_dust_cloud.direction = Vector3(0, 0.55, 1)
	_dust_cloud.spread = 38.0
	_dust_cloud.gravity = Vector3(0, 0.18, 0)
	_dust_cloud.damping_min = 0.15
	_dust_cloud.damping_max = 0.4
	_dust_cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# 车尾在 rv 本地 z≈5.38（模型 4.80×RV_SCALE），发射器必须落在车壳外，否则尘片顶在尾门上
	_dust_cloud.position = Vector3(0, 0.10, 5.90)
	rv.add_child(_dust_cloud)
	# 第三层：贴地尘环。尸群围上来时脚下扬起的低雾，绕车一圈，只在停车迎战时开
	_dust_ring_mat = make_mat.call(soft_tex.call(64))
	_dust_ring_mat.albedo_color = Color(0.74, 0.66, 0.52, 0.055)
	_dust_ring = CPUParticles3D.new()
	_dust_ring.amount = 26
	_dust_ring.lifetime = 5.2
	_dust_ring.preprocess = 2.0
	_dust_ring.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_dust_ring.emission_sphere_radius = 9.5
	_dust_ring.direction = Vector3(0, 1, 0)
	_dust_ring.spread = 30.0
	_dust_ring.initial_velocity_min = 0.15
	_dust_ring.initial_velocity_max = 0.45
	_dust_ring.gravity = Vector3(0, 0.12, 0)
	_dust_ring.damping_min = 0.05
	_dust_ring.damping_max = 0.18
	_dust_ring.scale_amount_min = 2.6
	_dust_ring.scale_amount_max = 4.4
	_dust_ring.scale_amount_curve = grow
	_dust_ring.color_ramp = fade
	var ring_q := QuadMesh.new()
	ring_q.size = Vector2(5.2, 5.2)
	ring_q.material = _dust_ring_mat
	_dust_ring.mesh = ring_q
	_dust_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dust_ring.position = Vector3(0, 0.35, 0)
	_dust_ring.emitting = false
	rv.add_child(_dust_ring)

## 车壳涂装：原厂贴图是橙黄大巴漆，参考图要求「灰白装甲 + 金腰线」。
## 新贴图由 tools/bake_grey_hull.gd 从 glb 内嵌贴图离线重绘生成，这里只做材质替换（不动共享资源）
func _apply_hull_skin() -> void:
	if not ResourceLoader.exists(HULL_SKIN):
		return
	var tex := load(HULL_SKIN) as Texture2D
	if tex == null:
		return
	var mi := rv_model.find_child("Object_16", true, false) as MeshInstance3D
	if mi == null or mi.mesh == null:
		return
	for s in mi.mesh.get_surface_count():
		var base := mi.get_active_material(s) as StandardMaterial3D
		if base == null:
			continue
		var m: StandardMaterial3D = base.duplicate()
		m.albedo_texture = tex
		m.albedo_color = Color(1, 1, 1, 1)
		m.roughness = maxf(m.roughness, 0.84)
		m.metallic = 0.08
		mi.set_surface_override_material(s, m)

func _retile_interior(root: Node3D, node_name: String, tex_base: String, tile: float, rough: float, tint := Color(0.88, 0.86, 0.83)) -> void:
	var mi := root.find_child(node_name, true, false) as MeshInstance3D
	if mi == null:
		return
	var m := StandardMaterial3D.new()
	var diff := load(tex_base + "_diff.jpg") as Texture2D
	if diff == null:
		return
	m.albedo_texture = diff
	m.albedo_color = tint
	var nor := load(tex_base + "_nor_gl.jpg") as Texture2D
	if nor != null:
		m.normal_enabled = true
		m.normal_texture = nor
		m.normal_scale = 0.85
	var r := load(tex_base + "_rough.jpg") as Texture2D
	if r != null:
		m.roughness_texture = r
		m.roughness = rough
	else:
		m.roughness = rough
	# 世界坐标三平面：节点被非等比缩放也不会把贴图拉成条纹
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * tile
	m.uv1_triplanar_sharpness = 6.0
	mi.set_surface_override_material(0, m)
	# 多表面的 GLB 只覆盖 0 号面会让其余面拿到空材质（渲染层会刷 material is null），逐面覆盖
	if mi.mesh != null and mi.mesh.get_surface_count() > 1:
		for s in range(1, mi.mesh.get_surface_count()):
			mi.set_surface_override_material(s, m)

func _add_interior_collision(p_size: Vector3, pos: Vector3) -> void:
	var body := AnimatableBody3D.new()
	# 由房车物理节点带动，而非动画直接驱动；关闭反向同步，避免碰撞停留在初始局部位置
	body.sync_to_physics = false
	body.collision_layer = INTERIOR_COLLISION_LAYER
	body.collision_mask = 0
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	# 碰撞体直接挂在房车下，避免旋转与非均匀缩放的视觉父节点叠加出剪切变换
	box.size = p_size * INTERIOR_SCALE
	col.shape = box
	body.add_child(col)
	body.position = pos * INTERIOR_SCALE
	rv.add_child(body)

## 车底两侧侧开式储物柜：地板与轮底之间囤水和物资，挂在车壳上随俯仰/侧倾一起运动
func _build_underbody_storage() -> void:
	var rack := Node3D.new()
	rack.name = "UnderbodyStorage"
	rack.rotation.y = PI   # 与 RoofRig 相同，子件使用 rv 本地坐标
	rv_model.add_child(rack)
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.22, 0.24, 0.25)
	metal.metallic = 0.45
	metal.roughness = 0.62
	var box := func(size: Vector3, pos: Vector3, material: Material) -> void:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = size
		mi.mesh = bm
		mi.material_override = material
		mi.position = pos
		rack.add_child(mi)
	var water_mat := StandardMaterial3D.new()
	water_mat.albedo_color = Color(0.20, 0.48, 0.62)
	water_mat.roughness = 0.72
	for side in [-1.0, 1.0]:
		# 无外侧门板的柜体让内容物可见；底板、顶板、背板和中层搁架组成真实储物格
		box.call(Vector3(0.56, 0.06, 2.40), Vector3(side * 1.30, -1.31, 0.30), metal)
		box.call(Vector3(0.56, 0.05, 2.40), Vector3(side * 1.30, -0.58, 0.30), metal)
		box.call(Vector3(0.05, 0.73, 2.40), Vector3(side * 1.03, -0.94, 0.30), metal)
		box.call(Vector3(0.52, 0.04, 2.32), Vector3(side * 1.31, -0.94, 0.30), metal)
		for zz in [-0.90, 1.50]:
			box.call(Vector3(0.06, 0.73, 0.06), Vector3(side * 1.56, -0.94, zz), metal)
		# 向下翻开的舱门形成托板，仍高于轮底
		box.call(Vector3(0.62, 0.04, 2.36), Vector3(side * 1.48, -1.42, 0.30), metal)
		for i in 3:
			box.call(Vector3(0.34, 0.30, 0.34), Vector3(side * 1.32, -1.12, -0.55 + float(i) * 0.43), water_mat)
			box.call(Vector3(0.12, 0.05, 0.12), Vector3(side * 1.32, -0.945, -0.55 + float(i) * 0.43), metal)
		for zz in [0.60, 1.15]:
			var crate := FOOD_CRATE_SCENE.instantiate() as Node3D
			crate.scale = Vector3.ONE * 0.30
			crate.position = Vector3(side * 1.32, -0.91, zz)
			rack.add_child(crate)

## 车内岗位制：30 槽大巴编制。前 10 槽为 1 个瞭望 + 9 个固定射手，
## 后 20 槽舱内生活位（双座＋单座右排/中央过道/灶台/货架/贴墙长凳）；疲劳后与坐姿生活位自动换班
func _build_crew() -> void:
	crew_font = SystemFont.new()
	crew_font.font_names = PackedStringArray(["Microsoft YaHei UI", "Microsoft YaHei", "SimHei", "sans-serif"])
	# 每槽：[本地坐标, 朝向y, 岗位, 名牌, 是否舱外(车顶)]；duty: sit=坐姿 idle=站活 roof=车顶卧哨 port=窗射孔
	# 地板顶面 y=-0.4；车顶哨 root 踩车顶(RV_ROOF_Y)、播 prone 趴卧据枪。GLB 正面朝 +Z，朝车头(-Z)的槽转 PI
	var stations := [
		# ---- 10 个战斗编制：1 个瞭望 + 9 个射手 ----
		# 副驾（坐垫中心 z=-2.97；sit 髋部在 root 后方 0.324，故 root 再靠前 0.33）
		[Vector3(0.55, -0.4, -3.38) * INTERIOR_SCALE, PI, "sit", "瞭望", false],
		# 车顶：四哨趴卧各守一侧半平面，尾哨趴卧守正后方弧
		[Vector3(-0.82, RV_RAISED_ROOF_Y, 0.55), -PI * 0.5, "roof", "哨兵", true],
		[Vector3(0.82, RV_RAISED_ROOF_Y, 0.55), PI * 0.5, "roof", "哨兵", true],
		[Vector3(-0.82, 1.48, 1.95), -PI * 0.5, "roof", "哨兵", true],
		[Vector3(0.82, 1.48, 1.95), PI * 0.5, "roof", "哨兵", true],
		[Vector3(0.0, RV_ROOF_Y, 2.55), PI, "roof", "尾哨", true],
		# 四窗射孔：两前窗格 + 右后窗格（左后被上下铺挡住）+ 尾门射孔，站据枪朝窗外/车后
		[RV_PORT_POINTS[0], -PI * 0.5, "port", "射孔", false],
		[RV_PORT_POINTS[1], PI * 0.5, "port", "射孔", false],
		[RV_PORT_POINTS[2], 0.0, "port", "尾射孔", false],
		[RV_PORT_POINTS[3], PI * 0.5, "port", "射孔", false],
		# ---- 20 个舱内生活位：18 个坐姿位 + 做饭/收拾，全部对应实体椅面或床沿 ----
		[Vector3(-0.55, -0.4, -1.50) * INTERIOR_SCALE, PI, "sit", "乘员", false],
		[Vector3(0.55, -0.4, -1.50) * INTERIOR_SCALE, PI, "sit", "乘员", false],
		[Vector3(-0.55, -0.4, -2.05) * INTERIOR_SCALE, PI, "sit", "乘员", false],
		[Vector3(-0.60, -0.4, 0.15) * INTERIOR_SCALE, -PI * 0.5, "idle", "做饭", false],
		[Vector3(0.45, -0.4, 2.60) * INTERIOR_SCALE, PI * 0.5, "idle", "收拾", false],
		# 右侧上铺床沿两个朝舱内的休整位，与左侧上下铺共用垂直空间
		[Vector3(0.72, 0.45, 1.45) * INTERIOR_SCALE, -PI * 0.5, "sit", "休整", false],
		[Vector3(0.72, 0.45, 1.95) * INTERIOR_SCALE, -PI * 0.5, "sit", "休整", false],
		# 左单座三席；中间留出的灶台工作位不再摆椅子
		[Vector3(-0.60, -0.4, -0.95) * INTERIOR_SCALE, PI, "sit", "休整", false],
		[Vector3(-0.60, -0.4, -0.40) * INTERIOR_SCALE, PI, "sit", "休整", false],
		[Vector3(-0.60, -0.4, 0.55) * INTERIOR_SCALE, PI, "sit", "休整", false],
		# 上铺床沿两个朝舱内的休整位；root 抬高到上铺坐姿高度，双脚自然垂下
		[Vector3(-0.72, 0.45, 1.45) * INTERIOR_SCALE, PI * 0.5, "sit", "休整", false],
		[Vector3(-0.72, 0.45, 1.95) * INTERIOR_SCALE, PI * 0.5, "sit", "休整", false],
	]
	# 右双座三排，后排与右后射孔、上下铺之间留出站位
	for row in 3:
		for sx in [0.45, 0.90]:
			stations.append([Vector3(sx, -0.4, -0.95 + float(row) * 0.55) * INTERIOR_SCALE, PI, "sit", "乘员", false])
	# 前舱补两席，保留 30 槽编制且不占用走道与射孔净空
	stations.append([Vector3(0.55, -0.4, -2.05) * INTERIOR_SCALE, PI, "sit", "乘员", false])
	stations.append([Vector3(0.45, -0.4, -2.60) * INTERIOR_SCALE, PI, "sit", "乘员", false])
	for st in stations:
		var fig := Node3D.new()
		var lb := Label3D.new()
		lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lb.font = crew_font
		lb.font_size = 26
		lb.pixel_size = 0.0016
		lb.outline_size = 10
		lb.no_depth_test = false
		lb.modulate = Color(1.0, 0.93, 0.84)
		var seated: bool = st[2] == "sit"
		var prone: bool = st[2] == "roof"
		# 坐姿头顶(rv 本地)约 0.79，名牌 1.30 悬顶 0.5 内不穿挡风；站姿头顶约 1.6，用 1.72；趴卧贴车顶用 0.62
		lb.position = Vector3(0, 1.30 if seated else (0.62 if prone else 1.72), 0)
		fig.add_child(lb)
		fig.position = st[0]
		fig.rotation.y = st[1]
		fig.set_meta("label", lb)
		fig.set_meta("seated", seated)
		fig.set_meta("duty", st[2])
		fig.set_meta("duty_label", st[3])
		fig.set_meta("exterior", st[4])
		fig.set_meta("face", st[1])
		fig.set_meta("home_pos", st[0])
		fig.visible = false
		fig.visibility_changed.connect(_on_crew_visibility_changed.bind(fig))
		rv.add_child(fig)
		crew_figures.append(fig)
	_sync_crew()
	_build_duty_props()

## 岗位道具：灶台蒸汽（锅上方）+ 车顶双哨兵台（护栏/踏板）
func _build_duty_props() -> void:
	# 灶台蒸汽：定位内饰 GLB 里的 pot（网格顶点已烘在世界坐标，用 AABB 中心）
	var pot := interior.find_child("pot", true, false) as MeshInstance3D
	if pot != null:
		var aabb: AABB = pot.get_aabb()
		var steam := GPUParticles3D.new()
		steam.amount = 10
		steam.lifetime = 1.4
		steam.position = aabb.get_center() + Vector3(0, aabb.size.y * 0.5, 0)
		var pm := ParticleProcessMaterial.new()
		pm.direction = Vector3(0, 1, 0)
		pm.spread = 10.0
		pm.initial_velocity_min = 0.2
		pm.initial_velocity_max = 0.35
		pm.gravity = Vector3(0, 0.12, 0)
		pm.scale_min = 0.05
		pm.scale_max = 0.12
		steam.process_material = pm
		var q := QuadMesh.new()
		q.size = Vector2(0.12, 0.12)
		var sm := StandardMaterial3D.new()
		sm.albedo_color = Color(1.0, 1.0, 1.0, 0.3)
		sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		q.material = sm
		steam.draw_pass_1 = q
		interior.add_child(steam)
	_build_roof_props()
	_build_life_props()
	_refresh_pet_corner()   # 读档后 pet_species 已就位，这里一次性摆好宠物角
	_build_roof_coop()      # 车顶鸡笼（固定装饰，不随存档变化）
	_build_roof_works()     # 车顶堡垒：三段工事按 roof 等级逐段长出来
	_build_hull_armor()     # 车尾装甲：按 armor 等级逐段可见
	_build_hull_damage()    # 车身战损：补丁/挂铁皮/冒烟/余火，按车况分档可见

var hull_damage_rig: Node3D
var _hull_dmg_bucket := -1     # 当前战损档位（0 完好 / 1 补丁 / 2 挂铁皮+冒烟 / 3 濒临报废）
var _hull_smoke: GPUParticles3D
var _hull_glow: OmniLight3D
var _hull_glow_base := 0.0
var _hull_warned := false

## 车身战损可视化：车况越低，车身越多"看得见的伤"——焊补钢板 → 尾门补丁 → 冒烟 + 尾部余火
## 坐标用 rv_model 本地系（GLB 系）：−Z 车尾、+Z 车头；实测侧身平面 x ±1.38、尾门平面 z −4.75
func _build_hull_damage() -> void:
	if hull_damage_rig != null:
		return
	if _shot_dur >= 0.0:
		durability = _shot_dur   # 验收：车况真设为该值，HUD/结算与画面一致
	hull_damage_rig = Node3D.new()
	hull_damage_rig.name = "HullDamage"
	rv_model.add_child(hull_damage_rig)
	var patch_mat := _mat(Color(0.24, 0.23, 0.21))
	patch_mat.metallic = 0.35
	patch_mat.roughness = 0.78
	var rust_mat := _mat(Color(0.40, 0.24, 0.12))
	rust_mat.metallic = 0.2
	rust_mat.roughness = 0.85
	var char_mat := _mat(Color(0.09, 0.08, 0.07))
	char_mat.metallic = 0.1
	char_mat.roughness = 0.95
	# 左右都摆一份：rv_model 带 y=PI，模型系 x 与世界左右相反，双份保证朝向镜头那侧一定有
	var stages := [
		[[Vector3(0.03, 0.34, 0.52), Vector3(1.395, 0.58, 0.70), 0],
		 [Vector3(0.03, 0.34, 0.52), Vector3(-1.395, 0.58, 0.70), 0],
		 [Vector3(0.03, 0.28, 0.40), Vector3(1.395, 0.20, -2.60), 0],
		 [Vector3(0.03, 0.28, 0.40), Vector3(-1.395, 0.20, -2.60), 0]],
		[[Vector3(0.03, 0.42, 0.62), Vector3(1.398, 0.46, -1.30), 1],
		 [Vector3(0.03, 0.42, 0.62), Vector3(-1.398, 0.46, -1.30), 1],
		 [Vector3(0.54, 0.30, 0.04), Vector3(-0.56, 0.10, -4.79), 1]],
		[[Vector3(0.86, 0.28, 0.05), Vector3(0.16, 0.80, -4.79), 2],
		 [Vector3(0.60, 0.20, 0.05), Vector3(-0.50, -0.62, -4.78), 2],
		 [Vector3(0.03, 0.34, 0.24), Vector3(1.40, 1.05, 1.50), 2],
		 [Vector3(0.03, 0.34, 0.24), Vector3(-1.40, 1.05, 1.50), 2]],
	]
	var mats := [patch_mat, rust_mat, char_mat]
	for si in stages.size():
		var seg := Node3D.new()
		seg.name = "DamageSeg%d" % si
		seg.visible = false
		for b in stages[si]:
			var plate := MeshInstance3D.new()
			plate.mesh = BoxMesh.new()
			(plate.mesh as BoxMesh).size = b[0]
			plate.material_override = mats[int(b[2])]
			plate.position = b[1]
			seg.add_child(plate)
			# 每块补丁四角铆钉：沿补丁"薄的那一轴"往外顶一点，贴在漆面上
			var sz: Vector3 = b[0]
			var along_x := sz.x < sz.z
			for dx in [-0.35, 0.35]:
				for dy in [-0.32, 0.32]:
					var bolt := MeshInstance3D.new()
					bolt.mesh = SphereMesh.new()
					(bolt.mesh as SphereMesh).radius = 0.018
					(bolt.mesh as SphereMesh).height = 0.036
					bolt.material_override = rust_mat
					var p: Vector3 = b[1]
					if along_x:
						p += Vector3(signf(sz.x) * sz.x * 0.55, dy * sz.y, dx * sz.z)
					else:
						p += Vector3(dx * sz.x, dy * sz.y, -signf(sz.z) * sz.z * 0.55)
					bolt.position = p
					seg.add_child(bolt)
		hull_damage_rig.add_child(seg)
	# 尾部冒烟：车况跌破 45% 才开，越烂越浓
	var smoke := GPUParticles3D.new()
	smoke.name = "HullSmoke"
	smoke.amount = 18
	smoke.lifetime = 2.4
	smoke.position = Vector3(0.52, 2.12, -4.05)
	smoke.emitting = false
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 16.0
	pm.initial_velocity_min = 0.5
	pm.initial_velocity_max = 1.0
	pm.gravity = Vector3(0.30, 0.28, 0)
	pm.scale_min = 0.40
	pm.scale_max = 0.90
	pm.color = Color(0.16, 0.15, 0.14, 0.62)
	smoke.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.45, 0.45)
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(1.0, 1.0, 1.0, 0.40)
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.vertex_color_use_as_albedo = true   # 用粒子色（深灰烟）着色，否则渲成纯白方块
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	q.material = sm
	smoke.draw_pass_1 = q
	hull_damage_rig.add_child(smoke)
	_hull_smoke = smoke
	# 尾部暗红余火：把车尾黄漆染红，隔着 20m 也看得出"这车快不行了"
	var glow := OmniLight3D.new()
	glow.name = "HullGlow"
	glow.light_color = Color(1.0, 0.45, 0.18)
	glow.omni_range = 2.4
	glow.light_energy = 0.0
	glow.position = Vector3(0.52, 0.34, -4.72)
	glow.shadow_enabled = false
	hull_damage_rig.add_child(glow)
	_hull_glow = glow
	_refresh_hull_damage()

## 车况 → 战损档位（0 完好 / 1 ≤70 / 2 ≤45 / 3 ≤25）；每帧只管余火抖动 + 档位变化
func _update_hull_damage() -> void:
	if _hull_glow != null and _hull_glow_base > 0.0:
		var t := Time.get_ticks_msec() * 0.001
		_hull_glow.light_energy = _hull_glow_base * (0.72 + 0.24 * sin(t * 7.3) + 0.10 * sin(t * 17.1))
	if _hull_bucket_now() == _hull_dmg_bucket:
		return
	_refresh_hull_damage()
	if _hull_dmg_bucket >= 2 and not _hull_warned:
		_hull_warned = true
		if hud != null:
			hud.toast("车身开始冒烟 · 找机械师检修")

func _hull_bucket_now() -> int:
	var d := durability
	if _shot_dur >= 0.0:
		d = _shot_dur
	if d <= 25.0:
		return 3
	if d <= 45.0:
		return 2
	if d <= 70.0:
		return 1
	return 0

func _refresh_hull_damage() -> void:
	_hull_dmg_bucket = _hull_bucket_now()
	if hull_damage_rig == null:
		return
	var i := 0
	for seg in hull_damage_rig.get_children():
		if seg is GPUParticles3D or seg is OmniLight3D:
			continue
		(seg as Node3D).visible = i < _hull_dmg_bucket
		i += 1
	if _hull_smoke != null:
		_hull_smoke.emitting = _hull_dmg_bucket >= 2
		_hull_smoke.amount_ratio = 0.6 if _hull_dmg_bucket == 2 else 1.0
	if _hull_glow != null:
		_hull_glow_base = 0.0 if _hull_dmg_bucket < 2 else (0.9 if _hull_dmg_bucket == 2 else 1.8)
		_hull_glow.light_energy = _hull_glow_base

var roof_works_rig: Node3D

## 车顶堡垒：车顶本来就是"露天护栏 + 太阳能棚"，三段工事依次补上来（等级 0 全隐）。
## roof_rig 的 y=PI 抵消了 rv_model 的 y=PI，子件直接用 rv 本地坐标：-Z 车头、+Z 车尾。
func _build_roof_works() -> void:
	if roof_works_rig != null:
		return
	roof_works_rig = Node3D.new()
	roof_works_rig.name = "RoofWorks"
	# 工事各段原本按旧太阳能棚顶 2.86 定位；棚架降高 ROOF_CANOPY_DROP 后整体平移，保持支脚/盖板接触
	roof_works_rig.position.y = -ROOF_CANOPY_DROP
	roof_rig.add_child(roof_works_rig)
	var steel := _mat(Color(0.26, 0.25, 0.23))
	steel.metallic = 0.5
	steel.roughness = 0.55
	var rim := _mat(Color(0.12, 0.12, 0.11))
	rim.metallic = 0.45
	rim.roughness = 0.66
	var sandbag := _mat(Color(0.36, 0.32, 0.23))
	sandbag.roughness = 1.0
	var rust := _mat(Color(0.42, 0.25, 0.13))
	rust.metallic = 0.2
	rust.roughness = 0.8
	var lamp := _mat(Color(0.90, 0.86, 0.72))
	lamp.metallic = 0.1
	lamp.roughness = 0.4
	var mats := [steel, rim, sandbag, rust, lamp]

	# 关键约束（实测）：旧太阳能棚顶面 y≈2.86、横梁 y 2.77；2027-01-01（十八）棚架统一降
	# ROOF_CANOPY_DROP=0.26（板 2.60、梁 2.51），本 rig 整体下移同样距离，底座视觉高度约 2.66。
	# 棚下的车顶面（y=1.51）在追尾视角里被整片太阳能板遮死，工事放那里等于白做；
	# 所以三段工事都搭在**太阳能棚上方的瞭望台**上，肉眼在追尾视角就能看见。
	# 一级：瞭望台底座（钢框平台 + 四只落在横梁/板面上的脚 + 一圈窄挡沿）
	var seg0 := Node3D.new()
	seg0.name = "RoofWork0"
	for box in [
		[Vector3(1.95, 0.06, 1.10), Vector3(0.0, 2.92, 2.96), 0],
		[Vector3(1.95, 0.04, 0.06), Vector3(0.0, 2.95, 2.41), 3],
		[Vector3(1.95, 0.04, 0.06), Vector3(0.0, 2.95, 3.51), 3],
		[Vector3(0.06, 0.04, 1.10), Vector3(-0.96, 2.95, 2.96), 3],
		[Vector3(0.06, 0.04, 1.10), Vector3(0.96, 2.95, 2.96), 3],
	]:
		var mi := MeshInstance3D.new()
		mi.mesh = BoxMesh.new()
		(mi.mesh as BoxMesh).size = box[0]
		mi.material_override = mats[int(box[2])]
		mi.position = box[1]
		seg0.add_child(mi)
	for side in [-1.0, 1.0]:
		for zz in [2.44, 3.48]:
			var leg := MeshInstance3D.new()
			leg.mesh = BoxMesh.new()
			(leg.mesh as BoxMesh).size = Vector3(0.08, 0.14, 0.08)
			leg.material_override = steel
			leg.position = Vector3(side * 0.86, 2.85, zz)
			seg0.add_child(leg)
			var pad := MeshInstance3D.new()
			pad.mesh = CylinderMesh.new()
			(pad.mesh as CylinderMesh).top_radius = 0.09
			(pad.mesh as CylinderMesh).bottom_radius = 0.09
			(pad.mesh as CylinderMesh).height = 0.02
			pad.material_override = rim
			pad.position = Vector3(side * 0.86, 2.87, zz)
			seg0.add_child(pad)
	# 一级还必须"看出是个高台"，否则平台薄薄 6cm 藏在棚沿后面等于没做：
	# 四角立柱 + 一圈扶手（上横杆 y 3.64、中横杆 y 3.30），从追尾视角立刻多出一层栅栏轮廓
	for side in [-1.0, 1.0]:
		for zz in [2.44, 3.50]:
			var post := MeshInstance3D.new()
			post.mesh = BoxMesh.new()
			(post.mesh as BoxMesh).size = Vector3(0.09, 0.70, 0.09)
			post.material_override = steel
			post.position = Vector3(side * 0.94, 3.30, zz)
			seg0.add_child(post)
	for rail in [[Vector3(1.96, 0.075, 0.08), 3.64, 2.44], [Vector3(1.96, 0.075, 0.08), 3.64, 3.50],
			[Vector3(1.96, 0.065, 0.07), 3.30, 2.44], [Vector3(1.96, 0.065, 0.07), 3.30, 3.50]]:
		var bar := MeshInstance3D.new()
		bar.mesh = BoxMesh.new()
		(bar.mesh as BoxMesh).size = rail[0]
		bar.material_override = rim
		bar.position = Vector3(0.0, float(rail[1]), float(rail[2]))
		seg0.add_child(bar)
	for side in [-1.0, 1.0]:
		var srail := MeshInstance3D.new()
		srail.mesh = BoxMesh.new()
		(srail.mesh as BoxMesh).size = Vector3(0.08, 0.075, 1.10)
		srail.material_override = rim
		srail.position = Vector3(side * 0.94, 3.64, 2.97)
		seg0.add_child(srail)
	# 台面铺一层旧木板：光板看不到"地"，铺板后沙袋和人都像站得住，视角一抬就能读出是个甲板
	var deck_a := _mat(Color(0.24, 0.21, 0.17))
	deck_a.roughness = 0.92
	var deck_b := _mat(Color(0.20, 0.18, 0.15))
	deck_b.roughness = 0.94
	var plank_i := 0
	for pz in [2.50, 2.67, 2.84, 3.01, 3.18, 3.35, 3.50]:
		var plank := MeshInstance3D.new()
		plank.mesh = BoxMesh.new()
		(plank.mesh as BoxMesh).size = Vector3(1.90, 0.025, 0.155)
		plank.material_override = deck_a if plank_i % 2 == 0 else deck_b
		plank.position = Vector3(0.0, 2.965, float(pz))
		seg0.add_child(plank)
		plank_i += 1
	roof_works_rig.add_child(seg0)

	# 二级：瞭望台后缘（朝追尾镜头这一侧）的沙袋胸墙，两排错缝 + 顶压窄钢沿
	var seg1 := Node3D.new()
	seg1.name = "RoofWork1"
	var bag_row := [
		[-0.80, 3.005, 3.38, 0.05, 0.10, 0.0], [-0.36, 3.005, 3.39, -0.07, -0.12, 0.0],
		[0.04, 3.005, 3.38, 0.03, 0.08, 0.0], [0.44, 3.005, 3.39, 0.09, -0.10, 0.0],
		[0.84, 3.005, 3.38, -0.04, 0.12, 0.0],
		[-0.58, 3.125, 3.39, -0.06, 0.14, 0.0], [-0.18, 3.125, 3.38, 0.08, -0.09, 0.0],
		[0.22, 3.125, 3.39, -0.05, 0.11, 0.0], [0.60, 3.125, 3.38, 0.06, -0.13, 0.0],
		[-0.32, 3.245, 3.37, 0.04, 0.18, 0.0], [0.10, 3.245, 3.38, -0.05, -0.16, 0.0],
		[0.52, 3.245, 3.37, 0.03, 0.20, 0.0],
		# 两端顺着侧沿折回来两袋，胸墙有"包角"，不是一块杵在中间的木板
		[-0.93, 3.070, 3.24, 0.02, 1.55, 0.0], [-0.93, 3.070, 3.12, -0.03, 1.48, 0.0],
		[0.93, 3.070, 3.24, 0.03, 1.52, 0.0], [0.93, 3.070, 3.12, -0.02, 1.58, 0.0],
	]
	for bg in bag_row:
		var bag := MeshInstance3D.new()
		# 沙袋用胶囊压扁：两端圆的 40cm 麻袋，比方块更像堆起来的沙袋
		var cap := CapsuleMesh.new()
		cap.radius = 0.105
		cap.height = 0.20
		cap.radial_segments = 8
		cap.rings = 2
		bag.mesh = cap
		bag.material_override = sandbag
		bag.position = Vector3(float(bg[0]), float(bg[1]), float(bg[2]))
		bag.rotation = Vector3(0.0, float(bg[4]), PI * 0.5 + float(bg[3]))
		bag.scale = Vector3(1.0, 0.62, 1.0)
		seg1.add_child(bag)
	roof_works_rig.add_child(seg1)

	# 三级：瞭望台前半段的装甲指挥塔（后侧留检修门与把手）+ 探照灯 + 天线
	var seg2 := Node3D.new()
	seg2.name = "RoofWork2"
	for box in [
		[Vector3(0.80, 0.10, 0.58), Vector3(0.0, 3.00, 2.92), 1],
		[Vector3(0.70, 0.62, 0.50), Vector3(0.0, 3.36, 2.92), 0],
		[Vector3(0.78, 0.06, 0.58), Vector3(0.0, 3.68, 2.92), 3],
		[Vector3(0.50, 0.44, 0.03), Vector3(0.0, 3.32, 3.185), 1],
		[Vector3(0.40, 0.03, 0.02), Vector3(0.0, 3.46, 3.205), 4],
		[Vector3(0.05, 0.40, 0.04), Vector3(-0.28, 3.34, 3.19), 3],
		[Vector3(0.05, 0.40, 0.04), Vector3(0.28, 3.34, 3.19), 3],
		[Vector3(0.10, 0.06, 0.05), Vector3(0.13, 3.20, 3.215), 1],
		[Vector3(0.24, 0.06, 0.03), Vector3(0.0, 3.50, 2.655), 4],
		[Vector3(0.46, 0.03, 0.03), Vector3(0.0, 3.34, 2.655), 4],
		[Vector3(0.04, 0.56, 0.04), Vector3(0.26, 3.85, 2.78), 1],
		[Vector3(0.09, 0.09, 0.09), Vector3(0.26, 4.16, 2.78), 3],
	]:
		var mi := MeshInstance3D.new()
		mi.mesh = BoxMesh.new()
		(mi.mesh as BoxMesh).size = box[0]
		mi.material_override = mats[int(box[2])]
		mi.position = box[1]
		seg2.add_child(mi)
	# 探照灯：灯壳 + 发光面 + 一盏朝车头方向的聚光（无阴影，避免车顶夜景多一遍投影）
	var housing := MeshInstance3D.new()
	housing.mesh = BoxMesh.new()
	(housing.mesh as BoxMesh).size = Vector3(0.24, 0.18, 0.22)
	housing.material_override = rim
	housing.position = Vector3(-0.42, 3.56, 2.72)
	seg2.add_child(housing)
	var glow := _mat(Color(0.95, 0.92, 0.80))
	glow.roughness = 0.3
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.93, 0.79)
	glow.emission_energy_multiplier = 1.1
	var face := MeshInstance3D.new()
	face.mesh = BoxMesh.new()
	(face.mesh as BoxMesh).size = Vector3(0.17, 0.11, 0.02)
	face.material_override = glow
	face.position = Vector3(-0.42, 3.56, 2.60)
	seg2.add_child(face)
	var beam := SpotLight3D.new()
	beam.position = Vector3(-0.42, 3.56, 2.60)
	beam.rotation = Vector3(deg_to_rad(-8.0), 0.0, 0.0)
	beam.light_energy = 2.4
	beam.spot_range = 22.0
	beam.spot_angle = 26.0
	beam.shadow_enabled = false
	seg2.add_child(beam)
	roof_works_rig.add_child(seg2)
	_refresh_roof_works()

## 车顶堡垒等级 → 显示前 N 段（升级后立刻生效，读档后也重建一次）
func _refresh_roof_works() -> void:
	if roof_works_rig == null:
		return
	# 验收开关优先于存档：--roof=0..3 直接决定显示几段
	if _shot_roof_lv >= 0:
		facility_levels["roof"] = _shot_roof_lv
	var lv := int(facility_levels.get("roof", 0))
	var i := 0
	for seg in roof_works_rig.get_children():
		(seg as Node3D).visible = i < lv
		i += 1

var armor_rig: Node3D

## 车尾装甲：三段按 armor 等级逐段焊上去（等级 0 全隐），配合 armor_mult() 的减伤
func _build_hull_armor() -> void:
	if armor_rig != null:
		return
	armor_rig = Node3D.new()
	armor_rig.name = "HullArmor"
	rv_model.add_child(armor_rig)
	if OS.get_cmdline_user_args().has("--armordbg"):
		print("ARMVDBG ", _merged_aabb(rv_model))
		_dump_mesh_aabb(rv_model, Transform3D.IDENTITY)
	var plate_mat := _mat(Color(0.26, 0.25, 0.23))
	plate_mat.metallic = 0.55
	plate_mat.roughness = 0.52
	var rim_mat := _mat(Color(0.12, 0.12, 0.11))
	rim_mat.metallic = 0.45
	rim_mat.roughness = 0.66
	var rust_mat := _mat(Color(0.42, 0.25, 0.13))
	rust_mat.metallic = 0.25
	rust_mat.roughness = 0.78
	# 实测：车壳 x 最宽 ±1.62；原厂侧裙 x 1.74~1.90 / y -1.01~-0.71 / z -3.72~3.72；
	# 尾门框平面 z≈-4.78（更负 = 更朝镜头），门板 x ±0.62 / y -0.02~0.96。
	# 所以装甲必须"贴着已有面"长：侧面接在侧裙外沿 1.90，正面压在门面 -4.82，避免浮空。
	var stages := [
		# 一级：尾门下半通长钢板（带深色底边框，边缘不糊）+ 底沿锈色焊道
		{"boxes": [
			[Vector3(1.30, 0.42, 0.03), Vector3(0.0, 0.16, -4.775), 1],
			[Vector3(1.24, 0.36, 0.06), Vector3(0.0, 0.16, -4.79), 0],
			[Vector3(1.24, 0.04, 0.07), Vector3(0.0, 0.35, -4.79), 2]],
		 "bolts": [Vector3(0.52, 0.16, -4.83), Vector3(-0.52, 0.16, -4.83),
				   Vector3(0.0, 0.16, -4.83), Vector3(0.0, 0.30, -4.83)]},
		# 二级：尾门上方通长补强梁（压在门顶窗沿）+ 锈色焊道
		{"boxes": [
			[Vector3(1.30, 0.20, 0.03), Vector3(0.0, 1.02, -4.775), 1],
			[Vector3(1.24, 0.14, 0.06), Vector3(0.0, 1.02, -4.79), 0],
			[Vector3(1.24, 0.04, 0.07), Vector3(0.0, 1.11, -4.79), 2]],
		 "bolts": [Vector3(0.52, 1.02, -4.83), Vector3(0.0, 1.02, -4.83),
				   Vector3(-0.52, 1.02, -4.83)]},
		# 三级：门面两道竖向补强压条（跨过中缝，像焊上去的加强筋）
		{"boxes": [
			[Vector3(0.10, 0.94, 0.05), Vector3(0.16, 0.47, -4.82), 0],
			[Vector3(0.10, 0.94, 0.05), Vector3(-0.16, 0.47, -4.82), 0],
			[Vector3(0.11, 0.05, 0.06), Vector3(0.16, 0.92, -4.82), 2],
			[Vector3(0.11, 0.05, 0.06), Vector3(-0.16, 0.92, -4.82), 2]],
		 "bolts": [Vector3(0.16, 0.10, -4.86), Vector3(-0.16, 0.10, -4.86),
				   Vector3(0.16, 0.84, -4.86), Vector3(-0.16, 0.84, -4.86)]},
	]
	var mats := [plate_mat, rim_mat, rust_mat]
	for si in stages.size():
		var seg := Node3D.new()
		seg.name = "ArmorSeg%d" % si
		for bx in stages[si]["boxes"]:
			var plate := MeshInstance3D.new()
			plate.mesh = BoxMesh.new()
			(plate.mesh as BoxMesh).size = bx[0]
			plate.material_override = mats[int(bx[2])]
			plate.position = bx[1]
			seg.add_child(plate)
		for bp in stages[si]["bolts"]:
			var bolt := MeshInstance3D.new()
			bolt.mesh = SphereMesh.new()
			(bolt.mesh as SphereMesh).radius = 0.026
			(bolt.mesh as SphereMesh).height = 0.052
			bolt.material_override = rim_mat
			bolt.position = bp
			seg.add_child(bolt)
		armor_rig.add_child(seg)
	_refresh_hull_armor()

## 装甲等级 → 显示前 N 段（升级后立刻生效，读档后也重建一次）
func _refresh_hull_armor() -> void:
	if armor_rig == null:
		return
	# 验收开关优先于存档：--armor=0..3 直接决定显示几段
	if _shot_armor >= 0:
		facility_levels["armor"] = _shot_armor
	var lv := int(facility_levels.get("armor", 0))
	var i := 0
	for seg in armor_rig.get_children():
		(seg as Node3D).visible = i < lv
		i += 1
	if OS.get_cmdline_user_args().has("--armordbg"):
		print("ARMREFRESH lv=%d segs=%d vis=%s" % [lv, armor_rig.get_child_count(),
			str((armor_rig.get_child(0) as Node3D).visible)])

## 调试：打印车身各网格的本地 AABB（找车壳真实外沿，避免装甲板埋进模型/浮空）
func _dump_mesh_aabb(node: Node, xform: Transform3D) -> void:
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		var ab: AABB = xform * (node as MeshInstance3D).get_aabb()
		if ab.size.z > 0.4 or ab.size.y > 0.4:
			print("MESHAABB %s z[%.2f,%.2f] x[%.2f,%.2f] y[%.2f,%.2f]" % [
				node.name, ab.position.z, ab.end.z, ab.position.x, ab.end.x, ab.position.y, ab.end.y])
	for c in node.get_children():
		if c is Node3D:
			_dump_mesh_aabb(c, xform * (c as Node3D).transform)

## 车顶哨兵台：护栏延伸为太阳能板低棚，主车顶可半蹲、凸起舱顶保留卧姿净空
func _build_roof_props() -> void:
	var rail_mat := StandardMaterial3D.new()
	rail_mat.albedo_color = Color(0.24, 0.22, 0.2)
	rail_mat.metallic = 0.55
	rail_mat.roughness = 0.55
	var pad_mat := StandardMaterial3D.new()
	pad_mat.albedo_color = Color(0.16, 0.17, 0.16)
	pad_mat.roughness = 0.9
	var solar_mat := StandardMaterial3D.new()
	solar_mat.albedo_color = Color(0.055, 0.115, 0.155)
	solar_mat.metallic = 0.40
	solar_mat.roughness = 0.38
	# 两侧护栏：立柱 + 一道厚横杆（仅后舱生活段，车头驾驶舱留空不挡视线）；挂 roof_rig 随车壳倾斜
	# 实测车顶半宽约 1.19：x=±1.10 落在顶面内；立柱短而粗（0.10 方钢），读成焊接护笼而不是细杆脚手架
	for side in [-1.0, 1.0]:
		for zz in [-1.6, -0.2, 1.2, 2.6]:
			var post := MeshInstance3D.new()
			post.mesh = BoxMesh.new()
			post.mesh.size = Vector3(0.10, 1.04, 0.10)
			post.material_override = rail_mat
			post.position = Vector3(side * 1.10, RV_ROOF_Y + 0.50, zz)
			roof_rig.add_child(post)
		for hy in [0.60]:
			var bar := MeshInstance3D.new()
			bar.mesh = BoxMesh.new()
			bar.mesh.size = Vector3(0.09, 0.09, 4.25)
			bar.material_override = rail_mat
			bar.position = Vector3(side * 1.10, RV_ROOF_Y + hy, 0.5)
			roof_rig.add_child(bar)
		var top_beam := MeshInstance3D.new()
		top_beam.mesh = BoxMesh.new()
		top_beam.mesh.size = Vector3(0.10, 0.08, 5.15)
		top_beam.material_override = rail_mat
		top_beam.position = Vector3(side * 1.10, 2.77 - ROOF_CANOPY_DROP, 0.95)
		roof_rig.add_child(top_beam)
	for zz in [-1.04, -0.02, 1.0, 2.02, 3.04]:
		var cross_beam := MeshInstance3D.new()
		cross_beam.mesh = BoxMesh.new()
		cross_beam.mesh.size = Vector3(2.25, 0.08, 0.09)
		cross_beam.material_override = rail_mat
		cross_beam.position = Vector3(0.0, 2.77 - ROOF_CANOPY_DROP, zz)
		roof_rig.add_child(cross_beam)
	# CC0 现成板面：隐藏落地钢架，只保留太阳能板；原板面倾斜 24°，转平后五板连续覆盖五个卧姿哨位
	for i in 5:
		var panel := SOLAR_PANEL_SCENE.instantiate() as Node3D
		panel.name = "SolarPanel%d" % i
		# z 方向收 12%，五块板之间留出可见缝，从高空俯视才读成"一排板"而不是一整块黑板
		panel.scale = Vector3(1.30, 1.0, 0.88)
		panel.rotation.x = deg_to_rad(-24.0)
		panel.position = Vector3(0.0, 2.86 - ROOF_CANOPY_DROP, -1.04 + i * 1.02)
		# 每块板由两根短支座落在横梁上，支座上下均与板/梁相交，不留视觉悬浮缝
		for side in [-1.0, 1.0]:
			var mount := MeshInstance3D.new()
			mount.mesh = BoxMesh.new()
			mount.mesh.size = Vector3(0.10, 0.14, 0.14)
			mount.material_override = rail_mat
			mount.position = Vector3(side * 0.85, 2.83 - ROOF_CANOPY_DROP, panel.position.z)
			roof_rig.add_child(mount)
		var ground_frame := panel.find_child("solar-panel-on-frame-steel", true, false) as MeshInstance3D
		ground_frame.hide()
		var cells := panel.find_child("solar-panel-on-frame-charcoal", true, false) as MeshInstance3D
		cells.position = Vector3.ZERO
		cells.material_override = solar_mat
		roof_rig.add_child(panel)
	# 棚侧围裙：低角度看过去不再是"细杆撑着一块悬空板"，而是一副装到车上的太阳能罩壳
	var skirt_mat := StandardMaterial3D.new()
	skirt_mat.albedo_color = Color(0.21, 0.22, 0.21)
	skirt_mat.metallic = 0.25
	skirt_mat.roughness = 0.78
	for side in [-1.0, 1.0]:
		var skirt := MeshInstance3D.new()
		skirt.mesh = BoxMesh.new()
		(skirt.mesh as BoxMesh).size = Vector3(0.03, 0.46, 4.92)
		skirt.material_override = skirt_mat
		skirt.position = Vector3(side * 1.12, 2.36, 1.0)
		roof_rig.add_child(skirt)
	for zz in [-1.52, 3.34]:
		var cap := MeshInstance3D.new()
		cap.mesh = BoxMesh.new()
		(cap.mesh as BoxMesh).size = Vector3(2.26, 0.46, 0.03)
		cap.material_override = skirt_mat
		cap.position = Vector3(0.0, 2.36, zz)
		roof_rig.add_child(cap)
	# 尾部登顶舱口：下沉暗面、钢框与向后掀开的盖板组成可见开口，避开最后一块太阳能板
	var hatch := MeshInstance3D.new()
	hatch.mesh = BoxMesh.new()
	hatch.mesh.size = Vector3(0.72, 0.025, 0.76)
	hatch.material_override = pad_mat
	hatch.position = ROOF_ACCESS_POS + Vector3(0.0, 0.015, 0.0)
	roof_rig.add_child(hatch)
	for part in [
		[Vector3(0.06, 0.10, 0.88), Vector3(-0.42, 0.06, 0.0)],
		[Vector3(0.06, 0.10, 0.88), Vector3(0.42, 0.06, 0.0)],
		[Vector3(0.90, 0.10, 0.06), Vector3(0.0, 0.06, -0.44)],
		[Vector3(0.90, 0.10, 0.06), Vector3(0.0, 0.06, 0.44)],
	]:
		var frame := MeshInstance3D.new()
		frame.mesh = BoxMesh.new()
		frame.mesh.size = part[0]
		frame.material_override = rail_mat
		frame.position = ROOF_ACCESS_POS + part[1]
		roof_rig.add_child(frame)
	var lid := MeshInstance3D.new()
	lid.mesh = BoxMesh.new()
	lid.mesh.size = Vector3(0.86, 0.05, 0.82)
	lid.material_override = pad_mat
	# 天窗盖板闭合压在框内，再由两只铰链与把手把它"装"在车顶，避免悬空斜盖
	lid.position = ROOF_ACCESS_POS + Vector3(0.0, 0.045, 0.0)
	roof_rig.add_child(lid)
	for side in [-1.0, 1.0]:
		var hinge := MeshInstance3D.new()
		hinge.mesh = BoxMesh.new()
		(hinge.mesh as BoxMesh).size = Vector3(0.14, 0.06, 0.07)
		hinge.material_override = rail_mat
		hinge.position = ROOF_ACCESS_POS + Vector3(side * 0.28, 0.055, 0.415)
		roof_rig.add_child(hinge)
	var handle := MeshInstance3D.new()
	handle.mesh = BoxMesh.new()
	(handle.mesh as BoxMesh).size = Vector3(0.26, 0.03, 0.05)
	handle.material_override = rail_mat
	handle.position = ROOF_ACCESS_POS + Vector3(0.0, 0.085, -0.30)
	roof_rig.add_child(handle)
	# 哨兵踏板：脚下暗圆垫，标识固定哨位
	for side in [-1.0, 1.0]:
		var pad := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.34
		cm.bottom_radius = 0.34
		cm.height = 0.04
		pad.mesh = cm
		pad.material_override = pad_mat
		pad.position = Vector3(side * 0.82, RV_RAISED_ROOF_Y, 0.55)
		roof_rig.add_child(pad)

	# —— 参考图第 1 格：车头车顶货架（三只箱子）+ 车尾黑旗。全部挂 roof_rig，随车壳一起俯仰侧倾
	var crate_mat := StandardMaterial3D.new()
	crate_mat.albedo_color = Color(0.40, 0.375, 0.33)
	crate_mat.roughness = 0.88
	var crate_dark := StandardMaterial3D.new()
	crate_dark.albedo_color = Color(0.17, 0.175, 0.17)
	crate_dark.roughness = 0.95
	var deck_mat := StandardMaterial3D.new()
	deck_mat.albedo_color = Color(0.46, 0.455, 0.43)
	deck_mat.metallic = 0.45
	deck_mat.roughness = 0.6
	# 货架四根立柱从 y≈1.20 插进车壳（与护栏立柱同法），顶端托一块钢板当甲板
	for side in [-1.0, 1.0]:
		for zz in [-3.58, -4.24]:
			var cpost := MeshInstance3D.new()
			cpost.mesh = BoxMesh.new()
			(cpost.mesh as BoxMesh).size = Vector3(0.10, 1.04, 0.10)
			cpost.material_override = rail_mat
			cpost.position = Vector3(side * 0.78, 1.72, zz)
			roof_rig.add_child(cpost)
	var cargo_deck := MeshInstance3D.new()
	cargo_deck.mesh = BoxMesh.new()
	(cargo_deck.mesh as BoxMesh).size = Vector3(1.70, 0.05, 0.86)
	cargo_deck.material_override = deck_mat
	cargo_deck.position = Vector3(0.0, 2.20, -3.91)
	roof_rig.add_child(cargo_deck)
	# 甲板两侧一道矮栏：把箱子"圈"在架子里，不靠厚度硬撑
	for side in [-1.0, 1.0]:
		var lowrail := MeshInstance3D.new()
		lowrail.mesh = BoxMesh.new()
		(lowrail.mesh as BoxMesh).size = Vector3(0.04, 0.07, 0.86)
		lowrail.material_override = rail_mat
		lowrail.position = Vector3(side * 0.83, 2.26, -3.91)
		roof_rig.add_child(lowrail)
	# 三只箱子都压在甲板面（约 2.225）上，最小的叠在上层
	for spec in [
		[Vector3(0.62, 0.44, 0.52), Vector3(-0.40, 2.45, -3.86), crate_mat],
		[Vector3(0.50, 0.34, 0.44), Vector3(0.42, 2.40, -3.84), crate_dark],
		[Vector3(0.42, 0.26, 0.40), Vector3(0.40, 2.70, -3.86), crate_mat],
	]:
		var crate := MeshInstance3D.new()
		crate.mesh = BoxMesh.new()
		(crate.mesh as BoxMesh).size = spec[0]
		crate.material_override = spec[2]
		crate.position = spec[1]
		roof_rig.add_child(crate)
	# 黑旗立在车尾右后角（追车镜头正对旗面），杆底插进车壳
	var pole := MeshInstance3D.new()
	pole.mesh = CylinderMesh.new()
	(pole.mesh as CylinderMesh).top_radius = 0.028
	(pole.mesh as CylinderMesh).bottom_radius = 0.048
	(pole.mesh as CylinderMesh).height = 1.62
	pole.material_override = rail_mat
	var pole_pos := Vector3(-0.95, 2.09, 3.95)
	pole.position = pole_pos
	roof_rig.add_child(pole)
	var flag_mesh := QuadMesh.new()
	flag_mesh.size = Vector2(1.02, 0.62)
	flag_mesh.subdivide_width = 14
	flag_mesh.subdivide_depth = 5
	var flag := MeshInstance3D.new()
	flag.name = "RoofFlag"
	flag.mesh = flag_mesh
	flag.material_override = _make_flag_material()
	# 旗面朝车左横向铺开、略向后偏 30°：正后方追车镜头看得到旗面，又不像一块广告牌横在车身外
	var flag_yaw := PI + 0.55
	var flag_dir := Vector3(cos(flag_yaw), 0.0, -sin(flag_yaw))
	flag.rotation.y = flag_yaw
	flag.position = pole_pos + flag_dir * 0.51 + Vector3(0.0, 0.37, 0.0)
	roof_rig.add_child(flag)
	if OS.get_cmdline_user_args().has("--flagdbg"):
		print("FLAGDBG pole_local=%s flag_local=%s flag_aabb=%s" % [
			str(pole_pos), str(flag.position), str(flag.get_aabb())])

## 车顶黑旗材质：程序化骷髅旗面 + 顶点位移让它真的在飘（不依赖字体/外部贴图）
func _make_flag_material() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_disabled, ambient_light_disabled;

uniform sampler2D flag_tex : source_color, filter_nearest;
uniform float wave_speed = 2.6;

void vertex() {
	float w = clamp(UV.x, 0.0, 1.0);
	float a = w * w;
	VERTEX.z += sin(UV.x * 7.0 - TIME * wave_speed) * 0.075 * a;
	VERTEX.y += sin(UV.x * 5.0 - TIME * wave_speed * 1.4) * 0.02 * a;
}

void fragment() {
	vec3 c = texture(flag_tex, UV).rgb;
	ALBEDO = c;
	ROUGHNESS = 0.86;
	METALLIC = 0.0;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("flag_tex", _make_flag_texture())
	return mat

## 旗面贴图：纯 Image 画骷髅（颅骨 + 眼窝 + 鼻腔 + 牙缝），不赌引擎字体渲中文
func _make_flag_texture() -> ImageTexture:
	var w := 128
	var h := 80
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var cloth := Color(0.075, 0.078, 0.082)
	var bone := Color(0.80, 0.79, 0.74)
	var hole := Color(0.04, 0.042, 0.045)
	for y in h:
		for x in w:
			img.set_pixel(x, y, cloth)
	var cx := 64.0
	var cy := 28.0
	for y in h:
		for x in w:
			var dx := float(x) - cx
			var dy := float(y) - cy
			var inside: bool = (dx * dx) / 361.0 + (dy * dy) / 289.0 <= 1.0
			if absf(dx) <= 9.0 and float(y) >= cy + 11.0 and float(y) <= cy + 26.0:
				inside = true
			if inside:
				img.set_pixel(x, y, bone)
	for e in [Vector2(56, 27), Vector2(72, 27)]:
		for y in h:
			for x in w:
				var ec := e as Vector2
				var ex: float = float(x) - ec.x
				var ey: float = float(y) - ec.y
				if (ex * ex) / 26.0 + (ey * ey) / 22.0 <= 1.0:
					img.set_pixel(x, y, hole)
	for y in range(32, 42):
		var half := int(lerpf(1.0, 4.0, float(y - 32) / 10.0))
		for x in range(64 - half, 64 + half):
			if x >= 0 and x < w:
				img.set_pixel(x, y, hole)
	for tx in [-6, -3, 0, 3, 6]:
		for y in range(44, 53):
			img.set_pixel(64 + tx, y, hole)
	return ImageTexture.create_from_image(img)

## 床架去蓝：导入 BunkBed1 是整块深蓝贴图材质，直接按 surface 强制覆盖木色/金属色（材质带贴图，颜色判定不可靠）
func _retint_bunk(root: Node3D) -> void:
	var wood := Color(0.42, 0.33, 0.24)
	var metal := Color(0.32, 0.32, 0.33)
	var idx := 0
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var mesh := mi.mesh
		if mesh == null:
			continue
		for si in range(mesh.get_surface_count()):
			var dup := StandardMaterial3D.new()
			var is_metal := idx % 3 == 0
			dup.albedo_color = metal if is_metal else wood
			dup.metallic = 0.2 if is_metal else 0.0
			dup.roughness = 0.5 if is_metal else 0.8
			# 导入网格常带 material_override，surface override 会被压住，这里直接整体覆盖
			mi.material_override = dup
			idx += 1

## 生活道具：床铺/吊柜/地毯/水壶/罐头/盆栽/吊灯罩/照片墙/储物箱（纯装饰，随内饰显隐；坐标为 rv 本地，地板顶 y=-0.4）
func _build_life_props() -> void:
	# 现成家具：按目标尺寸自动缩放，底部贴地、中心对齐 pos，rot_y 绕 Y 旋转
	var furn := func(res_name: String, target_size: Vector3, pos: Vector3, rot_y := 0.0) -> Node3D:
		if not _furn_cache.has(res_name):
			_furn_cache[res_name] = load("res://assets/furniture/%s.glb" % res_name)
		var inst: Node3D = (_furn_cache[res_name] as PackedScene).instantiate()
		interior.add_child(inst)
		var meshes: Array = inst.find_children("*", "MeshInstance3D", true, false)
		var combined: AABB
		var first := true
		for n in meshes:
			var mesh_node := n as MeshInstance3D
			var ab: AABB = mesh_node.get_aabb()
			# 沿父链累积完整变换到 inst 空间（不依赖 global_transform，避免未入树报错）
			var relative := Transform3D.IDENTITY
			var node: Node3D = mesh_node
			while node != inst and node != null:
				relative = node.transform * relative
				node = node.get_parent()
			var ab_inst := relative * ab
			if first:
				combined = ab_inst
				first = false
			else:
				combined = combined.merge(ab_inst)
		var s_y: float = target_size.y / combined.size.y
		var s := Vector3(s_y, s_y, s_y)
		if target_size.x > 0.0:
			s.x = target_size.x / combined.size.x
		if target_size.z > 0.0:
			s.z = target_size.z / combined.size.z
		var offset := Vector3(combined.get_center().x * s.x, combined.position.y * s.y, combined.get_center().z * s.z)
		inst.scale = s
		inst.rotation.y = rot_y
		inst.position = pos - Basis(Vector3.UP, rot_y) * offset
		inst.set_meta("keep", true)
		return inst
	# 程序化做旧纹理：木件/织物用三平面噪声打散纯色，避免死板方块感
	var grain := FastNoiseLite.new()
	grain.noise_type = FastNoiseLite.TYPE_CELLULAR
	grain.frequency = 0.035
	grain.fractal_octaves = 3
	var grain_tex := NoiseTexture2D.new()
	grain_tex.noise = grain
	grain_tex.seamless = true
	grain_tex.width = 256
	grain_tex.height = 256
	# 只做轻微明暗斑驳，不把基色压暗
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.80, 0.80, 0.80))
	ramp.set_color(1, Color(1.0, 1.0, 1.0))
	grain_tex.color_ramp = ramp
	var box := func(size: Vector3, pos: Vector3, color: Color, rough := 0.95, tex_base := "") -> void:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = size
		mi.mesh = bm
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = rough
		# tex_base 非空：走 PBR 贴图（沙发/床垫这类大块软包表面），三平面铺，不吃盒子 UV
		if tex_base != "":
			m.albedo_texture = _load_tex(tex_base + "_diffuse.jpg")
			var nr := _load_tex(tex_base + "_nor_gl.jpg")
			if nr != null:
				m.normal_enabled = true
				m.normal_texture = nr
				m.normal_scale = 0.8
			var rg := _load_tex(tex_base + "_rough.jpg")
			if rg != null:
				m.roughness_texture = rg
			m.uv1_world_triplanar = true
			m.uv1_scale = Vector3.ONE * 0.75
			m.uv1_triplanar_sharpness = 6.0
		elif rough >= 0.85:
			m.albedo_texture = grain_tex
			m.uv1_triplanar = true
			m.uv1_scale = Vector3(2.2, 2.2, 2.2)
		mi.material_override = m
		mi.position = pos
		mi.set_meta("keep", true)
		interior.add_child(mi)
	var cyl := func(top_r: float, bot_r: float, h: float, pos: Vector3, color: Color, rough := 0.9) -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = top_r
		cm.bottom_radius = bot_r
		cm.height = h
		mi.mesh = cm
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = rough
		mi.material_override = m
		mi.position = pos
		interior.add_child(mi)
		return mi
	# 左墙上下铺睡眠隔间：纵置两层铺（头朝车尾），床尾半墙 + 过道侧布帘围出私人角落
	var wood := Color(0.42, 0.33, 0.24)
	# 左墙窄灶台：柜体用现成厨房柜三连拼，保留原台面与台面炊具
	for i in 3:
		furn.call("kitchen_cabinet", Vector3(0.72, 0.845, 0.48), Vector3(-1.06, -0.40, -0.94 + float(i) * 0.74), PI * 0.5)
	box.call(Vector3(0.48, 0.05, 2.20), Vector3(-1.06, 0.47, -0.20), Color(0.65, 0.62, 0.54), 0.65)
	_add_interior_collision(Vector3(0.48, 0.895, 2.20), Vector3(-1.06, 0.0475, -0.20))
	# 左墙上下铺：现成 BunkBed1 替换程序化床体，保留爬梯与布帘
	_retint_bunk(furn.call("bunk_bed", Vector3(0.0, 1.42, 1.62), Vector3(-1.02, -0.40, 1.92), 0.0))
	# 床尾爬梯：双竖杆 + 四级横档（立于半墙前的过道侧）
	box.call(Vector3(0.04, 0.90, 0.04), Vector3(-0.60, 0.23, 0.96), wood.darkened(0.12))
	box.call(Vector3(0.04, 0.90, 0.04), Vector3(-0.76, 0.23, 0.96), wood.darkened(0.12))
	for i in 4:
		box.call(Vector3(0.20, 0.035, 0.035), Vector3(-0.68, -0.10 + float(i) * 0.22, 0.96), wood.darkened(0.12))
	# 床尾半墙隔断（左半封死，右侧留过道）
	box.call(Vector3(1.18, 1.12, 0.06), Vector3(-0.70, 0.16, 1.04), wood.darkened(0.1), 0.9)
	_add_interior_collision(Vector3(0.62, 1.20, 1.66), Vector3(-1.02, 0.20, 1.92))
	_add_interior_collision(Vector3(1.18, 1.12, 0.06), Vector3(-0.70, 0.16, 1.04))
	# 下铺布帘保留私密性；上铺作为床沿休整位，侧面保持敞开，双腿不穿帘
	var rod_col := Color(0.2, 0.2, 0.2)
	var canvas_col := Color(0.31, 0.27, 0.20)
	box.call(Vector3(0.04, 0.04, 1.46), Vector3(-0.70, 0.32, 1.96), rod_col, 0.5)
	box.call(Vector3(0.03, 0.40, 1.46), Vector3(-0.70, 0.10, 1.96), canvas_col, 1.0)
	var fold_col := canvas_col.darkened(0.25)
	for fz in [1.45, 1.80]:
		box.call(Vector3(0.012, 0.40, 0.03), Vector3(-0.683, 0.10, fz), fold_col, 1.0)
	# 左墙吊柜 ×2：现成 upper_cabinet，只覆盖灶台，不伸进上铺和爬梯空间
	for i in 2:
		furn.call("upper_cabinet", Vector3(0.40, 0.48, 0.30), Vector3(-1.08, 0.84, -0.55 + float(i) * 0.75), 0.0)
	# 右排座椅上方开放式行李架：尾部止于射孔站位之前（木色提亮，避免底面在背光下发黑）
	box.call(Vector3(0.42, 0.05, 1.80), Vector3(1.08, 1.37, -0.10), wood, 0.85)
	for rx in [0.86, 1.28]:
		box.call(Vector3(0.04, 0.16, 1.80), Vector3(rx, 1.49, -0.10), wood, 0.8)
	for rz in [-1.00, 0.80]:
		box.call(Vector3(0.42, 0.16, 0.04), Vector3(1.08, 1.49, rz), wood, 0.8)
		box.call(Vector3(0.05, 0.48, 0.05), Vector3(1.25, 1.20, rz), wood, 0.8)
	for i in 3:
		var crate := FOOD_CRATE_SCENE.instantiate() as Node3D
		crate.scale = Vector3.ONE * 0.20
		crate.position = Vector3(1.08, 1.40, -0.62 + float(i) * 0.55)
		interior.add_child(crate)
	# 生活舱地毯：现成 rug_rect
	furn.call("rug_rect", Vector3(1.20, 0.0, 1.60), Vector3(0.05, -0.40, 0.40), 0.0)
	# 灶台本体：现成 stove 模型（带炉盘与旋钮），放在台面上
	furn.call("stove", Vector3(0.40, 0.12, 0.35), Vector3(-1.06, 0.495, -0.20), PI * 0.5)
	# 灶台上的水壶与罐头，全部落在台面高度
	cyl.call(0.07, 0.08, 0.22, Vector3(-1.16, 0.605, 0.80), Color(0.62, 0.64, 0.66), 0.45)
	cyl.call(0.06, 0.07, 0.18, Vector3(-0.96, 0.585, 0.80), Color(0.55, 0.52, 0.45), 0.6)
	for i in 3:
		cyl.call(0.045, 0.045, 0.11, Vector3(-1.18 + float(i) * 0.11, 0.55, 0.05), Color(0.65, 0.55, 0.30), 0.4)
	# 灶台生活痕迹：砧板、带盖汤锅、两只马克杯和挂在柜边的抹布
	box.call(Vector3(0.28, 0.025, 0.36), Vector3(-1.04, 0.51, -0.36), Color(0.56, 0.38, 0.22), 0.9)
	cyl.call(0.12, 0.11, 0.13, Vector3(-1.08, 0.565, -0.82), Color(0.20, 0.24, 0.25), 0.45)
	cyl.call(0.125, 0.125, 0.025, Vector3(-1.08, 0.6425, -0.82), Color(0.34, 0.36, 0.35), 0.4)
	cyl.call(0.025, 0.025, 0.035, Vector3(-1.08, 0.6725, -0.82), Color(0.12, 0.12, 0.11), 0.8)
	for mug_pos in [Vector3(-1.15, 0.55, 0.42), Vector3(-0.96, 0.55, 0.58)]:
		var mug: MeshInstance3D = cyl.call(0.042, 0.04, 0.105, mug_pos, Color(0.68, 0.72, 0.66), 0.55)
		var handle := MeshInstance3D.new()
		var hm := TorusMesh.new()
		hm.inner_radius = 0.022
		hm.outer_radius = 0.034
		handle.mesh = hm
		handle.material_override = mug.material_override
		handle.rotation.z = PI * 0.5
		handle.position = mug_pos + Vector3(0.048, 0.0, 0.0)
		interior.add_child(handle)
	box.call(Vector3(0.025, 0.24, 0.30), Vector3(-0.81, 0.38, 0.27), Color(0.60, 0.64, 0.58), 1.0)
	# 吊柜拉手、柜底照明与床头阅读灯带，光只覆盖局部
	for i in 2:
		var cz := -0.55 + float(i) * 0.75
		box.call(Vector3(0.025, 0.04, 0.20), Vector3(-0.867, 1.30, cz), Color(0.32, 0.31, 0.27), 0.5)
		box.call(Vector3(0.012, 0.09, 0.16), Vector3(-0.873, 1.43, cz), Color(0.72, 0.67, 0.50), 1.0)
	var task_glow := _emis_mat(Color(1.0, 0.80, 0.52), 0.30)
	for lp in [Vector3(-0.86, 1.065, -0.20), Vector3(-0.71, 0.56, 1.82)]:
		var task_strip := MeshInstance3D.new()
		var tm := BoxMesh.new()
		tm.size = Vector3(0.025, 0.02, 0.90)
		task_strip.mesh = tm
		task_strip.material_override = task_glow
		task_strip.position = lp
		interior.add_child(task_strip)
	# 床尾书与折好的换洗衣物，全部压在床垫范围内
	for bp in [Vector3(-1.02, -0.045, 1.25), Vector3(-1.02, 0.845, 1.25)]:
		box.call(Vector3(0.22, 0.035, 0.28), bp, Color(0.40, 0.20, 0.15), 0.95)
		box.call(Vector3(0.20, 0.012, 0.26), bp + Vector3(0, 0.024, 0), Color(0.74, 0.70, 0.57), 1.0)
	box.call(Vector3(0.34, 0.08, 0.28), Vector3(-1.02, 0.86, 2.25), Color(0.46, 0.50, 0.42), 1.0)
	# 床铺隔断背面的家庭照片；右墙路线图避开两处射孔
	for i in 3:
		var px := -1.00 + float(i) * 0.25
		box.call(Vector3(0.18, 0.22, 0.025), Vector3(px, 0.38, 1.082), Color(0.26, 0.20, 0.15), 0.85)
		box.call(Vector3(0.145, 0.17, 0.012), Vector3(px, 0.38, 1.102), [Color(0.54, 0.62, 0.60), Color(0.64, 0.53, 0.40), Color(0.48, 0.57, 0.65)][i], 1.0)
	box.call(Vector3(0.02, 0.36, 0.52), Vector3(1.29, 0.72, -0.15), Color(0.72, 0.69, 0.56), 1.0)
	box.call(Vector3(0.012, 0.025, 0.38), Vector3(1.274, 0.73, -0.15), Color(0.25, 0.43, 0.50), 0.9)
	box.call(Vector3(0.012, 0.18, 0.025), Vector3(1.272, 0.78, -0.02), Color(0.25, 0.43, 0.50), 0.9)
	# 吊柜顶小盆栽（末日生机）
	cyl.call(0.06, 0.075, 0.10, Vector3(-1.08, 1.61, 0.20), Color(0.45, 0.28, 0.18))
	var leaf := MeshInstance3D.new()
	var lm := SphereMesh.new()
	lm.radius = 0.10
	lm.height = 0.20
	leaf.mesh = lm
	var lmat := StandardMaterial3D.new()
	lmat.albedo_color = Color(0.24, 0.45, 0.20)
	lmat.roughness = 1.0
	leaf.material_override = lmat
	leaf.position = Vector3(-1.08, 1.74, 0.20)
	interior.add_child(leaf)
	# 吊灯罩（cab_light 同位，暖光有了看得见的来源）
	var shade: MeshInstance3D = cyl.call(0.05, 0.16, 0.14, Vector3(0, 1.80, 0.4), Color(0.85, 0.70, 0.45), 0.6)
	(shade.material_override as StandardMaterial3D).emission_enabled = true
	(shade.material_override as StandardMaterial3D).emission = Color(1.0, 0.75, 0.45)
	(shade.material_override as StandardMaterial3D).emission_energy_multiplier = 0.32
	cyl.call(0.012, 0.012, 0.14, Vector3(0, 1.92, 0.4), Color(0.2, 0.2, 0.2), 0.6)
	# 暖色串灯：顶棚两侧微垂灯串，夜间和阴天补足"有人住"的暖光
	var bulb_glow := _emis_mat(Color(1.0, 0.76, 0.46), 1.6)
	var wire_col := Color(0.15, 0.14, 0.13)
	var link := func(a: Vector3, b: Vector3) -> void:
		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.005
		cm.bottom_radius = 0.005
		cm.height = a.distance_to(b)
		mi.mesh = cm
		var m := StandardMaterial3D.new()
		m.albedo_color = wire_col
		m.roughness = 0.8
		mi.material_override = m
		mi.position = (a + b) * 0.5
		mi.basis = Basis(Quaternion(Vector3.UP, (b - a).normalized()))
		interior.add_child(mi)
	for side in [-1.0, 1.0]:
		var prev := Vector3(side * 1.10, 1.86, -1.75)
		for i in 7:
			var t := float(i) / 6.0
			var p := Vector3(side * 1.06, 1.78 - sin(t * PI) * 0.09, -1.75 + t * 4.2)
			link.call(prev, p)
			var bulb := MeshInstance3D.new()
			var bm2 := SphereMesh.new()
			bm2.radius = 0.024
			bm2.height = 0.052
			bulb.mesh = bm2
			bulb.material_override = bulb_glow
			bulb.position = p - Vector3(0, 0.026, 0)
			interior.add_child(bulb)
			prev = p
	# 床铺软装：两只铺各放枕头和折好的毛毯，避免床面像军营铁架
	var pillow_cols := [Color(0.78, 0.74, 0.62), Color(0.62, 0.34, 0.28), Color(0.72, 0.55, 0.36)]
	for bunk_x in [-1.02, 1.02]:
		for layer_y in [-0.02, 0.88]:
			for i in 2:
				box.call(Vector3(0.30, 0.11, 0.24), Vector3(bunk_x + (float(i) - 0.5) * 0.34, layer_y, 2.22), pillow_cols[(i + (0 if bunk_x < 0.0 else 1)) % 3], 1.0)
			box.call(Vector3(0.62, 0.07, 0.34), Vector3(bunk_x, layer_y + 0.01, 1.42), pillow_cols[(1 if bunk_x < 0.0 else 2)], 1.0)
	# 铺位上有人：毯子盖身的睡眠轮廓（头朝车尾枕位），避免床铺空置
	var sleeper_skin := Color(0.79, 0.63, 0.51)
	var sleeper_hair := Color(0.20, 0.15, 0.12)
	var blanket_cols := [Color(0.30, 0.21, 0.18), Color(0.21, 0.27, 0.25), Color(0.33, 0.28, 0.20)]
	var sleepers := [
		[Vector3(-1.02, -0.02, 1.82), 0],
		[Vector3(1.02, 0.88, 1.82), 1],
	]
	for sl in sleepers:
		var sp: Vector3 = sl[0]
		var bc: Color = blanket_cols[sl[1]]
		# 毯下身体：纵向长条隆起 + 膝部起伏
		box.call(Vector3(0.50, 0.14, 0.92), sp + Vector3(0, 0.10, -0.16), bc, 1.0)
		box.call(Vector3(0.42, 0.10, 0.26), sp + Vector3(0.02, 0.16, -0.34), bc.lightened(0.05), 1.0)
		# 枕边露出的头 + 头发
		var head := MeshInstance3D.new()
		var sph := SphereMesh.new()
		sph.radius = 0.115
		sph.height = 0.23
		head.mesh = sph
		var hm2 := StandardMaterial3D.new()
		hm2.albedo_color = sleeper_skin
		hm2.roughness = 0.85
		head.material_override = hm2
		head.position = sp + Vector3(0, 0.17, 0.38)
		interior.add_child(head)
		var hair := MeshInstance3D.new()
		var hs := SphereMesh.new()
		hs.radius = 0.12
		hs.height = 0.13
		hair.mesh = hs
		var hm3 := StandardMaterial3D.new()
		hm3.albedo_color = sleeper_hair
		hm3.roughness = 0.95
		hair.material_override = hm3
		hair.position = sp + Vector3(0, 0.21, 0.42)
		interior.add_child(hair)
	# 车窗布帘：后侧窗垂挂暖色织物，压住大片灰白钢墙
	var curtain_col := Color(0.46, 0.29, 0.24)
	for side in [-1.0, 1.0]:
		for cz in [-1.72, 2.18]:
			box.call(Vector3(0.025, 0.42, 0.32), Vector3(side * 1.245, 1.16, cz), curtain_col.darkened(0.08), 1.0)
			for i in 3:
				box.call(Vector3(0.018, 0.42, 0.032), Vector3(side * 1.235, 1.16, cz - 0.11 + float(i) * 0.11), curtain_col.darkened(0.02 * float(i)), 1.0)
			box.call(Vector3(0.035, 0.035, 0.40), Vector3(side * 1.25, 1.39, cz), Color(0.22, 0.18, 0.14), 0.5)
	# 床铺阅读灯：只照亮床头一小块，暖而不晃眼
	for lx in [-1.02, 1.02]:
		var read_lamp := OmniLight3D.new()
		read_lamp.light_color = Color(1.0, 0.72, 0.44)
		read_lamp.light_energy = 0.30
		read_lamp.omni_range = 2.0
		read_lamp.position = Vector3(lx, 1.05, 2.18)
		interior.add_child(read_lamp)
	# 右后角第二组上下铺：替代与射手重叠的沙发，床沿提供两个高位休整席
	_retint_bunk(furn.call("bunk_bed", Vector3(0.0, 1.42, 1.62), Vector3(1.02, -0.40, 1.92), PI))
	_add_interior_collision(Vector3(0.62, 1.20, 1.66), Vector3(1.02, 0.20, 1.92))
	# 车窗下沿车体内饰是整块冷蓝，压低整个车厢色调；换暖米棕护墙板
	for sn in ["sill0", "sill1"]:
		var sill := interior.find_child(sn, true, false) as MeshInstance3D
		if sill != null and sill.mesh != null:
			var dup := StandardMaterial3D.new()
			dup.albedo_color = Color(0.52, 0.45, 0.36)
			dup.roughness = 0.85
			sill.material_override = dup
	# 连排长椅：固定安装、木框 + 暖棕皮革坐垫 + 分块靠背（提亮基色，避免阴影里糊成黑块）
	var bench_wood := Color(0.42, 0.30, 0.21)
	var bench_leg_col := Color(0.22, 0.21, 0.19)
	var bench_skin := Color(0.50, 0.33, 0.22)
	var bench_skin_dk := Color(0.44, 0.29, 0.19)
	# 左墙 3 连（覆盖 z=-0.95、-0.40、0.55 三个休整位）
	var lb_z_lo := -1.15
	var lb_z_hi := 0.75
	var lb_z_c := (lb_z_lo + lb_z_hi) * 0.5
	var lb_len := lb_z_hi - lb_z_lo
	var lb_seat_x := -0.38
	box.call(Vector3(0.46, 0.13, lb_len), Vector3(lb_seat_x, 0.02, lb_z_c), Color(0.80, 0.66, 0.56), 0.68, "res://assets/textures/interior/brown_leather")
	box.call(Vector3(0.06, 0.44, lb_len), Vector3(-0.57, 0.30, lb_z_c), Color(0.56, 0.47, 0.41), 0.68, "res://assets/textures/interior/brown_leather")
	box.call(Vector3(0.05, 0.05, lb_len), Vector3(-0.57, 0.54, lb_z_c), bench_wood, 0.8)
	for i in 3:
		box.call(Vector3(0.07, 0.34, 0.50), Vector3(-0.55, 0.30, lb_z_c - 0.6 + float(i) * 0.6), Color(0.64, 0.54, 0.47).lightened(0.03 * float(i)), 0.72, "res://assets/textures/interior/brown_leather")
	for leg_z in [lb_z_lo + 0.10, lb_z_c, lb_z_hi - 0.10]:
		box.call(Vector3(0.06, 0.42, 0.06), Vector3(lb_seat_x - 0.16, -0.19, leg_z), bench_leg_col, 0.5)
		box.call(Vector3(0.06, 0.42, 0.06), Vector3(lb_seat_x + 0.16, -0.19, leg_z), bench_leg_col, 0.5)
	_add_interior_collision(Vector3(0.52, 0.52, lb_len), Vector3(lb_seat_x, 0.06, lb_z_c))
	# 右墙单排 3 连（原双排占掉半个车厢，改单排把过道还给行走）
	var rb_z_lo := -1.15
	var rb_z_hi := 0.35
	var rb_z_c := (rb_z_lo + rb_z_hi) * 0.5
	var rb_len := rb_z_hi - rb_z_lo
	var rb_seat_x := 0.92
	box.call(Vector3(0.46, 0.13, rb_len), Vector3(rb_seat_x, 0.02, rb_z_c), Color(0.80, 0.66, 0.56), 0.68, "res://assets/textures/interior/brown_leather")
	box.call(Vector3(0.06, 0.44, rb_len), Vector3(1.26, 0.30, rb_z_c), Color(0.56, 0.47, 0.41), 0.68, "res://assets/textures/interior/brown_leather")
	box.call(Vector3(0.05, 0.05, rb_len), Vector3(1.26, 0.54, rb_z_c), bench_wood, 0.8)
	for i in 2:
		box.call(Vector3(0.07, 0.34, 0.56), Vector3(1.23, 0.30, rb_z_c - 0.35 + float(i) * 0.7), Color(0.64, 0.54, 0.47).lightened(0.03 * float(i)), 0.72, "res://assets/textures/interior/brown_leather")
	for leg_z in [rb_z_lo + 0.10, rb_z_c, rb_z_hi - 0.10]:
		box.call(Vector3(0.06, 0.42, 0.06), Vector3(rb_seat_x - 0.16, -0.19, leg_z), bench_leg_col, 0.5)
		box.call(Vector3(0.06, 0.42, 0.06), Vector3(rb_seat_x + 0.16, -0.19, leg_z), bench_leg_col, 0.5)
	_add_interior_collision(Vector3(0.52, 0.52, rb_len), Vector3(rb_seat_x, 0.06, rb_z_c))
	# 长椅坐垫前缘/靠背顶加圆角卷边，灶台前沿倒圆，弱化方块感
	var roll_l: MeshInstance3D = cyl.call(0.06, 0.06, lb_len - 0.04, Vector3(-0.17, 0.075, lb_z_c), bench_skin, 0.7)
	roll_l.rotation.x = PI * 0.5
	var back_l: MeshInstance3D = cyl.call(0.05, 0.05, lb_len - 0.04, Vector3(-0.57, 0.575, lb_z_c), bench_wood, 0.75)
	back_l.rotation.x = PI * 0.5
	var roll_r: MeshInstance3D = cyl.call(0.06, 0.06, rb_len - 0.04, Vector3(0.69, 0.075, rb_z_c), bench_skin, 0.7)
	roll_r.rotation.x = PI * 0.5
	var back_r: MeshInstance3D = cyl.call(0.05, 0.05, rb_len - 0.04, Vector3(1.26, 0.575, rb_z_c), bench_wood, 0.75)
	back_r.rotation.x = PI * 0.5
	var counter_edge: MeshInstance3D = cyl.call(0.03, 0.03, 2.2, Vector3(-0.83, 0.475, -0.20), Color(0.65, 0.62, 0.54), 0.5)
	counter_edge.rotation.x = PI * 0.5
	# 顶部行李架：座椅上方的吊柜，把垂直空间用起来（左右各一条，帆布储物箱暗色分层）
	for side in [-1.0, 1.0]:
		var rack_x: float = side * 1.03
		box.call(Vector3(0.34, 0.04, 2.0), Vector3(rack_x, 1.30, -0.10), bench_wood, 0.85)
		box.call(Vector3(0.04, 0.20, 2.0), Vector3(side * 1.24, 1.40, -0.10), bench_wood, 0.85)
		for i in 3:
			box.call(Vector3(0.26, 0.18, 0.40), Vector3(rack_x, 1.42, -0.75 + float(i) * 0.62), Color(0.34, 0.31, 0.26).lightened(0.04 * float(i)), 0.95)
	# 前舱小座：隐藏导入的深蓝办公椅，改程序化真皮座（面朝车头，靠背在 +Z 侧）
	var front_seats := [
		Vector2(-0.55, -1.50), Vector2(0.55, -1.50), Vector2(-0.55, -2.05),
		Vector2(0.55, -2.05), Vector2(0.45, -2.60),
	]
	for seat in front_seats:
		var chair_pos := Vector3(seat.x, -0.40, seat.y + 0.28 / INTERIOR_SCALE.z)
		var ch: Node3D = furn.call("chair", Vector3(0.0, 0.92, 0.36), chair_pos, PI)
		ch.visible = false
		var fx: float = seat.x
		var fz: float = seat.y + 0.28
		box.call(Vector3(0.46, 0.13, 0.46), Vector3(fx, 0.02, fz), bench_skin, 0.68)
		box.call(Vector3(0.06, 0.44, 0.42), Vector3(fx, 0.30, fz + 0.20), bench_skin_dk, 0.68)
		box.call(Vector3(0.05, 0.05, 0.42), Vector3(fx, 0.54, fz + 0.20), bench_wood, 0.8)
		_add_interior_collision(Vector3(0.43, 0.92, 0.36), Vector3(fx, 0.0, fz))
	# 四处射击孔：深色开孔板 + 枪灰钢框（两侧窗前射孔 ×2、右后窗、尾门）；坐标为内饰本地
	var port_metal := StandardMaterial3D.new()
	port_metal.albedo_color = Color(0.22, 0.21, 0.19)
	port_metal.metallic = 0.25
	port_metal.roughness = 0.55
	var port_dark := StandardMaterial3D.new()
	port_dark.albedo_color = Color(0.04, 0.05, 0.06)
	port_dark.roughness = 0.9
	var mbox := func(size: Vector3, pos: Vector3, m: Material) -> void:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = size
		mi.mesh = bm
		mi.material_override = m
		mi.position = pos
		interior.add_child(mi)
	# side=±1 侧窗射孔（x 为玻璃面），z_c 为射孔中心；开孔 0.60×0.24，中心 y=0.90（站姿据枪胸位）
	for p in [[-1.0, -2.55 / INTERIOR_SCALE.z], [1.0, -2.55 / INTERIOR_SCALE.z], [1.0, 0.85 / INTERIOR_SCALE.z]]:
		var sx: float = p[0]
		var zc: float = p[1]
		mbox.call(Vector3(0.02, 0.24, 0.60), Vector3(sx * 1.30, 0.90, zc), port_dark)
		mbox.call(Vector3(0.06, 0.05, 0.66), Vector3(sx * 1.26, 1.045, zc), port_metal)
		mbox.call(Vector3(0.06, 0.05, 0.66), Vector3(sx * 1.26, 0.755, zc), port_metal)
		mbox.call(Vector3(0.06, 0.34, 0.05), Vector3(sx * 1.26, 0.90, zc - 0.325), port_metal)
		mbox.call(Vector3(0.06, 0.34, 0.05), Vector3(sx * 1.26, 0.90, zc + 0.325), port_metal)
	# 尾门射孔：贴尾墙内面（墙本地 z≈2.77）
	mbox.call(Vector3(0.60, 0.24, 0.02), Vector3(0.0, 0.90, 2.79), port_dark)
	mbox.call(Vector3(0.66, 0.05, 0.06), Vector3(0.0, 1.045, 2.75), port_metal)
	mbox.call(Vector3(0.66, 0.05, 0.06), Vector3(0.0, 0.755, 2.75), port_metal)
	mbox.call(Vector3(0.05, 0.34, 0.06), Vector3(-0.325, 0.90, 2.75), port_metal)
	mbox.call(Vector3(0.05, 0.34, 0.06), Vector3(0.325, 0.90, 2.75), port_metal)
	# 尾舱左侧登顶梯：地板直达车顶舱口，与两侧上下铺和尾射孔错位
	for lx in [-0.64, -0.26]:
		mbox.call(Vector3(0.045, 2.12, 0.055), Vector3(lx, 0.66, 2.48), port_metal)
	for i in 9:
		mbox.call(Vector3(0.42, 0.04, 0.055), Vector3(-0.45, -0.28 + float(i) * 0.24, 2.48), port_metal)
	# 舱内舱口框与车顶框对应；梯子顶端伸出开口，便于抓握转身
	for hx in [-0.80, -0.10]:
		mbox.call(Vector3(0.05, 0.06, 0.58), Vector3(hx, 1.47, 2.48), port_metal)
	for hz in [2.19, 2.77]:
		mbox.call(Vector3(0.75, 0.06, 0.05), Vector3(-0.45, 1.47, hz), port_metal)
	# 右墙卫浴组合隔间：射孔(z=0.85)与后铺(z=1.92)之间空档，向过道敞开用布帘遮
	# 两个隔间并排朝左（过道侧）：马桶间 z=0.90~1.30，淋浴间 z=1.35~1.75，共用 x=0.90~1.25
	var bath_wall := Color(0.48, 0.46, 0.42)
	var bath_floor := Color(0.30, 0.32, 0.34)
	var bath_pipe := Color(0.32, 0.30, 0.28)
	var bath_curtain := Color(0.68, 0.64, 0.56)
	# 隔间外围半墙：右侧贴车壳 x=1.25（整块），前侧 z=0.90 和后侧 z=1.75 各一小段
	box.call(Vector3(0.04, 0.60, 0.85), Vector3(1.25 - 0.02, -0.10, (0.90 + 1.75) * 0.5), bath_wall, 0.6)
	box.call(Vector3(0.35, 0.60, 0.04), Vector3(0.90 + 0.175, -0.10, 0.90 + 0.02), bath_wall, 0.6)
	box.call(Vector3(0.35, 0.60, 0.04), Vector3(0.90 + 0.175, -0.10, 1.75 - 0.02), bath_wall, 0.6)
	# 中间分隔墙：马桶间 / 淋浴间之间，用半墙 + 顶帘
	box.call(Vector3(0.04, 0.60, 0.10), Vector3(1.07, -0.10, (0.90 + 1.30) * 0.5), bath_wall, 0.6)
	# 地板托盘：隔间整个区域的浅色防滑地面
	box.call(Vector3(0.35, 0.02, 0.85), Vector3(1.07, -0.39, (0.90 + 1.75) * 0.5), bath_floor, 0.75)
	# ---- 马桶间 ----
	# 蹲位：两个矮圆台（简易蹲便器造型）
	cyl.call(0.14, 0.14, 0.12, Vector3(1.07, -0.34, 1.02), Color(0.92, 0.90, 0.85), 0.3)
	# 便池开孔（深色）
	var hole_mi := MeshInstance3D.new()
	var hole_m := CylinderMesh.new()
	hole_m.top_radius = 0.09
	hole_m.bottom_radius = 0.08
	hole_m.height = 0.04
	hole_mi.mesh = hole_m
	var h_mat := StandardMaterial3D.new()
	h_mat.albedo_color = Color(0.05, 0.06, 0.08)
	h_mat.roughness = 1.0
	hole_mi.material_override = h_mat
	hole_mi.position = Vector3(1.07, -0.32, 1.02)
	interior.add_child(hole_mi)
	# 洗手台：角落小方台 + 水龙头
	box.call(Vector3(0.22, 0.05, 0.16), Vector3(1.15, -0.04, 1.18), Color(0.70, 0.68, 0.62), 0.4)
	cyl.call(0.015, 0.015, 0.12, Vector3(1.15, 0.02, 1.18), bath_pipe, 0.3)
	# 马桶间布帘（过道侧）
	box.call(Vector3(0.02, 0.70, 0.38), Vector3(0.90 - 0.01, 0.15, (0.90 + 1.30) * 0.5), bath_curtain, 1.0)
	for i in 4:
		box.call(Vector3(0.012, 0.70, 0.03), Vector3(0.90 - 0.006, 0.15, 0.98 + float(i) * 0.09), bath_curtain.darkened(0.02 * i), 1.0)
	# ---- 淋浴间 ----
	# 淋浴喷头：固定在隔间顶部下喷
	cyl.call(0.02, 0.02, 0.14, Vector3(1.18, 0.92, 1.55), bath_pipe, 0.3)
	var head_mi := MeshInstance3D.new()
	var head_m := CylinderMesh.new()
	head_m.top_radius = 0.045
	head_m.bottom_radius = 0.01
	head_m.height = 0.04
	head_mi.mesh = head_m
	var head_mat := StandardMaterial3D.new()
	head_mat.albedo_color = Color(0.28, 0.26, 0.24)
	head_mat.metallic = 0.6
	head_mat.roughness = 0.4
	head_mi.material_override = head_mat
	head_mi.position = Vector3(1.18, 0.85, 1.55)
	interior.add_child(head_mi)
	# 淋浴出水：细水柱粒子（模拟水洒）
	var water := GPUParticles3D.new()
	water.amount = 20
	water.lifetime = 0.8
	water.position = Vector3(1.18, 0.82, 1.55)
	var wpm := ParticleProcessMaterial.new()
	wpm.direction = Vector3(0, -1, 0)
	wpm.spread = 18.0
	wpm.initial_velocity_min = 0.6
	wpm.initial_velocity_max = 0.9
	wpm.gravity = Vector3(0, -0.3, 0)
	wpm.scale_min = 0.015
	wpm.scale_max = 0.03
	water.process_material = wpm
	var wq := QuadMesh.new()
	wq.size = Vector2(0.08, 0.08)
	var wsm := StandardMaterial3D.new()
	wsm.albedo_color = Color(0.70, 0.80, 0.92, 0.55)
	wsm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wsm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	wsm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wq.material = wsm
	water.draw_pass_1 = wq
	interior.add_child(water)
	# 淋浴间布帘（过道侧）
	box.call(Vector3(0.02, 0.70, 0.38), Vector3(0.90 - 0.01, 0.15, (1.35 + 1.75) * 0.5), bath_curtain, 1.0)
	for i in 4:
		box.call(Vector3(0.012, 0.70, 0.03), Vector3(0.90 - 0.006, 0.15, 1.43 + float(i) * 0.09), bath_curtain.darkened(0.02 * i), 1.0)
	# 卫浴隔间碰撞：半墙 + 布帘都算墙，防止穿模；顶部开放（头顶净空够用）
	_add_interior_collision(Vector3(0.06, 0.62, 0.85), Vector3(1.25, -0.09, (0.90 + 1.75) * 0.5))
	_add_interior_collision(Vector3(0.37, 0.62, 0.06), Vector3(1.07, -0.09, 0.90 + 0.02))
	_add_interior_collision(Vector3(0.37, 0.62, 0.06), Vector3(1.07, -0.09, 1.75 - 0.02))
	_add_interior_collision(Vector3(0.06, 0.02, 0.40), Vector3(0.90, 0.17, (0.90 + 1.30) * 0.5))
	_add_interior_collision(Vector3(0.06, 0.02, 0.40), Vector3(0.90, 0.17, (1.35 + 1.75) * 0.5))
	# 驾驶舱细节：仪表台软包/出风口/手套箱、中控台与档把、方向盘皮革轮圈与转向柱
	var dash_soft := Color(0.20, 0.19, 0.18)
	var dash_plastic := Color(0.27, 0.255, 0.24)
	var trim_metal := Color(0.45, 0.43, 0.38)
	var leather := Color(0.34, 0.25, 0.19)
	var leather_dark := Color(0.19, 0.14, 0.11)
	var stitch := Color(0.52, 0.44, 0.34)
	var chrome := Color(0.42, 0.42, 0.44)
	# 导入仪表台改暖灰塑料，压掉清漆反天空的蓝
	for dash_name in ["dash", "dash_top"]:
		var dmi := interior.find_child(dash_name, true, false) as MeshInstance3D
		if dmi != null:
			var dm := StandardMaterial3D.new()
			dm.albedo_color = dash_plastic if dash_name == "dash" else dash_soft
			dm.metallic = 0.0
			dm.roughness = 0.78
			dmi.material_override = dm
	# 台面软包 + 前唇圆角
	box.call(Vector3(2.52, 0.06, 0.62), Vector3(0.0, 0.60, -3.70), dash_soft, 0.55)
	var lip: MeshInstance3D = cyl.call(0.030, 0.030, 2.52, Vector3(0.0, 0.60, -3.39), dash_soft, 0.55)
	lip.rotation.z = PI * 0.5
	# 前脸金属饰条 + 右侧出风口（风口凹槽 + 三道横叶）
	box.call(Vector3(2.30, 0.018, 0.014), Vector3(0.0, 0.30, -3.356), trim_metal, 0.35)
	for vx in [0.38, 0.62, 0.86]:
		box.call(Vector3(0.17, 0.10, 0.02), Vector3(vx, 0.43, -3.355), Color(0.07, 0.07, 0.075), 0.75)
		for vi in 3:
			box.call(Vector3(0.15, 0.008, 0.020), Vector3(vx, 0.402 + float(vi) * 0.024, -3.345), trim_metal, 0.4)
	# 手套箱门板 + 缝线 + 拉手
	box.call(Vector3(0.60, 0.22, 0.02), Vector3(0.62, 0.12, -3.356), dash_plastic, 0.65)
	box.call(Vector3(0.55, 0.012, 0.006), Vector3(0.62, 0.22, -3.344), Color(0.09, 0.09, 0.095), 0.8)
	box.call(Vector3(0.12, 0.026, 0.03), Vector3(0.62, 0.17, -3.342), trim_metal, 0.35)
	# 仪表罩：黑色内衬 + 上沿遮光檐
	box.call(Vector3(0.78, 0.24, 0.05), Vector3(-0.55, 0.70, -3.470), Color(0.08, 0.08, 0.085), 0.7)
	box.call(Vector3(0.82, 0.04, 0.24), Vector3(-0.55, 0.83, -3.52), dash_soft, 0.55)
	# 中控屏背板 + 底座，避免屏幕浮在台面上
	box.call(Vector3(0.34, 0.18, 0.04), Vector3(-0.28, 0.73, -3.470), Color(0.07, 0.07, 0.075), 0.55)
	box.call(Vector3(0.30, 0.06, 0.15), Vector3(-0.28, 0.62, -3.405), dash_plastic, 0.65)
	# 中央扶手箱：箱体 + 软包盖 + 缝线 + 杯架
	box.call(Vector3(0.34, 0.32, 1.30), Vector3(0.0, -0.235, -2.52), Color(0.16, 0.15, 0.14), 0.72)
	box.call(Vector3(0.38, 0.07, 1.34), Vector3(0.0, -0.045, -2.52), leather, 0.52)
	box.call(Vector3(0.02, 0.006, 0.62), Vector3(0.0, -0.006, -2.55), leather_dark, 0.65)
	for sx in [-0.17, 0.17]:
		box.call(Vector3(0.008, 0.004, 1.26), Vector3(sx, -0.006, -2.52), stitch, 0.4)
	for cz in [-2.18, -1.99]:
		var cup := MeshInstance3D.new()
		var cm := TorusMesh.new()
		cm.inner_radius = 0.040
		cm.outer_radius = 0.056
		cup.mesh = cm
		var cup_mat := StandardMaterial3D.new()
		cup_mat.albedo_color = Color(0.09, 0.09, 0.10)
		cup_mat.roughness = 0.5
		cup.material_override = cup_mat
		cup.position = Vector3(0.07, -0.028, cz)
		interior.add_child(cup)
	# 档把：防尘罩 + 倾斜金属杆 + 真皮球头（中控台前段）
	var boot: MeshInstance3D = cyl.call(0.045, 0.080, 0.09, Vector3(0.07, -0.015, -2.45), Color(0.08, 0.08, 0.085), 0.6)
	boot.set_meta("keep", true)
	var lever: MeshInstance3D = cyl.call(0.016, 0.020, 0.28, Vector3(0.07, 0.105, -2.45), trim_metal, 0.32)
	lever.rotation.x = -0.20
	var knob := MeshInstance3D.new()
	var km := SphereMesh.new()
	km.radius = 0.060
	km.height = 0.100
	knob.mesh = km
	var knob_mat := StandardMaterial3D.new()
	knob_mat.albedo_color = leather_dark
	knob_mat.roughness = 0.48
	knob.material_override = knob_mat
	knob.position = Vector3(0.07, 0.255, -2.478)
	interior.add_child(knob)
	# 中控台与仪表台碰撞：防止第一人称走进台面内部看到破面
	_add_interior_collision(Vector3(0.40, 0.50, 1.36), Vector3(0.0, -0.18, -2.52))
	_add_interior_collision(Vector3(2.60, 1.00, 0.76), Vector3(0.0, 0.10, -3.72))
	_add_interior_collision(Vector3(0.62, 1.15, 0.72), Vector3(-0.55, 0.0, -2.80))
	_add_interior_collision(Vector3(0.62, 1.15, 0.72), Vector3(0.55, 0.0, -3.33))
	# 方向盘：隐藏导入细铁圈，套真皮轮圈；金属轮毂/辐条改材质；补转向柱与护罩
	var wheel_pivot: Node3D = interior.find_child("wheel_pivot", true, false)
	if wheel_pivot != null:
		wheel_pivot.scale = Vector3.ONE * 0.78   # 导入轮盘直径偏大，缩到与 drive 手位匹配
		var old_rim := wheel_pivot.find_child("wheel", true, false) as MeshInstance3D
		if old_rim != null:
			old_rim.visible = false
		var rim_mat := StandardMaterial3D.new()
		rim_mat.albedo_color = Color(0.09, 0.08, 0.08)
		rim_mat.roughness = 0.50
		var rim := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.190
		tm.outer_radius = 0.238
		tm.rings = 32
		tm.ring_segments = 14
		rim.mesh = tm
		rim.material_override = rim_mat
		rim.rotation.x = PI * 0.5
		wheel_pivot.add_child(rim)
		var wheel_metal := StandardMaterial3D.new()
		wheel_metal.albedo_color = Color(0.40, 0.40, 0.42)
		wheel_metal.metallic = 0.70
		wheel_metal.roughness = 0.30
		for part_name in ["hub", "spoke0", "spoke1", "spoke2"]:
			var pmi := wheel_pivot.find_child(part_name, true, false) as MeshInstance3D
			if pmi != null:
				pmi.material_override = wheel_metal
		# 转向柱：从仪表台斜向下接到轮毂，轮盘不再悬空
		var col_a := Vector3(-0.55, 0.50, -3.50)
		var col_b := Vector3(-0.55, 0.64, -3.10)
		var col_dir := (col_b - col_a).normalized()
		var col: MeshInstance3D = cyl.call(0.058, 0.068, col_a.distance_to(col_b), (col_a + col_b) * 0.5, Color(0.10, 0.10, 0.11), 0.55)
		col.basis = Basis(Quaternion(Vector3.UP, col_dir))
		box.call(Vector3(0.24, 0.20, 0.22), Vector3(-0.55, 0.50, -3.44), Color(0.12, 0.12, 0.13), 0.65)
		# 左右拨杆
		for st_x in [-0.02, 0.02]:
			var stalk: MeshInstance3D = cyl.call(0.008, 0.011, 0.16, Vector3(-0.55 + st_x, 0.60, -3.06), Color(0.08, 0.08, 0.09), 0.5)
			stalk.rotation.x = PI * 0.5
	# 真皮座椅：隐藏导入座椅，按原 x/z 位置生成座垫 + 后仰靠背 + 头枕 + 侧翼
	# 导入座椅网格名被自动化，按包围盒中心落在驾驶区识别并隐藏，再用程序化真皮座椅替换
	for mi in interior.find_children("*", "MeshInstance3D", true, false):
		var mmi := mi as MeshInstance3D
		var rel2 := Transform3D.IDENTITY
		var pn2: Node3D = mmi
		while pn2 != null and pn2 != interior:
			rel2 = pn2.transform * rel2
			pn2 = pn2.get_parent()
		var wab: AABB = rel2 * mmi.get_aabb()
		var cc := wab.get_center()
		var ss := wab.size
		var keep := mmi.has_meta("keep")
		var anc: Node = mmi.get_parent()
		while not keep and anc != null and anc != interior:
			keep = anc.has_meta("keep")
			anc = anc.get_parent()
		if not keep and ss.x < 1.6 and ss.y < 1.6 and ss.z < 1.6 and cc.y > -0.7 and cc.y < 0.45 and absf(cc.x) > 0.25 and absf(cc.x) < 1.15 and cc.z > -3.7 and cc.z < 1.2:
			mmi.visible = false
	# 主驾/副驾真皮座椅：按站位坐标补靠背、头枕、侧翼（导入座椅本体经上面改色）
	var seat_part := func(root: Node3D, size: Vector3, pos: Vector3, color: Color, rot_x := 0.0, metallic := 0.0) -> void:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = size
		mi.mesh = bm
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = 0.66 if metallic < 0.1 else 0.32
		m.metallic = metallic
		mi.material_override = m
		mi.position = pos
		mi.rotation.x = rot_x
		root.add_child(mi)
	# 主驾 z=-2.85（drive 动画定版位）、副驾 z=-3.38（sit 髋部在 root 后 0.33）
	var seat_roll := func(root: Node3D, radius: float, length: float, pos: Vector3, color: Color) -> void:
		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = radius
		cm.bottom_radius = radius
		cm.height = length
		mi.mesh = cm
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = 0.55
		mi.material_override = m
		mi.position = pos
		mi.rotation.z = PI * 0.5
		root.add_child(mi)
	for spx in [Vector2(-0.55, -2.85), Vector2(0.55, -3.38)]:
		var sr := Node3D.new()
		sr.position = Vector3(spx.x, -0.42, spx.y)
		interior.add_child(sr)
		# 金属滑轨 + 底座
		for rx in [-0.18, 0.18]:
			seat_part.call(sr, Vector3(0.045, 0.03, 0.50), Vector3(rx, -0.125, -0.02), chrome, 0.0, 0.7)
		seat_part.call(sr, Vector3(0.40, 0.16, 0.40), Vector3(0, -0.03, 0.02), Color(0.18, 0.18, 0.19), 0.0, 0.5)
		# 座垫：主体 + 前缘圆枕 + 中间缝线
		seat_part.call(sr, Vector3(0.54, 0.14, 0.54), Vector3(0, 0.09, 0.02), leather)
		seat_roll.call(sr, 0.070, 0.54, Vector3(0, 0.09, 0.275), leather)
		seat_part.call(sr, Vector3(0.012, 0.004, 0.46), Vector3(0, 0.162, 0.02), stitch)
		# 靠背（后仰 12°）：主体 + 腰部横缝 + 腰托
		seat_part.call(sr, Vector3(0.54, 0.62, 0.12), Vector3(0, 0.40, 0.22), leather, -0.21)
		seat_part.call(sr, Vector3(0.42, 0.012, 0.008), Vector3(0, 0.36, 0.285), stitch, -0.21)
		seat_part.call(sr, Vector3(0.42, 0.012, 0.008), Vector3(0, 0.56, 0.243), stitch, -0.21)
		seat_part.call(sr, Vector3(0.34, 0.12, 0.07), Vector3(0, 0.31, 0.305), leather.darkened(0.10), -0.21)
		# 头枕 + 立柱
		seat_part.call(sr, Vector3(0.28, 0.16, 0.11), Vector3(0, 0.74, 0.27), leather, -0.21)
		for sx in [-0.11, 0.11]:
			seat_part.call(sr, Vector3(0.022, 0.10, 0.022), Vector3(sx, 0.65, 0.25), chrome, 0.0, 0.6)
		# 座垫/靠背侧翼
		for sx in [-0.27, 0.27]:
			seat_part.call(sr, Vector3(0.06, 0.16, 0.52), Vector3(sx, 0.11, 0.02), leather.darkened(0.08))
			seat_part.call(sr, Vector3(0.06, 0.58, 0.11), Vector3(sx, 0.40, 0.23), leather.darkened(0.08), -0.21)
		# 靠背后视面：内嵌软包 + 地图袋，避免后排只看到一块黑板
		seat_part.call(sr, Vector3(0.38, 0.38, 0.018), Vector3(0, 0.38, 0.294), leather.darkened(0.18), -0.21)
		seat_part.call(sr, Vector3(0.36, 0.24, 0.015), Vector3(0, 0.28, 0.302), leather.darkened(0.24), -0.21)
		seat_part.call(sr, Vector3(0.32, 0.018, 0.026), Vector3(0, 0.40, 0.304), leather.darkened(0.06), -0.21)
		# 安全带：肩带 + 锁扣
		seat_part.call(sr, Vector3(0.07, 0.60, 0.014), Vector3(0.12, 0.42, 0.292), Color(0.07, 0.07, 0.075), -0.21)
		seat_part.call(sr, Vector3(0.10, 0.055, 0.03), Vector3(0.12, 0.14, 0.30), chrome, 0.0, 0.6)

## 车内宠物角：尾墙中央软垫 + 按 pet_species 摆放的静态猫狗兔（内饰本地坐标，地板顶 y=-0.4）
func _refresh_pet_corner() -> void:
	if not _shot_pets.is_empty():
		# 验收开关：按 --pets= 直接铺宠物，优先级高于存档
		pet_species.clear()
		for sp in _shot_pets:
			pet_species.append(String(sp))
		pets_rescued = pet_species.size()
	var holder := interior.get_node_or_null("PetCorner")
	if holder != null:
		holder.queue_free()
	holder = Node3D.new()
	holder.name = "PetCorner"
	interior.add_child(holder)
	# 尾舱长椅（bed_pad 顶面 y=0.36、z 2.25~2.75）右半边铺一块宠物软垫：
	# 车上养的小家伙就趴在长椅上，人坐在左半边——不加家具、不挡过道
	var pad := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(1.10, 0.06, 0.46)
	pad.mesh = pm
	var pad_mat := StandardMaterial3D.new()
	pad_mat.albedo_color = Color(0.42, 0.24, 0.2)
	pad_mat.roughness = 1.0
	pad.material_override = pad_mat
	pad.position = Vector3(-0.14, 0.39, 2.53)
	holder.add_child(pad)
	# 软垫前挡边 + 左右挡边（贴长椅面，做出一圈"窝"的边界）
	var rim_mat := StandardMaterial3D.new()
	rim_mat.albedo_color = Color(0.30, 0.17, 0.14)
	rim_mat.roughness = 1.0
	for rim_cfg in [[Vector3(1.10, 0.07, 0.045), Vector3(-0.14, 0.415, 2.315)],
			[Vector3(0.045, 0.07, 0.46), Vector3(-0.68, 0.415, 2.53)],
			[Vector3(0.045, 0.07, 0.46), Vector3(0.40, 0.415, 2.53)]]:
		var rim := MeshInstance3D.new()
		var rmm := BoxMesh.new()
		rmm.size = rim_cfg[0]
		rim.mesh = rmm
		rim.material_override = rim_mat
		rim.position = rim_cfg[1]
		holder.add_child(rim)
	# 宠物一字排开趴在软垫上（软垫顶 y=0.42），整体缩到 0.8 倍坐姿高度才不像大玩偶；
	# 面朝过道（车头为 -Z，故 yaw=PI 时朝向车尾）
	var pet_xs := [-0.62, -0.24, 0.14]
	for i in mini(pet_species.size(), pet_xs.size()):
		var sp := String(pet_species[i])
		var pet_node := PET_PROP_SCRIPT.build(holder, sp, Vector3(pet_xs[i], 0.42, 2.56), PI)
		pet_node.scale = Vector3.ONE * 0.8
	# 食盆摆在同一块长椅上、宠物脚前：狗=镀锌铁灰、猫=陶土、兔=浅木
	for i in mini(pet_species.size(), pet_xs.size()):
		var sp := String(pet_species[i])
		var bowl := MeshInstance3D.new()
		var bm := CylinderMesh.new()
		bm.top_radius = 0.085
		bm.bottom_radius = 0.062
		bm.height = 0.045
		bm.radial_segments = 14
		bowl.mesh = bm
		var bmat := StandardMaterial3D.new()
		bmat.albedo_color = Color(0.32, 0.33, 0.35) if sp == "dog" else (Color(0.55, 0.33, 0.2) if sp == "cat" else Color(0.62, 0.5, 0.32))
		bmat.metallic = 0.35 if sp == "dog" else 0.05
		bmat.roughness = 0.55 if sp == "dog" else 0.9
		bowl.material_override = bmat
		bowl.position = Vector3(pet_xs[i] + 0.02, 0.442, 2.35)
		holder.add_child(bowl)
		# 盆里真有东西：狗盆倒清水（一片浅蓝水面），猫兔盆堆干粮（浅褐小面）
		var fill := MeshInstance3D.new()
		var fmesh := CylinderMesh.new()
		fmesh.top_radius = 0.072
		fmesh.bottom_radius = 0.072
		fmesh.height = 0.012
		fmesh.radial_segments = 14
		fill.mesh = fmesh
		var fmat := StandardMaterial3D.new()
		if sp == "dog":
			fmat.albedo_color = Color(0.42, 0.56, 0.60)
			fmat.roughness = 0.12
			fmat.metallic = 0.15
		else:
			fmat.albedo_color = Color(0.52, 0.40, 0.26)
			fmat.roughness = 1.0
		fill.material_override = fmat
		fill.position = Vector3(pet_xs[i] + 0.02, 0.457, 2.35)
		holder.add_child(fill)
	# 有狗才挂项圈与牵引绳：尾墙挂钩上的皮质项圈，一眼能看出"这车养着狗"
	if pet_kind_count("dog") > 0:
		for k in mini(pet_kind_count("dog"), 2):
			var collar := MeshInstance3D.new()
			var cm := TorusMesh.new()
			cm.inner_radius = 0.038
			cm.outer_radius = 0.058
			collar.mesh = cm
			var cmat := StandardMaterial3D.new()
			cmat.albedo_color = Color(0.34, 0.16, 0.1)
			cmat.roughness = 0.7
			collar.material_override = cmat
			collar.rotation = Vector3(PI * 0.5, 0.0, 0.0)
			collar.position = Vector3(0.62 + k * 0.20, 1.06, 2.755)
			holder.add_child(collar)
			# 牵引绳：项圈下垂一段皮带，读成"出门会牵它"
			var leash := MeshInstance3D.new()
			var lm := BoxMesh.new()
			lm.size = Vector3(0.026, 0.26, 0.012)
			leash.mesh = lm
			leash.material_override = cmat
			leash.position = Vector3(0.62 + k * 0.20 + 0.05, 0.92, 2.762)
			leash.rotation = Vector3(0.0, 0.0, -0.16)
			holder.add_child(leash)

## 车顶鸡笼：铁丝栅栏笼 + 三只小鸡摆件（roof_rig 本地坐标 = rv 本地坐标）
func _build_roof_coop() -> void:
	var coop := Node3D.new()
	coop.name = "RoofCoop"
	roof_rig.add_child(coop)
	var wire := StandardMaterial3D.new()
	wire.albedo_color = Color(0.32, 0.3, 0.27)
	wire.metallic = 0.5
	wire.roughness = 0.6
	var tray_col := StandardMaterial3D.new()
	tray_col.albedo_color = Color(0.28, 0.24, 0.18)
	tray_col.roughness = 0.95
	var cw := 1.05   # 笼宽（x）
	var cd := 0.95   # 笼深（z）
	var ch := 0.78   # 笼高
	var cx := 0.42
	var cy := RV_ROOF_Y + 0.06
	var cz := -2.55
	# 底盘托盘
	var tray := MeshInstance3D.new()
	var tm := BoxMesh.new()
	tm.size = Vector3(cw + 0.08, 0.05, cd + 0.08)
	tray.mesh = tm
	tray.material_override = tray_col
	tray.position = Vector3(cx, cy, cz)
	coop.add_child(tray)
	# 四角立柱
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var post := MeshInstance3D.new()
			post.mesh = BoxMesh.new()
			post.mesh.size = Vector3(0.05, ch, 0.05)
			post.material_override = wire
			post.position = Vector3(cx + sx * cw * 0.5, cy + ch * 0.5, cz + sz * cd * 0.5)
			coop.add_child(post)
	# 四周横杆：上中下三道
	for hy in [0.18, 0.46, ch - 0.05]:
		for sz in [-1.0, 1.0]:
			var bar := MeshInstance3D.new()
			bar.mesh = BoxMesh.new()
			bar.mesh.size = Vector3(cw, 0.04, 0.04)
			bar.material_override = wire
			bar.position = Vector3(cx, cy + hy, cz + sz * cd * 0.5)
			coop.add_child(bar)
		for sx in [-1.0, 1.0]:
			var bar2 := MeshInstance3D.new()
			bar2.mesh = BoxMesh.new()
			bar2.mesh.size = Vector3(0.04, 0.04, cd)
			bar2.material_override = wire
			bar2.position = Vector3(cx + sx * cw * 0.5, cy + hy, cz)
			coop.add_child(bar2)
	# 竖栅（前后两面各 4 根、左右两面各 3 根），稀疏到能看清笼内小鸡
	for i in 4:
		var gx := cx - cw * 0.5 + cw * (float(i) + 0.5) / 4.0
		for sz in [-1.0, 1.0]:
			var rod := MeshInstance3D.new()
			rod.mesh = BoxMesh.new()
			rod.mesh.size = Vector3(0.025, ch - 0.12, 0.025)
			rod.material_override = wire
			rod.position = Vector3(gx, cy + ch * 0.5, cz + sz * cd * 0.5)
			coop.add_child(rod)
	for i in 3:
		var gz := cz - cd * 0.5 + cd * (float(i) + 0.5) / 3.0
		for sx in [-1.0, 1.0]:
			var rod2 := MeshInstance3D.new()
			rod2.mesh = BoxMesh.new()
			rod2.mesh.size = Vector3(0.025, ch - 0.12, 0.025)
			rod2.material_override = wire
			rod2.position = Vector3(cx + sx * cw * 0.5, cy + ch * 0.5, gz)
			coop.add_child(rod2)
	# 顶盖网格框
	var lid := MeshInstance3D.new()
	lid.mesh = BoxMesh.new()
	lid.mesh.size = Vector3(cw + 0.06, 0.05, cd + 0.06)
	lid.material_override = wire
	lid.position = Vector3(cx, cy + ch, cz)
	coop.add_child(lid)
	# 三只小鸡站在托盘上
	var chick_pts := [
		Vector3(cx - 0.28, cy + 0.025, cz - 0.22),
		Vector3(cx + 0.22, cy + 0.025, cz - 0.18),
		Vector3(cx - 0.02, cy + 0.025, cz + 0.24),
	]
	for cp in chick_pts:
		PET_PROP_SCRIPT.build(coop, "chick", cp, randf() * TAU)

## 队员加入/刷新时：按 id 实例化对应 VRM 基底并更新名牌；岗位弹匣留在槽位，换班不补弹
func _sync_crew() -> void:
	_stop_crew_wander()   # 重建 Char 前漫游者先回岗，避免新模型落在过道点
	for i in crew_figures.size():
		var f: Node3D = crew_figures[i]
		var lb: Label3D = f.get_meta("label")
		var m: Dictionary = crew_members[i] if i < crew_members.size() else {}
		var member_id := String(m.get("id", ""))
		lb.text = "%s · %s" % [m.get("name", ""), f.get_meta("duty_label")] if not m.is_empty() else ""
		var old: Node = f.get_node_or_null("Char")
		# 招募/换班只重建受影响的槽位，避免满编时同帧实例化整队高精角色
		if old != null and String(old.get_meta("crew_id", "")) == member_id:
			continue
		# 旧节点先 remove_child 再 queue_free：同帧 queue_free 不立即出树，
		# 新 Char 重名被改名，下次 get_node_or_null("Char") 找不到旧节点 → 叠加重影
		if old:
			f.remove_child(old)
			old.queue_free()
			f.remove_meta("muzzle")
			f.remove_meta("gun_node")
			f.remove_meta("anim_player")
		if not m.is_empty():
			var duty := String(f.get_meta("duty"))
			var anim_name := "idle"
			match duty:
				"sit": anim_name = "sit"
				"roof": anim_name = "prone"
				"port": anim_name = "aim"
			var made := CharUtil.instantiate(member_id, anim_name, m.get("expression", {}))
			var char: Node3D = made["node"]
			char.name = "Char"
			char.set_meta("crew_id", member_id)
			f.add_child(char)
			f.set_meta("anim_player", made["anim"])
			# 固定射手位持枪：枪口节点供 _update_auto_gunners 取世界坐标
			if duty == "roof" or duty == "port":
				_equip_fig_gun(f, duty == "roof")
			elif i >= ARMED_STATIONS and bool(f.get_meta("life_combat", false)):
				_equip_fig_gun(f)
				var lively := char.get_node_or_null("CharLively") as CharLively
				if lively != null:
					lively.play_combat(&"aim")
			_on_crew_visibility_changed(f)
	if crew_driving and not crew_members.is_empty():
		# 招募/换班重建人物后，代驾队友仍留在主驾
		var f: Node3D = crew_figures[0]
		f.position = Vector3(-0.55, -0.42, -2.85) * INTERIOR_SCALE
		f.rotation.y = PI
		var driver_anim := f.find_child("AnimationPlayer", true, false) as AnimationPlayer
		driver_anim.play("drive", 0.15)
		(f.get_meta("label") as Label3D).text = "%s · 代驾" % crew_members[0].get("name", "")

func _on_crew_visibility_changed(f: Node3D) -> void:
	var char: Node = f.get_node_or_null("Char")
	if char == null:
		return
	var active := f.is_visible_in_tree()
	var duty := String(f.get_meta("duty", ""))
	var anim := char.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if anim != null:
		# 坐姿生活位由主场景低频推进；射手与主角保持逐帧动画；驾驶位即使不可见也保持 drive 姿势
		anim.active = (active or duty == "drive") and duty != "sit"
	var lively := char.get_node_or_null("CharLively") as CharLively
	if lively != null:
		lively.set_process(active)

## 生活位的轻微坐姿动作无需 60Hz 骨骼求值；隐藏时完全停止，射击逻辑不受影响
func _update_sit_crew_animations(delta: float) -> void:
	for f in crew_figures:
		if String(f.get_meta("duty", "")) != "sit":
			continue
		if not f.has_meta("anim_player"):
			continue
		var anim := f.get_meta("anim_player") as AnimationPlayer
		if anim == null:
			continue
		if not f.is_visible_in_tree():
			f.set_meta("sit_anim_accum", 0.0)
			continue
		var accum := float(f.get_meta("sit_anim_accum", 0.0)) + delta
		if accum < 1.0 / 15.0:
			f.set_meta("sit_anim_accum", accum)
			continue
		anim.advance(accum)
		f.set_meta("sit_anim_accum", 0.0)

## 给槽位模型挂步枪 + muzzle；只在首次领枪时装满弹匣，之后重建/收枪均保留余弹
func _equip_fig_gun(f: Node3D, prone := false) -> void:
	var gun := CharUtil.build_gun()
	var char: Node3D = f.get_node("Char")
	if prone:
		gun.position = PLAYER_SCRIPT.GUN_POS_PRONE
		char.add_child(gun)
	else:
		var skel := char.find_child("Skeleton3D", true, false) as Skeleton3D
		var bone := skel.find_bone("J_Bip_R_Hand")
		var attach := BoneAttachment3D.new()
		attach.bone_name = "J_Bip_R_Hand"
		skel.add_child(attach)
		attach.add_child(gun)
		# 握把对齐右手骨，并抵消骨骼姿态旋转，保持 aim 下原有枪管朝向
		gun.basis = skel.get_bone_global_pose(bone).basis.inverse()
	var mz := Node3D.new()
	mz.position = Vector3(0, 0.0, 0.62)  # AKM 枪口（build_gun 变换后枪管末端）
	gun.add_child(mz)
	f.set_meta("muzzle", mz)
	f.set_meta("gun_node", gun)
	if not f.has_meta("npc_ammo"):
		f.set_meta("npc_ammo", int(_npc_gun_cfg.get("mag_size", 30)))

## 战斗启停：生活位（index≥ARMED_STATIONS）的坐姿队员起身、全员领枪/收枪，遇袭时满舱开火
func _set_life_combat(on: bool) -> void:
	for i in range(ARMED_STATIONS, crew_figures.size()):
		if i >= crew_members.size():
			continue
		var f: Node3D = crew_figures[i]
		if bool(f.get_meta("life_combat", false)) == on:
			continue
		f.set_meta("life_combat", on)
		var char: Node3D = f.get_node_or_null("Char")
		if char == null:
			continue
		var lively := char.get_node_or_null("CharLively") as CharLively
		if on:
			if not f.has_meta("muzzle"):
				_equip_fig_gun(f)
			if lively != null:
				lively.play_combat(&"aim")
		else:
			if f.has_meta("muzzle"):
				var gn: Node = f.get_meta("gun_node")
				gn.get_parent().remove_child(gn)
				gn.queue_free()
				f.remove_meta("muzzle")
				f.remove_meta("gun_node")
			var back := "sit" if String(f.get_meta("duty")) == "sit" else "idle"
			var ap := char.find_child("AnimationPlayer", true, false) as AnimationPlayer
			if ap != null and ap.has_animation(back):
				ap.play(back, 0.2)
			if lively != null:
				lively.end_combat()

## 主角驾驶位：hero 坐主驾播 drive 动画（坐姿+双手握方向盘已烘焙，仅车内视角可见）
func _build_driver() -> void:
	var fig := Node3D.new()
	# 现成 drive 动作的定版位置：坐姿落在坐垫上，双手对准方向盘下部轮缘
	fig.position = Vector3(-0.55, -0.42, -2.85) * INTERIOR_SCALE
	fig.rotation.y = PI  # 朝车头
	var lb := Label3D.new()
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lb.font = crew_font
	lb.font_size = 26
	lb.pixel_size = 0.0016
	lb.outline_size = 10
	lb.no_depth_test = false
	lb.modulate = Color(1.0, 0.93, 0.84)
	lb.position = Vector3(0, 1.35, 0)
	lb.text = "我 · 驾驶中"
	fig.add_child(lb)
	var char: Node3D = CharUtil.instantiate("hero", "drive")["node"]
	char.name = "Char"
	fig.add_child(char)
	fig.set_meta("duty", "drive")   # 驾驶姿态必须保持动画激活，否则停在静息站姿
	fig.visible = false
	fig.visibility_changed.connect(_on_crew_visibility_changed.bind(fig))
	rv.add_child(fig)
	driver_figure = fig
	_on_crew_visibility_changed(fig)

# ---------- 队友互动 ----------
## 队友之间隔一阵子搭一句话：车厢视角弹 3D 气泡、听者转头；驾驶/追尾视角用 toast 带名字播报
func _update_banter(delta: float) -> void:
	if banter_busy or story_active or game_over or combat_active:
		return
	if crew_members.size() < 2:
		return
	banter_t -= delta
	if banter_t <= 0.0:
		_start_banter()

func _start_banter() -> void:
	banter_t = randf_range(18.0, 30.0)
	var n := mini(crew_members.size(), crew_figures.size())
	if n < 2:
		return
	var a := randi() % n
	var b := (a + 1 + randi() % (n - 1)) % n
	var lines: Array = crew_members[a].get("banter", [])
	if lines.is_empty():
		return
	var line := String(lines[randi() % lines.size()])
	var speaker_name := String(crew_members[a].get("name", "队友"))
	var fa: Node3D = crew_figures[a]
	var fb: Node3D = crew_figures[b]
	# 非车厢视角：驾驶中看不到 3D 气泡，走屏幕 toast 让每个队员（含泛型幸存者）都有台词存在感
	if view_mode != 2:
		hud.toast("%s：%s" % [speaker_name, line])
		var la0 := fa.find_child("CharLively", true, false) as CharLively
		if la0 != null:
			la0.talk(3.0)
		return
	var bubble: Label3D = null
	if fa.has_meta("bubble"):
		bubble = fa.get_meta("bubble") as Label3D
	if bubble == null:
		bubble = Label3D.new()
		bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		bubble.font = crew_font
		bubble.font_size = 22
		bubble.pixel_size = 0.0016
		bubble.outline_size = 9
		bubble.modulate = Color(1.0, 0.96, 0.9)
		bubble.position = Vector3(0, 1.28, 0.24)
		bubble.visible = false
		fa.add_child(bubble)
		fa.set_meta("bubble", bubble)
	bubble.text = line
	bubble.visible = true
	banter_busy = true
	# 说话者嘴动 + 表情，听者转向说话者，说完转回原位
	var la := fa.find_child("CharLively", true, false) as CharLively
	if la != null:
		la.talk(4.5)
	var back := fb.rotation.y
	var dir := fa.position - fb.position
	fb.rotation.y = atan2(dir.x, dir.z)
	var tw := create_tween()
	tw.tween_interval(4.5)
	# 哨兵闲聊期间暂停朝向接管与开火（_update_auto_gunners 读此 meta）
	fb.set_meta("banter_until", Time.get_ticks_msec() / 1000.0 + 4.5)
	tw.tween_callback(func() -> void:
		bubble.visible = false
		fb.rotation.y = back
		banter_busy = false
	)

## 舱内生活位队员自行走动：非战斗时隔段时间起身走到过道另一处，站几秒再走回岗位（漫游中不参与开火）
var _wander_points := [
	Vector3(-0.20, -0.4, -0.30) * INTERIOR_SCALE,
	Vector3(-0.20, -0.4, 0.35) * INTERIOR_SCALE,
	Vector3(-0.20, -0.4, 0.95) * INTERIOR_SCALE,
]

## 岗位微动作：非战斗时随机让生活位队员用现成动画张望/伸懒腰/低声交谈，避免全员静止
func _update_idle_motions(delta: float) -> void:
	if combat_active or game_over or story_active:
		return
	_idle_motion_t -= delta
	if _idle_motion_t > 0.0:
		return
	_idle_motion_t = randf_range(6.0, 12.0)
	var pool: Array = []
	for i in range(ARMED_STATIONS, mini(crew_members.size(), crew_figures.size())):
		var member: Node3D = crew_figures[i]
		if bool(member.get_meta("wandering", false)) or member.get_meta("banter_until", 0.0) > Time.get_ticks_msec() / 1000.0:
			continue
		pool.append(member)
	if pool.is_empty():
		return
	var f: Node3D = pool[randi() % pool.size()]
	var ap := f.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap == null:
		return
	var sitting := String(f.get_meta("duty")) == "sit"
	var base := "sit" if sitting else "idle"
	var anim_name := "sit_talk"
	if not sitting:
		anim_name = ["idle_look", "idle_stretch"][randi() % 2]
	if not ap.has_animation(anim_name):
		return
	var anim := ap.get_animation(anim_name)
	anim.loop_mode = Animation.LOOP_NONE
	ap.play(anim_name, 0.25)
	get_tree().create_timer(anim.length).timeout.connect(func() -> void:
		if is_instance_valid(f) and is_instance_valid(ap) and not bool(f.get_meta("wandering", false)) and ap.has_animation(base):
			ap.play(base, 0.25)
	, CONNECT_ONE_SHOT)

func _update_crew_wander(delta: float) -> void:
	if combat_active or game_over or story_active or crew_members.size() <= ARMED_STATIONS:
		return
	_wander_t -= delta
	if _wander_t > 0.0:
		return
	_wander_t = randf_range(6.0, 11.0)
	var now := Time.get_ticks_msec() / 1000.0
	var candidates: Array = []
	for i in range(ARMED_STATIONS, mini(crew_members.size(), crew_figures.size())):
		var member: Node3D = crew_figures[i]
		var seat_home: Vector3 = member.get_meta("home_pos")
		# 只有灶台前站位有直接通向过道的净空；坐姿、上铺和尾舱岗位保持原位，避免离座时穿过家具
		if String(member.get_meta("duty")) != "idle" or seat_home.z > 1.0:
			continue
		if bool(member.get_meta("wandering", false)) or member.get_meta("banter_until", 0.0) > now:
			continue
		candidates.append(member)
	if candidates.is_empty():
		return
	var f: Node3D = candidates[randi() % candidates.size()]
	var home: Vector3 = f.get_meta("home_pos")
	var target: Vector3 = _wander_points[randi() % _wander_points.size()]
	var ap := f.find_child("AnimationPlayer", true, false) as AnimationPlayer
	f.set_meta("wandering", true)
	(f.get_meta("label") as Label3D).text = crew_members[crew_figures.find(f)].get("name", "") + " · 走动"
	_wander_step(f, home, target, ap)

## 战斗/接管等打断：杀掉所有漫游 tween，队员瞬回岗位与岗位动作
func _stop_crew_wander() -> void:
	for tw in get_tree().get_processed_tweens():
		if tw is Tween and tw.is_running() and tw.has_meta("wander"):
			tw.kill()
	for i in range(ARMED_STATIONS, mini(crew_members.size(), crew_figures.size())):
		var f: Node3D = crew_figures[i]
		if not bool(f.get_meta("wandering", false)):
			continue
		f.set_meta("wandering", false)
		f.position = f.get_meta("home_pos")
		f.rotation.y = float(f.get_meta("face", 0.0))
		var ap := f.find_child("AnimationPlayer", true, false) as AnimationPlayer
		var back := "sit" if String(f.get_meta("duty")) == "sit" else "idle"
		if ap != null and ap.has_animation(back):
			ap.play(back, 0.1)
		if i < crew_members.size():
			(f.get_meta("label") as Label3D).text = "%s · %s" % [crew_members[i].get("name", ""), f.get_meta("duty_label")]

## 漫游：岗位先横移到过道，再沿过道行走；停留后按原路返回，不斜穿座椅、柜台或床铺
func _wander_step(f: Node3D, home: Vector3, wp: Vector3, ap: AnimationPlayer) -> void:
	var aisle := Vector3(wp.x, home.y, home.z)
	f.rotation.y = atan2(aisle.x - f.position.x, aisle.z - f.position.z)
	if ap != null and ap.has_animation("walk"):
		ap.play("walk", 0.2)
	var tw := create_tween()
	tw.set_meta("wander", true)
	tw.tween_property(f, "position", aisle, f.position.distance_to(aisle) / 0.9)
	tw.tween_callback(func() -> void:
		f.rotation.y = atan2(wp.x - f.position.x, wp.z - f.position.z)
	)
	tw.tween_property(f, "position", wp, aisle.distance_to(wp) / 0.9)
	tw.tween_callback(func() -> void:
		if ap != null and ap.has_animation("idle"):
			ap.play("idle", 0.2)
	)
	tw.tween_interval(randf_range(2.5, 5.0))
	tw.tween_callback(func() -> void:
		f.rotation.y = atan2(aisle.x - f.position.x, aisle.z - f.position.z)
		if ap != null and ap.has_animation("walk"):
			ap.play("walk", 0.2)
	)
	tw.tween_property(f, "position", aisle, wp.distance_to(aisle) / 0.9)
	tw.tween_callback(func() -> void:
		f.rotation.y = atan2(home.x - f.position.x, home.z - f.position.z)
	)
	tw.tween_property(f, "position", home, aisle.distance_to(home) / 0.9)
	tw.tween_callback(func() -> void:
		f.rotation.y = float(f.get_meta("face", 0.0))
		if ap != null and ap.has_animation("idle"):
			ap.play("idle", 0.2)
		var fi: int = crew_figures.find(f)
		if fi >= 0 and fi < crew_members.size():
			(f.get_meta("label") as Label3D).text = "%s · %s" % [crew_members[fi].get("name", ""), f.get_meta("duty_label")]
		f.set_meta("wandering", false)
	)

## 自动射手：固定战斗位（车顶 gun / 窗射孔 port）与遇袭领枪的生活位各自索敌开火。
## 车顶侧哨守一侧半平面、尾哨守后扇、射孔守侧窗锥、生活位全向 14m；弹匣打空停火换弹；闲聊/漫游暂停
func _update_auto_gunners(delta: float) -> void:
	if game_over or story_active:
		return
	if _npc_gun_cfg.is_empty():
		var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://data/guns.json"))
		if parsed is Dictionary:
			_npc_gun_cfg = parsed.get("npc_gunner", {})
	var mag_size := int(_npc_gun_cfg.get("mag_size", 30))
	var reload_time := float(_npc_gun_cfg.get("reload_time", 2.4))
	var now := Time.get_ticks_msec() / 1000.0
	for f in crew_figures:
		var fi: int = crew_figures.find(f)
		if fi >= crew_members.size() or not f.has_node("Char") or not f.has_meta("muzzle"):
			continue
		var duty := String(f.get_meta("duty", ""))
		var life_gun: bool = fi >= ARMED_STATIONS and bool(f.get_meta("life_combat", false))
		if duty != "roof" and duty != "port" and not life_gun:
			continue
		if f.get_meta("banter_until", 0.0) > now or bool(f.get_meta("wandering", false)):
			continue
		if _keyart_hold:
			# --shotkeyart 摆场期：车顶射手每帧压到满射速，静帧里必定带枪口焰
			f.set_meta("fire_cd", 0.0)
		var cd: float = f.get_meta("fire_cd", 0.0) - delta
		# 换弹中：播 reload 动作停火，到点从共享备弹补弹匣
		var reload_until: float = f.get_meta("reload_until", 0.0)
		if reload_until > 0.0:
			if reload_until > now:
				f.set_meta("fire_cd", cd)
				continue
			f.set_meta("reload_until", 0.0)
			var take := mini(mag_size, int(ammo_reserve))
			ammo_reserve -= float(take)
			f.set_meta("npc_ammo", take)
			if take <= 0:
				# 库存也空：停火等补给，备弹恢复后由 cd 重试换弹
				f.set_meta("no_ammo", true)
				_gunner_anim(f, "aim")
				(f.get_meta("label") as Label3D).text = "%s · 无弹药" % String(crew_members[fi].get("name", ""))
				f.set_meta("fire_cd", 1.0)
				continue
			f.set_meta("no_ammo", false)
			_gunner_anim(f, "aim")
			(f.get_meta("label") as Label3D).text = "%s · %s" % [String(crew_members[fi].get("name", "")), f.get_meta("duty_label")]
			hud.update_stats(self)
		var best: Node3D = _gunner_target(f, duty, life_gun)
		if best == null:
			f.rotation.y = lerp_angle(f.rotation.y, float(f.get_meta("face", 0.0)), delta * 4.0)
			f.set_meta("fire_cd", cd)
			continue
		var to: Vector3 = rv.to_local(best.global_position) - f.position
		f.rotation.y = lerp_angle(f.rotation.y, atan2(to.x, to.z), delta * 8.0)
		if cd <= 0.0:
			cd = 1.3
			var ammo_left: int = f.get_meta("npc_ammo", mag_size)
			if ammo_left <= 0:
				f.set_meta("fire_cd", cd)
				if ammo_reserve <= 0.0:
					# 备弹打光：停火等补给，每秒重试
					if not bool(f.get_meta("no_ammo", false)):
						f.set_meta("no_ammo", true)
						_gunner_anim(f, "aim")
						(f.get_meta("label") as Label3D).text = "%s · 无弹药" % String(crew_members[fi].get("name", ""))
					cd = 1.0
					f.set_meta("fire_cd", cd)
					continue
				# 有备弹：开始换弹（reload 动作与换弹时长对齐，期间停火）
				if bool(f.get_meta("no_ammo", false)):
					f.set_meta("no_ammo", false)
				f.set_meta("reload_until", now + reload_time)
				_gunner_anim(f, "reload")
				sfx.play3d("reload", f.global_position, 1.0, 0.05)
				(f.get_meta("label") as Label3D).text = "%s · 换弹中" % String(crew_members[fi].get("name", ""))
				continue
			f.set_meta("npc_ammo", ammo_left - 1)
			_gunner_anim(f, "shoot")
			var from: Vector3 = (f.get_meta("muzzle") as Node3D).global_position
			var dir := (best.global_position + Vector3(0, 1.1, 0) - from).normalized()
			spawn_bullet(from, dir, 600.0, [rv.get_rid()])
			spawn_muzzle_flash(from)
			sfx.play3d("gunshot", f.global_position, 0.9, 0.08)
		f.set_meta("fire_cd", cd)

## 射手动作播放：shoot 一次性动作（结束由 CharLively 自动回据枪姿态）；reload 直接切换；
## 窗射孔站姿回 aim，车顶趴哨回 prone（CharLively 持枪手已随卧姿握住枪挂点）
func _gunner_anim(f: Node3D, anim: String) -> void:
	var char: Node = f.get_node_or_null("Char")
	if char == null:
		return
	var play := anim
	if anim == "aim" and String(f.get_meta("duty", "")) == "roof":
		play = "prone"
	var lively := char.get_node_or_null("CharLively") as CharLively
	if lively != null:
		lively.play_combat(StringName(play))

## 射手槽按射界选最近活尸：车顶侧哨=本侧半平面22m，尾哨=后扇22m，侧窗射孔=侧窗锥18m，尾门射孔=后扇18m，生活位=全向14m
func _gunner_target(f: Node3D, duty: String, life_gun: bool) -> Node3D:
	var range_m := 22.0
	if duty == "port":
		range_m = 18.0
	elif life_gun:
		range_m = 14.0
	var side: float = signf(f.position.x)
	var best: Node3D = null
	var best_d := range_m
	for z in zombies:
		if not is_instance_valid(z) or z.dead:
			continue
		var rel: Vector3 = rv.to_local(z.global_position) - f.position
		if duty == "roof":
			if side != 0.0:
				if signf(rel.x) != side:
					continue
			elif not (rel.z > 0.0 and absf(rel.x) < rel.z * 1.5):
				continue   # 尾哨：只打正后方约 112° 扇区
		elif duty == "port":
			if side == 0.0:
				# 尾门射孔：只打正后方约 112° 扇区
				if not (rel.z > 0.0 and absf(rel.x) < rel.z * 1.5):
					continue
			elif signf(rel.x) != side or absf(rel.z) > absf(rel.x) * 1.6:
				# 侧窗射孔：本侧且落在以窗法线为轴的约 116° 锥内（避免枪口扫向车内/前后墙）
				continue
		var d: float = f.global_position.distance_to(z.global_position)
		if d < best_d:
			best_d = d
			best = z
	return best

## --gunnertest：无头实弹验证 NPC 射手弹匣/换弹。两侧射界内持续补怪，跟踪打空→换弹→复火，全过或超时自动退出
func _gunner_test_tick(delta: float) -> void:
	_gt_t += delta
	if not _gt_parked:
		_gt_parked = true
		parked = true
		rv.parked = true
		rv.speed_kmh = 0.0
		set_facilities_ui(false)
		print("GUNNERTEST begin, gunners duty check...")
	# 每秒补怪：保持每侧半平面内至少 2 只活目标（远处刷新，走进射界才挨打）
	_gt_supply -= delta
	if _gt_supply <= 0.0:
		_gt_supply = 1.0
		for side in [-1.0, 1.0]:
			var alive := 0
			for z in zombies:
				if not is_instance_valid(z) or z.dead:
					continue
				var lp: Vector3 = rv.to_local(z.global_position)
				if signf(lp.x) == side and absf(lp.z - 0.55) < 4.0 and absf(lp.x) > 3.0:
					alive += 1
			if alive < 2:
				for i in 2:
					var body := _make_zombie_body()
					body.position = rv.to_global(Vector3(side * randf_range(10.0, 14.0), 0.0, randf_range(-1.5, 2.6)))
					body.position.y = GROUND_Y + 0.5
					add_child(body)
					body.setup(self)
					zombies.append(body)
	# 跟踪每名射手：射弹数/换弹次数/换弹后复火数/备弹打光停火
	var gunner_count := 0
	var all_pass := true
	var dry_count := 0
	for f in crew_figures:
		# 只统计有人在岗的射手（空槽位 duty 仍为 roof，但无 Char 模型，永不开火）
		if f.get_meta("duty", "") != "roof" or not f.has_node("Char") or not f.has_meta("muzzle"):
			continue
		gunner_count += 1
		if not _gt_state.has(f):
			_gt_state[f] = {"prev_ammo": -1, "fired": 0, "reloaded": 0, "refired": 0, "was_reloading": false, "passed": false, "dry": false}
		var st: Dictionary = _gt_state[f]
		var ammo_now: int = f.get_meta("npc_ammo", -1)
		var reloading_now: bool = f.get_meta("reload_until", 0.0) > 0.0
		if ammo_now >= 0 and st.prev_ammo >= 0 and ammo_now < st.prev_ammo:
			st.fired += st.prev_ammo - ammo_now
			if st.reloaded > 0:
				st.refired += st.prev_ammo - ammo_now
		if reloading_now and not st.was_reloading:
			st.reloaded += 1
		st.was_reloading = reloading_now
		st.prev_ammo = ammo_now
		# 第二阶段：第二匣打空且共享备弹耗尽 → 进入无弹药停火
		if st.reloaded >= 1 and st.refired >= 30 and ammo_now == 0 and ammo_reserve <= 0.0 and bool(f.get_meta("no_ammo", false)):
			st.dry = true
		if st.dry:
			dry_count += 1
		if st.reloaded >= 1 and st.refired >= 3:
			st.passed = true
		if not st.passed:
			all_pass = false
	# 每 30 游戏秒打一次诊断：射手站位/模型/闲聊/冷却与本侧目标数
	if _gt_t - _gt_log >= 30.0:
		_gt_log = _gt_t
		for f in _gt_state:
			var side := signf(f.position.x)
			var near := 0
			for z in zombies:
				if not is_instance_valid(z) or z.dead:
					continue
				var rel: Vector3 = rv.to_local(z.global_position) - f.position
				if signf(rel.x) != side:
					continue
				near += 1
			print("GT diag t=", int(_gt_t), " ", f.name, " pos=", f.position, " Char=", f.has_node("Char"),
				" banter=", f.get_meta("banter_until", 0.0) > Time.get_ticks_msec() / 1000.0,
				" cd=", f.get_meta("fire_cd", 0.0), " side_zombies=", near)
	if gunner_count == 0:
		if _gt_t > 5.0:
			print("GUNNERTEST FAIL: no gunners on duty")
			get_tree().quit(1)
		return
	if all_pass and dry_count >= gunner_count:
		for f in _gt_state:
			var state: Dictionary = _gt_state[f]
			print("GUNNERTEST gunner ", f.name, ": fired=", state.fired, " reloaded=", state.reloaded, " refired=", state.refired, " dry=", state.dry)
		print("GUNNERTEST PASS t=", snappedf(_gt_t, 0.1), "s (reserve exhausted, all gunners cease fire)")
		get_tree().quit(0)
	elif _gt_t > 180.0:
		for f in _gt_state:
			var state: Dictionary = _gt_state[f]
			print("GUNNERTEST gunner ", f.name, ": fired=", state.fired, " reloaded=", state.reloaded, " refired=", state.refired, " ammo=", state.prev_ammo)
		print("GUNNERTEST FAIL: timeout")
		get_tree().quit(1)

func _build_camera() -> void:
	cam = Camera3D.new()
	cam.fov = 55.0
	cam.near = 0.1
	cam.far = 900.0
	# 轻景深：远山与城市天际线柔化，近景公路保持锐利；远处不糊成一片
	_cam_attrs = CameraAttributesPractical.new()
	_cam_attrs.dof_blur_far_enabled = true
	_cam_attrs.dof_blur_far_distance = 140.0
	_cam_attrs.dof_blur_far_transition = 220.0
	_cam_attrs.dof_blur_amount = 0.055
	_cam_attrs.dof_blur_near_enabled = false
	cam.attributes = _cam_attrs
	cam_pos = Vector3(0, 4.4, 14.5)
	cam.position = cam_pos
	add_child(cam)
	cam.make_current()
	_build_post_fx()

## 全屏后处理：胶片颗粒 + 镜头脏污 + 轻晕影，叠在 3D 之上、HUD 之下
func _build_post_fx() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 0
	add_child(layer)
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float grain = 0.035;
uniform float dirt = 0.55;
uniform float vignette = 0.14;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
	           mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 col = texture(screen_tex, uv).rgb;
	// 胶片颗粒：逐帧随机 + 低频斑驳，亮部少暗部多，避免整体发灰
	float n = vnoise(uv * vec2(1920.0, 1080.0) + TIME * 91.7);
	float n2 = vnoise(uv * 260.0 - TIME * 3.1);
	float lum = dot(col, vec3(0.299, 0.587, 0.114));
	float g = (n - 0.5) * grain * mix(1.25, 0.55, lum) + (n2 - 0.5) * grain * 0.55;
	col += g;
	// 镜头脏污：几处边缘柔光斑与细划痕，只在画面外围可见，中心保持干净
	float smudge = 0.0;
	vec2 c1 = vec2(0.16, 0.78);
	vec2 c2 = vec2(0.86, 0.22);
	vec2 c3 = vec2(0.78, 0.86);
	smudge += smoothstep(0.32, 0.0, length((uv - c1) * vec2(1.0, 1.5)));
	smudge += smoothstep(0.26, 0.0, length((uv - c2) * vec2(1.4, 1.0)));
	smudge += smoothstep(0.22, 0.0, length((uv - c3) * vec2(1.1, 1.3)));
	smudge *= smoothstep(0.0, 0.22, length(uv - 0.5));
	col += vec3(0.055, 0.05, 0.042) * smudge * dirt;
	// 轻晕影：压住四角，视线聚焦画面中部
	float vig = smoothstep(0.85, 0.32, length(uv - 0.5));
	col *= mix(1.0 - vignette, 1.0, vig);
	// 色彩分级：暗部压青、亮部偏暖、轻微去饱和与 S 曲线，把写实贴图与卡通色块拉到同一色阶
	float lum2 = dot(col, vec3(0.299, 0.587, 0.114));
	col += vec3(0.006, 0.016, 0.030) * (1.0 - smoothstep(0.0, 0.55, lum2));
	col += vec3(0.026, 0.012, -0.004) * smoothstep(0.45, 1.0, lum2);
	col = mix(vec3(lum2), col, 0.94);
	col = mix(col, col * col * (3.0 - 2.0 * col), 0.22);
	COLOR = vec4(col, 1.0);
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	rect.material = mat
	layer.add_child(rect)

# ---------- 天气 ----------
func _build_weather() -> void:
	rain = CPUParticles3D.new()
	rain.amount = 700
	rain.lifetime = 1.3
	rain.preprocess = 0.4
	rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents = Vector3(34, 4, 46)
	rain.direction = Vector3(0.18, -1, 0)
	rain.spread = 5.0
	rain.gravity = Vector3(0, -26, 0)
	rain.initial_velocity_min = 24.0
	rain.initial_velocity_max = 32.0
	var q := QuadMesh.new()
	q.size = Vector2(0.03, 0.5)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.62, 0.68, 0.75, 0.55)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	q.material = m
	rain.mesh = q
	rain.emitting = false
	rain.visible = false
	add_child(rain)

	snow = CPUParticles3D.new()
	snow.amount = 1500
	snow.lifetime = 5.0
	snow.preprocess = 2.0
	snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	snow.emission_box_extents = Vector3(34, 4, 46)
	snow.direction = Vector3(0.12, -1, 0)
	snow.spread = 18.0
	snow.gravity = Vector3(0, -0.8, 0)
	snow.initial_velocity_min = 2.2
	snow.initial_velocity_max = 3.6
	snow.scale_amount_min = 0.65
	snow.scale_amount_max = 1.4
	var flake := QuadMesh.new()
	flake.size = Vector2(0.12, 0.12)
	var snow_mat := StandardMaterial3D.new()
	snow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	snow_mat.albedo_color = Color(0.95, 0.98, 1.0, 0.9)
	snow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	snow_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	flake.material = snow_mat
	snow.mesh = flake
	snow.emitting = false
	snow.visible = false
	add_child(snow)

	# 晴天空气光点：随 RV 漂浮的暖色微尘，低重力缓慢升降，明媚光线下的原神式空气感
	motes = CPUParticles3D.new()
	motes.amount = 80
	motes.lifetime = 8.0
	motes.preprocess = 3.0
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	motes.emission_box_extents = Vector3(28, 4, 38)
	motes.direction = Vector3(0.3, 0.1, 0)
	motes.spread = 180.0
	motes.gravity = Vector3(0.15, 0.1, 0)
	motes.initial_velocity_min = 0.12
	motes.initial_velocity_max = 0.4
	motes.scale_amount_min = 0.5
	motes.scale_amount_max = 1.2
	var dot := QuadMesh.new()
	dot.size = Vector2(0.18, 0.18)
	# 程序化径向柔光贴图：中心亮、平滑衰减到全透，远看是圆光点而非方块
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for py in 32:
		for px in 32:
			var d: float = Vector2(px - 15.5, py - 15.5).length() / 15.5
			var a: float = clampf(1.0 - smoothstep(0.0, 1.0, d), 0.0, 1.0)
			img.set_pixel(px, py, Color(1, 1, 1, a * a))
	var mote_mat := StandardMaterial3D.new()
	mote_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mote_mat.albedo_color = Color(1.0, 0.94, 0.7, 0.8)
	mote_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mote_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mote_mat.albedo_texture = ImageTexture.create_from_image(img)
	dot.material = mote_mat
	motes.mesh = dot
	motes.emitting = true
	add_child(motes)

	# 雨滴落地溅射：相机周围一小片地面水花，仅雨天发射
	splash = CPUParticles3D.new()
	splash.amount = 48
	splash.lifetime = 0.32
	splash.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	splash.emission_box_extents = Vector3(9, 0.05, 9)
	splash.direction = Vector3(0, 1, 0)
	splash.spread = 55.0
	splash.gravity = Vector3(0, -9.0, 0)
	splash.initial_velocity_min = 0.6
	splash.initial_velocity_max = 1.6
	splash.scale_amount_min = 0.4
	splash.scale_amount_max = 0.9
	var spq := QuadMesh.new()
	spq.size = Vector2(0.1, 0.1)
	var simg := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	for py in 16:
		for px in 16:
			var sd: float = Vector2(px - 7.5, py - 7.5).length() / 7.5
			simg.set_pixel(px, py, Color(1, 1, 1, clampf(1.0 - smoothstep(0.0, 1.0, sd), 0.0, 1.0)))
	var spm := StandardMaterial3D.new()
	spm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	spm.albedo_color = Color(0.78, 0.86, 0.92, 0.45)
	spm.albedo_texture = ImageTexture.create_from_image(simg)
	spm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	spq.material = spm
	splash.mesh = spq
	splash.emitting = false
	splash.visible = false
	add_child(splash)

	_build_dust()

func _apply_weather() -> void:
	var raining := weather in ["rain", "heavy_rain"]
	var heavy := weather == "heavy_rain"
	rain.amount = 1400 if heavy else 700
	rain.lifetime = 1.1 if heavy else 1.3
	rain.direction = Vector3(0.32, -1, 0) if heavy else Vector3(0.18, -1, 0)
	rain.gravity = Vector3(0, -34, 0) if heavy else Vector3(0, -26, 0)
	rain.initial_velocity_min = 32.0 if heavy else 24.0
	rain.initial_velocity_max = 42.0 if heavy else 32.0
	(rain.mesh as QuadMesh).size = Vector2(0.04, 0.85) if heavy else Vector2(0.03, 0.5)
	rain.emitting = raining
	rain.visible = raining
	snow.emitting = weather == "snow"
	snow.visible = weather == "snow"
	splash.emitting = raining
	splash.visible = raining
	var clear := weather == "clear"
	motes.emitting = clear
	motes.visible = clear
	match weather:
		"rain": hud.toast("下起了冷雨，路面湿滑")
		"heavy_rain": hud.toast("暴雨倾盆，能见度与抓地力下降")
		"snow": hud.toast("大雪纷飞，路滑注意制动")
		"fog": hud.toast("浓雾弥漫，能见度骤降")
		_: hud.toast("云开了，路况转好")
	hud.set_weather(weather)

func _update_weather(delta: float) -> void:
	rain.global_position = rv.global_position + Vector3(0, 9.0, -14.0)
	snow.global_position = rv.global_position + Vector3(0, 9.0, -14.0)
	motes.global_position = rv.global_position + Vector3(0, 2.5, -10.0)
	if splash != null:
		splash.global_position = Vector3(cam.global_position.x, ground_height(cam.global_position.x, cam.global_position.z) + 0.03, cam.global_position.z)
	weather_timer -= delta
	if weather_timer > 0.0:
		return
	weather_timer = randf_range(50.0, 90.0)
	var roll := randf()
	# 明媚基调：晴天 64%，普通雨雪与雾各 12%，极端天气各 6%
	if roll < 0.06:
		weather = "heavy_rain"
	elif roll < 0.12:
		weather = "snow"
	elif roll < 0.24:
		weather = "rain"
	elif roll < 0.36:
		weather = "fog"
	else:
		weather = "clear"
	_apply_weather()

## 行驶细节：车尾扬尘/水雾、急刹胎痕淡出、路边鸟群惊飞
func _update_drive_fx(delta: float) -> void:
	# 扬尘只在外部视角发射：车内看不见，省掉整条粒子拖尾（高空视角反过来最需要，扬尘正好铺在车后）
	var moving: bool = rv.speed_kmh > 18.0 and not parked and _ext_view()
	if dust.emitting != moving:
		dust.emitting = moving
	if _dust_cloud.emitting != moving:
		_dust_cloud.emitting = moving
	# 贴地尘环：尸潮挤到车边、车又停着的时候，脚步会扬起来一圈低雾（参考图顶格那种贴地霾）
	var pressed: bool = zombies.size() >= 12 and rv.speed_kmh < 8.0 and not view_mode == 2
	if _dust_ring != null and _dust_ring.emitting != pressed:
		_dust_ring.emitting = pressed
	# 车速越快，尘团推进越快；雨雾用冷灰蓝，雪天用冷白，晴天用暖土色
	if moving:
		var spd := clampf(float(rv.speed_kmh) / 90.0, 0.5, 1.6)
		dust.speed_scale = spd
		_dust_cloud.speed_scale = spd
	var col := Color(0.58, 0.48, 0.36, 1.0)
	if weather in ["rain", "heavy_rain"] or rv.in_water:
		col = Color(0.80, 0.88, 0.93, 1.0)
	elif weather == "snow":
		col = Color(0.92, 0.94, 0.97, 1.0)
	if _dust_mat.albedo_color != col:
		_dust_mat.albedo_color = col
	if _dust_cloud_mat.albedo_color != col:
		_dust_cloud_mat.albedo_color = col
	# 急刹/手刹：后轮在路面上留深色胎痕，9 秒淡出，最多 60 条
	var decel: float = (_skid_prev_speed - float(rv.speed_kmh)) / maxf(delta, 1e-4)
	_skid_prev_speed = float(rv.speed_kmh)
	if rv.speed_kmh > 26.0 and decel > 55.0:
		var rear: Vector3 = rv.global_transform * Vector3(0.0, 0.0, 3.85)
		if absf(rear.x - road_x(rear.z)) < ROAD_HALF and rear.distance_to(_skid_last) > 0.8:
			_skid_last = rear
			for side in [-1.0, 1.0]:
				var wp: Vector3 = rv.global_transform * Vector3(side * 1.05, 0.0, 3.85)
				var mi := MeshInstance3D.new()
				var pm := PlaneMesh.new()
				pm.size = Vector2(0.32, 1.1)
				mi.mesh = pm
				var m := StandardMaterial3D.new()
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				m.albedo_color = Color(0.04, 0.04, 0.045, 0.5)
				m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				mi.material_override = m
				mi.basis = Basis(Vector3.UP, rv.rotation.y) * Basis(Vector3.RIGHT, -PI * 0.5)
				mi.position = Vector3(wp.x, ground_height(wp.x, wp.z) + 0.03, wp.z)
				add_child(mi)
				_skids.append({"mesh": mi, "mat": m, "life": 9.0})
	while _skids.size() > 60:
		var old: Dictionary = _skids.pop_front()
		(old["mesh"] as Node).queue_free()
	for i in range(_skids.size() - 1, -1, -1):
		var sk: Dictionary = _skids[i]
		sk["life"] = float(sk["life"]) - delta
		if float(sk["life"]) <= 0.0:
			(sk["mesh"] as Node).queue_free()
			_skids.remove_at(i)
		else:
			(sk["mat"] as StandardMaterial3D).albedo_color.a = 0.5 * minf(1.0, float(sk["life"]) / 3.0)
	_update_birds(delta)

## 路边鸟群：停在草地里的小鸟，房车驶近 42m 内集体惊飞，5 秒后离场销毁
func _spawn_bird_flock(z: float) -> void:
	if randf() > 0.55:
		return
	var zone := zone_at(z)
	if zone == "city" or zone == "mountain":
		return
	var side := _side()
	var cx: float = road_x(z) + side * randf_range(ROAD_HALF + 4.0, ROAD_HALF + 13.0)
	var cy: float = ground_height(cx, z)
	var bird_mat := StandardMaterial3D.new()
	bird_mat.albedo_color = Color(0.17, 0.16, 0.15)
	bird_mat.roughness = 0.85
	var wing_mat := StandardMaterial3D.new()
	wing_mat.albedo_color = Color(0.23, 0.21, 0.20)
	wing_mat.roughness = 0.9
	var flock := {"birds": [], "t": -1.0, "dir": Vector3.RIGHT}
	for i in randi_range(4, 7):
		var b := Node3D.new()
		b.position = Vector3(cx + randf_range(-3.0, 3.0), cy + 0.12, z + randf_range(-3.0, 3.0))
		b.rotation.y = randf() * TAU
		var body := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.09, 0.09, 0.24)
		body.mesh = bm
		body.material_override = bird_mat
		b.add_child(body)
		var wings := []
		for ws in [-1.0, 1.0]:
			var wing := MeshInstance3D.new()
			var wm := BoxMesh.new()
			wm.size = Vector3(0.30, 0.015, 0.12)
			wing.mesh = wm
			wing.position = Vector3(ws * 0.16, 0.03, 0.0)
			wing.material_override = wing_mat
			b.add_child(wing)
			wings.append(wing)
		add_child(b)
		flock["birds"].append({
			"node": b,
			"wings": wings,
			"phase": randf() * TAU,
			"speed": randf_range(5.5, 8.5),
			"lift": randf_range(0.8, 1.6),
		})
	_birds.append(flock)

func _update_birds(delta: float) -> void:
	for i in range(_birds.size() - 1, -1, -1):
		var f: Dictionary = _birds[i]
		var head: Node3D = f["birds"][0]["node"]
		if float(f["t"]) < 0.0:
			if head.global_position.distance_to(rv.global_position) > 42.0:
				continue
			# 惊飞方向：远离房车的水平方向，起飞后一直沿该方向爬升远离
			var away := head.global_position - rv.global_position
			away.y = 0.0
			f["dir"] = away.normalized() if away.length() > 0.1 else Vector3.RIGHT
			f["t"] = 0.0
		var t := float(f["t"]) + delta
		f["t"] = t
		if t > 5.0:
			for bd in f["birds"]:
				(bd["node"] as Node).queue_free()
			_birds.remove_at(i)
			continue
		var dir: Vector3 = f["dir"]
		var flap := sin(t * 16.0)
		for bd in f["birds"]:
			var b: Node3D = bd["node"]
			b.global_position += (dir * float(bd["speed"]) + Vector3.UP * float(bd["lift"]) * 3.0) * delta
			b.rotation.y = atan2(-dir.x, -dir.z)
			for k in 2:
				(bd["wings"][k] as Node3D).rotation.z = (flap * 0.9 + 0.15) * (-1.0 if k == 0 else 1.0)

## 软烟粒子贴图：径向渐变圆片，缓存复用
func _smoke_texture() -> Texture2D:
	if _smoke_tex != null:
		return _smoke_tex
	var px := 32
	var img := Image.create(px, px, false, Image.FORMAT_RGBA8)
	var half := px * 0.5
	for y in px:
		for x in px:
			var d := Vector2(float(x) + 0.5 - half, float(y) + 0.5 - half).length() / half
			var a := clampf(1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a * a * (3.0 - 2.0 * a)))
	_smoke_tex = ImageTexture.create_from_image(img)
	return _smoke_tex

## 路面飘塑料袋：贴近路肩的轻质布片，随风翻滚，短时间后回收
func _spawn_litter(z: float) -> void:
	if randf() > 0.55:
		return
	var side := _side()
	var x: float = road_x(z) + side * randf_range(ROAD_HALF + 0.4, ROAD_HALF + 4.5)
	if _in_water(x, z) or loop_road_distance(x, z) < 3.0:
		return
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.82, 0.83, 0.8)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 1.0
	for _n in randi_range(1, 2):
		var bag := Node3D.new()
		var size := Vector2(randf_range(0.3, 0.55), randf_range(0.24, 0.4))
		for k in 2:
			var mi := MeshInstance3D.new()
			var pm := PlaneMesh.new()
			pm.size = size
			mi.mesh = pm
			mi.rotation.y = float(k) * PI * 0.5
			mi.material_override = mat
			bag.add_child(mi)
		var bx := x + randf_range(-2.0, 2.0)
		var bz := z + randf_range(-3.0, 3.0)
		bag.position = Vector3(bx, ground_height(bx, bz) + 0.2, bz)
		bag.add_to_group("consumable")
		add_child(bag)
		_litter.append({
			"node": bag,
			"base": bag.position,
			"phase": randf() * TAU,
			"age": 0.0,
			"wind": Vector3(randf_range(0.3, 0.9), 0.0, randf_range(-0.7, 0.7)),
		})

## 远景烟柱：远处升起的灰色烟，少量点缀天际线
func _spawn_smoke_column(z: float) -> void:
	if randf() > 0.55:
		return
	var side := _side()
	var x: float = road_x(z) + side * randf_range(60.0, 190.0)
	if _in_water(x, z):
		return
	var smoke := CPUParticles3D.new()
	smoke.amount = 40
	smoke.lifetime = 8.0
	smoke.lifetime_randomness = 0.4
	smoke.preprocess = 4.0
	smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	smoke.emission_sphere_radius = 0.6
	smoke.direction = Vector3(0.25, 1.0, 0.1)
	smoke.spread = 15.0
	smoke.gravity = Vector3(0.25, 0.5, 0.0)
	smoke.initial_velocity_min = 0.5
	smoke.initial_velocity_max = 1.2
	smoke.scale_amount_min = 2.2
	smoke.scale_amount_max = 4.8
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.18, 0.7, 1.0])
	grad.colors = PackedColorArray([
		Color(0.52, 0.51, 0.49, 0.0),
		Color(0.46, 0.45, 0.43, 0.55),
		Color(0.50, 0.50, 0.48, 0.30),
		Color(0.56, 0.56, 0.53, 0.0),
	])
	smoke.color_ramp = grad
	var quad := QuadMesh.new()
	quad.size = Vector2(1.4, 1.4)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_texture = _smoke_texture()
	mat.albedo_color = Color(0.55, 0.54, 0.52, 0.8)
	mat.vertex_color_use_as_albedo = true
	quad.material = mat
	smoke.mesh = quad
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	smoke.position = Vector3(x, ground_height(x, z) + 1.2, z)
	smoke.add_to_group("consumable")
	add_child(smoke)

## 高空过境鸟群：远处偶尔飞过一队鸟，不因房车靠近而改变路线
func _spawn_sky_flock(z: float) -> void:
	if randf() > 0.55:
		return
	var dir := Vector3(1.0 if randf() < 0.5 else -1.0, 0.0, randf_range(-0.25, 0.25)).normalized()
	var center := Vector3(road_x(z) + randf_range(-100.0, 100.0), randf_range(38.0, 65.0), z + randf_range(-60.0, 60.0))
	var bird_mat := StandardMaterial3D.new()
	bird_mat.albedo_color = Color(0.15, 0.14, 0.13)
	bird_mat.roughness = 0.85
	var wing_mat := StandardMaterial3D.new()
	wing_mat.albedo_color = Color(0.21, 0.20, 0.19)
	wing_mat.roughness = 0.9
	var perp := Vector3(-dir.z, 0.0, dir.x)
	var flock := {"birds": [], "t": 0.0, "dir": dir}
	for i in randi_range(6, 9):
		var row := float(i + 1) * 0.5
		var side := -1.0 if i % 2 == 0 else 1.0
		var b := Node3D.new()
		if i > 0:
			b.position = center + perp * row * 1.6 * side - dir * row * 1.8 + Vector3(0.0, randf_range(-1.0, 1.0), 0.0)
		else:
			b.position = center
		b.scale = Vector3.ONE * randf_range(2.0, 2.8)
		b.rotation.y = atan2(-dir.x, -dir.z)
		var body := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.09, 0.09, 0.24)
		body.mesh = bm
		body.material_override = bird_mat
		b.add_child(body)
		var wings := []
		for ws in [-1.0, 1.0]:
			var wing := MeshInstance3D.new()
			var wm := BoxMesh.new()
			wm.size = Vector3(0.30, 0.015, 0.12)
			wing.mesh = wm
			wing.position = Vector3(ws * 0.16, 0.03, 0.0)
			wing.material_override = wing_mat
			b.add_child(wing)
			wings.append(wing)
		b.add_to_group("consumable")
		add_child(b)
		flock["birds"].append({
			"node": b,
			"wings": wings,
			"phase": randf() * TAU,
			"speed": randf_range(11.0, 16.0),
		})
	_sky_flocks.append(flock)

## 每帧更新飘动垃圾与高空鸟群；烟柱由粒子系统自驱动
func _update_ambient_fx(delta: float) -> void:
	for i in range(_litter.size() - 1, -1, -1):
		var b: Dictionary = _litter[i]
		var node: Node3D = b["node"]
		if not is_instance_valid(node):
			_litter.remove_at(i)
			continue
		var age := float(b["age"]) + delta
		b["age"] = age
		if age > 10.0:
			node.queue_free()
			_litter.remove_at(i)
			continue
		var base: Vector3 = b["base"]
		base += (b["wind"] as Vector3) * delta
		b["base"] = base
		var phase := float(b["phase"])
		var gy: float = ground_height(base.x, base.z)
		var lift := 0.12 + absf(sin(age * 3.1 + phase)) * 0.5
		node.global_position = Vector3(base.x + sin(age * 1.9 + phase) * 0.5, gy + lift, base.z + cos(age * 1.4 + phase) * 0.4)
		node.rotation = Vector3(age * 2.4, phase + age * 1.7, age * 3.1)
	for i in range(_sky_flocks.size() - 1, -1, -1):
		var f: Dictionary = _sky_flocks[i]
		if not is_instance_valid(f["birds"][0]["node"]):
			_sky_flocks.remove_at(i)
			continue
		var t := float(f["t"]) + delta
		f["t"] = t
		if t > 24.0:
			for bd in f["birds"]:
				(bd["node"] as Node).queue_free()
			_sky_flocks.remove_at(i)
			continue
		var dir: Vector3 = f["dir"]
		var flap := sin(t * 14.0)
		for bd in f["birds"]:
			var b: Node3D = bd["node"]
			b.global_position += dir * float(bd["speed"]) * delta + Vector3.UP * sin(t * 1.3 + float(bd["phase"])) * delta * 0.6
			b.rotation.y = atan2(-dir.x, -dir.z)
			for k in 2:
				(bd["wings"][k] as Node3D).rotation.z = (flap * 0.9 + 0.15) * (-1.0 if k == 0 else 1.0)

## 车内摆件摆动（阻尼弹簧）+ 尘光随视角开关
func _update_cabin_fx(delta: float) -> void:
	if _pendant == null:
		return
	var yaw := rv.rotation.y
	var yaw_rate := angle_difference(_pend_last_yaw, yaw) / maxf(delta, 1e-4)
	var accel: float = (float(rv.speed_kmh) - _pend_last_speed) / maxf(delta, 1e-4)
	_pend_last_speed = float(rv.speed_kmh)
	_pend_last_yaw = yaw
	# 加速时向后甩、转弯时向外甩，弹簧回摆
	var target := Vector2(
		clampf(-accel * 0.0045, -0.45, 0.45),
		clampf(-yaw_rate * rv.speed_kmh * 0.0025, -0.55, 0.55))
	_pend_vel += (target - _pend_ang) * 30.0 * delta
	_pend_vel *= exp(-3.4 * delta)
	_pend_ang += _pend_vel * delta
	_pendant.rotation.x = _pend_ang.x
	_pendant.rotation.z = _pend_ang.y
	var inside := _inside_view()
	if cabin_motes.emitting != inside:
		cabin_motes.emitting = inside
		cabin_motes.visible = inside

# ---------- HUD ----------
func _build_hud() -> void:
	hud = CanvasLayer.new()
	hud.set_script(HUD_SCRIPT)
	hud.name = "HUD"
	add_child(hud)
	hud.build(rv)

# ---------- 丧尸 ----------
func _update_zombies(delta: float) -> void:
	zombie_timer -= delta
	# 区域、昼夜与里程曲线共同决定密度：前期宽松、后期尸群规模上来
	var pace := _pacing()
	var ahead_z := rv.global_position.z - 55.0
	var zm := float((_threat_cfg.get("zone_mult", {}) as Dictionary).get(zone_at(ahead_z), 1.0))
	var sm := settlement_mult_at(road_x(ahead_z), ahead_z)
	var tm := float(_threat_cfg.get("night_mult" if is_night() else "day_mult", 1.0))
	var pm := float(pace.get("density", 1.0))
	var density := clampf(zm * sm * tm * pm, float(_threat_cfg.get("density_min", 0.32)), float(_threat_cfg.get("density_max", 2.8))) * maxf(0.2, risk_mult)
	var max_alive := int(pace.get("max_alive", _threat_cfg.get("max_alive", 48)))
	# 停车迎战：尸潮贴着车打的那一刻，同屏上限抬到 horde_surge.max_alive，并按下自己的节拍刷人海
	var surge := horde_surge_on()
	var surge_cfg := _horde_surge_cfg()
	if surge:
		max_alive = maxi(max_alive, horde_surge_cap())
		if not _horde_surge_told:
			_horde_surge_told = true
			hud.toast("尸潮涌上来了，人挤人地往车上爬")
	# 车开起来就收回：不再补刷，落队的那批仍按普通丧尸存活（不凭空消失）
	if not surge:
		_horde_surge_told = false
	# 最后 1.5km 进入方舟防区，只停止刷怪，旧丧尸仍须正常回收
	if dist_km >= GOAL_KM - 1.5:
		zombie_timer = 2.0
	elif surge and zombies.size() < max_alive:
		_horde_surge_t -= delta
		if _horde_surge_t <= 0.0:
			_horde_surge_t = float(surge_cfg.get("interval", 0.28))
			_spawn_surge_cluster()
	elif zombie_timer <= 0.0 and zombies.size() < max_alive:
		var difficulty: float = clampf(dist_km * 0.8 + (rv.speed_kmh / MAX_KMH) * 1.5, 0.0, 2.8)
		var interval_max := float(_threat_cfg.get("spawn_interval_max", 5.5))
		var interval := clampf((1.5 - difficulty * 0.35) / maxf(density, 0.08), 0.35, interval_max)
		zombie_timer = interval * float(pace.get("spawn_interval", 1.0))
		_spawn_zombie(density)
	# 引擎声推送与回收合并为一次原地反向遍历
	var engine_radius: float = lerpf(6.0, 34.0, clampf(rv.speed_kmh / MAX_KMH, 0.0, 1.0))
	var hunter_pos := Vector3.ZERO
	var hunter_near := false
	for i in range(zombies.size() - 1, -1, -1):
		var z = zombies[i]
		if not is_instance_valid(z):
			zombies.remove_at(i)
		elif z.should_free:
			z.queue_free()
			zombies.remove_at(i)
		else:
			z.on_engine_noise(rv.global_position, engine_radius)
			if z.is_hunting() and not hunter_near:
				hunter_near = true
				hunter_pos = z.global_position
	# 成群：一只丧尸开始冲锋会把附近游荡者一起拉进狂暴
	if hunter_near:
		var hr := float(pace.get("horde_radius", _threat_cfg.get("horde_radius", 24.0)))
		var pulled := 0
		for z in zombies:
			if is_instance_valid(z) and not z.is_hunting() and not z.dead \
					and z.global_position.distance_squared_to(hunter_pos) < hr * hr:
				z.alert_horde()
				pulled += 1
		# 成群成型且已经贴到附近才弹横幅：至少 3 只被一起拉进狂暴、猎手在 60m 内、12s 内不重复弹
		if pulled >= 3 and _horde_banner_t <= 0.0 and hud != null \
				and hunter_pos.distance_to(rv.global_position) < 60.0:
			horde_active = true
			horde_count = pulled + 1
			horde_left = horde_count
			_horde_esc_km = dist_km
			_horde_t = 45.0
			horde_chief_dead = false
			_spawn_horde_chief()
			hud.show_horde("尸潮 ×%d · 首领在队里 · 停车迎战能拿零件，全速甩掉只回士气" % horde_count)
			_horde_banner_t = 12.0
			trauma = minf(trauma + 0.35, 1.0)

## 停车的这一刻尸潮贴上来：把同屏上限与人海刷怪一起抬起来（开起来就收回，不算惩罚）
func _horde_surge_cfg() -> Dictionary:
	return _threat_cfg.get("horde_surge", {})

func horde_surge_on() -> bool:
	var cfg := _horde_surge_cfg()
	if cfg.is_empty():
		return false
	if _horde_surge_forced:
		return true
	return horde_active and rv.speed_kmh <= float(cfg.get("speed_kmh", 6.0))

## 人海档的 LOD 倍数（阴影/动画/RVO 三项距离各乘一遍，全部数据驱动，方便调帧率）
func horde_surge_lod() -> Vector3:
	var cfg := _horde_surge_cfg()
	return Vector3(float(cfg.get("shadow_mult", 0.0)), float(cfg.get("anim_mult", 0.42)),
		float(cfg.get("rvo_mult", 0.55)))

## 人海上限：手机按 max_alive_mobile 收一档（TapTap 上架要跑得动，桌面才给满编）
func horde_surge_cap() -> int:
	var cfg := _horde_surge_cfg()
	var cap := int(cfg.get("max_alive", 96))
	if OS.has_feature("mobile") or OS.has_feature("android") or _debug_touch_ui:
		cap = int(cfg.get("max_alive_mobile", 56))
	return cap

## 一圈涌上来：72% 落在车前那半边，其余从两侧和车后补满，落地即狂暴
func _spawn_surge_cluster() -> void:
	var cfg := _horde_surge_cfg()
	var rng: Array = cfg.get("cluster", [3, 6])
	var count := randi_range(int(rng[0]), int(rng[1]))
	var pattern := _pick_encounter()
	var rmin := float(cfg.get("ring_min", 16.0))
	var rmax := float(cfg.get("ring_max", 52.0))
	var front := float(cfg.get("front_bias", 0.72))
	for i in count:
		var kind_name := String(pattern[i % pattern.size()])
		var body := _make_zombie_body(kind_name)
		var ang: float
		if randf() < front:
			ang = -PI * 0.5 + randf_range(-1.15, 1.15)   # 车前约 132° 的扇形
		else:
			ang = randf_range(-PI, PI)
		var r := randf_range(rmin, rmax)
		var x := rv.global_position.x + cos(ang) * r
		var zz := rv.global_position.z + sin(ang) * r
		body.position = Vector3(x, ground_height(x, zz) + 0.03, zz)
		add_child(body)
		body.setup(self)
		zombies.append(body)
		body.alert_horde()
		_horde_surge_spawned += 1

## 尸潮起势时在车队前方 40~55m 放一只首领：体型 1.55 倍、血是普通三倍，是这场遭遇最该打的目标
func _spawn_horde_chief() -> Node3D:
	var zz := rv.global_position.z - 40.0 - randf() * 15.0
	var body := _make_zombie_body("CHIEF")
	var x := road_x(zz)
	body.position = Vector3(x, ground_height(x, zz) + 0.03, zz)
	add_child(body)
	body.setup(self)
	zombies.append(body)
	body.alert_horde()
	return body

## 首领被打死：单独一笔奖励（零件/建材/士气），并把消息明确打给玩家——这是迎战的核心收益
func on_chief_killed(_pos: Vector3) -> void:
	if horde_chief_dead:
		return
	horde_chief_dead = true
	parts += 6.0
	materials += 3.0
	morale = minf(100.0, morale + 6.0)
	hud.toast("击杀尸潮首领 · 零件 +6 · 建材 +3 · 士气 +6")
	hud.update_stats(self)
	if OS.get_cmdline_user_args().has("--hordetest"):
		print("CHIEFKILL parts=%.0f mat=%.0f morale=%.0f" % [parts, materials, morale])

## 首领撞上车身：一次明显的车况掉血 + 镜头狠抖，这是"停车迎战"真正的代价
func on_chief_ram(z: Node3D) -> void:
	if game_over:
		return
	var dmg := 4.0 + minf(dist_km / 120.0, 3.0)
	durability = maxf(0.0, durability - dmg * armor_mult())
	add_trauma(0.55)
	hud.toast("尸潮首领撞上车身 · 车况 -%.0f" % dmg)
	sfx.play3d("rv_crash", rv.global_position, 1.4, 0.08)
	if z != null:
		sfx.play3d("zombie_bite", z.global_position, 1.6, 0.05)
	if OS.get_cmdline_user_args().has("--chieftest"):
		print("CHIEFRAM dmg=%.0f dur=%.0f t=%d id=%d" % [dmg, durability, Time.get_ticks_msec(), z.get_instance_id()])
	hud.update_stats(self)

## 首领半血吼叫：在它身边爬起 2 只普通丧尸，并把附近尸群一起拉进狂暴
func on_chief_roar(z: Node3D) -> void:
	if game_over or z == null or not is_instance_valid(z):
		return
	var n := 0
	for i in 2:
		var ang := randf() * TAU
		var r := randf_range(2.6, 5.0)
		var pos := z.global_position + Vector3(cos(ang) * r, 0.0, sin(ang) * r)
		pos.y = ground_height(pos.x, pos.z) + 0.03
		var body := _make_zombie_body("SHAMBLER")
		body.position = pos
		add_child(body)
		body.setup(self)
		zombies.append(body)
		body.alert_horde()
		n += 1
	# 半径 30m 内已经醒着的丧尸一起加速：吼声是一次范围警报
	for zz in zombies:
		if is_instance_valid(zz) and zz != z and not zz.dead \
				and zz.global_position.distance_squared_to(z.global_position) < 900.0:
			zz.alert_horde()
	sfx.play3d("zombie_growl", z.global_position, 2.6, 0.02)
	hud.toast("尸潮首领怒吼 · 又爬上来 %d 只" % n)
	if OS.get_cmdline_user_args().has("--chieftest"):
		print("CHIEFROAR spawned=%d" % n)
	hud.update_stats(self)

## 尸潮结算：迎战 = 零件+建材+士气（车况要挨几下），逃亡 = 少量士气、车况无损但油烧掉
func _update_horde(delta: float) -> void:
	if not horde_active:
		return
	_horde_t -= delta
	var alive := 0
	for z in zombies:
		if is_instance_valid(z) and not z.dead and z.is_hunting() \
				and z.global_position.distance_to(rv.global_position) < 80.0:
			alive += 1
	horde_left = alive
	# 逃亡：持续 55km/h 以上且已经拉开 250m，尸潮追不上（油费就是代价）
	if rv.speed_kmh >= 55.0 and dist_km - _horde_esc_km >= 0.25:
		_resolve_horde("escape")
		return
	# 迎战：追兵被打到只剩 1 只（含全部清空），尸潮散了
	if alive <= 1:
		_resolve_horde("stand")
		return
	if _horde_t <= 0.0:
		_resolve_horde("fade")

func _resolve_horde(reason: String) -> void:
	horde_active = false
	horde_left = 0
	_horde_banner_t = 12.0
	_horde_surge_told = false
	if _horde_surge_spawned > 0:
		print("HORDESURGE spawned=", _horde_surge_spawned, " reason=", reason,
			" alive=", zombies.size(), " fps=", Engine.get_frames_per_second())
	_horde_surge_spawned = 0
	match reason:
		"stand":
			# 迎战：把尸潮清光是这辆车唯一的"零件来源"，代价是车身挨抓
			parts += 4.0
			materials += 2.0
			morale = minf(100.0, morale + 8.0)
			durability = maxf(0.0, durability - 3.0)
			hud.toast("尸潮被打散 · 零件 +4 · 建材 +2 · 士气 +8 · 车况 -3")
		"escape":
			morale = minf(100.0, morale + 2.0)
			hud.toast("全速甩掉了尸潮 · 士气 +2 · 车况无损（油费已付）")
		_:
			morale = maxf(0.0, morale - 3.0)
			hud.toast("尸潮自己散去了 · 士气 -3（既没打也没跑开）")
	if OS.get_cmdline_user_args().has("--hordetest"):
		print("HORDERES reason=%s parts=%.0f mat=%.0f morale=%.0f dur=%.0f" % [reason, parts, materials, morale, durability])
	hud.update_stats(self)

## 里程紧张曲线：取当前里程所处的阶段配置（world.json threat.pacing）
func _pacing() -> Dictionary:
	var entries: Array = _threat_cfg.get("pacing", [])
	if entries.is_empty():
		return {}
	for e in entries:
		if dist_km < float(e.get("to_km", 9999.0)):
			return e
	return entries[-1]

func _spawn_zombie(density := 1.0) -> void:
	# 成批生成在车前各处：路面、路肩、远处野地都有踱步的丧尸，靠声音/视觉才被惊动
	var rvz := rv.global_position.z
	var pace := _pacing()
	var batch: Array = pace.get("batch", [_threat_cfg.get("batch_min", 3), _threat_cfg.get("batch_max", 6)])
	var bmin := int(batch[0])
	var bmax := int(batch[1])
	var count := clampi(roundi(randi_range(bmin, bmax) * density),
		int(_threat_cfg.get("spawn_min", 2)), int(_threat_cfg.get("spawn_max", 10)))
	# 遭遇组合：同批丧尸按里程权重混编（尸群/疾行队/巨尸护卫/爆尸群），而不是逐只随机
	var pattern := _pick_encounter()
	# 刷在车前 12~90m：保持在无雾视野内，远处太散既看不见也构不成威胁
	var base_z := rvz - 12.0 - randf() * 78.0
	for i in count:
		var zz := base_z - i * randf_range(3.0, 10.0)
		# 80% 在道路附近（行驶主威胁），20% 散布到两侧野地（最远约 35m，作氛围）
		var off: float
		if randf() < 0.8:
			off = (randf() - 0.5) * 13.0
		else:
			var side2 := 1.0 if randf() > 0.5 else -1.0
			off = side2 * randf_range(ROAD_HALF + 3.0, 35.0)
		var kind_name := String(pattern[i % pattern.size()])
		var body := _make_zombie_body(kind_name)
		var x := road_x(zz) + off
		body.position = Vector3(x, ground_height(x, zz) + 0.03, zz)
		add_child(body)
		body.setup(self)
		zombies.append(body)
		if i < count - 1:
			await get_tree().process_frame

## 按里程抽取一支遭遇组合；返回类型名数组，数量不足时循环使用
func _pick_encounter() -> Array:
	var pool: Array = []
	var total := 0.0
	for e in _threat_cfg.get("encounters", []):
		if dist_km >= float(e.get("min_km", 0.0)) and dist_km < float(e.get("max_km", 9999.0)):
			pool.append(e)
			total += float(e.get("w", 1.0))
	if pool.is_empty():
		return ["SHAMBLER"]
	var roll := randf() * total
	for e in pool:
		roll -= float(e.get("w", 1.0))
		if roll <= 0.0:
			return e.get("kinds", ["SHAMBLER"])
	return pool[-1].get("kinds", ["SHAMBLER"])

## 按里程权重抽单只丧尸类型（城镇巡逻、幸存者追兵等无组合场景用）
func roll_zombie_kind() -> String:
	var entries: Array = _threat_cfg.get("kind_weights", [])
	if entries.is_empty():
		return "SHAMBLER"
	var chosen: Dictionary = entries[-1]
	for e in entries:
		if dist_km < float(e.get("to_km", 9999.0)):
			chosen = e
			break
	var total := 0.0
	for k in ["SHAMBLER", "RUNNER", "BRUTE", "SCREAMER", "BLOATER"]:
		total += float(chosen.get(k, 0.0))
	if total <= 0.0:
		return "SHAMBLER"
	var roll := randf() * total
	for k in ["SHAMBLER", "RUNNER", "BRUTE", "SCREAMER", "BLOATER"]:
		roll -= float(chosen.get(k, 0.0))
		if roll <= 0.0:
			return k
	return "SHAMBLER"

## 创建一只丧尸实体（胶囊碰撞 + Quaternius 模型随机缩放）；位置与 AI 目标由调用者设置
func _make_zombie_body(kind_name := "", force_model := "") -> RigidBody3D:
	var body := RigidBody3D.new()
	body.set_script(ZOMBIE_SCRIPT)
	body.name = "Zombie"
	body.set("kind_name", kind_name)
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.4
	col.shape = cap
	col.position.y = 0.7
	body.add_child(col)
	# 按类型挑基础模型：疾行者偏精瘦 ripper，巨尸/爆尸偏厚实绿胖，其余保持混编
	var roll := randf()
	var model: Node3D
	if force_model == "r":
		model = ZMB_SCENE_R.instantiate()
	elif force_model == "g":
		model = ZMB_SCENE_G.instantiate()
	elif force_model == "std" or force_model == "standard":
		model = ZMB_SCENE.instantiate()
	elif kind_name == "RUNNER":
		model = ZMB_SCENE_R.instantiate()
	elif kind_name == "BRUTE" or kind_name == "BLOATER" or kind_name == "CHIEF":
		# 首领固定用敦实 G 系模型，再由 zombie.gd 放大 1.55 倍，避免随机成瘦长模型后体型差异不稳。
		model = ZMB_SCENE_G.instantiate()
	elif kind_name == "SCREAMER":
		model = ZMB_SCENE_R.instantiate() if roll < 0.5 else ZMB_SCENE_G.instantiate()
	else:
		model = (ZMB_SCENE_R if roll < 0.3 else (ZMB_SCENE_G if roll < 0.58 else ZMB_SCENE)).instantiate()
	# Quaternius 模型按真实米数建模（站立约 2m）。基础缩放之外再做胖瘦/高矮两轴
	# 抖动，避免尸群全是一个模子；只缩可视模型，碰撞胶囊保持统一（zombie.gd 约定）。
	var base_s := randf_range(0.75, 0.9)
	var girth := 1.0
	var tall := 1.0
	match kind_name:
		"RUNNER", "SCREAMER":
			girth = randf_range(0.88, 0.98)   # 疾行/尖叫：精瘦
			tall = randf_range(1.00, 1.07)
		"BRUTE", "BLOATER":
			girth = randf_range(1.02, 1.12)   # 巨尸/爆尸：敦实（kind 还有整体放大）
			tall = randf_range(0.96, 1.02)
		"CHIEF":
			girth = randf_range(1.08, 1.14)
			tall = randf_range(1.00, 1.05)
		_:
			girth = randf_range(0.94, 1.08)   # 蹒跚者混编：有瘦有壮
			tall = randf_range(0.96, 1.05)
	model.scale = Vector3(base_s * girth, base_s * tall, base_s * girth)
	body.add_child(model)
	return body

# ---------- 邪恶人类掠夺者 ----------
const RAIDER_MIN_KM := 80.0          # 驶过 80km 后才开始遇袭，留给新手适应期
const RAIDER_MAX_ALIVE := 8          # 同屏掠夺者上限，远低于丧尸
const RAIDER_ROLES := ["hero", "role1", "role2"]

func _update_raiders(delta: float) -> void:
	raider_timer -= delta
	# 方舟防区停刷；未到里程或人数达上限只冷却计时
	var in_ark_zone: bool = dist_km >= GOAL_KM - 1.5
	if not in_ark_zone and dist_km >= RAIDER_MIN_KM and raider_timer <= 0.0 and raiders.size() < RAIDER_MAX_ALIVE:
		# 越接近终点遇袭越频繁（45s → 20s）；抄支路时按 risk_mult 缩短间隔
		raider_timer = lerpf(45.0, 20.0, clampf((dist_km - RAIDER_MIN_KM) / (GOAL_KM - RAIDER_MIN_KM), 0.0, 1.0)) / maxf(0.25, risk_mult)
		_spawn_raider_squad()
	# 反向遍历回收（与丧尸同一范式）
	for i in range(raiders.size() - 1, -1, -1):
		var r = raiders[i]
		if not is_instance_valid(r) or r.should_free:
			if is_instance_valid(r):
				r.queue_free()
			raiders.remove_at(i)

## 一支 2~4 人的掠夺者小队：刷在车前 40~80m 的同一侧路肩外，成队压上来
func _spawn_raider_squad() -> void:
	var rvz := rv.global_position.z
	var base_z := rvz - 40.0 - randf() * 40.0
	var side := 1.0 if randf() > 0.5 else -1.0
	var count := randi_range(2, 4)
	for i in count:
		var zz := base_z - i * randf_range(1.5, 3.5)
		var off := ROAD_HALF + randf_range(2.0, 7.0)
		var x := road_x(zz) + side * off
		var body := RigidBody3D.new()
		body.set_script(RAIDER_SCRIPT)
		body.name = "Raider"
		body.position = Vector3(x, ground_height(x, zz) + 0.03, zz)
		add_child(body)
		body.setup(self, RAIDER_ROLES.pick_random())
		raiders.append(body)

## 掠夺者点射命中房车：独立全局冷却限流，多人群殴也不会一帧秒杀
func raider_hit_rv(dmg: float, _pos: Vector3) -> void:
	if game_over or raider_atk_cd > 0.0:
		return
	raider_atk_cd = 0.9
	durability = maxf(0.0, durability - dmg * armor_mult())
	add_trauma(0.15)
	hud.update_stats(self)
	# 枪声由开枪的掠夺者本体在 _fire() 中按世界坐标播放；此处不再贴车位补一声

## 掠夺者被击毙掉落：弹药或食物（路面物资，房车靠近自动拾取）
func spawn_raider_loot(pos: Vector3) -> void:
	var p := Node3D.new()
	p.set_script(PICKUP_SCRIPT)
	p.add_to_group("consumable")
	p.add_to_group("pickup")
	p.kind = "ammo" if randf() < 0.6 else "food"
	p.walkable = false
	p.position = Vector3(pos.x, ground_height(pos.x, pos.z), pos.z)
	add_child(p)

## 玩家下车后的角色实体（战斗系统启用；在车内时为 null，丧尸追车）
var player_body: Node3D = null
## 下车协同作战的队友实体（仅 ground 下车模式生成，回车回收）
var mates: Array = []

func get_player_body() -> Node3D:
	return player_body if is_instance_valid(player_body) else null

## 枪声/爆炸：全向惊动周围游荡丧尸进入狂暴
func alert_gunshot(pos: Vector3) -> void:
	for z in zombies:
		if is_instance_valid(z):
			z.on_hear_gunshot(pos)

## 玩家被啃咬（下车战斗时）：全局冷却，转发伤害给玩家
func on_player_bitten(z: Node3D = null) -> void:
	if game_over or bite_cd > 0.0 or rv_walk_active:
		return
	var pb := get_player_body()
	# 车顶天窗守卫位：地面丧尸够不到，免疫啃咬（_chase 已拦截，此处为结算兜底）
	if pb != null and int(pb.get("mode")) == 1:
		return
	bite_cd = 1.2
	add_trauma(0.2)
	if pb != null:
		# 唐糖·教练：身手矫健，受伤减轻 40%；士气越低越容易乱
		var dmg := 8.0 * (2.0 - morale_factor())
		if _has_passive("tang_tang"):
			dmg *= 0.6
		pb.take_damage(dmg, z.global_position if z != null else Vector3.ZERO)
	hud.toast("被丧尸抓伤了！快回车里")

# ---------- 下车 / 天窗战斗 ----------
## mode：0 下车（仅驻车），1 天窗探出（行驶中可用）；车内走动(mode 1)时=队友继续代驾、主角爬车顶守卫
func start_combat(m: int) -> void:
	if combat_active or game_over or story_active:
		return
	if rv_walk_active:
		if m != 1:
			return
		# 车内行走→车顶守卫：收起车内玩家，队友保留在主驾继续代驾（crew_driving 不动）
		var old := get_player_body()
		if old != null:
			old._exit()
			old.queue_free()
		player_body = null
		rv_walk_active = false
	if m == 0 and not parked:
		hud.toast("先按 F 驻车才能下车")
		return
	# 下车/探天窗前收起驻车设施面板，免得挡住战斗操作；end_combat 里按 parked 恢复
	set_facilities_ui(false)
	var p := CharacterBody3D.new()
	p.set_script(PLAYER_SCRIPT)
	if m == 0:
		# 左车门旁落地（横向偏移与下沉量随整车缩放）
		p.position = rv.global_position + rv.global_transform.basis.x * (2.4 * RV_SCALE) + Vector3(0, -RV_MODEL_FOOT * RV_SCALE, 0.0)
		p.position.y = ground_height(p.position.x, p.position.z)
	else:
		# 车顶天窗：脚踩实测车壳顶面（to_global 含行驶俯仰，不再悬空）
		p.position = rv.to_global(ROOF_ACCESS_POS)
	p.setup(self, m)
	add_child(p)
	player_body = p
	combat_active = true
	rv.combat_in = true
	p.aim_yaw = rv.rotation.y
	p.aim_pitch = -0.32
	# 第三人称战斗：强制显示车壳、隐藏内饰；只有车顶哨外露站岗，舱内槽位全部隐藏
	rv_model.visible = true
	interior.visible = false
	for i in crew_figures.size():
		var roof_duty: bool = bool(crew_figures[i].get_meta("exterior", false))
		crew_figures[i].visible = i < crew_members.size() and roof_duty and m == 1
	# 天窗守卫(m=1)时舱内生活位全员领枪，从射孔/座位朝窗外开火；下车(m=0)队友在车外协同，不在车内开枪
	_stop_crew_wander()
	if m == 1:
		_set_life_combat(true)
	else:
		_set_life_combat(false)
	if driver_figure != null:
		driver_figure.visible = false
	p._enter()
	# 下车模式：全队队友下车协同作战（天窗模式身体探出车顶，队友留车内）
	if m == 0:
		for i in crew_members.size():
			var mate := CharacterBody3D.new()
			mate.set_script(MATE_SCRIPT)
			mate.setup(crew_members[i].get("id", ""), i)
			mate.position = p.position + Vector3(randf_range(-2.0, 2.0), 0.0, randf_range(-2.0, 2.0))
			mate.position.y = ground_height(mate.position.x, mate.position.z)
			add_child(mate)
			mates.append(mate)
	if m == 1:
		if crew_driving:
			hud.toast("车顶守卫：%s 继续代驾 · 鼠标瞄准 · 左键开火 · X 手雷 · G/T 回到车内" % crew_members[0].get("name", ""))
		else:
			hud.toast("车顶卧姿射击：鼠标瞄准 · 左键开火 · X 手雷 · G/T 返回")
	else:
		hud.toast("下车战斗：WASD 移动 · 鼠标瞄准 · 左键开火 · X 手雷 · 队友协同作战 · G 返回车内")

func end_combat() -> void:
	if not combat_active:
		return
	if looting:
		close_loot()
	_loot_e = false
	var to_walk := crew_driving or parked   # 代驾中或驻车：回车顶后落回车内走动（队友继续开车/营地保持）
	var was_roof: bool = get_player_body() != null and get_player_body().mode == 1
	var p := get_player_body()
	if p != null:
		p._exit()
		p.queue_free()
	player_body = null
	for mate in mates:
		if is_instance_valid(mate):
			mate.queue_free()
	mates.clear()
	combat_active = false
	rv.combat_in = false
	_set_life_combat(false)   # 战斗结束：生活位队员收枪回闲置动作
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	cam.make_current()
	if to_walk and was_roof:
		# 从车顶守卫回到车内走动：不打断代驾；重建一个车内玩家（Mode.RV_WALK）
		var np := CharacterBody3D.new()
		np.set_script(PLAYER_SCRIPT)
		np.setup(self, 2)
		np.position = ROOF_RETURN_POS
		rv.add_child(np)
		player_body = np
		rv_walk_active = true
		view_mode = 2
		rv_model.visible = false
		interior.visible = true
		for i in crew_figures.size():
			crew_figures[i].visible = i < crew_members.size() and not crew_figures[i].get_meta("exterior", false)
		if driver_figure != null:
			driver_figure.visible = false
		np.aim_yaw = 0.0
		np.aim_pitch = 0.0
		np._enter()
		if not np.fps:
			np.toggle_fps(true)
		hud.set_drive_buttons_visible(false)
		hud.toast("已回到车内" if not crew_driving else "%s 代驾中 · 自己开可接管 · F 刹车驻车" % crew_members[0].get("name", ""))
		return
	# 恢复当前视图模式下的车壳/内饰/队友显隐
	rv_model.visible = _ext_view()
	interior.visible = _inside_view()
	for i in crew_figures.size():
		var on_roof2: bool = crew_figures[i].get_meta("exterior", false)
		crew_figures[i].visible = i < crew_members.size() and ((on_roof2 and _ext_view()) or (not on_roof2 and _inside_view()))
	if driver_figure != null:
		driver_figure.visible = view_mode == 2 and not crew_driving
	# 驻车状态下恢复设施面板（start_combat 时收起了）
	if parked:
		set_facilities_ui(true)

# ---------- 车内行走 ----------
## 独立驾驶权：无队友只能玩家驾驶；有队友可随时切换，行驶中接管会先回座
func set_crew_driving(v: bool) -> void:
	if v == crew_driving:
		return
	if v and crew_members.is_empty():
		hud.toast("还没有队友，只能自己驾驶")
		return
	if not v and rv_walk_active and not parked:
		end_rv_walk()
	crew_driving = v
	if not crew_members.is_empty():
		var f: Node3D = crew_figures[0]
		var driver_anim := f.find_child("AnimationPlayer", true, false) as AnimationPlayer
		var lb: Label3D = f.get_meta("label")
		if crew_driving:
			f.position = Vector3(-0.55, -0.42, -2.85) * INTERIOR_SCALE
			f.rotation.y = PI
			f.set_meta("duty_prev", f.get_meta("duty", ""))
			f.set_meta("duty", "drive")
			driver_anim.active = true
			driver_anim.play("drive", 0.15)
			lb.text = "%s · 代驾" % crew_members[0].get("name", "")
		else:
			f.position = f.get_meta("home_pos")
			f.rotation.y = float(f.get_meta("face", 0.0))
			f.set_meta("duty", f.get_meta("duty_prev", "sit"))
			driver_anim.play("sit", 0.15)
			lb.text = "%s · %s" % [crew_members[0].get("name", ""), f.get_meta("duty_label")]
	if driver_figure != null:
		driver_figure.visible = view_mode == 2 and not combat_active and not rv_walk_active and not crew_driving
	hud.set_drive_buttons_visible(not parked and not combat_active and not rv_walk_active and not crew_driving)

## Q/「起身」按钮：驻车可自由起身；行驶中起身会自动让首位队友代驾
func start_rv_walk() -> void:
	if rv_walk_active or combat_active or game_over or story_active:
		return
	if _park_brake:
		hud.toast("自动刹车中，停稳再起身")
		return
	if not parked and crew_members.is_empty():
		hud.toast("行驶中需要队友代驾才能起身走动（先招募幸存者）")
		return
	set_facilities_ui(false)
	if not parked and not crew_driving:
		set_crew_driving(true)
	var p := CharacterBody3D.new()
	p.set_script(PLAYER_SCRIPT)
	p.setup(self, 2)   # Mode.RV_WALK
	p.position = Vector3(0.0, -0.4, -1.2) * INTERIOR_SCALE   # 驾驶座后中央过道（rv 本地，地板顶 y=-0.4）
	rv.add_child(p)
	player_body = p
	rv_walk_active = true
	view_mode = 2
	rv_model.visible = false
	interior.visible = true
	for i in crew_figures.size():
		# 车厢视角只显示舱内岗位；车顶哨兵在车外，藏起避免穿顶
		crew_figures[i].visible = i < crew_members.size() and not crew_figures[i].get_meta("exterior", false)
	if driver_figure != null:
		driver_figure.visible = false   # 主角起身，驾驶位空出
	p.aim_yaw = 0.0    # 面朝车头（车内 -Z）
	p.aim_pitch = 0.0
	p._enter()
	if not p.fps:
		p.toggle_fps(true)
	hud.set_drive_buttons_visible(false)
	if parked:
		# 驻车起身：出发走驻车键，不再提示回驾驶座
		if DisplayServer.is_touchscreen_available():
			hud.toast("已起身 · 左下摇杆走动 · 拖动屏幕环顾 · 设施键操作 · 驻车键出发")
		else:
			hud.toast("已起身 · WASD 走动 · 右键拖动环顾 · E 设施 · F 出发")
	elif DisplayServer.is_touchscreen_available():
		hud.toast("%s 代驾中 · 左下摇杆移动 · 自己开可接管 · 驻车键刹车" % crew_members[0].get("name", ""))
	else:
		hud.toast("%s 代驾中 · 自动拾取/救人 · 自己开可接管 · F 刹车驻车" % crew_members[0].get("name", ""))

## 回座只结束车内行走，不改变当前驾驶权
func end_rv_walk() -> void:
	if not rv_walk_active:
		return
	var p := get_player_body()
	if p != null:
		p._exit()
		p.queue_free()
	player_body = null
	rv_walk_active = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	cam.make_current()
	# 回座：驻车回车内视角，行驶回追尾视角
	view_mode = 2 if parked else 0
	rv_model.visible = _ext_view()
	interior.visible = _inside_view()
	for i in crew_figures.size():
		var on_roof: bool = crew_figures[i].get_meta("exterior", false)
		crew_figures[i].visible = i < crew_members.size() and ((on_roof and _ext_view()) or (not on_roof and _inside_view()))
	if driver_figure != null:
		driver_figure.visible = view_mode == 2 and not crew_driving
	hud.set_drive_buttons_visible(not parked and not crew_driving)

func on_zombie_shot(killed := true, headshot := false) -> void:
	hud.flash_hit_marker(killed, headshot)

func on_player_dead() -> void:
	end_combat()
	_do_game_over()

## 枪口火光：短寿命点光 + 软边光晕贴片（队友/掠夺者共用）
func spawn_muzzle_flash(muzzle_ws: Vector3) -> void:
	var flash := OmniLight3D.new()
	flash.light_color = Color(1.0, 0.78, 0.42)
	flash.light_energy = 3.0
	flash.omni_range = 6.0
	flash.position = muzzle_ws
	add_child(flash)
	# 光晕：大小两层软边贴片，0.06s 收缩消失
	if _flash_tex == null:
		_flash_tex = _fx_soft()
	var spark := Node3D.new()
	add_child(spark)
	spark.global_position = muzzle_ws
	for i in 2:
		var sp := Sprite3D.new()
		sp.texture = _flash_tex
		sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sp.pixel_size = 0.0007 if i == 0 else 0.0004
		sp.modulate = Color(1.0, 0.72, 0.32, 0.9) if i == 0 else Color(1.0, 0.95, 0.75, 1.0)
		spark.add_child(sp)
	var tw := create_tween()
	tw.tween_property(flash, "light_energy", 0.0, 0.09)
	tw.parallel().tween_property(spark, "scale", Vector3.ONE * 0.25, 0.06)
	tw.tween_callback(flash.queue_free)
	tw.tween_callback(spark.queue_free)

# ---------- 实弹弹道 ----------
## 弹丸按真实弹速飞行：扫掠射线防穿透、重力下坠、曳光长亮条，命中延迟结算
var _bullets: Array = []
var _trail_mesh: BoxMesh
var _trail_mat: StandardMaterial3D
var _flash_tex: Texture2D

## 发射一发实弹（exclude：不参与的碰撞 RID，如射手自身与房车）
func spawn_bullet(from: Vector3, dir: Vector3, speed: float, exclude: Array, dmg := 1.0) -> void:
	var root := Node3D.new()
	add_child(root)
	root.global_position = from
	root.look_at(from + dir, Vector3.UP)
	# 全部弹迹共享单位网格和材质；仅缩放节点，避免每帧修改 PrimitiveMesh 触发重建
	if _trail_mesh == null:
		_trail_mesh = BoxMesh.new()
		_trail_mesh.size = Vector3(0.008, 0.008, 1.0)
		_trail_mat = _emis_mat(Color(1.0, 0.82, 0.45), 2.0)
	var trail := MeshInstance3D.new()
	trail.mesh = _trail_mesh
	trail.material_override = _trail_mat
	trail.scale.z = 0.02
	trail.position.z = 0.01
	root.add_child(trail)
	_bullets.append({
		"vel": dir.normalized() * speed,
		"pos": from,
		"dist": 120.0,
		"exclude": exclude,
		"dmg": dmg,
		"node": root,
		"trail": trail,
		"muzzle": from,
	})

func _update_bullets(delta: float) -> void:
	if _bullets.is_empty():
		return
	var space := get_world_3d().direct_space_state
	for i in range(_bullets.size() - 1, -1, -1):
		var b: Dictionary = _bullets[i]
		var step: Vector3 = b["vel"] * delta
		var q := PhysicsRayQueryParameters3D.create(b["pos"], b["pos"] + step)
		q.collide_with_areas = false
		q.exclude = b["exclude"]
		var hit := space.intersect_ray(q)
		if hit:
			_bullet_impact(hit, b["dmg"], b["vel"].normalized())
			# 命中帧把曳光拉满到落点并驻留 0.05s：弹迹完整连接枪口与落点后再消散
			var hit_pos: Vector3 = hit["position"]
			var hnode: Node3D = b["node"]
			hnode.global_position = hit_pos
			hnode.look_at(hit_pos + b["vel"].normalized(), Vector3.UP)
			var hlen: float = clampf((hit_pos - b["muzzle"]).length(), 0.02, 40.0)
			(b["trail"] as MeshInstance3D).scale.z = hlen
			(b["trail"] as MeshInstance3D).position.z = hlen * 0.5
			get_tree().create_timer(0.05).timeout.connect(hnode.queue_free)
			_bullets.remove_at(i)
			continue
		b["pos"] += step
		b["vel"].y -= 9.8 * delta
		b["dist"] -= step.length()
		var node: Node3D = b["node"]
		node.global_position = b["pos"]
		node.look_at(b["pos"] + b["vel"].normalized(), Vector3.UP)
		# 轨迹线随飞行拉长：后端固定在枪口，前端跟随弹头
		var len: float = clampf((b["pos"] - b["muzzle"]).length(), 0.7, 40.0)
		(b["trail"] as MeshInstance3D).scale.z = len
		(b["trail"] as MeshInstance3D).position.z = len * 0.5
		if b["dist"] <= 0.0:
			node.queue_free()
			_bullets.remove_at(i)

## 命中结算：丧尸中弹（命中头颈算爆头，伤害 ×2）+ 按表面类型出反馈
func _bullet_impact(hit: Dictionary, dmg: float, dir: Vector3) -> void:
	var col: Object = hit["collider"]
	var flesh: bool = col is RigidBody3D and col.has_method("on_shot")
	var headshot := false
	if flesh:
		# 命中点高于碰撞原点 1.05m（胶囊上半球=头颈）算爆头，伤害 ×2
		headshot = hit["position"].y > col.global_position.y + 1.05
		on_zombie_shot(col.on_shot(dmg, headshot, dir), headshot)
		sfx.play3d("hit_head" if headshot else "hit_flesh", hit["position"], 1.0, 0.1, 4.0)
	var pos: Vector3 = hit["position"]
	var nrm: Vector3 = hit["normal"]
	_spawn_impact_fx(pos, nrm, flesh)
	if not flesh:
		_spawn_bullet_hole(pos, nrm)
	var flash := OmniLight3D.new()
	flash.light_color = Color(1.0, 0.8, 0.45)
	flash.light_energy = 1.2 if flesh else 2.5
	flash.omni_range = 4.0
	flash.position = pos + Vector3(0, 0.06, 0)
	add_child(flash)
	var tw := create_tween()
	tw.tween_property(flash, "light_energy", 0.0, 0.08)
	tw.tween_callback(flash.queue_free)

# ---------- 命中特效（血雾 / 火花 / 扬尘 / 弹孔） ----------
var _fx_soft_tex: GradientTexture2D
var _fx_spark_mat: StandardMaterial3D
var _fx_dust_mat: StandardMaterial3D
var _fx_blood_mat: StandardMaterial3D
var _hole_mesh: QuadMesh
var _hole_mat: StandardMaterial3D
var _holes: Array = []

## 软圆点贴图：粒子统一使用的径向渐变，只建一次
func _fx_soft() -> GradientTexture2D:
	if _fx_soft_tex != null:
		return _fx_soft_tex
	var g := Gradient.new()
	g.add_point(0.0, Color(1, 1, 1, 1))
	g.add_point(0.55, Color(1, 1, 1, 0.6))
	g.add_point(1.0, Color(1, 1, 1, 0))
	_fx_soft_tex = GradientTexture2D.new()
	_fx_soft_tex.gradient = g
	_fx_soft_tex.width = 64
	_fx_soft_tex.height = 64
	_fx_soft_tex.fill = GradientTexture2D.FILL_RADIAL
	_fx_soft_tex.fill_from = Vector2(0.5, 0.5)
	_fx_soft_tex.fill_to = Vector2(0.9, 0.9)
	return _fx_soft_tex

func _fx_particle_mat(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = _fx_soft()
	m.albedo_color = col
	m.vertex_color_use_as_albedo = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	return m

## 一次性粒子团：肉体出红雾，硬表面出扬尘 + 火星
func _spawn_impact_fx(pos: Vector3, nrm: Vector3, flesh: bool) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = true
	p.amount = 12 if flesh else 8
	p.lifetime = 0.5 if flesh else 0.42
	p.explosiveness = 0.95
	p.direction = nrm
	p.spread = 42.0
	p.initial_velocity_min = 1.2 if flesh else 2.0
	p.initial_velocity_max = 3.2 if flesh else 4.5
	p.gravity = Vector3(0, -9.0, 0) if flesh else Vector3(0, -4.0, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.1
	var q := QuadMesh.new()
	q.size = Vector2(0.12, 0.12) if flesh else Vector2(0.08, 0.08)
	if flesh:
		if _fx_blood_mat == null:
			_fx_blood_mat = _fx_particle_mat(Color(0.5, 0.05, 0.04, 0.9))
		q.material = _fx_blood_mat
	else:
		if _fx_dust_mat == null:
			_fx_dust_mat = _fx_particle_mat(Color(0.62, 0.58, 0.5, 0.5))
		q.material = _fx_dust_mat
	p.mesh = q
	p.position = pos
	add_child(p)
	get_tree().create_timer(p.lifetime + 0.2).timeout.connect(p.queue_free)
	if not flesh:
		_spawn_sparks(pos, nrm)

func _spawn_sparks(pos: Vector3, nrm: Vector3) -> void:
	if _fx_spark_mat == null:
		_fx_spark_mat = StandardMaterial3D.new()
		_fx_spark_mat.albedo_color = Color(1.0, 0.75, 0.35)
		_fx_spark_mat.emission_enabled = true
		_fx_spark_mat.emission = Color(1.0, 0.65, 0.25)
		_fx_spark_mat.emission_energy_multiplier = 3.0
		_fx_spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = true
	p.amount = 6
	p.lifetime = 0.26
	p.explosiveness = 1.0
	p.direction = nrm
	p.spread = 55.0
	p.initial_velocity_min = 3.0
	p.initial_velocity_max = 6.5
	p.gravity = Vector3(0, -12.0, 0)
	var q := QuadMesh.new()
	q.size = Vector2(0.035, 0.035)
	q.material = _fx_spark_mat
	p.mesh = q
	p.position = pos
	add_child(p)
	get_tree().create_timer(0.5).timeout.connect(p.queue_free)

## 弹孔：贴在命中表面的小暗片，8s 内收没；共享网格/材质，池上限 24
func _spawn_bullet_hole(pos: Vector3, nrm: Vector3) -> void:
	if _hole_mesh == null:
		_hole_mesh = QuadMesh.new()
		_hole_mesh.size = Vector2(0.09, 0.09)
		_hole_mat = StandardMaterial3D.new()
		_hole_mat.albedo_color = Color(0.05, 0.045, 0.04, 0.85)
		_hole_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_hole_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mi := MeshInstance3D.new()
	mi.mesh = _hole_mesh
	mi.material_override = _hole_mat
	add_child(mi)
	mi.global_position = pos + nrm * 0.01
	# QuadMesh 正面朝 +Z：look_at 目标取法线负向，让片面向外贴合表面；近垂直法线换备用上方向
	var up := Vector3.FORWARD if absf(nrm.dot(Vector3.UP)) > 0.99 else Vector3.UP
	mi.look_at(mi.global_position - nrm, up)
	while not _holes.is_empty() and not is_instance_valid(_holes.front()):
		_holes.pop_front()
	_holes.append(mi)
	if _holes.size() > 24:
		var old: Variant = _holes.pop_front()
		if is_instance_valid(old):
			old.queue_free()
	var tw := create_tween()
	tw.tween_interval(6.0)
	tw.tween_property(mi, "scale", Vector3.ONE * 0.01, 1.5)
	tw.tween_callback(mi.queue_free)

# ---------- 手雷 ----------
## 玩家 X 键投掷：刚体重力与实体碰撞负责弹道/弹跳，引信到点爆炸 AOE
var _grenades: Array = []
const BLAST_DECAL_MAX := 18
const BLAST_DECAL_LIFE := 16.0
var _blast_decals: Array[MeshInstance3D] = []
var _blast_scorch_tex: Texture2D = null

func throw_grenade(from: Vector3, dir: Vector3, cfg: Dictionary) -> void:
	var ball := RigidBody3D.new()
	ball.mass = 0.4
	ball.collision_layer = 16
	ball.collision_mask = 7   # 地形/障碍、房车、丧尸
	ball.continuous_cd = true
	var physics_mat := PhysicsMaterial.new()
	physics_mat.bounce = 0.35
	physics_mat.friction = 0.65
	ball.physics_material_override = physics_mat
	var col := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.09
	col.shape = shape
	ball.add_child(col)
	var mesh := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.09
	sm.height = 0.18
	mesh.mesh = sm
	mesh.material_override = _emis_mat(Color(0.16, 0.2, 0.14), 0.0)
	ball.add_child(mesh)
	ball.position = from
	add_child(ball)
	ball.linear_velocity = dir.normalized() * float(cfg.get("throw_speed", 16.0))
	_grenades.append({
		"node": ball,
		"fuse": float(cfg.get("fuse", 2.2)),
		"dmg": float(cfg.get("damage", 6.0)),
		"radius": float(cfg.get("radius", 6.0)),
	})

func _update_grenades(delta: float) -> void:
	if _grenades.is_empty():
		return
	for i in range(_grenades.size() - 1, -1, -1):
		var g: Dictionary = _grenades[i]
		g["fuse"] = float(g["fuse"]) - delta
		if float(g["fuse"]) <= 0.0:
			var node: RigidBody3D = g["node"]
			_explode_grenade(node.global_position, float(g["dmg"]), float(g["radius"]))
			node.queue_free()
			_grenades.remove_at(i)

## 爆炸结算：半径内丧尸距离衰减杀伤 + 爆闪火球 + 震屏 + 惊动尸群
func _explode_grenade(pos: Vector3, dmg: float, radius: float) -> void:
	for z in zombies:
		if not is_instance_valid(z):
			continue
		var d: float = z.global_position.distance_to(pos)
		if d <= radius:
			on_zombie_shot(z.on_shot(dmg * (1.0 - d / radius * 0.6), false, (z.global_position - pos).normalized()), false)
	_spawn_blast_scorch(pos, radius)
	# 爆闪火球：自发光球膨胀 + 强点光熄灭
	var flash := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.4
	sm.height = 0.8
	flash.mesh = sm
	flash.material_override = _emis_mat(Color(1.0, 0.62, 0.2), 8.0)
	flash.position = pos + Vector3(0, 0.4, 0)
	add_child(flash)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.6, 0.25)
	light.light_energy = 14.0
	light.omni_range = radius * 2.2
	light.position = pos + Vector3(0, 0.8, 0)
	add_child(light)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(flash, "scale", Vector3.ONE * radius * 0.55, 0.16)
	tw.tween_property(light, "light_energy", 0.0, 0.28)
	tw.chain().tween_callback(flash.queue_free)
	tw.tween_callback(light.queue_free)
	sfx.play3d("explosion_blast", pos, 0.96, 0.04, 7.0)
	add_trauma(0.5)
	alert_gunshot(pos)

## 爆炸后的地面焦痕：复用径向软边贴花思路，给手雷和爆尸自爆留下短暂可读的爆点。
## 贴地 PlaneMesh 原生位于 XZ 平面，不能 rotate_x(-90°)；数量封顶并自动淡出，避免尸潮连锁爆炸堆贴片。
func _spawn_blast_scorch(pos: Vector3, radius: float) -> void:
	var ground_y := ground_height(pos.x, pos.z)
	var decal := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	var diameter := radius * randf_range(1.55, 1.90)
	plane.size = Vector2(diameter, diameter * randf_range(0.72, 1.04))
	decal.mesh = plane
	decal.position = Vector3(pos.x, ground_y + 0.035, pos.z)
	decal.rotation.y = randf() * TAU
	decal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _blast_scorch_texture()
	mat.albedo_color = Color(1.0, 1.0, 1.0, 0.92)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 1.0
	mat.metallic = 0.0
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.render_priority = 2
	decal.material_override = mat
	add_child(decal)
	decal.tree_exited.connect(func() -> void: _blast_decals.erase(decal))
	_blast_decals.append(decal)
	while _blast_decals.size() > BLAST_DECAL_MAX:
		var old: MeshInstance3D = _blast_decals.pop_front()
		if is_instance_valid(old):
			old.queue_free()
	# Tween 绑定到贴花节点：数量上限提前释放旧贴花时，淡出补间会随节点一起终止。
	var tw := decal.create_tween()
	tw.tween_interval(BLAST_DECAL_LIFE)
	tw.tween_method(func(a: float) -> void: mat.albedo_color.a = a, 0.92, 0.0, 3.0)
	tw.tween_callback(decal.queue_free)

func _blast_scorch_texture() -> Texture2D:
	if _blast_scorch_tex != null:
		return _blast_scorch_tex
	var grad := Gradient.new()
	# 先固定首尾索引：add_point 会按 offset 插入并重排索引，后 set_color(1) 会误改中间色标。
	grad.set_color(0, Color(0.012, 0.009, 0.007, 0.94))
	grad.set_color(1, Color(0.0, 0.0, 0.0, 0.0))
	grad.add_point(0.38, Color(0.045, 0.027, 0.016, 0.84))
	grad.add_point(0.62, Color(0.16, 0.095, 0.045, 0.46))
	grad.add_point(0.82, Color(0.24, 0.18, 0.12, 0.16))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 128
	tex.height = 128
	_blast_scorch_tex = tex
	return tex

func zombie_bite(mul := 1.0) -> void:
	# 全局冷却：同一时刻只允许一只丧尸生效，避免多只叠加秒杀
	if game_over or bite_cd > 0.0:
		return
	bite_cd = 1.2
	var bite := (1.0 + minf(dist_km / 2.0, 3.0)) * mul
	if _has_passive("tang_tang"):
		bite *= 0.6
	# 低士气时反应迟钝，咬伤更重；高士气时配合更默契
	bite *= 2.0 - morale_factor()
	durability = maxf(0.0, durability - bite * armor_mult())
	add_trauma(0.12)
	hud.update_stats(self)

## 臃肿爆尸爆炸：复用榴弹的范围杀伤与火光，额外伤及房车与下车玩家
func zombie_explode(pos: Vector3, radius: float, dmg: float) -> void:
	if game_over:
		return
	_explode_grenade(pos, dmg, radius)
	if rv.global_position.distance_to(pos) < radius + RV_HALF_LENGTH:
		durability = maxf(0.0, durability - dmg * 0.55 * armor_mult())
		add_trauma(0.35)
	var pb := get_player_body()
	if pb != null and pb.global_position.distance_to(pos) < radius:
		pb.take_damage(dmg * 0.8, pos)
	hud.toast("臃肿爆尸炸开了！")
	hud.update_stats(self)

# ---------- 前方内容生成 ----------
func _update_frontier() -> void:
	var rvz := rv.global_position.z
	var pace := _pacing()
	var obs_gap: Array = pace.get("obstacle_spacing", [32.0, 68.0])
	var pick_gap: Array = pace.get("pickup_spacing", [30.0, 70.0])
	# 方舟防区（最后约 1km）保持道路通畅，不刷障碍/物资/幸存者
	var safe_z := rvz - (GOAL_KM - dist_km) * KMH_FACTOR + 250.0
	while obs_z > rvz - VIEW_AHEAD:
		if obs_z < safe_z:
			obs_z = safe_z - 1.0
			break
		_wseed(obs_z, 1)
		_spawn_obstacle(obs_z)
		obs_z -= randf_range(float(obs_gap[0]), float(obs_gap[1]))
	while pick_z > rvz - VIEW_AHEAD:
		if pick_z < safe_z:
			pick_z = safe_z - 1.0
			break
		_wseed(pick_z, 2)
		_spawn_pickup(pick_z)
		pick_z -= randf_range(float(pick_gap[0]), float(pick_gap[1]))
	while surv_z > rvz - VIEW_AHEAD:
		if surv_z < safe_z:
			surv_z = safe_z - 1.0
			break
		_wseed(surv_z, 3)
		_spawn_survivor(surv_z)
		surv_z -= randf_range(250.0, 450.0)
	while animal_z > rvz - VIEW_AHEAD:
		if animal_z < safe_z:
			animal_z = safe_z - 1.0
			break
		_wseed(animal_z, 8)
		_spawn_animal(animal_z)
		animal_z -= randf_range(180.0, 320.0)
	while lamp_z > rvz - VIEW_AHEAD:
		if lamp_z < safe_z:
			lamp_z = safe_z - 1.0
			break
		_wseed(lamp_z, 4)
		_spawn_lamp(lamp_z)
		lamp_z -= 55.0
	while scenery_z > rvz - VIEW_AHEAD:
		if scenery_z < safe_z:
			scenery_z = safe_z - 1.0
			break
		_wseed(scenery_z, 5)
		_spawn_scenery(scenery_z)
		scenery_z -= 12.0
	while _clutter_z > rvz - VIEW_AHEAD:
		if _clutter_z < safe_z:
			_clutter_z = safe_z - 1.0
			break
		_wseed(_clutter_z, 15)
		_spawn_road_clutter(_clutter_z)
		_clutter_z -= 9.0
	while grass_front > rvz - VIEW_AHEAD:
		if grass_front < safe_z:
			grass_front = safe_z - 1.0
			break
		_spawn_grass_patch(grass_front)
		grass_front -= GRASS_LEN
	while sign_z > rvz - VIEW_AHEAD:
		if sign_z < safe_z:
			sign_z = safe_z - 1.0
			break
		_spawn_milepost(sign_z)
		sign_z -= 50.0 * KMH_FACTOR
	while pole_z > rvz - VIEW_AHEAD:
		if pole_z < safe_z:
			pole_z = safe_z - 1.0
			_pole_prev.clear()
			break
		_wseed(pole_z, 7)
		_spawn_pole(pole_z)
		pole_z -= 48.0
	while bird_z > rvz - VIEW_AHEAD:
		if bird_z < safe_z:
			break
		_wseed(bird_z, 11)
		_spawn_bird_flock(bird_z)
		bird_z -= randf_range(260.0, 520.0)
	# 动态环境：路面塑料袋、远景烟柱、高空过境鸟群
	while _litter_z > rvz - VIEW_AHEAD:
		if _litter_z < safe_z:
			_litter_z = safe_z - 1.0
			break
		_wseed(_litter_z, 12)
		_spawn_litter(_litter_z)
		_litter_z -= randf_range(120.0, 260.0)
	while _smoke_z > rvz - VIEW_AHEAD:
		if _smoke_z < safe_z:
			_smoke_z = safe_z - 1.0
			break
		_wseed(_smoke_z, 13)
		_spawn_smoke_column(_smoke_z)
		_smoke_z -= randf_range(420.0, 820.0)
	while _sky_flock_z > rvz - VIEW_AHEAD:
		if _sky_flock_z < safe_z:
			_sky_flock_z = safe_z - 1.0
			break
		_wseed(_sky_flock_z, 14)
		_spawn_sky_flock(_sky_flock_z)
		_sky_flock_z -= randf_range(380.0, 760.0)
	# 可探索支路：哈希命中（与 junctions_in 同式）+ _jh(n+5000) 再筛——尽头 POI + 岔口前 180m 锈牌
	# 游标保持网格对齐：safe_z 截断时只 break 不改 _detour_z（车抵近终点后每帧一次空检查，无开销）
	while _detour_z > rvz - VIEW_AHEAD - DETOUR_SIGN_LEAD:
		if _detour_z < safe_z:
			break
		var dn := int(round(-_detour_z / JUNCTION_EVERY))
		if dn >= 1 and _jh(dn) <= 0.75 and _jh(dn + 2000) >= 0.28 and _jh(dn + 5000) < 0.35:
			_spawn_detour(dn, _detour_z)
		_detour_z -= JUNCTION_EVERY
	_update_branch_trails()
	# 聚落预告牌：town/gas 地点前 1.5km 路右立"前方 X 出口"绿牌（高速惯例，提前减速）
	while _place_sign_idx < _places.size():
		var sp: Dictionary = _places[_place_sign_idx]
		var st := String(sp.get("type", ""))
		var sz: float = rvz - (float(sp.get("km", 0.0)) - 1.5 - dist_km) * KMH_FACTOR
		if sz <= rvz - VIEW_AHEAD:
			break
		if st == "town" or st == "gas":
			_place_sign("前方 " + String(sp.get("name", "")) + " 1.5km", sz)
		_place_sign_idx += 1
	# 沿途聚落：按 data/world.json 固定里程生成
	while _place_idx < _places.size():
		var p: Dictionary = _places[_place_idx]
		var pz: float = rvz - (float(p.get("km", 0.0)) - dist_km) * KMH_FACTOR
		var ahead := LANDMARK_VIEW_AHEAD if String(p.get("type", "")) == "landmark" else VIEW_AHEAD
		if pz <= rvz - ahead:
			break
		_spawn_place(p, pz)
		_place_idx += 1
	# 小聚落填充：每 3-5km 一处（确定性），避开剧情地点 ±2.5km 与终点区
	while _hamlet_km > 0.0 and _hamlet_km < 664.0:
		var hz: float = rvz - (_hamlet_km - dist_km) * KMH_FACTOR
		if hz <= rvz - VIEW_AHEAD:
			break
		if not _hamlet_near_place(_hamlet_km):
			_spawn_hamlet(hz)
		_hamlet_km = _next_hamlet_km(_hamlet_km)
	# 叙事场景点：每 2.4-3.8km 一处手工小场景（翻车/检查站/营地/纪念点），避开剧情地点
	while _vignette_km < 664.0:
		var vz: float = rvz - (_vignette_km - dist_km) * KMH_FACTOR
		if vz <= rvz - VIEW_AHEAD:
			break
		if not _hamlet_near_place(_vignette_km):
			_spawn_vignette(vz, _vignette_idx)
		_vignette_idx += 1
		var iv: Array = _vignettes_cfg.get("interval_km", [2.4, 3.8])
		_vignette_km += lerpf(float(iv[0]), float(iv[1]), _jh(_vignette_idx * 13 + 3))
	# 清理身后
	for s in get_children():
		if s.is_in_group("consumable") and s.global_position.z > rvz + 40.0:
			s.queue_free()

## 按世界坐标派生种子：同一路段无论何时经过，生成结果完全一致（与调用顺序无关）
func _wseed(z: float, salt: int) -> void:
	seed(_world_seed + int(z * 16.0) + salt * 7919)

## 确定性 0..1 哈希（用于不依赖全局 RNG 的小装饰分布）
func _h1(z: float, salt: int) -> float:
	return fposmod(sin(z * 0.371 + float(salt) * 17.17) * 43758.5453, 1.0)

## --dump 调试：打印房车周边节点（name/位置），headless 跑 --jump=KM --dump 定位异常物
func _dump_nodes() -> void:
	# 只列 main 直接子节点（生成物都挂在 main 下），避免递归遍历 GLB 子树卡死
	var rp: Vector3 = rv.global_position
	for n in get_children():
		var n3 := n as Node3D
		if n3 == null:
			continue
		if n3 == terrain:
			# 地形逐 surface 打 AABB（全局），定位异常高几何
			for si in terrain.mesh.get_surface_count():
				var vs: PackedVector3Array = terrain.mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]
				var mn := Vector3(INF, INF, INF)
				var mx := Vector3(-INF, -INF, -INF)
				for v in vs:
					mn = mn.min(v)
					mx = mx.max(v)
				printt("TERR surf", si, "size", (mx - mn).round(), "min", mn.round(), "max", mx.round())
			continue
		var gp: Vector3 = n3.global_position
		if absf(gp.x - rp.x) < 800.0 and absf(gp.z - rp.z) < 900.0:
			var wa: AABB = n3.global_transform * _merged_aabb(n3)
			if wa.size.y > 8.0:
				var src: String = n3.scene_file_path
				var kids: Array = n3.get_children()
				var k0: String = "(leaf)"
				if not kids.is_empty():
					k0 = "%s/%s" % [(kids[0] as Node).name, (kids[0] as Node).get_class()]
				printt("TALL", n3.name, n3.get_class(), "pos", gp.round(), "size", wa.size.round(), "top_y", snappedf(wa.position.y + wa.size.y, 0.1), "src", src, "k0", k0, "grp", n3.get_groups())
				# 打印子树各部件的网格与局部坐标，识别生成器结构
				if wa.size.y > 30.0:
					for c in n3.get_children():
						var mi := c as MeshInstance3D
						if mi != null and mi.mesh != null:
							printt("  PART", mi.name, mi.mesh.get_class(), "lpos", mi.position.round(), "maabb", mi.get_aabb().size.round())

## 前方最近的 n 个地点：[[名字, 剩余 km], …]，HUD 旅程条用
func next_places(n: int) -> Array:
	var out: Array = []
	for p in _places:
		var remain: float = float(p.get("km", 0.0)) - dist_km
		if remain > -0.2:
			out.append([String(p.get("name", "")), maxf(remain, 0.0)])
			if out.size() >= n:
				break
	return out

## 沿途聚落（data/world.json）：按类型生成 + 路口立高速名牌
func _spawn_place(p: Dictionary, z: float) -> void:
	_wseed(z, 8)
	var ptype := String(p.get("type", ""))
	# town/gas 沿支路生成：支路末端落入湖/海时整条取消（建筑/物资/丧尸/到达牌都不进水里）
	if ptype == "town" or ptype == "gas":
		var pj0 := _place_junction(p)
		if not pj0.is_empty():
			var pe0 := _place_branch_end(pj0)
			if _in_water(pe0.x, pe0.z):
				return
	match ptype:
		"town":
			_town(z, _place_junction(p))
		"gas":
			_gas_station(z, _place_junction(p))
		"camp":
			_camp(z)
		"landmark":
			match String(p.get("kind", "rock")):
				"tower":
					_landmark_tower(p, z)
				"lighthouse":
					_landmark_lighthouse(p, z)
				_:
					_landmark_rock(p, z)
	# 聚落密度场：固定城镇/油站/营地周边提高游荡尸密度，野外仍由 zone_mult 压低
	_register_settlement(road_x(z), z, ptype)
	# 到达牌立支路对侧，避免遮挡岔口
	var pj := _place_junction(p)
	_place_sign(String(p.get("name", "")), z, -float(pj["side"]) if not pj.is_empty() else 1.0)

## 小镇：支路（_place_junction）斜出主路，楼群沿支路后半段两侧排开，车可一路开进镇中心
func _town(z: float, pj: Dictionary) -> void:
	var side := float(pj["side"])
	var dir := Vector3(side * sin(pj["ang"]), 0, -cos(pj["ang"])).normalized()
	var perp := Vector3(-dir.z, 0, dir.x)
	var org := Vector3(road_x(z) + side * (ROAD_HALF - 0.8), 0, z)
	var len := float(pj["len"])
	var n := 4 + randi() % 3
	for i in range(n):
		var sd := 1.0 if i % 2 == 0 else -1.0
		var bp: Vector3 = org + dir * (len * randf_range(0.5, 1.1)) + perp * (sd * randf_range(16.0, 24.0))
		# 废墟楼体宽（半宽可达 15m）：距主路 25m 内翻到支路另一侧，仍压路则舍弃
		if absf(bp.x - road_x(bp.z)) < 25.0:
			bp = org + dir * (len * randf_range(0.5, 1.1)) + perp * (-sd * randf_range(16.0, 24.0))
		if absf(bp.x - road_x(bp.z)) < 25.0:
			continue
		_place_scenery(BUILDING_SCENE, bp.x, bp.z, randf_range(8.0, 13.0))
	for i in range(2):
		var jp: Vector3 = org + dir * (len * randf_range(0.9, 1.15)) + perp * (_side() * randf_range(7.0, 10.0))
		_place_scenery(JUNK_SCENE, jp.x, jp.z, randf_range(2.4, 3.2))
	# 镇内探索：楼间搜刮箱 + 丧尸巡逻
	_loot_and_zombies(org + dir * (len * 0.75), 16.0, 2 + randi() % 2, 5 + randi() % 4)
	# 可交互搜刮点：支路旁的便利店与民宅（perp 指向随 side 翻转，用 outward 保证落在路肩外侧不压车道）
	var outward := perp * side
	var sx: float = org.x + dir.x * len * 0.62 + outward.x * 7.0
	var sz: float = org.z + dir.z * len * 0.62 + outward.z * 7.0
	_spawn_loot_point("store", sx, sz)
	var hx: float = org.x + dir.x * len * 0.92 - outward.x * 8.0
	var hz: float = org.z + dir.z * len * 0.92 - outward.z * 8.0
	_spawn_loot_point("house", hx, hz)

## 聚落可探索内容：c 个搜刮箱（walkable 步行可拾取，×2.5 奖励）+ zn 只丧尸，散布 center 半径 r 内
func _loot_and_zombies(center: Vector3, r: float, c: int, zn: int) -> void:
	var pace := _pacing()
	if c > 0:
		c = maxi(1, roundi(float(c) * float(pace.get("loot_mult", 1.0))))
	zn = maxi(0, roundi(float(zn) * float(pace.get("place_zombie_mult", 1.0))))
	for i in range(c):
		var kp: Vector3 = center + Vector3(randf_range(-r, r), 0, randf_range(-r, r))
		_loot_box(kp.x, kp.z)
	for i in range(zn):
		var zp: Vector3 = center + Vector3(randf_range(-r, r), 0, randf_range(-r, r))
		var zb := _make_zombie_body()
		zb.position = Vector3(zp.x, ground_height(zp.x, zp.z) + 0.03, zp.z)
		add_child(zb)
		zb.setup(self)
		zombies.append(zb)

## 单个搜刮箱（聚落门口等精准点位用；随机 roll 物资类型）
func _loot_box(x: float, z: float) -> void:
	var p := Node3D.new()
	p.set_script(PICKUP_SCRIPT)
	p.add_to_group("consumable")
	p.add_to_group("pickup")
	var roll := randf()
	p.kind = "fuel" if roll < 0.28 else ("food" if roll < 0.5 else ("water" if roll < 0.66 else ("ammo" if roll < 0.82 else ("materials" if roll < 0.92 else "repair"))))
	p.walkable = true
	p.boost = 2.5
	p.position = Vector3(x, ground_height(x, z), z)
	add_child(p)

# ---------- 可交互搜刮点（步行 E 搜刮） ----------
## 在废弃车辆/便利店/民宅旁放一个可搜刮点；物资按 world.json loot 表加权生成
func _spawn_loot_point(kind: String, x: float, z: float, branch_id := "") -> Node3D:
	var cfg: Dictionary = _loot_cfg.get(kind, {})
	if cfg.is_empty() or _in_water(x, z):
		return null
	var entries: Array = cfg.get("entries", [])
	if entries.is_empty():
		return null
	var rolls: Array = cfg.get("rolls", [2, 2])
	var mult := float(_pacing().get("loot_mult", 1.0))
	var n := maxi(1, roundi(randi_range(int(rolls[0]), int(rolls[1])) * mult))
	var contents: Array = []
	for i in n:
		var e := _weighted_loot(entries)
		if e.is_empty():
			continue
		var amt := maxi(1, roundi(randi_range(int(e.get("min", 1)), int(e.get("max", 1))) * mult))
		var tlabel := String(e.get("label", ""))
		var merged := false
		for it in contents:
			if String(it["kind"]) == String(e["kind"]) and String(it.get("label", "")) == tlabel:
				it["amount"] = int(it["amount"]) + amt
				merged = true
				break
		if not merged:
			contents.append({"kind": String(e["kind"]), "label": tlabel, "amount": amt})
	var p = Node3D.new()
	p.set_script(LOOT_SCRIPT)
	p.add_to_group("consumable")
	p.position = Vector3(x, ground_height(x, z), z)
	add_child(p)
	p.setup(kind, String(cfg.get("label", kind)), contents)
	if branch_id != "":
		p.set_meta("branch_id", branch_id)
	return p

## 按权重抽一条 loot 表项
func _weighted_loot(entries: Array) -> Dictionary:
	var total := 0.0
	for e in entries:
		total += float(e.get("w", 1.0))
	if total <= 0.0:
		return {}
	var roll := randf() * total
	for e in entries:
		roll -= float(e.get("w", 1.0))
		if roll <= 0.0:
			return e
	return entries[-1]

## 按支路 id 找当前仍存在的搜刮点；供截帧自检和后续状态同步使用。
func _find_branch_loot_point(jid: String) -> Node:
	if jid == "":
		return null
	for p in get_tree().get_nodes_in_group("loot_point"):
		if is_instance_valid(p) and p.has_meta("branch_id") \
				and String(p.get_meta("branch_id", "")) == jid:
			return p
	return null

## 距离最近的搜刮点（步行且未开面板时）
func _nearest_loot_point(pb: Node3D) -> Node:
	var radius := float(_survival_cfg.get("search", {}).get("radius", 4.5))
	var best: Node = null
	var best_d := radius
	for p in get_tree().get_nodes_in_group("loot_point"):
		if not is_instance_valid(p):
			continue
		var d: float = (p as Node3D).global_position.distance_to(pb.global_position)
		if d < best_d:
			best_d = d
			best = p
	return best

## 下车交互：提示 + 按住 E 读条（3s）→ 搜刮面板；走远自动收起
func _update_loot_interaction(delta: float) -> void:
	var pb := get_player_body()
	if pb == null or int(pb.get("mode")) != 0:
		if _loot_target != null and not looting:
			_loot_target = null
			hud.set_interact_prompt("")
		_return_hint_active = false
		_loot_hold = 0.0
		return
	var radius := float(_survival_cfg.get("search", {}).get("radius", 4.5))
	if looting:
		var le := is_key("interact")
		if le and not _loot_e:
			close_loot()
			_loot_e = le
			return
		_loot_e = le
		if _loot_target == null or not is_instance_valid(_loot_target) \
				or (_loot_target as Node3D).global_position.distance_to(pb.global_position) > radius + 2.0:
			close_loot()
		return
	var near = _nearest_loot_point(pb)
	if near != _loot_target:
		_loot_target = near
		_loot_hold = 0.0
	var cur := "" if _loot_target == null else _loot_prompt(String(_loot_target.label), 0.0)
	if near != _loot_target or hud.interact_label.text != cur:
		hud.set_interact_prompt(cur)
	var e := is_key("interact") or _loot_autohold
	if _loot_target == null:
		_loot_hold = 0.0
		_loot_e = e
		_update_return_hint(pb)
		return
	var label := String(_loot_target.label)
	if _shot_loot_bar > 0.0:
		# 截帧验收：把读条固定在某档，只出提示条不弹面板
		hud.set_interact_prompt("" if _over_carry else _loot_prompt(label, _shot_loot_bar))
		_loot_e = true
		return
	if e and _over_carry:
		# 负重已满：读条不启动，直接给出可执行的解法（回营地卸货）
		_loot_hold = 0.0
		hud.set_interact_prompt(_loot_prompt(label, 0.0))
		_loot_e = e
		return
	if e:
		# 贴脸丧尸会打断读条：站着翻箱子被摸到就该付出代价
		for z in zombies:
			if is_instance_valid(z) and not z.dead and (z as Node3D).global_position.distance_to(pb.global_position) < loot_break_dist():
				if _loot_hold > 0.2:
					hud.toast("搜刮被打断：丧尸贴到身上了")
				_loot_hold = 0.0
				hud.set_interact_prompt(_loot_prompt(label, 0.0))
				_loot_e = e
				return
		_loot_hold += delta
		# 读条期间每 LOOT_NOISE_STEP 秒出一次声：翻箱倒柜的动静会把附近丧尸引过来
		_loot_noise_t -= delta
		if _loot_noise_t <= 0.0:
			_loot_noise_t = LOOT_NOISE_STEP
			var npos: Vector3 = (_loot_target as Node3D).global_position
			var npulse := float(_survival_cfg.get("search", {}).get("noise", 55.0)) * 0.55
			for z in zombies:
				if is_instance_valid(z):
					z.on_engine_noise(npos, npulse)
		var p := clampf(_loot_hold / LOOT_HOLD, 0.0, 1.0)
		hud.set_interact_prompt(_loot_prompt(label, p))
		if _loot_hold >= LOOT_HOLD:
			_loot_hold = 0.0
			open_loot(_loot_target)
	else:
		# 松手回退：读条不是一键完成，被丧尸逼退就得重新开始
		_loot_hold = maxf(0.0, _loot_hold - delta * 2.0)
		hud.set_interact_prompt(_loot_prompt(label, _loot_hold / LOOT_HOLD))
	_loot_e = e

## 搜刮提示文案：超重时直接说清"为什么按了没用"，否则给这类点位名与读条档位
func _loot_prompt(label: String, p: float) -> String:
	var k := key_name("interact")
	if _over_carry:
		return "%s 搜刮 %s · 负重已满 %d/%d（回营地卸货）" % [k, label, int(carry_weight()), int(weight_cap())]
	if p > 0.01:
		return "%s 搜刮 %s  %s %d%%" % [k, label, _hold_bar(p), int(p * 100.0)]
	return "%s 搜刮 %s" % [k, label]

## 读条进度条：纯 ASCII，避免缺字形
func _hold_bar(p: float) -> String:
	var filled := clampi(roundi(p * 10.0), 0, 10)
	return "[" + "#".repeat(filled) + "-".repeat(10 - filled) + "]"

## 打开搜刮：耗时 + 耗油 + 噪音惊动附近丧尸（读条已在交互里完成，这里结算代价）
func open_loot(p) -> void:
	if looting or not is_instance_valid(p) or p.items.is_empty():
		return
	if carry_weight() > weight_cap():
		hud.toast("负重已满 %d/%d：回营地卸货再搜刮" % [int(carry_weight()), int(weight_cap())])
		return
	looting = true
	_loot_target = p
	var s: Dictionary = _survival_cfg.get("search", {})
	_advance_hours(float(s.get("hours", 0.5)))
	var spent := float(s.get("fuel", 1.5))
	fuel = maxf(0.0, fuel - spent)
	var noise := float(s.get("noise", 55.0))
	for z in zombies:
		if is_instance_valid(z):
			z.on_engine_noise((p as Node3D).global_position, noise)
	risk_mult = maxf(risk_mult, 1.25)
	_risk_t = maxf(_risk_t, 20.0)
	if _loot_autohold:
		var hunting := 0
		for z in zombies:
			if is_instance_valid(z) and z.is_hunting():
				hunting += 1
		print("[LOOTTEST] open ok items=%d zombies=%d hunting=%d fuel=%.1f" % [p.items.size(), zombies.size(), hunting, fuel])
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.set_interact_prompt("")
	_loot_head = "%s · 搜刮消耗 %.0f 燃料" % [String(p.label), spent]
	hud.show_loot(_loot_head, p.items)
	hud.update_stats(self)
	sfx.play("pickup")

## HUD 单件拿取
func take_loot(idx: int) -> void:
	if not looting or not is_instance_valid(_loot_target):
		return
	var items: Array = _loot_target.items
	if idx < 0 or idx >= items.size():
		return
	var it: Dictionary = items[idx]
	_grant(String(it["kind"]), float(it["amount"]), (1.5 if _has_passive("ye_lan") else 1.0) * pet_loot_mult())
	_tutorial_looted = true
	items.remove_at(idx)
	if items.is_empty():
		_notify_branch_loot_depleted(_loot_target)
		_loot_target.queue_free()
		close_loot()
	else:
		hud.update_loot(_loot_head, items)

## HUD 全部拿取
func take_loot_all() -> void:
	if not looting or not is_instance_valid(_loot_target):
		return
	var mult := (1.5 if _has_passive("ye_lan") else 1.0) * pet_loot_mult()
	for it in _loot_target.items:
		_grant(String(it["kind"]), float(it["amount"]), mult)
	_tutorial_looted = true
	_notify_branch_loot_depleted(_loot_target)
	_loot_target.items.clear()
	_loot_target.queue_free()
	close_loot()

## 荒野支路物资拿空后，把对应灯杆标记为熄灭；普通室内搜刮点无 branch_id，不受影响。
func _notify_branch_loot_depleted(loot: Node) -> void:
	if loot == null or not is_instance_valid(loot) or not loot.has_meta("branch_id"):
		return
	var jid := String(loot.get_meta("branch_id", ""))
	if jid != "":
		_mark_branch_supply_depleted(jid)

func close_loot() -> void:
	if not looting:
		return
	looting = false
	_loot_target = null
	hud.hide_loot()
	hud.set_interact_prompt("")
	if combat_active:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

## 负重：物资按单位重量折算（建材最沉、弹药最轻），上限随队伍人数小幅提升
func carry_weight() -> float:
	return food * float(WEIGHT_PER["food"]) + water * float(WEIGHT_PER["water"]) \
		+ materials * float(WEIGHT_PER["materials"]) + parts * float(WEIGHT_PER["parts"]) \
		+ ammo_reserve * float(WEIGHT_PER["ammo"])

func weight_cap() -> float:
	return 160.0 + float(crew) * 15.0

## 超重惩罚：步行/冲刺线性掉速（最多 -35%），并缓存给 HUD 与搜刮守卫
func _update_carry() -> void:
	var w := carry_weight()
	var cap := maxf(1.0, weight_cap())
	_over_carry = w > cap
	var over := w / cap
	move_mult = 1.0 if over <= 1.0 else clampf(1.0 - (over - 1.0) * 0.5, 0.65, 1.0)

## 岔路口抉择：150m 外先预告支路，55m 内接受 1/2 抉择 —— 1 绕进支路（风险↑60s）/ 2 直行通过（风险回落 45s）
## 十字路口（kind=1）不参与：路还在，照常直行；抉择只针对"要不要为补给/聚落多绕一段土路"
func _update_junction_choice(delta: float) -> void:
	if _risk_t > 0.0:
		_risk_t -= delta
		if _risk_t <= 0.0:
			risk_mult = 1.0
	if game_over or story_active or parked or rv == null or combat_active:
		return
	var rvz := rv.global_position.z
	var cand: Dictionary = {}
	var js: Array = junctions_in(rvz + 2.0, rvz - JUNCTION_CHOICE_SCAN)
	for j in js:
		if int(j.get("kind", 1)) != 0:
			continue
		var jid := String(j.get("id", ""))
		if jid != "" and _junction_done.has(jid):
			continue
		var jz := float(j.get("z", 0.0))
		if jz <= rvz + 1.0 and jz >= rvz - JUNCTION_CHOICE_SCAN:
			if cand.is_empty() or jz > float(cand.get("z", 0.0)):
				cand = j
	if cand.is_empty():
		if _junction_cur != 0.0 and hud != null:
			hud.set_interact_prompt("")
		_junction_cur = 0.0
		return
	var cand_z := float(cand.get("z", 0.0))
	var cand_id := String(cand.get("id", snappedf(cand_z, 1.0)))
	var is_settlement := bool(cand.get("settlement", false))
	var place_name := String(cand.get("name", ""))
	_junction_cur = cand_z
	if _junction_dbg:
		_jdbg_t -= delta
		if _jdbg_t <= 0.0:
			_jdbg_t = 1.0
			print("[JUNC] rvz=%.1f cand=%.1f ahead=%.1f settle=%s risk=%.2f done=%d" % [
				rvz, cand_z, rvz - cand_z, is_settlement, risk_mult, _junction_done.size()])
	var ahead := maxf(0.0, rvz - cand_z)
	var can_pick := ahead <= JUNCTION_PICK_RANGE
	var k1 := false
	var k2 := false
	var pick := 0
	if can_pick:
		k1 = Input.is_physical_key_pressed(KEY_1) or Input.is_key_pressed(KEY_1)
		k2 = Input.is_physical_key_pressed(KEY_2) or Input.is_key_pressed(KEY_2)
		if k1 and not _j_down:
			pick = 1
		elif k2 and not _j_down:
			pick = 2
	_j_down = k1 or k2
	if _junction_pick > 0 and can_pick:
		pick = _junction_pick
		_junction_pick = 0
	if pick == 1:
		_junction_done[cand_id] = true
		var end_pos: Vector3 = cand.get("end", Vector3.INF)
		if not is_settlement and end_pos.x < INF:
			# 土路场景流式生成时可能已预置终点营地；这里走同一幂等入口，未生成时（如直接抉择）补建。
			# 聚落岔路的物资/静态尸由 _town/_gas_station 自己生成，不能再往镇中心塞废车。
			_ensure_branch_supply(cand_id, end_pos, bool(cand.get("loop", false)))
		risk_mult = 1.5
		_risk_t = 60.0
		print("[JUNCPICK] detour id=%s z=%.1f end=(%.1f,%.1f) settlement=%s risk=%.2f loots=%d" % [
			cand_id, cand_z, end_pos.x, end_pos.z, is_settlement, risk_mult,
			get_tree().get_nodes_in_group("loot_point").size()])
		if is_settlement:
			hud.toast("转入%s：可搜刮聚落物资，尸群更密（60s）" % (place_name if place_name != "" else "聚落支路"))
		else:
			hud.toast("绕进支路：尽头标出补给点，尸群更密（60s）")
		hud.set_interact_prompt("")
		return
	if pick == 2:
		_junction_done[cand_id] = true
		risk_mult = 0.85
		_risk_t = 45.0
		print("[JUNCPICK] safe id=%s z=%.1f risk=%.2f" % [cand_id, cand_z, risk_mult])
		hud.toast("直行通过：稳（45s）")
		hud.set_interact_prompt("")
		return
	var lead_name := place_name if place_name != "" else ("聚落" if is_settlement else "土路")
	if ahead > JUNCTION_PICK_RANGE:
		hud.set_interact_prompt("前方%s岔口 %dm：支路尽头可能有补给，接近后按 1 绕路 / 2 直行" % [lead_name, int(ahead)])
	elif is_settlement:
		hud.set_interact_prompt("%s岔口 %dm：1 转入聚落搜刮（危险↑）  2 直行通过（稳）" % [lead_name, int(ahead)])
	else:
		hud.set_interact_prompt("岔路口 %dm：1 绕进支路找补给（危险↑）  2 直行通过（稳）" % int(ahead))

## 驻车且未开设施面板时，把最近的土路/聚落岔口转成“下车步行探索”提示。
## 行驶中的 1/2 抉择由 _update_junction_choice 负责；驻车后该函数会提前 return，避免旧提示停在“按 1”。
func _update_parked_branch_hint() -> void:
	if hud == null:
		return
	if not parked or combat_active or story_active or game_over or facilities_visible:
		if _parked_branch_hint_id != "":
			_parked_branch_hint_id = ""
			hud.set_interact_prompt("")
		return
	var rvz := rv.global_position.z
	var best: Dictionary = {}
	var best_abs := INF
	for j in junctions_in(rvz + 20.0, rvz - PARKED_BRANCH_HINT_RANGE):
		if int(j.get("kind", 1)) == 1:
			continue
		var jz := float(j.get("z", 0.0))
		var dz := jz - rvz  # 负=车头前方，正=车后
		if dz > 18.0 or dz < -PARKED_BRANCH_HINT_RANGE:
			continue
		var ad := absf(dz)
		if ad < best_abs:
			best_abs = ad
			best = j
	if best.is_empty():
		if _parked_branch_hint_id != "":
			_parked_branch_hint_id = ""
			hud.set_interact_prompt("")
		return
	var jid := String(best.get("id", ""))
	var is_settlement := bool(best.get("settlement", false))
	var is_loop := bool(best.get("loop", false))
	var place_name := String(best.get("name", ""))
	var lead := place_name if place_name != "" else ("聚落" if is_settlement else "土路")
	var action := "点「上下车」下车" if DisplayServer.is_touchscreen_available() else "按 %s 下车" % key_name("combat")
	var goal := "进入聚落搜刮" if is_settlement else ("沿反光桩走回接土路" if is_loop else "沿反光桩寻找尽头补给")
	var text := "%s岔口旁 · %s，%s" % [lead, action, goal]
	if _parked_branch_hint_id != jid or hud.interact_label.text != text:
		_parked_branch_hint_id = jid
		hud.set_interact_prompt(text)
		print("[BRANCHHINT] id=%s dz=%.1f settlement=%s loop=%s" % [
			jid, best.get("z", 0.0) - rvz, is_settlement, is_loop])

## 步行离车过远且附近没有搜刮点时，提示撤回房车；搜刮提示优先级更高。
func _update_return_hint(pb: Node3D) -> void:
	if hud == null or rv == null or not parked or looting:
		return
	var to_rv: Vector3 = rv.global_position - pb.global_position
	to_rv.y = 0.0
	var dist := to_rv.length()
	if dist < ONFOOT_RETURN_HINT_RANGE:
		if _return_hint_active:
			_return_hint_active = false
			hud.set_interact_prompt("")
		return
	var yaw := float(pb.get("aim_yaw"))
	var local_dir: Vector3 = Basis(Vector3.UP, yaw).inverse() * to_rv
	var bearing := atan2(local_dir.x, -local_dir.z)
	var dir_names := ["前方", "右前方", "右侧", "右后方", "后方", "左后方", "左侧", "左前方"]
	var dir_idx := wrapi(roundi(bearing / (PI * 0.25)), 0, dir_names.size())
	var action := "点「上下车」返回车内" if DisplayServer.is_touchscreen_available() else "按 %s 返回车内" % key_name("combat")
	var text := "%s · 房车在%s %dm" % [action, dir_names[dir_idx], int(round(dist))]
	if not _return_hint_active:
		_return_hint_active = true
		print("[RETURNHINT] dist=%.1f dir=%s" % [dist, dir_names[dir_idx]])
	if hud.interact_label.text != text:
		hud.set_interact_prompt(text)

## 通用资源入库（搜刮/拾取共用）
func _grant(kind: String, amount: float, mult := 1.0) -> void:
	var g := amount * mult
	match kind:
		"fuel":
			fuel = minf(fuel_cap(), fuel + g)
			hud.toast("+%d 燃料" % int(g))
		"food":
			food += g
			hud.toast("+%d 食物" % int(g))
		"water":
			water += g
			hud.toast("+%d 饮水" % int(g))
		"materials":
			materials += g
			hud.toast("+%d 建材" % int(g))
		"parts":
			parts += g
			hud.toast("+%d 零件" % int(g))
		"ammo":
			ammo_reserve += g
			hud.toast("+%d 备弹" % int(g))
		"repair":
			durability = minf(100.0, durability + g)
			hud.toast("+%d 车况" % int(g))
	hud.update_stats(self)

## 下一个小聚落里程：km_range 内确定性随机步进
func _next_hamlet_km(km: float) -> float:
	var kr: Array = _hamlet_cfg.get("km_range", [3.0, 5.0])
	return km + lerpf(float(kr[0]), float(kr[1]), _jh(int(km * 16.0) + 43))

## 登记一个局部聚落密度场；野外刷怪以主路为轴，镇区/村庄/油站附近形成可预期的尸群聚集
func _register_settlement(x: float, z: float, kind: String) -> void:
	var mults: Dictionary = _threat_cfg.get("settlement_mult", {})
	var radii: Dictionary = _threat_cfg.get("settlement_radius", {})
	if not mults.has(kind):
		return
	_settlement_centers.append({
		"x": x, "z": z, "kind": kind,
		"r": float(radii.get(kind, 70.0)),
		"mult": float(mults[kind]),
	})

## 聚落密度倍率：场边缘回到 1.0（不额外加成），中心按类型升到村庄/城镇/城区档位
func settlement_mult_at(x: float, z: float) -> float:
	var best := 1.0
	for s in _settlement_centers:
		var r := float(s.get("r", 0.0))
		if r <= 0.0:
			continue
		var dx := x - float(s.get("x", 0.0))
		var dz := z - float(s.get("z", 0.0))
		var d2 := dx * dx + dz * dz
		if d2 >= r * r:
			continue
		var d := sqrt(d2)
		var w := 1.0 - smoothstep(r * 0.35, r, d)
		best = maxf(best, lerpf(1.0, float(s.get("mult", 1.0)), w))
	return best

## 是否与剧情地点太近（±avoid_place_km 内避让）
func _hamlet_near_place(km: float) -> bool:
	var avoid := float(_hamlet_cfg.get("avoid_place_km", 2.5))
	for p in _places:
		if absf(float(p.get("km", 0.0)) - km) < avoid:
			return true
	return false

## 小聚落分派：按景观带选镇/村/景区，立预告牌（确定性）
func _spawn_hamlet(z: float) -> void:
	_wseed(z, 11)
	var zone := zone_at(z)
	if zone == "city":
		return  # 城区楼群已密，不再叠小镇
	var kind := "town"
	var roll := randf()
	if zone == "lake" or zone == "coast" or zone == "mountain":
		kind = "scenic" if roll < 0.55 else "town"
	elif zone == "plain":
		kind = "village" if roll < 0.5 else "town"
	else:  # forest / hills
		kind = "scenic" if roll < 0.2 else ("village" if roll < 0.55 else "town")
	var pool: Array = _hamlet_cfg.get("names_" + kind, [])
	if pool.is_empty():
		return
	var hname := String(pool[randi() % pool.size()])
	var side := _side()
	var center_off := 28.0 if kind == "village" else (22.0 if kind == "scenic" else 0.0)
	_register_settlement(road_x(z) + side * center_off, z, kind)
	if kind == "town":
		_hamlet_town(z)
	elif kind == "village":
		_hamlet_village(z, side)
	else:
		_hamlet_scenic(z, side)
	# 预告牌：镇/村蓝底、景区棕底，立来车方向前 180m 同侧路肩
	var scol := Color(0.55, 0.38, 0.18) if kind == "scenic" else Color(0.16, 0.32, 0.6)
	_place_detour_sign(hname, z + DETOUR_SIGN_LEAD, side, scol)

## 小镇：跨路两侧各 4-5 栋临街楼，一栋带店铺招牌 + 门口搜刮箱
func _hamlet_town(z: float) -> void:
	for sd in [-1.0, 1.0]:
		var n := 4 + randi() % 2
		var shop_i := randi() % n
		for i in range(n):
			var bz := z - 50.0 + i * randf_range(22.0, 28.0) + randf_range(-4.0, 4.0)
			var bx: float = road_x(bz) + sd * randf_range(22.0, 27.0)
			_place_scenery(BUILDING_SCENE, bx, bz, randf_range(7.0, 12.0))
			if i == shop_i:
				var shops: Array = _hamlet_cfg.get("shops", ["便利店"])
				_shop_sign(bx, bz, sd, String(shops[randi() % shops.size()]))
				_loot_box(bx - sd * 4.5, bz + randf_range(-2.0, 2.0))
				_spawn_loot_point("store", bx - sd * 7.0, bz + randf_range(-3.0, 3.0))
	_loot_and_zombies(Vector3(road_x(z), 0, z), 18.0, 0, 4 + randi() % 4)

## 村庄：side 侧 2-3 栋农舍 + 两块农田，丧尸 1-2
func _hamlet_village(z: float, side: float) -> void:
	var n := 2 + randi() % 2
	for i in range(n):
		var hx := road_x(z) + side * randf_range(24.0, 40.0)
		var hz := z + randf_range(-28.0, 28.0)
		_make_farmhouse(hx, hz, side)
		if i == 0:
			_loot_box(hx - side * 3.4, hz + randf_range(-1.5, 1.5))
			_spawn_loot_point("house", hx - side * 6.0, hz + randf_range(-3.0, 3.0))
	_make_farmland(road_x(z) + side * randf_range(24.0, 34.0), z + randf_range(-16.0, 16.0), randf_range(14.0, 20.0), randf_range(10.0, 14.0))
	_make_farmland(road_x(z) - side * randf_range(28.0, 45.0), z + randf_range(-22.0, 22.0), randf_range(18.0, 26.0), randf_range(12.0, 16.0))
	_loot_and_zombies(Vector3(road_x(z) + side * 28.0, 0, z), 16.0, 0, 1 + randi() % 2)

## 景区：停车场 + 售票亭（亭后有箱） + 观景台，沿景侧一字排开
func _hamlet_scenic(z: float, side: float) -> void:
	_make_parking_lot(road_x(z) + side * 16.0, z, side)
	_make_ticket_booth(road_x(z - 9.0) + side * randf_range(20.0, 24.0), z - 9.0, side)
	_make_viewpoint(road_x(z + 4.0) + side * randf_range(36.0, 44.0), z + 4.0, side)
	_loot_and_zombies(Vector3(road_x(z) + side * 22.0, 0, z), 14.0, 0, randi() % 3)

## 白墙红瓦农舍，正面朝路
func _make_farmhouse(x: float, z: float, side: float) -> void:
	var root := Node3D.new()
	root.add_to_group("consumable")
	root.position = Vector3(x, ground_height(x, z), z)
	root.rotation.y = -side * PI * 0.5
	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(5.0, 3.2, 4.2)
	body.mesh = bm
	body.position = Vector3(0, 1.6, 0)
	body.material_override = _mat(Color(0.88, 0.86, 0.8))
	root.add_child(body)
	var roof := MeshInstance3D.new()
	var rm := PrismMesh.new()
	rm.size = Vector3(5.6, 1.6, 4.8)
	roof.mesh = rm
	roof.position = Vector3(0, 4.0, 0)
	roof.material_override = _mat(Color(0.62, 0.25, 0.18))
	root.add_child(roof)
	var door := MeshInstance3D.new()
	var dm := BoxMesh.new()
	dm.size = Vector3(1.0, 2.1, 0.08)
	door.mesh = dm
	door.position = Vector3(0, 1.05, 2.12)
	door.material_override = _mat(Color(0.3, 0.2, 0.12))
	root.add_child(door)
	_solid_box(root, Vector3(5.0, 3.2, 4.2), Vector3(0, 1.6, 0))
	add_child(root)

## 农田：土色底 + 绿色田垄（纯视觉）；土面按地面网格贴合，坡地上不再整块悬空露硬边
func _make_farmland(x: float, z: float, w: float, d: float) -> void:
	var root := Node3D.new()
	root.add_to_group("consumable")
	root.position = Vector3(x, 0.0, z)
	var nx := 4
	var nz := 4
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for iz in nz + 1:
		for ix in nx + 1:
			var px := -w * 0.5 + w * float(ix) / float(nx)
			var pz := -d * 0.5 + d * float(iz) / float(nz)
			verts.append(Vector3(px, ground_height(x + px, z + pz) + 0.03, pz))
			normals.append(Vector3.UP)
	for iz in nz:
		for ix in nx:
			var a := iz * (nx + 1) + ix
			indices.append_array(PackedInt32Array([a, a + 1, a + nx + 2, a, a + nx + 2, a + nx + 1]))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normals
	arr[Mesh.ARRAY_INDEX] = indices
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var soil := MeshInstance3D.new()
	soil.mesh = am
	soil.material_override = _mat(Color(0.45, 0.34, 0.2))
	root.add_child(soil)
	var ridge_mat := _mat(Color(0.38, 0.52, 0.22))
	var rows := int(d / 1.6)
	for i in range(rows):
		var ridge := MeshInstance3D.new()
		var rm := BoxMesh.new()
		rm.size = Vector3(w - 1.0, 0.14, 0.5)
		ridge.mesh = rm
		var rz := -d * 0.5 + 0.8 + float(i) * 1.6
		ridge.position = Vector3(0.0, ground_height(x, z + rz) + 0.11, rz)
		ridge.material_override = ridge_mat
		root.add_child(ridge)
	add_child(root)

## 景区停车场：沥青面 + 车位线 + 废弃车 1-2
func _make_parking_lot(x: float, z: float, side: float) -> void:
	var root := Node3D.new()
	root.add_to_group("consumable")
	root.position = Vector3(x, ground_height(x, z) + 0.05, z)
	var pad := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(12.0, 0.06, 10.0)
	pad.mesh = pm
	pad.material_override = _mat(Color(0.25, 0.25, 0.27))
	root.add_child(pad)
	for i in range(5):
		var line := MeshInstance3D.new()
		var lm := BoxMesh.new()
		lm.size = Vector3(0.12, 0.02, 4.5)
		line.mesh = lm
		line.position = Vector3(-3.6 + i * 2.4, 0.04, side * 2.5)
		line.material_override = _mat(Color(0.9, 0.9, 0.88))
		root.add_child(line)
	add_child(root)
	var ncar := 1 + randi() % 2
	for i in range(ncar):
		var cx := x - 2.4 + i * 4.8
		var cz := z + side * 2.5
		_wreck_solid(WCAR_SCENE, 1.0, Vector3(2.8, 1.75, 4.05), Vector3(0, 1.43, 0), Vector3(cx, 0, cz), side * PI * 0.5 + randf_range(-0.2, 0.2))

## 景区售票亭：米黄小屋 + 窗口 + 挑檐，亭后有搜刮箱
func _make_ticket_booth(x: float, z: float, side: float) -> void:
	var root := Node3D.new()
	root.add_to_group("consumable")
	root.position = Vector3(x, ground_height(x, z), z)
	root.rotation.y = -side * PI * 0.5
	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(2.4, 2.6, 2.2)
	body.mesh = bm
	body.position = Vector3(0, 1.3, 0)
	body.material_override = _mat(Color(0.82, 0.76, 0.62))
	root.add_child(body)
	var win := MeshInstance3D.new()
	var wm := BoxMesh.new()
	wm.size = Vector3(1.2, 0.9, 0.06)
	win.mesh = wm
	win.position = Vector3(0, 1.45, 1.12)
	win.material_override = _mat(Color(0.2, 0.16, 0.12))
	root.add_child(win)
	var eave := MeshInstance3D.new()
	var em := BoxMesh.new()
	em.size = Vector3(3.2, 0.12, 3.0)
	eave.mesh = em
	eave.position = Vector3(0, 2.75, 0)
	eave.material_override = _mat(Color(0.5, 0.28, 0.18))
	root.add_child(eave)
	_solid_box(root, Vector3(2.4, 2.6, 2.2), Vector3(0, 1.3, 0))
	add_child(root)
	_loot_box(x + side * 2.0, z - 1.6)

## 景区观景台：木平台 + 角柱 + 三边栏杆，朝景侧
func _make_viewpoint(x: float, z: float, side: float) -> void:
	var root := Node3D.new()
	root.add_to_group("consumable")
	root.position = Vector3(x, ground_height(x, z), z)
	root.rotation.y = side * PI * 0.5
	var post_mat := _mat(Color(0.42, 0.3, 0.18))
	var deck := MeshInstance3D.new()
	var dm := BoxMesh.new()
	dm.size = Vector3(4.5, 0.18, 3.4)
	deck.mesh = dm
	deck.position = Vector3(0, 0.55, 0)
	deck.material_override = post_mat
	root.add_child(deck)
	for px in [-2.1, 2.1]:
		for pz in [-1.5, 1.5]:
			var post := MeshInstance3D.new()
			var pm := CylinderMesh.new()
			pm.top_radius = 0.08
			pm.bottom_radius = 0.1
			pm.height = 0.55
			post.mesh = pm
			post.position = Vector3(px, 0.27, pz)
			post.material_override = post_mat
			root.add_child(post)
	# 三边栏杆（近路侧留开口）
	for sd in [-1.0, 1.0]:
		for i in range(3):
			var rp := MeshInstance3D.new()
			var rpm := CylinderMesh.new()
			rpm.top_radius = 0.05
			rpm.bottom_radius = 0.05
			rpm.height = 1.0
			rp.mesh = rpm
			rp.position = Vector3(sd * 2.2, 1.1, -1.4 + i * 1.4)
			rp.material_override = post_mat
			root.add_child(rp)
		var rail := MeshInstance3D.new()
		var rlm := BoxMesh.new()
		rlm.size = Vector3(0.08, 0.08, 3.4)
		rail.mesh = rlm
		rail.position = Vector3(sd * 2.2, 1.6, 0)
		rail.material_override = post_mat
		root.add_child(rail)
	for i in range(4):
		var fp := MeshInstance3D.new()
		var fpm := CylinderMesh.new()
		fpm.top_radius = 0.05
		fpm.bottom_radius = 0.05
		fpm.height = 1.0
		fp.mesh = fpm
		fp.position = Vector3(-2.2 + i * 1.47, 1.1, 1.65)
		fp.material_override = post_mat
		root.add_child(fp)
	var frail := MeshInstance3D.new()
	var frm := BoxMesh.new()
	frm.size = Vector3(4.5, 0.08, 0.08)
	frail.mesh = frm
	frail.position = Vector3(0, 1.6, 1.65)
	frail.material_override = post_mat
	root.add_child(frail)
	add_child(root)

## 店铺竖招：贴楼面朝来车方向
func _shop_sign(x: float, z: float, side: float, text: String) -> void:
	var lb := Label3D.new()
	lb.add_to_group("consumable")
	lb.text = text
	lb.font_size = 80
	lb.pixel_size = 0.012
	lb.outline_size = 10
	lb.outline_modulate = Color(0.08, 0.06, 0.04)
	lb.modulate = Color(1.0, 0.85, 0.4)
	lb.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	lb.position = Vector3(x - side * 2.6, ground_height(x, z) + 3.6, z)
	add_child(lb)

## 加油站：雨棚 + 双油泵 + 价格立牌（支路末端，正对来车方向）
func _gas_station(z: float, pj: Dictionary) -> void:
	var root := Node3D.new()
	root.add_to_group("consumable")
	var side := float(pj["side"])
	var dir := Vector3(side * sin(pj["ang"]), 0, -cos(pj["ang"])).normalized()
	var end: Vector3 = Vector3(road_x(z) + side * (ROAD_HALF - 0.8), 0, z) + dir * (float(pj["len"]) + 7.0)
	root.position = Vector3(end.x, ground_height(end.x, end.z), end.z)
	root.rotation.y = atan2(-dir.x, -dir.z)
	var roof := MeshInstance3D.new()
	var rm := BoxMesh.new()
	rm.size = Vector3(13.0, 0.35, 8.0)
	roof.mesh = rm
	roof.position.y = 5.4
	roof.material_override = _mat(Color(0.88, 0.88, 0.85))
	root.add_child(roof)
	for dx in [-5.0, 5.0]:
		for dz in [-3.0, 3.0]:
			var post := MeshInstance3D.new()
			var pm := CylinderMesh.new()
			pm.top_radius = 0.12
			pm.bottom_radius = 0.14
			pm.height = 5.4
			post.mesh = pm
			post.position = Vector3(dx, 2.7, dz)
			post.material_override = _mat(Color(0.75, 0.76, 0.74))
			root.add_child(post)
	for dx in [-2.2, 2.2]:
		var pump := MeshInstance3D.new()
		var km := BoxMesh.new()
		km.size = Vector3(0.8, 1.5, 0.55)
		pump.mesh = km
		pump.position = Vector3(dx, 0.75, 0.0)
		pump.material_override = _mat(Color(0.72, 0.16, 0.12))
		root.add_child(pump)
		_solid_box(pump, km.size, Vector3.ZERO)
	# 价格立牌：白柱红顶
	var tp := MeshInstance3D.new()
	var tm := BoxMesh.new()
	tm.size = Vector3(0.7, 4.6, 0.4)
	tp.mesh = tm
	tp.position = Vector3(-7.6, 2.3, 3.2)
	tp.material_override = _mat(Color(0.9, 0.9, 0.86))
	root.add_child(tp)
	var th := MeshInstance3D.new()
	var hm := BoxMesh.new()
	hm.size = Vector3(0.9, 0.8, 0.5)
	th.mesh = hm
	th.position = Vector3(-7.6, 4.9, 3.2)
	th.material_override = _emis_mat(Color(0.85, 0.12, 0.1), 1.2)
	root.add_child(th)
	add_child(root)
	# 油站探索：雨棚周边搜刮箱 + 丧尸（下车加油有风险有回报）
	_loot_and_zombies(end, 11.0, 1 + randi() % 2, 2 + randi() % 3)

## 营地：三顶斜顶帐篷 + 石圈篝火（路左 25m 外）
func _camp(z: float) -> void:
	var root := Node3D.new()
	root.add_to_group("consumable")
	var bx: float = road_x(z) - (ROAD_HALF + 18.0)
	root.position = Vector3(bx, ground_height(bx, z), z)
	var canvas := _mat(Color(0.55, 0.5, 0.38))
	for i in range(3):
		var tent := Node3D.new()
		tent.position = Vector3(randf_range(-6.0, 6.0), 0.0, randf_range(-6.0, 6.0))
		tent.rotation.y = randf() * TAU
		for s in [-1.0, 1.0]:
			var sheet := MeshInstance3D.new()
			var sm := BoxMesh.new()
			sm.size = Vector3(3.3, 0.06, 4.4)
			sheet.mesh = sm
			sheet.position = Vector3(s * 1.14, 1.14, 0.0)
			sheet.rotation.z = -s * PI * 0.25
			sheet.material_override = canvas
			tent.add_child(sheet)
		root.add_child(tent)
	for i in range(7):
		var a := TAU * i / 7.0
		var st := MeshInstance3D.new()
		var sm2 := BoxMesh.new()
		sm2.size = Vector3(0.28, 0.2, 0.24)
		st.mesh = sm2
		st.position = Vector3(cos(a) * 0.55, 0.1, sin(a) * 0.55)
		st.rotation.y = a
		st.material_override = _mat(Color(0.4, 0.4, 0.42))
		root.add_child(st)
	var ember := MeshInstance3D.new()
	var em := BoxMesh.new()
	em.size = Vector3(0.5, 0.16, 0.5)
	ember.mesh = em
	ember.position.y = 0.08
	ember.material_override = _emis_mat(Color(1.0, 0.45, 0.12), 2.0)
	root.add_child(ember)
	var fire := OmniLight3D.new()
	fire.light_color = Color(1.0, 0.55, 0.25)
	fire.light_energy = 1.2
	fire.omni_range = 7.0
	fire.position.y = 0.8
	root.add_child(fire)
	add_child(root)

## 固定地标：世界 JSON 决定里程、路侧、离路距离与高度，世界种子只决定表面细节
func _landmark_rock(p: Dictionary, z: float) -> void:
	# 风蚀岩柱：基座 + 中层错叠 + 向路挑出的"喙"
	var bx: float = road_x(z) + float(p.get("side", -1.0)) * float(p.get("offset", 48.0))
	var gy: float = ground_height(bx, z)
	var rock := Node3D.new()
	rock.position = Vector3(bx, gy, z)
	rock.rotation.y = randf() * TAU
	rock.scale = Vector3.ONE * (float(p.get("height", 34.0)) / 23.5)
	add_child(rock)
	rock.add_to_group("consumable")
	var layers := [
		[Vector3(randf_range(8.0, 10.0), 12.0, randf_range(7.0, 8.5)), Vector3(0, 6, 0), 0.0],
		[Vector3(randf_range(5.5, 6.5), 9.0, randf_range(5.0, 6.0)), Vector3(randf_range(-1.5, -0.8), 15.5, randf_range(-0.5, 0.5)), randf_range(-0.05, 0.05)],
		[Vector3(randf_range(4.5, 5.5), 4.0, randf_range(3.5, 4.5)), Vector3(randf_range(2.0, 3.2), 21.5, randf_range(-0.5, 0.5)), randf_range(0.04, 0.09)],
	]
	for L in layers:
		var bm := BoxMesh.new()
		bm.size = L[0]
		var mi := MeshInstance3D.new()
		mi.mesh = bm
		mi.material_override = _mat(Color(0.56, 0.5, 0.42).darkened(randf() * 0.12))
		mi.position = L[1]
		mi.rotation.z = L[2]
		rock.add_child(mi)
	_solid_box(rock, Vector3(9, 23, 8), Vector3(0, 11.5, 0))

func _landmark_tower(p: Dictionary, z: float) -> void:
	var bx: float = road_x(z) + float(p.get("side", 1.0)) * float(p.get("offset", 58.0))
	var tower := Node3D.new()
	tower.position = Vector3(bx, ground_height(bx, z), z)
	tower.scale = Vector3.ONE * (float(p.get("height", 48.0)) / 48.0)
	add_child(tower)
	tower.add_to_group("consumable")
	var steel := _mat(Color(0.43, 0.49, 0.50))
	var red := _mat(Color(0.72, 0.20, 0.14))
	var concrete := _mat(Color(0.52, 0.53, 0.48))
	# 山区通信塔：宽基座、四根收分钢腿、三层平台与红白天线，远距离也有明确剪影
	var base := MeshInstance3D.new()
	base.mesh = BoxMesh.new()
	base.mesh.size = Vector3(8.0, 1.2, 8.0)
	base.position.y = 0.6
	base.material_override = concrete
	tower.add_child(base)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var leg := MeshInstance3D.new()
			leg.mesh = BoxMesh.new()
			leg.mesh.size = Vector3(0.65, 37.0, 0.65)
			leg.position = Vector3(sx * 2.0, 19.0, sz * 2.0)
			leg.rotation.z = -sx * 0.045
			leg.rotation.x = sz * 0.045
			leg.material_override = steel
			tower.add_child(leg)
	for level in [10.0, 21.0, 32.0, 38.0]:
		var deck := MeshInstance3D.new()
		deck.mesh = BoxMesh.new()
		deck.mesh.size = Vector3(5.6 - level * 0.055, 0.45, 5.6 - level * 0.055)
		deck.position.y = level
		deck.material_override = steel
		tower.add_child(deck)
	for i in 3:
		var mast := MeshInstance3D.new()
		mast.mesh = CylinderMesh.new()
		mast.mesh.top_radius = 0.28
		mast.mesh.bottom_radius = 0.38
		mast.mesh.height = 3.4
		mast.position.y = 39.5 + float(i) * 3.4
		mast.material_override = red if i % 2 == 0 else _mat(Color(0.88, 0.88, 0.80))
		tower.add_child(mast)
	for side in [-1.0, 1.0]:
		var dish := MeshInstance3D.new()
		dish.mesh = SphereMesh.new()
		dish.mesh.radius = 1.5
		dish.mesh.height = 0.65
		dish.scale = Vector3(1.0, 1.0, 0.28)
		dish.position = Vector3(side * 2.4, 31.5, 0.0)
		dish.material_override = _mat(Color(0.82, 0.84, 0.78))
		tower.add_child(dish)
	_solid_box(tower, Vector3(7.0, 38.0, 7.0), Vector3(0, 19.0, 0))

func _landmark_lighthouse(p: Dictionary, z: float) -> void:
	var bx: float = road_x(z) + float(p.get("side", -1.0)) * float(p.get("offset", 62.0))
	var lighthouse := Node3D.new()
	lighthouse.position = Vector3(bx, ground_height(bx, z), z)
	lighthouse.scale = Vector3.ONE * (float(p.get("height", 36.0)) / 36.0)
	add_child(lighthouse)
	lighthouse.add_to_group("consumable")
	# 海岸灯塔：收分白塔身、两道红带、外挑瞭望廊与暖色灯室
	for i in 3:
		var section := MeshInstance3D.new()
		section.mesh = CylinderMesh.new()
		section.mesh.top_radius = 2.15 - float(i + 1) * 0.22
		section.mesh.bottom_radius = 2.15 - float(i) * 0.22
		section.mesh.height = 8.0
		section.mesh.radial_segments = 16
		section.position.y = 4.0 + float(i) * 8.0
		section.material_override = _mat(Color(0.86, 0.84, 0.75) if i != 1 else Color(0.72, 0.20, 0.14))
		lighthouse.add_child(section)
	var gallery := MeshInstance3D.new()
	gallery.mesh = CylinderMesh.new()
	gallery.mesh.top_radius = 3.0
	gallery.mesh.bottom_radius = 3.0
	gallery.mesh.height = 0.65
	gallery.mesh.radial_segments = 16
	gallery.position.y = 24.3
	gallery.material_override = _mat(Color(0.26, 0.30, 0.30))
	lighthouse.add_child(gallery)
	var lantern := MeshInstance3D.new()
	lantern.mesh = CylinderMesh.new()
	lantern.mesh.top_radius = 1.65
	lantern.mesh.bottom_radius = 1.65
	lantern.mesh.height = 4.0
	lantern.mesh.radial_segments = 12
	lantern.position.y = 26.6
	lantern.material_override = _emis_mat(Color(1.0, 0.72, 0.30), 1.1)
	lighthouse.add_child(lantern)
	var cap := MeshInstance3D.new()
	cap.mesh = CylinderMesh.new()
	cap.mesh.top_radius = 0.0
	cap.mesh.bottom_radius = 2.25
	cap.mesh.height = 3.0
	cap.mesh.radial_segments = 16
	cap.position.y = 30.1
	cap.material_override = _mat(Color(0.56, 0.16, 0.12))
	lighthouse.add_child(cap)
	var spire := MeshInstance3D.new()
	spire.mesh = CylinderMesh.new()
	spire.mesh.top_radius = 0.04
	spire.mesh.bottom_radius = 0.10
	spire.mesh.height = 4.4
	spire.position.y = 33.8
	spire.material_override = _mat(Color(0.24, 0.27, 0.28))
	lighthouse.add_child(spire)
	_solid_box(lighthouse, Vector3(4.4, 30.0, 4.4), Vector3(0, 15.0, 0))

## 高速绿牌：默认立路右；side=-1 立路左（town/gas 到达牌避让支路入口用）
func _place_sign(pname: String, z: float, side := 1.0) -> void:
	var root := Node3D.new()
	root.add_to_group("consumable")
	var mx: float = road_x(z) + side * (ROAD_HALF + 4.2)
	root.position = Vector3(mx, ground_height(mx, z), z)
	var bw: float = 0.62 * pname.length() + 0.8
	for dx in [-bw * 0.38, bw * 0.38]:
		var post := MeshInstance3D.new()
		var pm := CylinderMesh.new()
		pm.top_radius = 0.09
		pm.bottom_radius = 0.11
		pm.height = 5.2
		post.mesh = pm
		post.position = Vector3(dx, 2.6, 0.0)
		post.material_override = _mat(Color(0.42, 0.44, 0.45))
		root.add_child(post)
	var back := MeshInstance3D.new()
	back.mesh = _bevel_box_mesh(Vector3(bw, 1.9, 0.07))
	back.position.y = 6.0
	back.material_override = _mat(Color(0.92, 0.93, 0.9))
	root.add_child(back)
	var face := MeshInstance3D.new()
	face.mesh = _bevel_box_mesh(Vector3(bw - 0.16, 1.74, 0.03))
	face.position = Vector3(0.0, 6.0, 0.05)
	face.material_override = _mat(Color(0.02, 0.38, 0.2))
	root.add_child(face)
	var lb := Label3D.new()
	lb.text = pname
	lb.font_size = 96
	lb.pixel_size = 0.0048
	lb.outline_size = 10
	lb.outline_modulate = Color(0.02, 0.2, 0.1)
	lb.modulate = Color(0.95, 0.97, 0.95)
	lb.position = Vector3(0.0, 6.0, 0.08)
	root.add_child(lb)
	add_child(root)

func _spawn_obstacle(z: float) -> void:
	var roll := randf()
	var scene: PackedScene
	var scale_f := 1.0
	var half := Vector3.ONE
	var center := Vector3.ZERO
	var hard := false
	var hx := 1.0
	if roll < 0.35:
		scene = WCAR_SCENE
		half = Vector3(2.8, 1.75, 4.05)
		center = Vector3(0, 1.43, 0)
		hx = 2.8
	elif roll < 0.6:
		scene = BARRIERS_SCENE
		half = Vector3(3.0, 1.2, 1.8)
		center = Vector3(0, 1.1, 0)
		hx = 3.0
	elif roll < 0.8:
		scene = WTRUCK_SCENE
		scale_f = 0.28
		half = Vector3(3.3, 2.0, 5.0)
		center = Vector3(0, 1.6, 0)
		hard = true
		hx = 3.3
	else:
		scene = BARRICADE_SCENE
		scale_f = 0.55
		half = Vector3(5.7, 0.95, 0.35)
		center = Vector3(0, 0.95, 0)
		hard = true
		hx = 5.7
	# 只占单侧车道，且保证另一侧至少留 4.8 宽通道（房车宽 3.8）；
	# 软障碍的随机旋转会把 z 向长度折进 x 向占地，须按旋转后实际半宽留位
	var rot_y := randf_range(-0.25, 0.25) if not hard else 0.0
	var hx_eff: float = hx * absf(cos(rot_y)) + half.z * absf(sin(rot_y))
	var side := 1.0 if randf() > 0.5 else -1.0
	var x_off := side * (hx_eff - 2.2 + randf() * 2.2)
	var body: PhysicsBody3D
	if hard:
		body = StaticBody3D.new()
	else:
		# 软障碍用冻结刚体：被撞前等同静态，命中后解冻物理撞飞，残骸留在路面
		var rb := RigidBody3D.new()
		rb.freeze = true
		rb.mass = 80.0 if scene == WCAR_SCENE else 40.0
		body = rb
	body.add_to_group("consumable")
	body.add_to_group("obstacle_hard" if hard else "obstacle_soft")
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = half * 2.0
	col.shape = box
	col.position = center
	body.add_child(col)
	var nav_obstacle := NavigationObstacle3D.new()
	nav_obstacle.avoidance_enabled = true
	nav_obstacle.height = half.y * 2.0
	nav_obstacle.position = Vector3(center.x, center.y - half.y, center.z)
	nav_obstacle.vertices = PackedVector3Array([
		Vector3(-half.x, 0, -half.z), Vector3(half.x, 0, -half.z),
		Vector3(half.x, 0, half.z), Vector3(-half.x, 0, half.z),
	])
	body.add_child(nav_obstacle)
	var model := scene.instantiate()
	_style_env_model(model)
	model.scale = Vector3.ONE * scale_f
	body.add_child(model)
	var ox := road_x(z) + x_off
	body.position = Vector3(ox, ground_height(ox, z), z)
	body.rotation.y = rot_y
	add_child(body)
	# 路边废弃车辆：部分可步行搜刮（油 / 零件 / 弹药）；前期更容易遇到，后期补给点变稀
	if scene == WCAR_SCENE and randf() < float(_pacing().get("wreck_loot", 0.6)):
		_spawn_loot_point("wreck", ox + side * 3.2, z + randf_range(-2.0, 2.0))

func _spawn_pickup(z: float) -> void:
	var p := Node3D.new()
	p.set_script(PICKUP_SCRIPT)
	p.add_to_group("consumable")
	p.add_to_group("pickup")
	var roll := randf()
	if roll < 0.35:
		p.kind = "fuel"
	elif roll < 0.58:
		p.kind = "food"
	elif roll < 0.7:
		p.kind = "water"
	elif roll < 0.82:
		p.kind = "ammo"
	elif roll < 0.92:
		p.kind = "materials"
	else:
		p.kind = "repair"
	var px := road_x(z) + randf_range(-4.0, 4.0)
	p.position = Vector3(px, ground_height(px, z), z)
	add_child(p)

func _spawn_survivor(z: float) -> void:
	var s := CharacterBody3D.new()
	s.set_script(SURVIVOR_SCRIPT)
	s.add_to_group("consumable")
	s.add_to_group("survivor")
	# 路边人形按招募顺序对应下一名队友，外观与人设一致
	var upcoming := _next_crew_member()
	if not upcoming.is_empty():
		s.setup(upcoming.get("id", ""))
	var side := 1.0 if randf() > 0.5 else -1.0
	# 野地逃命者：从路外野地跑向路缘（survivor.gd 自管逃命/据枪）
	var off := randf_range(ROAD_HALF + 2.5, ROAD_HALF + 9.0)
	var sx := road_x(z) + side * off
	s.position = Vector3(sx, ground_height(sx, z), z)
	add_child(s)
	# 身后追兵：外侧 8~14m 直接狂暴，锁幸存者为猎杀目标，制造追逃场面
	for i in randi_range(1, 2):
		var zz := z + randf_range(-4.0, 4.0)
		var body := _make_zombie_body()
		body.position = Vector3(road_x(zz) + side * (off + randf_range(8.0, 14.0)), GROUND_Y + 0.5, zz)
		add_child(body)
		body.setup(self)
		body.hunt_target = s
		body._enter_chase()
		zombies.append(body)

## 路边待救助小动物：刷在路肩外野地，温顺踱步，房车/下车玩家靠近即被救上车
func _spawn_animal(z: float) -> void:
	var a := Node3D.new()
	a.set_script(ANIMAL_SCRIPT)
	a.setup(ANIMAL_SPECIES.pick_random())
	var side := 1.0 if randf() > 0.5 else -1.0
	var off := randf_range(ROAD_HALF + 2.0, ROAD_HALF + 8.0)
	var ax := road_x(z) + side * off
	a.position = Vector3(ax, ground_height(ax, z), z)
	add_child(a)

## 路灯：杆 + 朝路面的悬臂 + 自发光灯头，每 55m 交替两侧
func _spawn_lamp(z: float) -> void:
	lamp_side = -lamp_side
	var root := Node3D.new()
	root.add_to_group("consumable")
	var lx0 := road_x(z) + lamp_side * (ROAD_HALF + 1.4)
	root.position = Vector3(lx0, ground_height(lx0, z), z)
	var dark := _mat(Color(0.16, 0.15, 0.14))
	var pole := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.07
	pm.bottom_radius = 0.11
	pm.height = 5.2
	pole.mesh = pm
	pole.position.y = 2.6
	pole.material_override = dark
	root.add_child(pole)
	var arm := MeshInstance3D.new()
	var am := BoxMesh.new()
	am.size = Vector3(1.7, 0.09, 0.09)
	arm.mesh = am
	arm.position = Vector3(-lamp_side * 0.85, 5.08, 0)
	arm.material_override = dark
	root.add_child(arm)
	var head := MeshInstance3D.new()
	var hm := BoxMesh.new()
	hm.size = Vector3(0.52, 0.12, 0.24)
	head.mesh = hm
	head.position = Vector3(-lamp_side * 1.62, 5.02, 0)
	head.material_override = lamp_mat
	root.add_child(head)
	# 夜间向路面投下暖光（远处灯靠 distance fade 淡出，避免全图灯光开销）
	var ll := OmniLight3D.new()
	ll.light_color = Color(1.0, 0.72, 0.38)
	ll.light_energy = 0.0
	ll.omni_range = 18.0
	ll.omni_attenuation = 1.2
	ll.position = Vector3(-lamp_side * 1.62, 4.8, 0)
	ll.distance_fade_enabled = true
	ll.distance_fade_begin = 55.0
	ll.distance_fade_length = 25.0
	ll.add_to_group("lamp_light")
	root.add_child(ll)
	add_child(root)

## 里程碑路牌：每 50km 一块绿底白字高速指示牌，路右、面向来车
func _spawn_milepost(z: float) -> void:
	# 方舟营地世界 z ≈ rvz - 剩余里程（与 safe_z 同一基准）
	var ark_z := rv.global_position.z - (GOAL_KM - dist_km) * KMH_FACTOR
	var remain_km := int(round((z - ark_z) / KMH_FACTOR))
	if remain_km <= 0:
		return
	var root := Node3D.new()
	root.add_to_group("consumable")
	var mx := road_x(z) + ROAD_HALF + 3.4
	root.position = Vector3(mx, ground_height(mx, z), z)
	var post := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.09
	pm.bottom_radius = 0.11
	pm.height = 4.4
	post.mesh = pm
	post.position.y = 2.2
	post.material_override = _mat(Color(0.42, 0.44, 0.45))
	root.add_child(post)
	var back := MeshInstance3D.new()
	back.mesh = _bevel_box_mesh(Vector3(3.6, 1.8, 0.07))
	back.position.y = 5.0
	back.material_override = _mat(Color(0.92, 0.93, 0.9))
	root.add_child(back)
	var face := MeshInstance3D.new()
	face.mesh = _bevel_box_mesh(Vector3(3.44, 1.64, 0.03))
	face.position = Vector3(0.0, 5.0, 0.05)
	face.material_override = _mat(Color(0.02, 0.38, 0.2))
	root.add_child(face)
	var lb := Label3D.new()
	lb.text = "方舟 %d km" % remain_km
	lb.font_size = 96
	lb.pixel_size = 0.0048
	lb.outline_size = 10
	lb.outline_modulate = Color(0.02, 0.2, 0.1)
	lb.modulate = Color(0.95, 0.97, 0.95)
	lb.position = Vector3(0.0, 5.0, 0.08)
	root.add_child(lb)
	add_child(root)

## 郊野电线杆：平原/森林/丘陵段路左，跨间挂垂弧电线
func _spawn_pole(z: float) -> void:
	var zone := zone_at(z)
	if zone != "plain" and zone != "forest" and zone != "hills":
		_pole_prev.clear()
		return
	var root := Node3D.new()
	root.add_to_group("consumable")
	var mx := road_x(z) - (ROAD_HALF + 4.5)
	var gy := ground_height(mx, z)
	root.position = Vector3(mx, gy, z)
	var wood := _mat(Color(0.32, 0.24, 0.16))
	var pole := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.09
	pm.bottom_radius = 0.14
	pm.height = 7.2
	pole.mesh = pm
	pole.position.y = 3.6
	pole.material_override = wood
	root.add_child(pole)
	var arm := MeshInstance3D.new()
	var am := BoxMesh.new()
	am.size = Vector3(2.4, 0.12, 0.12)
	arm.mesh = am
	arm.position.y = 6.6
	arm.material_override = wood
	root.add_child(arm)
	# 与上一根杆跨接垂弧电线（横担两端各一根）
	var ends := [Vector3(mx - 1.1, gy + 6.55, z), Vector3(mx + 1.1, gy + 6.55, z)]
	if _pole_prev.size() == 2:
		for i in range(2):
			_wire_span(_pole_prev[i], ends[i])
	_pole_prev = ends
	add_child(root)

## 两点间 6 段下垂电线（悬链线近似，中点垂 1.1m）
func _wire_span(a: Vector3, b: Vector3) -> void:
	var dark := _mat(Color(0.08, 0.08, 0.08))
	var prev := a
	for i in range(1, 7):
		var t := float(i) / 6.0
		var p := a.lerp(b, t)
		p.y -= 4.0 * 1.1 * t * (1.0 - t)
		var seg := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(0.03, 0.03, prev.distance_to(p))
		seg.mesh = sm
		seg.material_override = dark
		seg.add_to_group("consumable")
		add_child(seg)
		seg.global_position = (prev + p) * 0.5
		seg.look_at(p, Vector3.UP)
		prev = p

# ---------- 撞击处理（rv.gd 回调） ----------
func on_obstacle_hit(hard: bool, speed_kmh: float, obstacle: Node3D = null) -> void:
	# 低速贴靠不计伤害，避免卡在障碍旁被反复结算
	if hit_cd > 0.0 or speed_kmh < 12.0:
		return
	# 已撞飞的软障碍残骸不再重复结算
	if not hard and obstacle != null and obstacle.has_meta("knocked"):
		return
	hit_cd = 0.8 if hard else 0.45
	if hard:
		durability = maxf(0.0, durability - (8.0 + speed_kmh * 0.06) * armor_mult())
		rv.speed_kmh = 0.0
		add_trauma(0.8)
		hud.toast("撞上硬障碍！车况受损")
		# 沿撞击反方向退出接触：正撞后给倒车留出空间，也避免居中碰撞时横移为零
		var drive_dir := -1.0 if rv.reversing else 1.0
		rv.global_position += rv.global_transform.basis.z * drive_dir * 0.8
	else:
		durability = maxf(0.0, durability - (3.0 + speed_kmh * 0.03) * armor_mult())
		rv.speed_kmh *= 0.6
		add_trauma(0.4)
		hud.toast("撞飞路障")
		if obstacle is RigidBody3D:
			# 已撞飞的残骸只与地形碰撞，不再在落地冻结后变成车尾的新路障
			obstacle.set_meta("knocked", true)
			rv.add_collision_exception_with(obstacle)
			obstacle.freeze = false
			var hit_dir := -1.0 if rv.reversing else 1.0
			var dir := -rv.global_transform.basis.z * hit_dir
			obstacle.apply_central_impulse((dir * (4.0 + speed_kmh * 0.06) + Vector3(0.0, 2.2, 0.0)) * obstacle.mass)
			obstacle.apply_torque_impulse(Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * 3.0 * obstacle.mass)
			_wrecks.append(obstacle)
	hud.update_stats(self)

func on_zombie_run_over() -> void:
	if hit_cd > 0.0 or rv.speed_kmh < 10.0:
		return
	hit_cd = 0.25
	var dmg := 0.3 if _has_passive("tang_tang") else 0.5
	durability = maxf(0.0, durability - dmg * armor_mult())
	add_trauma(0.08)
	sfx.play("run_over")
	# 闷闷的肉体撞击声（低频 thud，叠加在碾轧声下）
	sfx.play("zombie_thud", randf_range(0.85, 1.05), 0.05, 2.0)

func on_pickup(kind: String, boost := 1.0) -> void:
	if game_over:
		return
	var mult := (1.5 if _has_passive("ye_lan") else 1.0) * boost
	match kind:
		"fuel":
			var g := 25.0 * mult
			fuel = minf(fuel_cap(), fuel + g)
			hud.toast("+%d 燃料" % int(g))
		"food":
			var g := 8.0 * mult
			food += g
			hud.toast("+%d 食物" % int(g))
		"water":
			var g := float(_survival_cfg.get("pickup", {}).get("water", 8.0)) * mult
			water += g
			hud.toast("+%d 饮水" % int(g))
		"materials":
			var g := float(_survival_cfg.get("pickup", {}).get("materials", 3.0)) * mult
			materials += g
			hud.toast("+%d 建材" % int(g))
		"repair":
			var g := 15.0 * mult
			durability = minf(100.0, durability + g)
			# 修理箱拆出可用零件（叶澜·搜刮：物资整体 +50%）
			var pg := 2.0 * mult
			parts += pg
			hud.toast("+%d 车况 · +%d 零件" % [int(g), int(pg)])
		"ammo":
			var amin := int(_ammo_cfg.get("pickup_min", 30))
			var amax := int(_ammo_cfg.get("pickup_max", 60))
			var ag := float(randi_range(amin, amax)) * mult
			ammo_reserve += ag
			hud.toast("+%d 备弹" % int(ag))
	sfx.play("pickup")
	hud.update_stats(self)

## 身边最近的幸存者（走位距离，忽略身高差）：给 Z 键主动招募用
func _nearest_survivor(max_dist: float) -> Node3D:
	var best: Node3D = null
	var best_d := max_dist
	var from := player_body.global_position if player_body != null else rv.global_position
	for sv in get_tree().get_nodes_in_group("survivor"):
		if not is_instance_valid(sv):
			continue
		var d := Vector2(sv.global_position.x - from.x, sv.global_position.z - from.z).length()
		if d < best_d:
			best_d = d
			best = sv
	return best

## 靠近幸存者：先弹出参考图式的招募卡（立绘 + 好感度 + 擅长/特长 + 加入队伍），确认后才结算
## 路边这名幸存者到底是谁：优先用她自己的 crew_id（卡上的人就是上车的人），已上车才退回"下一位"
func _member_for(survivor: Node3D) -> Dictionary:
	var sid := String(survivor.get("crew_id"))
	if sid != "" and survivors_data.has(sid) and not _has_passive(sid):
		return survivors_data[sid]
	return _next_crew_member()

func request_recruit(survivor: Node3D) -> void:
	if game_over or not is_instance_valid(survivor):
		return
	if hud == null or hud.recruit_open:
		return
	if crew >= CREW_MAX:
		hud.toast("车厢满员（%d/%d），无法再收人" % [crew, CREW_MAX])
		return
	var member := _member_for(survivor)
	if member.is_empty():
		return
	# 苏薇·谈判：招募食物消耗 3 → 2
	var cost := int(2.0 if _has_passive("ivory") else 3.0)
	var sid := String(member.get("id", ""))
	var portrait := ""
	if sid == "erin":
		portrait = "res://assets/portraits/erin.png"
	elif sid == "lin_wan":
		portrait = "res://assets/portraits/lin_wan.png"
	# 好感度 = 她此刻对这个车队的信任：士气越高越愿意上车
	var bond := int(clampf(52.0 + morale * 0.26, 8.0, 92.0))
	hud.show_recruit_card(member, bond, cost, food >= cost, portrait,
		func() -> void: try_recruit(survivor),
		func() -> void: _decline_recruit(survivor))

## 选"稍后再说"：她不再自动弹卡（否则贴着车会 4 秒问一次），改成靠近按 Z 手动招募
func _decline_recruit(survivor: Node3D) -> void:
	if is_instance_valid(survivor):
		survivor.set("declined", true)
	hud.toast("已记下 · 靠近她按 Z 可再招募")

func try_recruit(survivor: Node3D) -> void:
	if game_over or not is_instance_valid(survivor):
		return
	if crew >= CREW_MAX:
		hud.toast("车厢满员（%d/%d），无法再收人" % [crew, CREW_MAX])
		return
	# 苏薇·谈判：招募食物消耗 3 → 2
	var cost := 2.0 if _has_passive("ivory") else 3.0
	if food < cost:
		hud.toast("食物不足，无法招募幸存者")
		return
	var member := _member_for(survivor)
	if member.is_empty():
		return
	food -= cost
	crew += 1
	survivor.board()
	crew_members.append(member)
	hud.set_crew(crew_members)
	hud.toast("%s（%s）加入队伍 · 分食 -%d" % [member.get("name", ""), member.get("skill", ""), int(cost)])
	_sync_crew()
	hud.update_stats(self)
	# 上车短对话：recruit_<id> 事件无 at/weight，只在此处手动触发（泛型幸存者无专属剧情）
	if String(member.get("id", "")).begins_with("gen"):
		return
	var ev_id := "recruit_" + String(member.get("id", ""))
	if story.events.has(ev_id):
		story._open(ev_id)

## 救助小动物上车：即时士气 +1，车内宠物提供持续慰藉（不占人类编制、不耗食物）
func rescue_animal(species: String) -> void:
	if game_over:
		return
	pets_rescued += 1
	pet_species.append(species)
	_refresh_pet_corner()
	morale = minf(100.0, morale + ANIMAL_RESCUE_MORALE)
	var names := {"dog": "小狗", "cat": "小猫", "rabbit": "兔子"}
	hud.toast("救起一只%s · 士气 +%d · 车上的宠物 %d 只%s" % [names.get(species, "小动物"), int(ANIMAL_RESCUE_MORALE), pets_rescued,
		{"dog": " · 警戒：翻箱时能多撑半步", "cat": " · 找物资：搜刮数量 +8%", "rabbit": " · 慰藉：每天回 1 点士气"}.get(species, "")])
	sfx.play("pickup")
	hud.update_stats(self)

## 车上某物种的宠物数量（狗=警戒、猫=找物资、兔=慰藉）
func pet_kind_count(kind: String) -> int:
	var n := 0
	for sp in pet_species:
		if String(sp) == kind:
			n += 1
	return n

## 猫找物资：搜刮拿取的每份物资数量 +8%/只（最多 3 只，+24%）
func pet_loot_mult() -> float:
	return 1.0 + 0.08 * float(mini(pet_kind_count("cat"), 3))

## 狗警戒：翻箱子时狗先发现贴过来的丧尸，打断距离从 1.8m 收窄到 1.45m（多撑半步）
func loot_break_dist() -> float:
	return maxf(1.45, 1.8 - 0.12 * float(mini(pet_kind_count("dog"), 3)))

## 队友专长是否已在车上
func _has_passive(id: String) -> bool:
	for m in crew_members:
		if m.get("id", "") == id:
			return true
	return false

## 增减某名队友的羁绊（剧情选项驱动）；每跨过一颗心（15）弹一次升温提示
func add_bond(id: String, delta: float) -> void:
	if id == "" or not _has_passive(id):
		return
	var before: int = int(floorf(float(bonds.get(id, 0.0)) / 15.0))
	bonds[id] = clampf(float(bonds.get(id, 0.0)) + delta, 0.0, 100.0)
	var after: int = int(floorf(float(bonds[id]) / 15.0))
	if after > before:
		var nm := ""
		for m in crew_members:
			if m.get("id", "") == id:
				nm = String(m.get("name", ""))
				break
		hud.toast("与 %s 的羁绊加深 · %s" % [nm, "★".repeat(after) + "☆".repeat(3 - after)])
	hud.set_crew(crew_members)

## 某名队友当前羁绊星级（0..3）
func bond_hearts(id: String) -> int:
	return int(floorf(float(bonds.get(id, 0.0)) / 15.0))

## 队伍平均羁绊星级（0..3）：默契的总开关，设施产出与子弹伤害都按它加成
func crew_avg_hearts() -> float:
	if crew_members.is_empty():
		return 0.0
	var total := 0.0
	for m in crew_members:
		total += float(bond_hearts(String(m.get("id", ""))))
	return total / float(crew_members.size())

## 默契 → 设施干活产出：每 1 心 +4%（满 3 心 +12%）
func bond_work_mult() -> float:
	return 1.0 + 0.04 * crew_avg_hearts()

## 默契 → 子弹伤害：每 1 心 +3%（满 3 心 +9%），配合干得越多越信任的循环
func bond_combat_mult() -> float:
	return 1.0 + 0.03 * crew_avg_hearts()

# ---- 岗位制：每个岗位都挂在已有回路上（油耗 / 自修 / 每日士气 / 做饭 / 车顶射击）----

func _load_roles() -> void:
	if not _roles_def.is_empty():
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://data/roles.json"))
	_roles_def = parsed.get("roles", []) if parsed is Dictionary else []

func role_def(role_id: String) -> Dictionary:
	_load_roles()
	for r in _roles_def:
		if String(r.get("id", "")) == role_id:
			return r
	return {}

## 某人的岗位：先按技能匹，匹不上补当前人最少的那一岗；整队一次算清，避免互相递归
func role_id_of(crew_id: String) -> String:
	if crew_roles.has(crew_id):
		return String(crew_roles[crew_id])
	_load_roles()
	if _roles_def.is_empty():
		return ""
	_assign_roles_bulk()
	return String(crew_roles.get(crew_id, ""))

var _roles_bulk := false   # 整队指派进行中（期间不做递归兜底）

func _assign_roles_bulk() -> void:
	if _roles_bulk:
		return
	_roles_bulk = true
	for m in crew_members:
		var cid := String(m.get("id", ""))
		if cid == "" or crew_roles.has(cid):
			continue
		var skill := String(m.get("skill", ""))
		for r in _roles_def:
			if (r.get("fit", []) as Array).has(skill):
				crew_roles[cid] = String(r.get("id", ""))
				break
	# 技能对不上任何岗位（谈判 / 杂活）：补到人最少的那一岗，不至于整辆车没人干活
	for m in crew_members:
		var cid := String(m.get("id", ""))
		if cid == "" or crew_roles.has(cid):
			continue
		var best := ""
		var best_n := 999
		for r in _roles_def:
			var rid := String(r.get("id", ""))
			var n := 0
			for mm in crew_members:
				if String(crew_roles.get(String(mm.get("id", "")), "")) == rid:
					n += 1
			if n < best_n:
				best_n = n
				best = rid
		if best != "":
			crew_roles[cid] = best
	_roles_bulk = false

## 指派岗位：同一岗位最多 2 人（再多就换下一个空岗，编制上不做"全员狙击手"）
func assign_role(crew_id: String, role_id: String) -> void:
	if crew_id == "" or role_id == "":
		return
	crew_roles[crew_id] = role_id
	hud.set_crew(crew_members)

## 玩家点队伍卡换岗：按 roles.json 顺序轮转到下一个岗位
func cycle_role(crew_id: String) -> void:
	_load_roles()
	if _roles_def.is_empty():
		return
	var cur := role_id_of(crew_id)
	var idx := 0
	for i in _roles_def.size():
		if String(_roles_def[i].get("id", "")) == cur:
			idx = i + 1
			break
	var pick := String(_roles_def[idx % _roles_def.size()].get("id", ""))
	crew_roles[crew_id] = pick
	var nm := ""
	for m in crew_members:
		if String(m.get("id", "")) == crew_id:
			nm = String(m.get("name", ""))
			break
	hud.toast("%s 换岗：%s" % [nm, String(role_def(pick).get("name", ""))])
	hud.set_crew(crew_members)

## 某岗位在车上的人头数
func role_count(role_id: String) -> int:
	var n := 0
	for m in crew_members:
		if role_id_of(String(m.get("id", ""))) == role_id:
			n += 1
	return n

## 岗位 → 某个效果值的合计（同一岗位最多算 2 人，避免堆人无敌）
func _role_effect_sum(key: String, cap_heads: int = 2) -> float:
	_load_roles()
	var total := 0.0
	for r in _roles_def:
		var eff: Dictionary = r.get("effect", {})
		if not eff.has(key):
			continue
		var heads: int = mini(role_count(String(r.get("id", ""))), cap_heads)
		total += float(eff[key]) * float(heads)
	return total

## 司机：行驶油耗折扣（0.12 × 司机数，封顶 2 人 = 24%）
func role_fuel_mult() -> float:
	return 1.0 - minf(_role_effect_sum("fuel_save"), 0.36)

## 机械师：行驶中自修速率加成（每人 +0.20/s，封顶 2 人）
func role_repair_bonus() -> float:
	return _role_effect_sum("self_repair")

## 厨子：做饭 / 种菜产出加成（1 + 0.20 × 厨子数）
func role_kitchen_mult() -> float:
	return 1.0 + _role_effect_sum("kitchen")

## 医护：每日士气常驻加成与断粮减痛
func role_daily_morale() -> float:
	return _role_effect_sum("daily_morale")

func role_short_relief() -> float:
	return clampf(_role_effect_sum("short_relief"), 0.0, 0.8)

## 狙击手：车顶射击伤害加成（1 + 0.12 × 狙击手数）
func role_roof_mult() -> float:
	return 1.0 + _role_effect_sum("roof_fire")

func _next_crew_member() -> Dictionary:
	for id in CREW_ORDER:
		var d: Dictionary = survivors_data.get(id, {})
		if d.is_empty():
			continue
		var taken := false
		for m in crew_members:
			if m.get("id", "") == id:
				taken = true
				break
		if not taken:
			return d
	if crew_members.size() >= CREW_MAX:
		return {}
	return _make_generic_member(crew_members.size() - CREW_ORDER.size())

## 命名角色收齐后的泛型幸存者：id=gen<序号>，属性按序号确定性随机，外观在 role1/role2 两基底间轮换
func _make_generic_member(gidx: int) -> Dictionary:
	var cfg: Dictionary = survivors_data.get("_generic", {})
	var names: Array = cfg.get("names", ["幸存者"])
	var avatars: Array = cfg.get("avatars", [])
	var titles: Array = cfg.get("titles", ["流浪者"])
	var skills: Array = cfg.get("skills", ["杂活"])
	var rng := RandomNumberGenerator.new()
	rng.seed = 1729 + gidx
	return {
		"id": "gen%d" % gidx,
		"name": names[gidx % names.size()],
		"avatar": avatars[gidx % avatars.size()],
		"title": titles[rng.randi_range(0, titles.size() - 1)],
		"skill": skills[rng.randi_range(0, skills.size() - 1)],
		"atk": rng.randi_range(1, 3),
		"med": rng.randi_range(0, 2),
		"driver": false,
		"banter": cfg.get("banter", []),
	}

# ---------- 初始景物 ----------
func _spawn_initial_scenery() -> void:
	# 出生区景物也走确定性：同一世界种子下布局固定
	_wseed(0.0, 9)
	for i in range(100):
		var zz := -650.0 + randf() * 710.0
		props.append(_make_scenery(zz))
	# 路面油污/修补斑：径向软边 + 半透明。注意 Godot4 的 PlaneMesh 原生就在 XZ 水平面
	# （get_aabb().size=(w,0,l)），不能再 rotate_x(-90°)——否则贴片被竖成 2~4m 宽、
	# 3~7m 高的“墙”：不透明时是黑黑板、alpha 软边时是半透明蓝拱（--shotkeyart 照妖镜）。
	var stain_grad := Gradient.new()
	# 直接按 offset 写入全部色标：add_point() 会重排索引，插入中间点后再 set_color(1)
	# 会改到 0.62 色标，并把默认白色末端留在边缘，使路面油污变成硬白片。
	stain_grad.offsets = PackedFloat32Array([0.0, 0.62, 1.0])
	stain_grad.colors = PackedColorArray([
		Color(0.045, 0.042, 0.038, 0.50),
		Color(0.045, 0.042, 0.038, 0.24),
		Color(0.045, 0.042, 0.038, 0.0),
	])
	var stain_tex := GradientTexture2D.new()
	stain_tex.gradient = stain_grad
	stain_tex.fill = GradientTexture2D.FILL_RADIAL
	stain_tex.fill_from = Vector2(0.5, 0.5)
	stain_tex.fill_to = Vector2(1.0, 0.5)
	stain_tex.width = 128
	stain_tex.height = 128
	var stain_mat := StandardMaterial3D.new()
	stain_mat.albedo_texture = stain_tex
	stain_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	stain_mat.roughness = 0.96
	stain_mat.metallic = 0.0
	stain_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in range(26):
		var zz := -650.0 + randf() * 710.0
		var q := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(randf_range(1.6, 4.2), randf_range(2.6, 7.0))
		q.mesh = pm
		q.position = Vector3(road_x(zz) + randf_range(-5.5, 5.5), ground_y(zz) + 0.02, zz)
		q.material_override = stain_mat
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		q.set_meta("on_road", true)
		add_child(q)
		props.append(q)
	# 路肩碎石与杂草
	for i in range(50):
		var zz := -650.0 + randf() * 710.0
		var side := 1.0 if randf() > 0.5 else -1.0
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(randf_range(0.25, 0.9), randf_range(0.12, 0.45), randf_range(0.25, 0.9))
		mi.mesh = bm
		mi.rotation.y = randf() * TAU
		mi.position = Vector3(
			road_x(zz) + side * randf_range(ROAD_HALF + 0.4, ROAD_HALF + 10.0),
			ground_y(zz) + bm.size.y * 0.4,
			zz)
		mi.material_override = _mat(Color(0.24, 0.22, 0.18))
		mi.set_meta("y_off", bm.size.y * 0.4)
		add_child(mi)
		props.append(mi)
	# 野花：三色小贴片散布草丛间
	var flower_mats := [_mat(Color(0.9, 0.36, 0.42)), _mat(Color(0.95, 0.82, 0.25)), _mat(Color(0.55, 0.5, 0.92))]
	for fm in flower_mats:
		fm.cull_mode = BaseMaterial3D.CULL_DISABLED
	# 野花：细茎 + 花冠小十字贴片
	var stem_mat := _mat(Color(0.16, 0.3, 0.12))
	for i in range(60):
		var zz := -650.0 + randf() * 710.0
		var side := 1.0 if randf() > 0.5 else -1.0
		var flower := Node3D.new()
		flower.position = Vector3(
			road_x(zz) + side * randf_range(ROAD_HALF + 1.0, ROAD_HALF + 22.0),
			ground_y(zz),
			zz)
		var fh := randf_range(0.28, 0.55)
		var stem_mi := MeshInstance3D.new()
		var stem_bm := BoxMesh.new()
		stem_bm.size = Vector3(0.03, fh, 0.03)
		stem_mi.mesh = stem_bm
		stem_mi.material_override = stem_mat
		stem_mi.position.y = fh * 0.5
		flower.add_child(stem_mi)
		var fq := QuadMesh.new()
		fq.size = Vector2(0.16, 0.16)
		var head := MeshInstance3D.new()
		head.mesh = fq
		head.material_override = flower_mats[i % flower_mats.size()]
		head.position.y = fh + 0.05
		head.rotation.y = randf() * PI
		flower.add_child(head)
		var head2 := MeshInstance3D.new()
		head2.mesh = fq
		head2.material_override = flower_mats[i % flower_mats.size()]
		head2.position.y = fh + 0.05
		head2.rotation.y = PI * 0.5
		flower.add_child(head2)
		add_child(flower)
		props.append(flower)

# ---------- 方舟集结点（终点营地） ----------
## 车接近 680km 终点时一次性生成：钢制大门、哨塔、围墙、帐篷、灯海、人群
## 大门锚定 680km 对应世界坐标：营地在 672km 时生成（灯海先进入视野），680km 时大门恰在车前 40m
func _spawn_ark_camp() -> void:
	var remain_world := (GOAL_KM - dist_km) * KMH_FACTOR
	var gate_z := rv.global_position.z - remain_world + 40.0
	var gy := ground_y(gate_z)
	var camp := Node3D.new()
	camp.name = "ArkCamp"
	camp.position = Vector3(0.0, 0.0, gate_z)
	add_child(camp)
	var rng := RandomNumberGenerator.new()
	rng.seed = 680

	var steel := _mat(Color(0.32, 0.33, 0.34))
	steel.metallic = 0.6
	steel.roughness = 0.45
	var dark_steel := _mat(Color(0.2, 0.2, 0.21))
	dark_steel.metallic = 0.5
	var concrete := _mat(Color(0.42, 0.4, 0.36))
	var canvas_olive := _mat(Color(0.27, 0.3, 0.22))
	var canvas_sand := _mat(Color(0.36, 0.32, 0.24))

	# 硬化空地（大门内侧）
	var pad_mi := MeshInstance3D.new()
	var padm := PlaneMesh.new()
	padm.size = Vector2(90.0, 120.0)
	pad_mi.mesh = padm
	# PlaneMesh 原生水平（XZ），无需 rotate_x；旧代码多转 -90° 会把营地地坪竖成巨墙
	pad_mi.position = Vector3(0.0, ground_y(gate_z - 60.0) + 0.02, -60.0)
	pad_mi.material_override = _mat(Color(0.22, 0.21, 0.19))
	camp.add_child(pad_mi)

	# 发光材质（灯光）
	var warm_glow := _emis_mat(Color(1.0, 0.78, 0.42), 2.2)

	# 门柱（2）
	for sx in [-6.0, 6.0]:
		var post := MeshInstance3D.new()
		var pm2 := BoxMesh.new()
		pm2.size = Vector3(1.6, 8.0, 1.6)
		post.mesh = pm2
		post.position = Vector3(sx, gy + 4.0, 0.0)
		post.material_override = concrete
		camp.add_child(post)
		var cap := MeshInstance3D.new()
		var capm := BoxMesh.new()
		capm.size = Vector3(2.2, 0.6, 2.2)
		cap.mesh = capm
		cap.position = Vector3(sx, gy + 8.3, 0.0)
		cap.material_override = dark_steel
		camp.add_child(cap)
		# 柱顶灯
		var lamp := MeshInstance3D.new()
		lamp.mesh = SphereMesh.new()
		lamp.mesh.radius = 0.35
		lamp.mesh.height = 0.7
		lamp.position = Vector3(sx, gy + 8.7, 0.0)
		lamp.material_override = warm_glow
		camp.add_child(lamp)
		var pl := OmniLight3D.new()
		pl.light_color = Color(1.0, 0.8, 0.5)
		pl.light_energy = 3.0
		pl.omni_range = 22.0
		pl.position = lamp.position
		camp.add_child(pl)

	# 钢制大门两扇（向外侧敞开）
	for sx in [-1.0, 1.0]:
		var pivot := Node3D.new()
		pivot.position = Vector3(sx * 5.2, gy, 0.0)
		pivot.rotation.y = sx * 1.15
		camp.add_child(pivot)
		var leaf := MeshInstance3D.new()
		var lm := BoxMesh.new()
		lm.size = Vector3(4.4, 5.6, 0.28)
		leaf.mesh = lm
		leaf.position.x = sx * 2.2
		leaf.position.y = 2.8
		leaf.material_override = steel
		pivot.add_child(leaf)
		for by in [-1.6, 0.0, 1.6]:
			var bar := MeshInstance3D.new()
			var bm2 := BoxMesh.new()
			bm2.size = Vector3(4.2, 0.18, 0.4)
			bar.mesh = bm2
			bar.position = Vector3(sx * 2.2, 2.8 + by, 0.05)
			bar.material_override = dark_steel
			pivot.add_child(bar)

	# 横梁 + 方舟标识牌
	var beam := MeshInstance3D.new()
	var beamm := BoxMesh.new()
	beamm.size = Vector3(15.0, 1.4, 1.0)
	beam.mesh = beamm
	beam.position = Vector3(0.0, gy + 8.6, 0.0)
	beam.material_override = steel
	camp.add_child(beam)
	var sign := Label3D.new()
	sign.text = "方舟集结点"
	sign.font_size = 96
	sign.pixel_size = 0.009
	sign.outline_size = 12
	sign.outline_modulate = Color(0.1, 0.06, 0.02)
	sign.modulate = Color(1.0, 0.82, 0.45)
	sign.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	sign.position = Vector3(0.0, gy + 8.6, 0.55)
	camp.add_child(sign)

	# 围墙：集装箱墙向两侧延伸
	for k in range(7):
		var ox := 11.0 + k * 7.2
		for sx in [-1.0, 1.0]:
			var box := MeshInstance3D.new()
			var bxm := BoxMesh.new()
			bxm.size = Vector3(7.0, 3.0, 2.8)
			box.mesh = bxm
			var ccol := Color(0.28, 0.3, 0.26) if k % 2 == 0 else Color(0.24, 0.26, 0.28)
			box.material_override = _mat(ccol)
			box.position = Vector3(sx * ox, gy + 1.5, (2.0 if k % 2 == 0 else -2.0))
			camp.add_child(box)

	# 哨塔（2 座）
	for sx in [-14.0, 14.0]:
		var tg := Node3D.new()
		tg.position = Vector3(sx, gy, -4.0)
		camp.add_child(tg)
		for lx in [-1.0, 1.0]:
			for lz in [-1.0, 1.0]:
				var leg := MeshInstance3D.new()
				var legm := BoxMesh.new()
				legm.size = Vector3(0.22, 7.0, 0.22)
				leg.mesh = legm
				leg.position = Vector3(lx, 3.5, lz)
				leg.material_override = dark_steel
				tg.add_child(leg)
		var deck := MeshInstance3D.new()
		var dm := BoxMesh.new()
		dm.size = Vector3(3.0, 0.3, 3.0)
		deck.mesh = dm
		deck.position.y = 7.1
		deck.material_override = steel
		tg.add_child(deck)
		var hut := MeshInstance3D.new()
		var htm := BoxMesh.new()
		htm.size = Vector3(2.6, 1.8, 2.6)
		hut.mesh = htm
		hut.position.y = 8.15
		hut.material_override = canvas_olive
		tg.add_child(hut)
		var tlamp := MeshInstance3D.new()
		tlamp.mesh = SphereMesh.new()
		tlamp.mesh.radius = 0.3
		tlamp.mesh.height = 0.6
		tlamp.position = Vector3(0.0, 9.3, 0.0)
		tlamp.material_override = warm_glow
		tg.add_child(tlamp)
		var tl := SpotLight3D.new()
		tl.light_color = Color(1.0, 0.82, 0.55)
		tl.light_energy = 4.0
		tl.spot_range = 40.0
		tl.spot_angle = 40.0
		tl.position = Vector3(0.0, 9.0, 0.0)
		tl.rotation_degrees = Vector3(-25, -sx * 26.0, 0)
		tg.add_child(tl)
		# 探照灯循环扫视；两塔起摆方向相反形成错相
		var sweep_to: float = sx * 26.0
		var stw := camp.create_tween().set_loops()
		stw.tween_property(tl, "rotation_degrees:y", sweep_to, 5.2).set_trans(Tween.TRANS_SINE)
		stw.tween_property(tl, "rotation_degrees:y", -sx * 26.0, 5.2).set_trans(Tween.TRANS_SINE)

	# 帐篷群（两列排布）：底箱 + 双人字斜面顶
	for i in range(12):
		var col_i := i % 2
		var row_i := i / 2
		var tz := -24.0 - row_i * 9.0
		var t := Node3D.new()
		var tx := -9.0 + col_i * 18.0
		t.position = Vector3(tx, ground_height(tx, gate_z + tz), tz)
		camp.add_child(t)
		var tmat: StandardMaterial3D = canvas_olive if i % 2 == 0 else canvas_sand
		var body := MeshInstance3D.new()
		var bodym := BoxMesh.new()
		bodym.size = Vector3(3.6, 1.5, 4.4)
		body.mesh = bodym
		body.position.y = 0.75
		body.material_override = tmat
		t.add_child(body)
		for rs in [-1.0, 1.0]:
			var roof := MeshInstance3D.new()
			var rm := BoxMesh.new()
			rm.size = Vector3(2.25, 0.12, 4.7)
			roof.mesh = rm
			roof.position = Vector3(rs * 0.95, 1.95, 0.0)
			roof.rotation.z = rs * -0.62
			roof.material_override = tmat
			t.add_child(roof)
		# 帐篷前暖光
		var tl2 := OmniLight3D.new()
		tl2.light_color = Color(1.0, 0.72, 0.4)
		tl2.light_energy = 1.1
		tl2.omni_range = 7.0
		tl2.position = Vector3(0.0, 1.4, 2.8)
		t.add_child(tl2)

	# 灯海：大门两侧纵深散布的暖光点
	for i in range(46):
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var lx := side * rng.randf_range(10.0, 46.0)
		var lz := -rng.randf_range(6.0, 115.0)
		var bulb := MeshInstance3D.new()
		bulb.mesh = SphereMesh.new()
		bulb.mesh.radius = 0.22
		bulb.mesh.height = 0.44
		bulb.position = Vector3(lx, ground_height(lx, gate_z + lz) + rng.randf_range(1.6, 3.2), lz)
		bulb.material_override = warm_glow
		camp.add_child(bulb)

	# 人群：大门两侧聚集欢呼的人影（躯干+头+双臂挥动）
	var coat_cols: Array[Color] = [
		Color(0.2, 0.24, 0.18), Color(0.28, 0.2, 0.15), Color(0.16, 0.2, 0.26),
		Color(0.3, 0.26, 0.16), Color(0.24, 0.15, 0.17), Color(0.18, 0.18, 0.18)
	]
	for i in range(22):
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var p := Node3D.new()
		p.position = Vector3(side * rng.randf_range(7.5, 13.0), gy, rng.randf_range(-6.0, 10.0))
		p.rotation.y = -side * PI / 2.0 + rng.randf_range(-0.4, 0.4)
		camp.add_child(p)
		var coat := _mat(coat_cols[randi() % coat_cols.size()])
		var torso := MeshInstance3D.new()
		var tm2 := CapsuleMesh.new()
		tm2.radius = 0.26
		tm2.height = 1.15
		torso.mesh = tm2
		torso.position.y = 0.86
		torso.material_override = coat
		p.add_child(torso)
		var head := MeshInstance3D.new()
		var hm2 := SphereMesh.new()
		hm2.radius = 0.18
		hm2.height = 0.36
		head.mesh = hm2
		head.position.y = 1.62
		head.material_override = _mat(Color(0.62, 0.5, 0.4))
		p.add_child(head)
		var arms: Array[Node3D] = []
		for hsx in [-1.0, 1.0]:
			var arm_node := Node3D.new()
			arm_node.position = Vector3(hsx * 0.3, 1.3, 0.0)
			arm_node.rotation.x = -1.9
			arm_node.rotation.z = hsx * 0.3
			p.add_child(arm_node)
			var arm := MeshInstance3D.new()
			var am2 := CapsuleMesh.new()
			am2.radius = 0.08
			am2.height = 0.7
			arm.mesh = am2
			arm.position.y = -0.32
			arm.material_override = coat
			arm_node.add_child(arm)
			arms.append(arm_node)
		# 挥手 + 身体起伏（各人节奏错相）
		var period := rng.randf_range(0.5, 0.9)
		var wave := camp.create_tween().set_loops()
		wave.tween_property(arms[0], "rotation:x", -2.5, period).set_trans(Tween.TRANS_SINE)
		wave.tween_property(arms[0], "rotation:x", -1.5, period).set_trans(Tween.TRANS_SINE)
		var wave2 := camp.create_tween().set_loops()
		wave2.tween_property(arms[1], "rotation:x", -1.4, period * 1.3).set_trans(Tween.TRANS_SINE)
		wave2.tween_property(arms[1], "rotation:x", -2.4, period * 1.3).set_trans(Tween.TRANS_SINE)
		var bounce := camp.create_tween().set_loops()
		bounce.tween_property(p, "position:y", gy + 0.18, period).set_trans(Tween.TRANS_SINE)
		bounce.tween_property(p, "position:y", gy, period).set_trans(Tween.TRANS_SINE)

	# 篝火（大门内侧正中）
	var fire := MeshInstance3D.new()
	fire.mesh = CylinderMesh.new()
	fire.mesh.top_radius = 0.5
	fire.mesh.bottom_radius = 0.6
	fire.mesh.height = 0.5
	fire.position = Vector3(0.0, ground_y(gate_z - 14.0) + 0.25, -14.0)
	fire.material_override = _emis_mat(Color(1.0, 0.5, 0.15), 3.0)
	camp.add_child(fire)
	var fl := OmniLight3D.new()
	fl.light_color = Color(1.0, 0.55, 0.2)
	fl.light_energy = 2.4
	fl.omni_range = 14.0
	fl.position = fire.position + Vector3(0.0, 1.2, 0.0)
	camp.add_child(fl)
	# 篝火明暗跳动
	var flicker := camp.create_tween().set_loops()
	flicker.tween_property(fl, "light_energy", 3.4, 0.16)
	flicker.tween_property(fl, "light_energy", 2.0, 0.22)

	# 篝火炊烟：灰色半透明贴片粒子，缓慢上飘并横向漂移
	var smoke := CPUParticles3D.new()
	smoke.amount = 64
	smoke.lifetime = 4.6
	smoke.lifetime_randomness = 0.5
	smoke.preprocess = 2.0
	smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	smoke.emission_sphere_radius = 0.45
	smoke.position = fire.position + Vector3(0.0, 0.7, 0.0)
	smoke.direction = Vector3(0.3, 1.0, 0.0)
	smoke.spread = 22.0
	smoke.gravity = Vector3(1.1, 0.25, 0.0)
	smoke.initial_velocity_min = 0.5
	smoke.initial_velocity_max = 0.9
	smoke.scale_amount_min = 0.9
	smoke.scale_amount_max = 1.6
	var alpha_ramp := Gradient.new()
	alpha_ramp.add_point(0.0, Color(0.55, 0.53, 0.5, 0.0))
	alpha_ramp.add_point(0.28, Color(0.55, 0.53, 0.5, 0.13))
	alpha_ramp.add_point(1.0, Color(0.55, 0.53, 0.5, 0.0))
	smoke.color_ramp = alpha_ramp
	var sq := QuadMesh.new()
	sq.size = Vector2(0.5, 0.5)
	var soft := Gradient.new()
	soft.add_point(0.0, Color(1, 1, 1, 1))
	soft.add_point(0.55, Color(1, 1, 1, 0.65))
	soft.add_point(1.0, Color(1, 1, 1, 0))
	var soft_tex := GradientTexture2D.new()
	soft_tex.gradient = soft
	soft_tex.width = 64
	soft_tex.height = 64
	soft_tex.fill = GradientTexture2D.FILL_RADIAL
	soft_tex.fill_from = Vector2(0.5, 0.5)
	soft_tex.fill_to = Vector2(0.854, 0.854)
	var sm := StandardMaterial3D.new()
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.albedo_texture = soft_tex
	sm.albedo_color = Color(0.55, 0.53, 0.5)
	sm.vertex_color_use_as_albedo = true
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm.billboard_keep_scale = true
	sq.material = sm
	smoke.mesh = sq
	camp.add_child(smoke)

	# 门柱顶飘扬的方舟旗：横杆 + 软旗片，tween 循环缩放 x 模拟风摆
	for sx in [-1.0, 1.0]:
		var fp := Node3D.new()
		fp.position = Vector3(sx * 6.0, gy + 9.4, 0.0)
		camp.add_child(fp)
		var yard := MeshInstance3D.new()
		var ym := BoxMesh.new()
		ym.size = Vector3(2.2, 0.1, 0.1)
		yard.mesh = ym
		yard.position.x = sx * 1.0
		yard.material_override = dark_steel
		fp.add_child(yard)
		var flag := MeshInstance3D.new()
		var fm := BoxMesh.new()
		fm.size = Vector3(1.8, 1.0, 0.04)
		flag.mesh = fm
		# 旗片绕门柱那一侧摆动：原点平移到旗杆端后缩放
		flag.position = Vector3(sx * 2.0, -0.05, 0.0)
		flag.scale.x = 1.0
		flag.material_override = _mat(Color(0.62, 0.18, 0.14))
		fp.add_child(flag)
		var flag_swing := camp.create_tween().set_loops()
		flag_swing.tween_property(flag, "scale:x", 0.86, 0.9).set_trans(Tween.TRANS_SINE)
		flag_swing.tween_property(flag, "scale:x", 1.0, 0.9).set_trans(Tween.TRANS_SINE)

	# 营地停车场：几辆废弃/驻扎车辆残骸，硬化空地两侧
	var wreck_cols: Array[Color] = [
		Color(0.3, 0.32, 0.28), Color(0.24, 0.26, 0.3), Color(0.34, 0.26, 0.2),
	]
	for i in range(5):
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var w := _make_wreck(wreck_cols[i % wreck_cols.size()], rng, i)
		var wx := side * rng.randf_range(22.0, 34.0)
		w.position = Vector3(wx, ground_height(wx, gate_z - 30.0 - i * 14.0), -30.0 - i * 14.0)
		w.rotation.y = side * rng.randf_range(-0.3, 0.35)
		camp.add_child(w)

	# 围墙巡逻哨兵：两人沿营地纵深往返走动
	for gi in range(2):
		var guard := Node3D.new()
		var gside: float = -1.0 if gi == 0 else 1.0
		guard.position = Vector3(gside * 13.0, gy, -6.0)
		guard.rotation.y = -gside * PI / 2.0
		camp.add_child(guard)
		var gcoat := _mat(Color(0.18, 0.22, 0.16))
		var gtorso := MeshInstance3D.new()
		var gtm := CapsuleMesh.new()
		gtm.radius = 0.24
		gtm.height = 1.1
		gtorso.mesh = gtm
		gtorso.position.y = 0.86
		gtorso.material_override = gcoat
		guard.add_child(gtorso)
		var ghead := MeshInstance3D.new()
		var ghm := SphereMesh.new()
		ghm.radius = 0.17
		ghm.height = 0.34
		ghead.mesh = ghm
		ghead.position.y = 1.6
		ghead.material_override = _mat(Color(0.6, 0.48, 0.38))
		guard.add_child(ghead)
		# 头盔
		var helm := MeshInstance3D.new()
		var helm_m := SphereMesh.new()
		helm_m.radius = 0.19
		helm_m.height = 0.26
		helm.mesh = helm_m
		helm.position.y = 1.66
		helm.material_override = dark_steel
		guard.add_child(helm)
		# 巡逻：沿 z 走到营地深处再返回，到位转身
		var far_z := -90.0 - gi * 18.0
		var patrol := camp.create_tween().set_loops()
		patrol.tween_property(guard, "position:z", far_z, 18.0).set_trans(Tween.TRANS_LINEAR)
		patrol.tween_property(guard, "rotation:y", gside * PI / 2.0, 0.6)
		patrol.tween_property(guard, "position:z", -6.0, 18.0).set_trans(Tween.TRANS_LINEAR)
		patrol.tween_property(guard, "rotation:y", -gside * PI / 2.0, 0.6)
		# 走动时身体轻微起伏
		var gstep := camp.create_tween().set_loops()
		gstep.tween_property(guard, "position:y", gy + 0.07, 0.34).set_trans(Tween.TRANS_SINE)
		gstep.tween_property(guard, "position:y", gy, 0.34).set_trans(Tween.TRANS_SINE)

## 程序化废弃/驻扎车辆残骸：锈蚀车身 + 驾驶舱 + 歪斜车轮，随机破损
func _make_wreck(col: Color, rng: RandomNumberGenerator, seed_i: int) -> Node3D:
	var w := Node3D.new()
	var body_mat := _mat(col)
	var body := MeshInstance3D.new()
	var bm3 := BoxMesh.new()
	bm3.size = Vector3(2.0, 0.9, 4.2)
	body.mesh = bm3
	body.position.y = 0.85
	body.material_override = body_mat
	w.add_child(body)
	var cab := MeshInstance3D.new()
	var cm3 := BoxMesh.new()
	cm3.size = Vector3(1.9, 0.85, 1.8)
	cab.mesh = cm3
	cab.position = Vector3(0.0, 1.5, -0.9)
	cab.material_override = body_mat
	w.add_child(cab)
	# 破碎挡风玻璃（暗色）
	var glass := MeshInstance3D.new()
	var glm := BoxMesh.new()
	glm.size = Vector3(1.5, 0.5, 0.06)
	glass.mesh = glm
	glass.position = Vector3(0.0, 1.55, -1.84)
	glass.material_override = _mat(Color(0.12, 0.14, 0.15))
	w.add_child(glass)
	# 四个歪斜车轮
	var wheel_mat := _mat(Color(0.08, 0.08, 0.08))
	for wx in [-1.05, 1.05]:
		for wz in [-1.4, 1.4]:
			var wheel := MeshInstance3D.new()
			var wm := CylinderMesh.new()
			wm.top_radius = 0.42
			wm.bottom_radius = 0.42
			wm.height = 0.3
			wheel.mesh = wm
			wheel.rotation.z = PI * 0.5
			wheel.position = Vector3(wx, 0.42, wz)
			wheel.rotation.y = rng.randf_range(-0.3, 0.3)
			wheel.material_override = wheel_mat
			w.add_child(wheel)
	# 随机一辆侧倾/陷胎，显破败
	if seed_i % 2 == 0:
		w.rotation.z = rng.randf_range(-0.06, 0.06)
		w.position.y = -0.15
	return w

func _make_scenery(z: float) -> Node3D:
	var root := Node3D.new()
	var side := 1.0 if randf() > 0.5 else -1.0
	# 路肩（车可开）到 21m：带碰撞/实心景物一律放 22m 外，杜绝贴路穿车
	# x_band：横向距离带写入 meta，世界回收按带重放（否则高楼会被回收贴到路边）
	var sx2 := road_x(z) + side * (ROAD_HALF + 15.0 + randf() * 22.0)
	root.position = Vector3(sx2, ground_height(sx2, z), z)
	root.set_meta("x_band", Vector2(ROAD_HALF + 15.0, ROAD_HALF + 37.0))
	# 出生区同样混入程序化设施/车残骸，让近处就有可读的末日生活痕迹
	var facility_roll := randf()
	if facility_roll < 0.10:
		root.rotation.y = side * PI * 0.5 + randf_range(-0.12, 0.12)
		if facility_roll < 0.03:
			_build_wreck(root)
		else:
			_build_facility(root, randi() % 6)
		add_child(root)
		return root
	var roll := randf()
	if roll < 0.06:
		# 枯树：树干 + 歪斜枯枝（少量点缀，提醒这是末世）
		var trunk := MeshInstance3D.new()
		var tm := CylinderMesh.new()
		tm.top_radius = 0.1
		tm.bottom_radius = 0.3
		tm.height = randf_range(3.5, 6.5)
		trunk.mesh = tm
		trunk.position.y = tm.height * 0.5
		trunk.material_override = _mat(Color(0.16, 0.13, 0.1))
		root.add_child(trunk)
		_solid_box(root, Vector3(0.6, tm.height, 0.6), Vector3(0, tm.height * 0.5, 0))
		for k in randi_range(2, 4):
			var br := MeshInstance3D.new()
			var bm := CylinderMesh.new()
			bm.top_radius = 0.03
			bm.bottom_radius = 0.09
			bm.height = randf_range(1.2, 2.4)
			br.mesh = bm
			br.position.y = tm.height * randf_range(0.55, 0.95)
			br.rotation = Vector3(randf_range(-0.9, 0.9), randf() * TAU, randf_range(-0.9, 0.9))
			br.material_override = _mat(Color(0.14, 0.11, 0.09))
			root.add_child(br)
	elif roll < 0.30:
		# 阔叶绿树：树干 + 三团鲜绿叶冠，末世里草木照样疯长
		var tree := _make_broadleaf()
		root.add_child(tree)
		_solid_box(root, Vector3(0.6, 5.5, 0.6), Vector3(0, 2.75, 0))
	elif roll < 0.44:
		# 常青松树：矮干 + 三层锥形树冠
		var pine := _make_pine()
		root.add_child(pine)
		_solid_box(root, Vector3(0.5, 3.0, 0.5), Vector3(0, 1.5, 0))
	elif roll < 0.56:
		# 废弃电线杆
		var pole := MeshInstance3D.new()
		var pm := CylinderMesh.new()
		pm.top_radius = 0.1
		pm.bottom_radius = 0.16
		pm.height = randf_range(7.0, 9.0)
		pole.mesh = pm
		pole.position.y = pm.height * 0.5
		pole.material_override = _mat(Color(0.25, 0.24, 0.22))
		root.add_child(pole)
		_solid_box(root, Vector3(0.35, pm.height, 0.35), Vector3(0, pm.height * 0.5, 0))
		var cross := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(2.6, 0.14, 0.14)
		cross.mesh = cm
		cross.position.y = pm.height * 0.88
		cross.material_override = _mat(Color(0.22, 0.21, 0.19))
		root.add_child(cross)
	elif roll < 0.70:
		# 废墟楼：近处矮楼 + 远处玻璃幕墙高楼天际线
		# far 楼带必须止于山脊内缘(150m)之前：ridge 条带高度不在 ground_height 内，跨带会被山体吞掉半截
		var far := randf() < 0.55
		var b := _make_ruin_building(far)
		root.add_child(b)
		root.position.x = road_x(z) + side * (randf_range(105.0, 140.0) if far else randf_range(45.0, 90.0))
		root.set_meta("x_band", Vector2(105.0, 140.0) if far else Vector2(45.0, 90.0))
		# x 移出远处后按新位置的地形高度重算 y，否则楼悬浮/埋地
		# 落地取 footprint 四角地面最高点，低侧用混凝土基座补齐：陡坡上单点取高会一脚悬空
		var foot: Vector2 = b.get_meta("foot")
		var gy_hi := -INF
		var gy_lo := INF
		for c in [Vector2(-foot.x, -foot.y), Vector2(foot.x, -foot.y), Vector2(-foot.x, foot.y), Vector2(foot.x, foot.y)]:
			var g := ground_height(root.position.x + c.x, z + c.y)
			gy_hi = maxf(gy_hi, g)
			gy_lo = minf(gy_lo, g)
		root.position.y = gy_hi
		var base_h := gy_hi - gy_lo + 2.0
		var pedestal := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(foot.x * 2.0, base_h, foot.y * 2.0)
		pedestal.mesh = pm
		pedestal.position.y = -base_h * 0.5
		pedestal.material_override = _mat(Color(0.36, 0.37, 0.38))
		b.add_child(pedestal)
	elif roll < 0.82:
		# 路边广告牌：双腿 + 锈蚀面板
		for px in [-1.1, 1.1]:
			var leg := MeshInstance3D.new()
			var lm := BoxMesh.new()
			lm.size = Vector3(0.14, 3.2, 0.14)
			leg.mesh = lm
			leg.position = Vector3(px, 1.6, 0)
			leg.material_override = _mat(Color(0.2, 0.19, 0.17))
			root.add_child(leg)
			_solid_box(root, Vector3(0.2, 3.2, 0.2), Vector3(px, 1.6, 0))
		var panel := MeshInstance3D.new()
		var plm := BoxMesh.new()
		plm.size = Vector3(3.4, 1.9, 0.12)
		panel.mesh = plm
		panel.position.y = 3.8
		panel.rotation.y = randf_range(-0.15, 0.15)
		panel.material_override = _mat(Color(0.36, 0.3, 0.24))
		root.add_child(panel)
		root.position.x = road_x(z) + side * randf_range(ROAD_HALF + 15.0, ROAD_HALF + 21.0)
		root.set_meta("x_band", Vector2(ROAD_HALF + 15.0, ROAD_HALF + 21.0))
	elif roll < 0.90:
		# 茂盛灌木：两团鲜绿球丛，部分顶端点缀花色
		var shrub_col := Color(0.075, 0.15, 0.05).lerp(Color(0.13, 0.2, 0.06), randf())
		for n in randi_range(2, 3):
			var tu := MeshInstance3D.new()
			var tum := CylinderMesh.new()
			tum.top_radius = randf_range(0.35, 0.6)
			tum.bottom_radius = randf_range(0.45, 0.8)
			tum.height = randf_range(0.7, 1.3)
			tum.radial_segments = 6
			tu.mesh = tum
			tu.position = Vector3(randf_range(-0.7, 0.7), tum.height * 0.5, randf_range(-0.7, 0.7))
			tu.rotation.y = randf() * TAU
			tu.material_override = _mat(shrub_col)
			root.add_child(tu)
	elif roll < 0.96:
		# 混凝土残块
		var c := MeshInstance3D.new()
		var cm2 := BoxMesh.new()
		cm2.size = Vector3(randf_range(1.2, 3.0), randf_range(0.4, 1.2), randf_range(1.2, 3.0))
		c.mesh = cm2
		c.position = Vector3(randf_range(-1, 1), cm2.size.y * 0.5, randf_range(-1, 1))
		c.rotation.y = randf() * TAU
		c.material_override = _mat(Color(0.3, 0.29, 0.27))
		root.add_child(c)
	else:
		# 锈蚀油桶
		var d := MeshInstance3D.new()
		var dm := CylinderMesh.new()
		dm.top_radius = 0.32
		dm.bottom_radius = 0.32
		dm.height = 0.9
		d.mesh = dm
		d.position.y = 0.45
		d.material_override = _mat(Color(0.42, 0.25, 0.12))
		root.add_child(d)
	add_child(root)
	return root

## 分模块废墟楼：多段错位退台 + 断顶 + 爆窗 + 屋顶残骸/钢筋，远近共用
func _make_ruin_building(far: bool) -> Node3D:
	var root := Node3D.new()
	var base_w := randf_range(9.0, 17.0) if far else randf_range(5.0, 9.5)
	var base_d := randf_range(9.0, 15.0) if far else randf_range(5.0, 9.5)
	root.set_meta("foot", Vector2(base_w, base_d) * 0.5)
	var total_h := randf_range(28.0, 70.0) if far else randf_range(6.0, 15.0)
	var base: Color
	var win: Color
	if far:
		# 远处楼靠窗洞对比读出体量：底色不能太白，否则雾一洗就成无窗灰盒
		# 远处楼靠窗洞对比读出体量：底色偏冷的灰蓝会读成现代玻璃塔，改灰褐混凝土
		base = Color(0.50, 0.50, 0.47)
		win = Color(0.12, 0.18, 0.27)
	else:
		base = [Color(0.62, 0.58, 0.52), Color(0.55, 0.44, 0.36), Color(0.48, 0.48, 0.49)][randi() % 3]
		win = Color(0.16, 0.18, 0.2)
	var dark_mat := _mat(Color(0.10, 0.11, 0.12))
	var roof_mat := _mat(base.darkened(0.3))
	var seg_n := randi_range(2, 4) if far else randi_range(2, 3)
	var y := 0.0
	var cur_w := base_w
	var cur_d := base_d
	var off_x := 0.0
	var off_z := 0.0
	for s in seg_n:
		var is_top := s == seg_n - 1
		var remain := total_h - y
		var h := remain * randf_range(0.34, 0.52) if not is_top else remain
		var w := cur_w * randf_range(0.78, 1.02) if not is_top else cur_w
		var d := cur_d * randf_range(0.80, 1.02) if not is_top else cur_d
		off_x += randf_range(-0.5, 0.5) * (cur_w - w) * 0.5
		off_z += randf_range(-0.5, 0.5) * (cur_d - d) * 0.5
		var cols := int(clampf(w / 2.4, 2.0, 8.0))
		var rows := int(clampf(h / 3.0, 1.0, 22.0))
		var facade := StandardMaterial3D.new()
		facade.albedo_texture = _facade_tex(cols, rows, base.darkened(0.04 * float(s)), win)
		facade.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
		facade.specular_mode = BaseMaterial3D.SPECULAR_TOON
		facade.metallic_specular = 0.15
		facade.roughness = 0.85
		if is_top and far:
			# 断顶：顶层拆成高低两块残墙，形成参差轮廓而不是整齐方盒
			var split := randf_range(0.35, 0.62)
			for part in 2:
				var pw: float = w * (split if part == 0 else 1.0 - split)
				var px: float = off_x - w * (0.5 - split * 0.5) if part == 0 else off_x + w * (0.5 - (1.0 - split) * 0.5)
				var ph: float = h * (randf_range(0.55, 1.0) if part == 0 else randf_range(0.30, 0.78))
				var mi := MeshInstance3D.new()
				var bm := BoxMesh.new()
				bm.size = Vector3(pw, ph, d)
				mi.mesh = bm
				mi.position = Vector3(px, y + ph * 0.5, off_z)
				mi.material_override = facade
				root.add_child(mi)
		else:
			var mi := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(w, h, d)
			mi.mesh = bm
			mi.position = Vector3(off_x, y + h * 0.5, off_z)
			mi.material_override = facade
			root.add_child(mi)
		# 爆窗：面向道路的一侧随机几层留黑洞口
		var holes := randi_range(1, 3)
		for _k in holes:
			var hw := w * randf_range(0.18, 0.4)
			var hh := randf_range(1.0, 2.2)
			var hole := MeshInstance3D.new()
			var hm := BoxMesh.new()
			hm.size = Vector3(hw, hh, 0.12)
			hole.mesh = hm
			hole.position = Vector3(off_x + randf_range(-w * 0.3, w * 0.3), y + randf_range(h * 0.25, h * 0.8), off_z + d * 0.5 + 0.04)
			hole.material_override = dark_mat
			root.add_child(hole)
		y += h
		cur_w = w
		cur_d = d
	# 屋顶残骸：碎板、通风箱、倾斜钢筋
	for _k in randi_range(2, 4):
		var rub := MeshInstance3D.new()
		var rm := BoxMesh.new()
		rm.size = Vector3(randf_range(0.6, 2.0), randf_range(0.15, 0.5), randf_range(0.6, 1.8))
		rub.mesh = rm
		rub.position = Vector3(off_x + randf_range(-cur_w * 0.35, cur_w * 0.35), total_h + 0.2, off_z + randf_range(-cur_d * 0.35, cur_d * 0.35))
		rub.rotation = Vector3(randf_range(-0.2, 0.2), randf() * TAU, randf_range(-0.2, 0.2))
		rub.material_override = roof_mat
		root.add_child(rub)
	for _k in randi_range(1, 3):
		var rebar := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.02
		cm.bottom_radius = 0.035
		cm.height = randf_range(1.2, 3.0)
		rebar.mesh = cm
		rebar.position = Vector3(off_x + randf_range(-cur_w * 0.4, cur_w * 0.4), total_h + cm.height * 0.4, off_z + randf_range(-cur_d * 0.4, cur_d * 0.4))
		rebar.rotation = Vector3(randf_range(-0.5, 0.5), randf() * TAU, randf_range(-0.5, 0.5))
		rebar.material_override = _mat(Color(0.30, 0.22, 0.16))
		root.add_child(rebar)
	if far and randf() < 0.5:
		var antenna := MeshInstance3D.new()
		var am2 := CylinderMesh.new()
		am2.top_radius = 0.05
		am2.bottom_radius = 0.08
		am2.height = randf_range(3.0, 8.0)
		antenna.mesh = am2
		antenna.position = Vector3(off_x + randf_range(-cur_w * 0.3, cur_w * 0.3), total_h + am2.height * 0.5, off_z)
		antenna.material_override = _mat(Color(0.25, 0.25, 0.26))
		root.add_child(antenna)
	# 基座碎块：让楼体与地面咬合，而不是平插进土里
	for _k in randi_range(2, 4):
		var chunk := MeshInstance3D.new()
		var km := BoxMesh.new()
		km.size = Vector3(randf_range(0.8, 2.2), randf_range(0.3, 0.9), randf_range(0.8, 2.2))
		chunk.mesh = km
		chunk.position = Vector3(randf_range(-base_w * 0.6, base_w * 0.6), km.size.y * 0.5, randf_range(-base_d * 0.6, base_d * 0.6))
		chunk.rotation.y = randf() * TAU
		chunk.material_override = _mat(base.darkened(0.12))
		root.add_child(chunk)
	_solid_box(root, Vector3(base_w, total_h, base_d), Vector3(off_x, total_h * 0.5, off_z))
	return root

## 程序化常青松树：短干 + 三层锥形树冠（自下而上收窄），灰绿做旧，整体随机缩放
func _make_pine() -> Node3D:
	var p := Node3D.new()
	var trunk_h := randf_range(1.0, 1.7)
	var trunk := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.11
	tm.bottom_radius = 0.22
	tm.height = trunk_h
	trunk.mesh = tm
	trunk.position.y = trunk_h * 0.5
	trunk.material_override = _tri_std_mat("res://assets/textures/nature/pine_bark", Color(0.92, 0.9, 0.86), 1.1)
	p.add_child(trunk)
	var col := Color(0.055, 0.12, 0.035).lerp(Color(0.1, 0.17, 0.05), randf())
	var tiers := [
		Vector2(1.9, 1.6), # (底半径, 层高)
		Vector2(1.55, 1.5),
		Vector2(1.15, 1.4),
		Vector2(0.7, 1.2),
	]
	var y := trunk_h
	for t in tiers:
		var cone := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.0
		cm.bottom_radius = t.x
		cm.height = t.y
		cone.mesh = _wind_weighted(cm)
		cone.position.y = y + t.y * 0.5 - 0.35
		cone.material_override = _wind_tri_mat("res://assets/textures/nature/forest_leaves_04", col * 3.4, 0.5, 0.55)
		p.add_child(cone)
		y += t.y - 0.55
	p.scale = Vector3.ONE * randf_range(0.8, 1.25)
	p.rotation.y = randf() * TAU
	return p

## 程序化阔叶树：树干 + 三团高低错落的鲜绿叶冠（低多边形球体），整体随机缩放
func _make_broadleaf() -> Node3D:
	var t := Node3D.new()
	var trunk_h := randf_range(2.6, 4.2)
	var trunk := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.12
	tm.bottom_radius = 0.3
	tm.height = trunk_h
	trunk.mesh = tm
	trunk.position.y = trunk_h * 0.5
	trunk.material_override = _tri_std_mat("res://assets/textures/nature/bark_brown_02", Color(0.95, 0.92, 0.88), 1.0)
	t.add_child(trunk)
	var leaf_col := Color(0.08, 0.17, 0.045).lerp(Color(0.14, 0.22, 0.065), randf())
	# 五团错落叶冠：中心大、四周小且压扁，形成蓬松树冠而非"绿球插棍"
	var blobs := [
		Vector3(0.0, 0.35, 0.0),
		Vector3(1.0, -0.35, 0.35),
		Vector3(-0.95, -0.45, -0.25),
		Vector3(0.2, -0.9, -0.9),
		Vector3(-0.35, -0.75, 0.85),
	]
	for off in blobs:
		var crown := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = randf_range(1.15, 1.65)
		sm.height = sm.radius * randf_range(1.25, 1.55)
		sm.radial_segments = 7
		sm.rings = 5
		crown.mesh = _wind_weighted(sm)
		crown.position = Vector3(off.x, trunk_h + 1.1 + off.y, off.z)
		var shade := leaf_col.lerp(Color(0.15, 0.23, 0.07), randf() * 0.35).darkened(randf() * 0.12)
		crown.material_override = _wind_tri_mat("res://assets/textures/nature/forest_leaves_04", shade * 2.5, 0.7, 0.6)
		t.add_child(crown)
	t.scale = Vector3.ONE * randf_range(0.85, 1.3)
	t.rotation.y = randf() * TAU
	return t

func _mat(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 1.0
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_TOON
	return m

## 环境 GLB 保留原贴图，只收敛写实金属高光并统一卡通明暗；角色材质不走这里
func _style_env_model(root: Node3D) -> void:
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		for si in mi.mesh.get_surface_count():
			var m := mi.get_active_material(si) as StandardMaterial3D
			if m == null:
				continue
			m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
			m.specular_mode = BaseMaterial3D.SPECULAR_TOON
			m.metallic = minf(m.metallic, 0.15)
			m.metallic_specular = 0.25
			m.roughness = maxf(m.roughness, 0.78)
			# 边缘高光：车残骸/路障的硬边在逆光时有轮廓亮度，弱化方块感
			m.rim_enabled = true
			m.rim = 0.18
			m.rim_tint = 0.5

## 实景素材自带的色调（砂岩偏橙、灌木偏枯黄）在末日冷调场景里很跳，按类别给一个固定调色
## 用 surface_override + duplicate，绝不改共享材质，避免同一实例被多次叠乘
func _scene_tint(scene: PackedScene) -> Color:
	if scene == ROCK_SCENES[0] or scene == ROCK_SCENES[1]:
		return Color(0.58, 0.60, 0.58)
	if scene == SHRUB_SCENES[0] or scene == SHRUB_SCENES[1] or scene == SHRUB_SCENES[2]:
		return Color(0.60, 0.80, 0.54)
	if scene == DEADTRUNK_SCENE:
		return Color(0.58, 0.50, 0.42)
	return Color.WHITE

func _tint_model(root: Node3D, tint: Color) -> void:
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		for si in mi.mesh.get_surface_count():
			var m := mi.get_active_material(si) as StandardMaterial3D
			if m == null:
				continue
			var dm: StandardMaterial3D = m.duplicate()
			dm.albedo_color = dm.albedo_color * tint
			mi.set_surface_override_material(si, dm)
			if mi.material_override != null:
				mi.material_override = dm

var _facade_cache: Dictionary = {}

## 程序化楼立面纹理：base 底 + cols×rows 窗格（少量亮窗/旧窗），同参数缓存共用
func _facade_tex(cols: int, rows: int, base: Color, win: Color) -> Texture2D:
	var key := "%d_%d_%s_%s" % [cols, rows, base.to_html(), win.to_html()]
	if _facade_cache.has(key):
		return _facade_cache[key]
	var px := 16
	var img := Image.create(cols * px, rows * px, false, Image.FORMAT_RGBA8)
	img.fill(base)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	for cx in cols:
		for ry in rows:
			var c := win
			var roll2 := rng.randf()
			if roll2 < 0.06:
				c = Color(0.95, 0.85, 0.55) # 极少量亮窗，废墟里一点人气
			elif roll2 < 0.5:
				c = win.lerp(base, 0.35) # 半旧窗
			for x in range(cx * px + 3, (cx + 1) * px - 3):
				for y in range(ry * px + 3, (ry + 1) * px - 3):
					img.set_pixel(x, y, c)
	var tex := ImageTexture.create_from_image(img)
	_facade_cache[key] = tex
	return tex

## 给景物加实心碰撞（layer 1 默认层：房车/玩家/丧尸都会撞上），随 consumable 一并回收；report=true 时进 obstacle_hard 组（撞上有伤害/提示反馈）
func _solid_box(parent: Node3D, p_size: Vector3, pos: Vector3, report := false) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = p_size
	cs.shape = box
	cs.position = pos
	body.add_child(cs)
	var half := p_size * 0.5
	var nav_obstacle := NavigationObstacle3D.new()
	nav_obstacle.avoidance_enabled = true
	nav_obstacle.height = p_size.y
	nav_obstacle.position = Vector3(pos.x, pos.y - half.y, pos.z)
	nav_obstacle.vertices = PackedVector3Array([
		Vector3(-half.x, 0, -half.z), Vector3(half.x, 0, -half.z),
		Vector3(half.x, 0, half.z), Vector3(-half.x, 0, half.z),
	])
	body.add_child(nav_obstacle)
	if report:
		body.add_to_group("obstacle_hard")
	parent.add_child(body)

## 自发光材质（营灯/篝火）
func _emis_mat(col: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	m.roughness = 0.6
	return m

# ---------- 地形函数（固定路线数据，全场景共享） ----------
func road_x(z: float) -> float:
	if _route.is_empty():
		return 0.0
	var km := -z / KMH_FACTOR
	if km <= float(_route[0].get("km", 0.0)):
		return float(_route[0].get("x", 0.0))
	for i in range(1, _route.size()):
		var b: Dictionary = _route[i]
		if km <= float(b.get("km", GOAL_KM)):
			var a: Dictionary = _route[i - 1]
			var t := smoothstep(0.0, 1.0, inverse_lerp(float(a.get("km", 0.0)), float(b.get("km", GOAL_KM)), km))
			return lerpf(float(a.get("x", 0.0)), float(b.get("x", 0.0)), t)
	return float(_route.back().get("x", 0.0))

func ground_y(z: float) -> float:
	return GROUND_Y + _elev_at(z)

## 统一地面高度(x,z)：角色/车辆/道具贴地与碰撞高度图共用的唯一基准
## 路面 d≤7 → ground_y；路肩 d≤21 → -0.05；野地 → -0.3+side_elev；21~25 缓坡过渡（车上下路肩不卡）
func ground_height(x: float, z: float) -> float:
	return ground_height_c(x, z, ground_y(z), road_x(z), zone_at(z))

## 行缓存版：批量采样（碰撞高度图重建）时传入预算的 gy/rx/zone
func ground_height_c(x: float, z: float, gy: float, rx: float, zone: String) -> float:
	var d := absf(x - rx)
	var height := gy
	if d > ROAD_HALF and d <= 21.0:
		height = gy - 0.05
	elif d > 21.0:
		var field := gy - 0.3 + side_elev(z, d, zone)
		height = field if d >= 25.0 else lerpf(gy - 0.05, field, smoothstep(0.0, 1.0, (d - 21.0) / 4.0))
	if d > ROAD_HALF:
		# 探索支路不是贴在陡坡上的装饰条：路廊内横向压平，5~9m 渐接原地形
		var road_d := loop_road_distance(x, z)
		if road_d < 9.0:
			height = lerpf(gy - 0.05, height, smoothstep(5.0, 9.0, road_d))
	return height

# ---------- 岔路/路口（确定性生成，护栏缺口与地形条带共用） ----------
const JUNCTION_EVERY := 170.0   # 岔路间距基准（米）
const DETOUR_SIGN_LEAD := 180.0 # 支路预告锈牌提前量（米）：牌入 260m 视野时支路条带已在地形窗口内
const JUNCTION_CHOICE_SCAN := 150.0 # HUD 岔路预告扫描距离：约 5 秒车程，避免到 48m 才首次提示
const JUNCTION_PICK_RANGE := 55.0   # 数字键抉择有效距离：临近岔口再确认，风险计时不会过早开始
const PARKED_BRANCH_HINT_RANGE := 42.0 # 驻车后仍提示步行探索的岔口前后距离
const ONFOOT_RETURN_HINT_RANGE := 24.0 # 下车离开房车超过该距离后显示返回提示

## 岔路哈希：同 index 恒定
func _jh(n: int) -> float:
	return fposmod(sin(float(n) * 127.1) * 43758.5453, 1.0)

## 第 n 格网格土路支路的末端点（与 terrain.gd 支路条带同一哈希公式）
func _branch_end(n: int) -> Vector3:
	var zj := -n * JUNCTION_EVERY
	var side := 1.0 if _jh(n + 1000) < 0.5 else -1.0
	var ang := lerpf(0.5, 1.0, _jh(n + 3000))
	var length := lerpf(60.0, 120.0, _jh(n + 4000))
	var dir := Vector3(side * sin(ang), 0.0, -cos(ang)).normalized()
	var org := Vector3(road_x(zj) + side * (ROAD_HALF - 0.8), 0.0, zj)
	return org + dir * length

## 支路尽头的「翻车夜营」：散件环 + 火堆，让玩家从主路一眼看出这里有东西
## 搜刮点自带废车陈设，这里只在外圈 5.5~8.5m 补散件；火堆离中心 3.6m，不与废车/房车重叠
func _branch_camp(e: Vector3) -> void:
	var gy := ground_height(e.x, e.z)
	var ring := [
		[BARREL_SCENE, 1.15, 1.05],
		[CRATE_SCENE, 1.95, 0.72],
		[TYRE_SCENE, 2.85, 0.42],
		[BARRIER_SCENE, 3.75, 0.95],
		[TRASHBAG_SCENE, 4.55, 0.68],
		[CRATE_SCENE, 5.35, 0.62],
	]
	for it in ring:
		var a: float = float(it[1])
		var r := randf_range(5.6, 8.2)
		_place_scenery(it[0], e.x + cos(a) * r, e.z + sin(a) * r, float(it[2]))
	# 火堆：自发光火苗 + 暖色点光 + 呼吸闪烁，夜里这是最醒目的路标
	var fire := Node3D.new()
	fire.position = Vector3(e.x + cos(0.35) * 3.6, gy + 0.05, e.z + sin(0.35) * 3.6)
	var flame := MeshInstance3D.new()
	var fm := SphereMesh.new()
	fm.radius = 0.24
	fm.height = 0.5
	flame.mesh = fm
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(1.0, 0.62, 0.24)
	fmat.emission_enabled = true
	fmat.emission = Color(1.0, 0.55, 0.18)
	fmat.emission_energy_multiplier = 3.4
	flame.material_override = fmat
	fire.add_child(flame)
	var lt := OmniLight3D.new()
	lt.light_color = Color(1.0, 0.66, 0.34)
	lt.light_energy = 2.4
	lt.omni_range = 11.0
	lt.position.y = 0.7
	fire.add_child(lt)
	fire.add_to_group("consumable")
	add_child(fire)
	var tw := create_tween().set_loops()
	tw.tween_property(lt, "light_energy", 2.9, 0.55).set_trans(Tween.TRANS_SINE)
	tw.tween_property(lt, "light_energy", 2.1, 0.75).set_trans(Tween.TRANS_SINE)

## 荒野支路终点补给：灯杆/土路生成与行驶中按 1 绕路共用同一幂等入口，避免两套摆位重复刷箱。
func _ensure_branch_supply(jid: String, center: Vector3, is_loop: bool) -> Node3D:
	if jid == "" or _branch_supply_spawned.has(jid):
		return null
	if is_inf(center.x) or is_inf(center.z) or _in_water(center.x, center.z):
		return null
	var loot := _spawn_loot_point("wreck", center.x, center.z, jid)
	if loot == null:
		return null
	_branch_camp(center)
	_branch_supply_spawned[jid] = true
	if _junction_dbg:
		print("[BRANCHCACHE] id=%s loop=%s pos=(%.1f,%.1f) items=%d" % [
			jid, str(is_loop), center.x, center.z, loot.items.size()])
	return loot

## 物资拿空后按支路 id 熄灭灯杆；状态同时保留，供灯杆节点随地形重建后恢复。
func _mark_branch_supply_depleted(jid: String) -> void:
	if jid == "":
		return
	_branch_supply_depleted[jid] = true
	for beacon in get_tree().get_nodes_in_group("branch_beacon"):
		if not is_instance_valid(beacon):
			continue
		if String(beacon.get_meta("branch_id", "")) == jid:
			_apply_branch_beacon_depleted(beacon, true)
	if _junction_dbg:
		print("[BRANCHDEPLETED] id=%s" % jid)

## 熄灭/恢复灯杆的自发光、点光和反光条；只改材质参数，不删除灯杆轮廓。
func _apply_branch_beacon_depleted(root: Node, depleted: bool) -> void:
	if root == null or not is_instance_valid(root):
		return
	root.set_meta("depleted", depleted)
	var lamp := root.get_node_or_null("Lamp") as MeshInstance3D
	if lamp != null:
		var lm := lamp.material_override as StandardMaterial3D
		if lm != null:
			lm.albedo_color = Color(0.20, 0.19, 0.17) if depleted else Color(1.0, 0.62, 0.24)
			lm.emission_energy_multiplier = 0.04 if depleted else 2.4
	var strip := root.get_node_or_null("ReflectiveStrip") as MeshInstance3D
	if strip != null:
		var sm := strip.material_override as StandardMaterial3D
		if sm != null:
			sm.emission_energy_multiplier = 0.03 if depleted else 0.85
	var light := root.get_node_or_null("BeaconLight") as OmniLight3D
	if light != null:
		light.light_energy = 0.06 if depleted else 1.55

## 到探索支路中心线的平面距离：直出段与回接贝塞尔和 terrain.gd 使用同一组参数
func loop_road_distance(x: float, z: float) -> float:
	var point := Vector2(x, z)
	var nearest := INF
	var grid_n := int(floor(-z / JUNCTION_EVERY))
	for n in range(maxi(grid_n - 1, 1), grid_n + 2):
		if _jh(n) > 0.75 or _jh(n + 2000) < 0.28 or _jh(n + 5000) >= 0.35:
			continue
		var zj := -n * JUNCTION_EVERY
		var side := 1.0 if _jh(n + 1000) < 0.5 else -1.0
		var dir := Vector3(side * sin(lerpf(0.5, 1.0, _jh(n + 3000))), 0, -cos(lerpf(0.5, 1.0, _jh(n + 3000)))).normalized()
		var org := Vector3(road_x(zj) + side * (ROAD_HALF - 0.8), 0, zj)
		var pend := _branch_end(n)
		if _in_water(pend.x, pend.z):
			continue
		var p0 := pend
		var p1 := p0 + dir * 18.0
		var rejoin_z := zj - JUNCTION_EVERY
		var p3 := Vector3(road_x(rejoin_z) + side * (ROAD_HALF - 0.8), 0, rejoin_z)
		var p2 := p3 + Vector3(0, 0, 22.0)
		var min_x := minf(minf(org.x, p0.x), minf(minf(p1.x, p2.x), p3.x)) - 20.0
		var max_x := maxf(maxf(org.x, p0.x), maxf(maxf(p1.x, p2.x), p3.x)) + 20.0
		var min_z := minf(minf(org.z, p0.z), minf(minf(p1.z, p2.z), p3.z)) - 20.0
		var max_z := maxf(maxf(org.z, p0.z), maxf(maxf(p1.z, p2.z), p3.z)) + 20.0
		if x < min_x or x > max_x or z < min_z or z > max_z:
			continue
		var a := Vector2(org.x, org.z)
		var b := Vector2(p0.x, p0.z)
		nearest = minf(nearest, point.distance_to(Geometry2D.get_closest_point_to_segment(point, a, b)))
		var return_steps := maxi(12, int((p0.distance_to(p1) + p1.distance_to(p2) + p2.distance_to(p3)) / 3.0))
		for i in range(1, return_steps + 1):
			var t := float(i) / return_steps
			var u := 1.0 - t
			var next := p0 * (u * u * u) + p1 * (3.0 * u * u * t) + p2 * (3.0 * u * t * t) + p3 * (t * t * t)
			b = Vector2(next.x, next.z)
			nearest = minf(nearest, point.distance_to(Geometry2D.get_closest_point_to_segment(point, a, b)))
			a = b
	return nearest

## 聚落专属岔路（town/gas）：由地点 km 哈希确定参数（确定性），车沿支路可驶达镇区/油站
## 返回 {km, side, ang, len}；非 town/gas 返回 {}。kind 恒 0（土路支路），ang 小=接近垂直主路
func _place_junction(p: Dictionary) -> Dictionary:
	var t := String(p.get("type", ""))
	if t != "town" and t != "gas":
		return {}
	var km := float(p.get("km", 0.0))
	var n := int(km * 10.0)
	return {
		"km": km,
		"side": 1.0 if t == "gas" else (1.0 if _jh(n + 11) < 0.5 else -1.0),
		"ang": lerpf(0.12, 0.3, _jh(n + 12)),
		"len": lerpf(45.0, 70.0, _jh(n + 13)) if t == "town" else 34.0,
	}

## 聚落岔路的世界 z（按当前里程换算，与 _update_frontier 同公式；rv 未建时返回 INF=暂不出现，
## 首个地形条带漏画的支路在前进 60m 触发 terrain rebuild 后补上，玩家不可能更早到达 1km 外岔口）
func _place_junction_z(pj: Dictionary) -> float:
	if rv == null:
		return INF
	return rv.global_position.z - (float(pj["km"]) - dist_km) * KMH_FACTOR

## 剧情点（town/gas）支路末端点（世界坐标，rv 未建时返回 INF 点）
func _place_branch_end(pj: Dictionary) -> Vector3:
	var pz := _place_junction_z(pj)
	if is_inf(pz):
		return Vector3(INF, 0.0, INF)
	var ps := float(pj["side"])
	var pdir := Vector3(ps * sin(float(pj["ang"])), 0.0, -cos(float(pj["ang"]))).normalized()
	return Vector3(road_x(pz) + ps * (ROAD_HALF - 0.8), 0.0, pz) + pdir * float(pj["len"])

## 窗口 [z1, z0]（z0 > z1，向 -Z 前进）内的岔路清单：{z, side, kind, ang, len}
## kind：0 土路支路 / 1 沥青十字路口；约 25% 的位置没有岔路；末尾合并聚落专属岔路
func junctions_in(z0: float, z1: float) -> Array:
	var out: Array = []
	var n0 := int(ceil(-z0 / JUNCTION_EVERY))
	var n1 := int(floor(-z1 / JUNCTION_EVERY))
	for n in range(maxi(n0, 1), n1 + 1):
		if _jh(n) > 0.75:
			continue
		var cross := _jh(n + 2000) < 0.28
		var is_loop := not cross and _jh(n + 5000) < 0.35
		var zj := -n * JUNCTION_EVERY
		var jside := 1.0 if _jh(n + 1000) < 0.5 else -1.0
		var jang := lerpf(0.5, 1.0, _jh(n + 3000))
		var jlen := lerpf(60.0, 120.0, _jh(n + 4000))
		var branch_end := _branch_end(n)
		# 土路支路伸进湖/海则整格取消（地形条带、尽头 POI、护栏缺口、防撞距离共用此结果）
		if not cross and _in_water(branch_end.x, branch_end.z):
			continue
		out.append({
			"id": "grid:%d" % n,
			"n": n,
			"z": zj,
			"side": jside,
			"kind": 1 if cross else 0,
			"ang": jang,
			"len": jlen,
			"end": branch_end,
			"settlement": false,
			"loop": is_loop,
			"rejoin_z": zj - JUNCTION_EVERY if is_loop else zj,
		})
	for p in _places:
		var pj := _place_junction(p)
		if pj.is_empty():
			continue
		var pz := _place_junction_z(pj)
		var pend := _place_branch_end(pj)
		if pz <= z0 and pz >= z1 and not _in_water(pend.x, pend.z):
			out.append({
				"id": "place:%s" % str(p.get("km", "")),
				"z": pz,
				"side": pj["side"],
				"kind": 0,
				"ang": pj["ang"],
				"len": pj["len"],
				"end": pend,
				"settlement": true,
				"name": String(p.get("name", "")),
			})
	return out

## 护栏缺口查询：z 附近 ±12m 内有岔路且在该侧（十字两侧都断；含聚落专属岔路）
func junction_gap(z: float, side: float) -> bool:
	var n := int(round(-z / JUNCTION_EVERY))
	if n >= 1 and _jh(n) <= 0.75:
		var cross := _jh(n + 2000) < 0.28
		var junction_side := 1.0 if _jh(n + 1000) < 0.5 else -1.0
		# 土路支路末端落水则整格取消，护栏不断口
		var bend := _branch_end(n)
		var wet := not cross and _in_water(bend.x, bend.z)
		if not wet and absf(-n * JUNCTION_EVERY - z) <= 12.0:
			if cross or signf(side) == junction_side:
				return true
	# 回接口按上一条岔路编号查找；即使下一网格本身没有岔路，也必须留口
	var prev := n - 1
	if prev >= 1 and _jh(prev) <= 0.75 and _jh(prev + 2000) >= 0.28 and _jh(prev + 5000) < 0.35:
		var origin_side := 1.0 if _jh(prev + 1000) < 0.5 else -1.0
		var pe := _branch_end(prev)
		if not _in_water(pe.x, pe.z) and signf(side) == origin_side and absf(-n * JUNCTION_EVERY - z) <= 12.0:
			return true
	for p in _places:
		var pj := _place_junction(p)
		if pj.is_empty():
			continue
		var pe := _place_branch_end(pj)
		if not _in_water(pe.x, pe.z) and absf(_place_junction_z(pj) - z) <= 12.0 and signf(side) == float(pj["side"]):
			return true
	return false

## 可探索支路：尽头兴趣点（world.json detours 表：废车场/旧营地/翻倒货车）
## org/dir/len 与 junctions_in（terrain 支路条带）同一哈希公式，POI 落在条带末端；consumable 组车后自动回收
func _spawn_detour(n: int, zj: float) -> void:
	if _detours.is_empty():
		return
	# 支路末端落水则整格取消（与 junctions_in 同源），POI 与预告牌都不生成
	var be := _branch_end(n)
	if _in_water(be.x, be.z):
		return
	_wseed(zj, 9)
	var side := 1.0 if _jh(n + 1000) < 0.5 else -1.0
	var ang := lerpf(0.5, 1.0, _jh(n + 3000))
	var len := lerpf(60.0, 120.0, _jh(n + 4000))
	var dir := Vector3(side * sin(ang), 0, -cos(ang)).normalized()
	var org := Vector3(road_x(zj) + side * (ROAD_HALF - 0.8), 0, zj)
	var end := org + dir * (len * randf_range(0.85, 1.0))
	var across := Vector3(-dir.z, 0, dir.x)
	var poi := end + across * 10.0
	var d: Dictionary = _detours[randi() % _detours.size()]
	match String(d.get("id", "")):
		"wrecks":
			for i in range(2 + randi() % 2):
				var wp := poi + dir * randf_range(-6.0, 6.0) + across * randf_range(-2.0, 4.0)
				_wreck_solid(WCAR_SCENE, 1.0, Vector3(2.8, 1.75, 4.05), Vector3(0, 1.43, 0), wp, randf() * TAU)
			_loot_and_zombies(poi, 9.0, 2, 1 + randi() % 3)
		"camp":
			for i in range(2):
				var bp := poi + dir * randf_range(-5.0, 5.0) + across * randf_range(-1.0, 3.0)
				_wreck_solid(BARRICADE_SCENE, 0.55, Vector3(5.7, 0.95, 0.35), Vector3(0, 0.95, 0), bp, randf() * TAU)
			var cp := poi + dir * randf_range(-4.0, 4.0) + across * randf_range(0.0, 3.0)
			_place_scenery(JUNK_SCENE, cp.x, cp.z, randf_range(2.4, 3.2))
			_loot_and_zombies(poi, 8.0, 2, randi() % 3)
		"truck":
			# 侧翻大货车：绕长轴滚转 90°，碰撞盒高宽互换；center.y = 新半高 3.3 - 下沉 0.4
			_wreck_solid(WTRUCK_SCENE, 0.28, Vector3(2.0, 3.3, 5.0), Vector3(0, 2.9, 0), poi, randf() * TAU, PI / 2.0)
			var jp := poi + dir * randf_range(-4.0, 4.0) + across * randf_range(0.0, 3.0)
			_place_scenery(JUNK_SCENE, jp.x, jp.z, randf_range(2.4, 3.2))
			_loot_and_zombies(poi, 8.0, 1 + randi() % 2, randi() % 2)
	_place_detour_sign(String(d.get("name", "")), zj + DETOUR_SIGN_LEAD, side)

## 支路 POI 实心残骸：StaticBody + 碰撞盒 + 模型（撞不动，与 BARRICADE 同类）
func _wreck_solid(scene: PackedScene, scale_f: float, half: Vector3, center: Vector3, pos: Vector3, yaw: float, roll := 0.0) -> void:
	if loop_road_distance(pos.x, pos.z) < maxf(half.x, half.z) + 3.0:
		return
	var body := StaticBody3D.new()
	body.add_to_group("consumable")
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = half * 2.0
	col.shape = box
	col.position = center
	body.add_child(col)
	var model := scene.instantiate()
	_style_env_model(model)
	model.scale = Vector3.ONE * scale_f
	if roll != 0.0:
		# 侧翻：滚转绕原点，原 y∈[0,高] 翻成水平向，x 半宽变成垂直半高——按 center.y 抬回地面
		model.position.y = center.y
	body.add_child(model)
	body.position = Vector3(pos.x, ground_height(pos.x, pos.z), pos.z)
	body.rotation = Vector3(0.0, yaw, roll)
	add_child(body)

## 支路预告锈牌：岔口前 DETOUR_SIGN_LEAD 米立支路同侧路肩（矮单柱锈铁皮，与高速绿牌区分）
func _place_detour_sign(pname: String, z: float, side: float, face_col := Color(0.48, 0.3, 0.15)) -> void:
	var root := Node3D.new()
	root.add_to_group("consumable")
	var mx: float = road_x(z) + side * (ROAD_HALF + 3.4)
	root.position = Vector3(mx, ground_height(mx, z), z)
	var bw: float = 0.5 * pname.length() + 0.6
	var post := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.06
	pm.bottom_radius = 0.08
	pm.height = 2.4
	post.mesh = pm
	post.position = Vector3(0, 1.2, 0)
	post.material_override = _mat(Color(0.4, 0.38, 0.35))
	root.add_child(post)
	var face := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(bw, 0.85, 0.04)
	face.mesh = fm
	face.position = Vector3(0, 2.0, 0)
	face.material_override = _mat(face_col)
	root.add_child(face)
	var lb := Label3D.new()
	lb.text = pname + (" →" if side > 0.0 else " ←")
	lb.font_size = 64
	lb.pixel_size = 0.005
	lb.outline_size = 8
	lb.outline_modulate = Color(0.25, 0.14, 0.06)
	lb.modulate = Color(0.94, 0.88, 0.74)
	lb.position = Vector3(0, 2.0, 0.06)
	root.add_child(lb)
	add_child(root)

const BRANCH_TRAIL_STEP := 14.0
const BRANCH_TRAIL_EDGE := 2.75

## 支路尽头/折返点的废弃补给灯杆：高轮廓 + 琥珀灯 + 褪色旗，让玩家沿桩走到末端后仍能定位物资点。
func _spawn_scavenger_beacon(pos: Vector3, yaw: float, is_loop: bool, jid: String) -> void:
	var root := Node3D.new()
	root.add_to_group("consumable")
	root.add_to_group("branch_beacon")
	root.set_meta("branch_id", jid)
	root.set_meta("loop", is_loop)
	root.set_meta("depleted", _branch_supply_depleted.has(jid))
	root.position = Vector3(pos.x, ground_height(pos.x, pos.z), pos.z)
	root.rotation.y = yaw

	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.25, 0.21, 0.18)
	metal.roughness = 0.92
	metal.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	var dark_metal := StandardMaterial3D.new()
	dark_metal.albedo_color = Color(0.12, 0.11, 0.10)
	dark_metal.roughness = 0.88
	var flag_mat := StandardMaterial3D.new()
	flag_mat.albedo_color = Color(0.58, 0.24, 0.13)
	flag_mat.roughness = 0.96
	flag_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	var lamp_mat := StandardMaterial3D.new()
	lamp_mat.albedo_color = Color(1.0, 0.62, 0.24)
	lamp_mat.emission_enabled = true
	lamp_mat.emission = Color(1.0, 0.43, 0.12)
	lamp_mat.emission_energy_multiplier = 2.4
	lamp_mat.roughness = 0.38
	var strip_mat := StandardMaterial3D.new()
	strip_mat.albedo_color = Color(0.82, 0.55, 0.24)
	strip_mat.emission_enabled = true
	strip_mat.emission = Color(1.0, 0.42, 0.10)
	strip_mat.emission_energy_multiplier = 0.85
	strip_mat.roughness = 0.5

	var foot := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(0.46, 0.16, 0.46)
	foot.mesh = fm
	foot.position.y = 0.08
	foot.material_override = dark_metal
	root.add_child(foot)

	var pole := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.065
	pm.bottom_radius = 0.105
	pm.height = 3.8
	pole.mesh = pm
	pole.position.y = 1.98
	pole.material_override = metal
	root.add_child(pole)

	var strip := MeshInstance3D.new()
	strip.name = "ReflectiveStrip"
	var sm := BoxMesh.new()
	sm.size = Vector3(0.055, 0.72, 0.025)
	strip.mesh = sm
	strip.position = Vector3(0.0, 1.62, 0.083)
	strip.material_override = strip_mat
	root.add_child(strip)

	var arm := MeshInstance3D.new()
	var am := BoxMesh.new()
	am.size = Vector3(0.92, 0.07, 0.07)
	arm.mesh = am
	arm.position = Vector3(0.34, 3.62, 0.0)
	arm.material_override = metal
	root.add_child(arm)

	var brace := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.055, 0.055, 0.72)
	brace.mesh = bm
	brace.position = Vector3(0.12, 3.42, 0.0)
	brace.rotation.z = -0.62
	brace.material_override = metal
	root.add_child(brace)

	var hanger := MeshInstance3D.new()
	var hm := CylinderMesh.new()
	hm.top_radius = 0.018
	hm.bottom_radius = 0.018
	hm.height = 0.22
	hanger.mesh = hm
	hanger.position = Vector3(0.72, 3.48, 0.0)
	hanger.material_override = dark_metal
	root.add_child(hanger)

	var cap_top := MeshInstance3D.new()
	var ctm := BoxMesh.new()
	ctm.size = Vector3(0.34, 0.06, 0.34)
	cap_top.mesh = ctm
	cap_top.position = Vector3(0.72, 3.36, 0.0)
	cap_top.material_override = dark_metal
	root.add_child(cap_top)

	var lamp := MeshInstance3D.new()
	lamp.name = "Lamp"
	var lm := BoxMesh.new()
	lm.size = Vector3(0.23, 0.29, 0.23)
	lamp.mesh = lm
	lamp.position = Vector3(0.72, 3.18, 0.0)
	lamp.material_override = lamp_mat
	root.add_child(lamp)

	var cap_bottom := MeshInstance3D.new()
	var cbm := BoxMesh.new()
	cbm.size = Vector3(0.29, 0.05, 0.29)
	cap_bottom.mesh = cbm
	cap_bottom.position = Vector3(0.72, 3.01, 0.0)
	cap_bottom.material_override = dark_metal
	root.add_child(cap_bottom)

	var flag := MeshInstance3D.new()
	var flm := BoxMesh.new()
	flm.size = Vector3(0.66, 0.36, 0.025)
	flag.mesh = flm
	flag.position = Vector3(-0.37, 3.43, 0.0)
	flag.rotation.z = -0.08
	flag.material_override = flag_mat
	root.add_child(flag)

	var light := OmniLight3D.new()
	light.name = "BeaconLight"
	light.light_color = Color(1.0, 0.62, 0.32)
	light.light_energy = 1.55
	light.omni_range = 8.5
	light.position = Vector3(0.72, 3.15, 0.0)
	light.shadow_enabled = false
	root.add_child(light)

	for child in root.get_children():
		if child is MeshInstance3D:
			child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	add_child(root)
	if bool(root.get_meta("depleted", false)):
		_apply_branch_beacon_depleted(root, true)
	if _junction_dbg:
		print("[BRANCHBEACON] id=%s loop=%s pos=(%.1f,%.1f) depleted=%s" % [jid, str(is_loop), pos.x, pos.z, str(bool(root.get_meta("depleted", false)))])

## 扫描进入视野的土路岔口，给步行探索段补低矮反光桩；只做引导，不做碰撞，避免挡住在支路步行搜刮的玩家。
func _update_branch_trails() -> void:
	if rv == null:
		return
	var rvz := rv.global_position.z
	for j in junctions_in(rvz + 24.0, rvz - VIEW_AHEAD):
		if int(j.get("kind", 1)) == 1:
			continue
		var jid := String(j.get("id", ""))
		if jid == "" or _branch_trails_marked.has(jid):
			continue
		var end_pos: Vector3 = j.get("end", Vector3.INF)
		if is_inf(end_pos.x) or _in_water(end_pos.x, end_pos.z):
			continue
		_branch_trails_marked[jid] = true
		_spawn_branch_trail(j)

## 与 terrain.gd 同参数采样土路中心线：普通支路只有直线段，loop 支路在 POI 后接回主路。
func _branch_trail_path(j: Dictionary, org: Vector3, dir: Vector3, length: float) -> Array[Vector3]:
	var seg := 3.0
	var straight_steps := maxi(3, int(length / seg))
	var path: Array[Vector3] = []
	for i in straight_steps + 1:
		path.append(org + dir * (seg * float(i)))
	if bool(j.get("loop", false)):
		var p0: Vector3 = path[-1]
		var p1 := p0 + dir * 18.0
		var rejoin_z := float(j.get("rejoin_z", float(j.get("z", 0.0))))
		var side := float(j["side"])
		var p3 := Vector3(road_x(rejoin_z) + side * (ROAD_HALF - 0.8), 0.0, rejoin_z)
		var p2 := p3 + Vector3(0.0, 0.0, 22.0)
		var return_steps := maxi(12, int((p0.distance_to(p1) + p1.distance_to(p2) + p2.distance_to(p3)) / seg))
		for i in range(1, return_steps + 1):
			var t := float(i) / float(return_steps)
			var u := 1.0 - t
			path.append(p0 * (u * u * u) + p1 * (3.0 * u * u * t)
				+ p2 * (3.0 * u * t * t) + p3 * (t * t * t))
	return path

## 沿土路两侧等距布置旧木桩 + 琥珀反光片；POI/尽头桩略高，给离路搜刮点一个远距离收口。
func _spawn_branch_trail(j: Dictionary) -> void:
	var zj := float(j["z"])
	var side := float(j["side"])
	var ang := float(j["ang"])
	var length := float(j["len"])
	var is_loop := bool(j.get("loop", false))
	var dir := Vector3(side * sin(ang), 0.0, -cos(ang)).normalized()
	var org := Vector3(road_x(zj) + side * (ROAD_HALF - 0.8), 0.0, zj)
	var path := _branch_trail_path(j, org, dir, length)
	if path.size() < 2:
		return

	var cumulative: Array[float] = [0.0]
	for i in range(1, path.size()):
		cumulative.append(cumulative[i - 1] + path[i].distance_to(path[i - 1]))
	var total_length := cumulative[-1]
	var straight_length := 3.0 * float(maxi(3, int(length / 3.0)))

	var stations: Array[Dictionary] = []
	var distance := 0.0
	while distance < total_length:
		stations.append({"d": distance, "emph": false})
		distance += BRANCH_TRAIL_STEP
	if total_length - float(stations[-1]["d"]) > 4.0:
		stations.append({"d": total_length, "emph": false})
	else:
		stations[-1]["d"] = total_length

	if is_loop:
		var has_apex := false
		for station in stations:
			if absf(float(station["d"]) - straight_length) <= BRANCH_TRAIL_STEP * 0.45:
				station["emph"] = true
				has_apex = true
		if not has_apex:
			stations.append({"d": straight_length, "emph": true})
			stations.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
				return float(a["d"]) < float(b["d"]))
	else:
		stations[-1]["emph"] = true

	var count := stations.size() * 2

	var post_mesh := CylinderMesh.new()
	post_mesh.top_radius = 0.06
	post_mesh.bottom_radius = 0.085
	post_mesh.height = 1.15
	var wood_mat := StandardMaterial3D.new()
	wood_mat.albedo_color = Color(0.46, 0.39, 0.27)
	wood_mat.roughness = 0.96
	post_mesh.material = wood_mat

	var reflector_mesh := BoxMesh.new()
	reflector_mesh.size = Vector3(0.28, 0.13, 0.055)
	var reflector_mat := StandardMaterial3D.new()
	reflector_mat.albedo_color = Color(0.96, 0.68, 0.28)
	reflector_mat.roughness = 0.42
	reflector_mat.emission_enabled = true
	reflector_mat.emission = Color(1.0, 0.46, 0.12)
	reflector_mat.emission_energy_multiplier = 1.05
	reflector_mesh.material = reflector_mat

	var posts := MultiMesh.new()
	posts.transform_format = MultiMesh.TRANSFORM_3D
	posts.mesh = post_mesh
	posts.instance_count = count
	var reflectors := MultiMesh.new()
	reflectors.transform_format = MultiMesh.TRANSFORM_3D
	reflectors.mesh = reflector_mesh
	reflectors.instance_count = count

	var idx := 0
	var seg_idx := 0
	for station in stations:
		var trail_d := clampf(float(station["d"]), 0.0, total_length)
		while seg_idx < path.size() - 2 and cumulative[seg_idx + 1] < trail_d:
			seg_idx += 1
		var seg_len := maxf(cumulative[seg_idx + 1] - cumulative[seg_idx], 0.001)
		var seg_f := clampf((trail_d - cumulative[seg_idx]) / seg_len, 0.0, 1.0)
		var center: Vector3 = path[seg_idx].lerp(path[seg_idx + 1], seg_f)
		var tangent: Vector3 = path[seg_idx + 1] - path[seg_idx]
		tangent.y = 0.0
		tangent = tangent.normalized()
		var perp := Vector3(-tangent.z, 0.0, tangent.x)
		var yaw := atan2(tangent.x, tangent.z)
		var emphasized := bool(station["emph"])
		var height_scale := 1.38 if emphasized else 1.0
		for edge_idx in 2:
			var edge_side := -1.0 if edge_idx == 0 else 1.0
			var edge: Vector3 = center + perp * (edge_side * BRANCH_TRAIL_EDGE)
			var gy := ground_height(edge.x, edge.z)
			var post_basis := Basis(Vector3.UP, yaw).scaled(Vector3(1.0, height_scale, 1.0))
			posts.set_instance_transform(idx, Transform3D(post_basis,
				Vector3(edge.x, gy + 0.575 * height_scale, edge.z)))
			var reflector_y := gy + (1.52 if emphasized else 1.02)
			reflectors.set_instance_transform(idx, Transform3D(Basis(Vector3.UP, yaw),
				Vector3(edge.x, reflector_y, edge.z)))
			idx += 1

	for mm in [posts, reflectors]:
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.add_to_group("consumable")
		add_child(mmi)

	# 聚落岔路末端本身有建筑和店招，荒野土路才补独立高灯杆，避免镇中心出现重复路标。
	if not bool(j.get("settlement", false)) and path.size() >= 2:
		var beacon_d := straight_length if is_loop else total_length
		var bi := 0
		while bi < path.size() - 2 and cumulative[bi + 1] < beacon_d:
			bi += 1
		var b_len := maxf(cumulative[bi + 1] - cumulative[bi], 0.001)
		var b_f := clampf((beacon_d - cumulative[bi]) / b_len, 0.0, 1.0)
		var beacon_center: Vector3 = path[bi].lerp(path[bi + 1], b_f)
		var beacon_tan: Vector3 = path[bi + 1] - path[bi]
		beacon_tan.y = 0.0
		beacon_tan = beacon_tan.normalized()
		var beacon_perp := Vector3(-beacon_tan.z, 0.0, beacon_tan.x)
		var beacon_yaw := atan2(beacon_tan.x, beacon_tan.z)
		var branch_id := String(j.get("id", ""))
		_spawn_scavenger_beacon(beacon_center + beacon_perp * 4.1, beacon_yaw, is_loop, branch_id)
		_ensure_branch_supply(branch_id, beacon_center, is_loop)

	if _junction_dbg:
		print("[BRANCHTRAIL] id=%s z=%.1f side=%.0f posts=%d len=%.1f path=%.1f loop=%s" % [
			String(j.get("id", "")), zj, side, count, length, total_length, str(is_loop)])

## 定位固定里程所属的景观带（向 -Z 前进，不循环）
func zone_at(z: float) -> String:
	var km := -z / KMH_FACTOR
	for zn in _zones:
		if km < float(zn.get("end_km", GOAL_KM)):
			return String(zn.get("type", "plain"))
	return "plain"

## 固定景观区的远山高度与轮廓相位；段界 90m 内平滑过渡，供三层山脊共用
func ridge_params(z: float) -> Vector2:
	var km := -z / KMH_FACTOR
	for zn in _zones:
		if km < float(zn.get("end_km", GOAL_KM)):
			var target := Vector2(float(zn.get("ridge_h", 1.0)), float(zn.get("ridge_phase", 0.0)))
			return Vector2(1.0, 0.0).lerp(target, zone_weight(z))
	return Vector2(1.0, 0.0)

## 当前景观段的强度权重（段中心 1.0，首尾各 90m 淡入淡出）——供水面宽度等地物渐变
func zone_weight(z: float) -> float:
	var km := -z / KMH_FACTOR
	for zn in _zones:
		var end_km := float(zn.get("end_km", GOAL_KM))
		if km < end_km:
			var off := (km - float(zn.get("start_km", 0.0))) * KMH_FACTOR
			var len := (end_km - float(zn.get("start_km", 0.0))) * KMH_FACTOR
			return minf(smoothstep(0.0, 1.0, off / 90.0), smoothstep(0.0, 1.0, (len - off) / 90.0))
	return 0.0

## 道路横断面类型：城区主干道更宽，乡镇段收窄并贴街，山路为窄双车道。
## 视觉层（terrain.gd）按 half 重建路面/路缘/护栏；物理路肩仍保留 7m 平段，避免窄路误判成悬崖。
func road_profile_at(z: float) -> Dictionary:
	var zw := zone_weight(z)
	var zn := zone_at(z)
	var mountain_w: float = zw if zn == "mountain" else zw * 0.32 if zn == "hills" else 0.0
	var city_w: float = zw if zn == "city" else 0.0
	var town_w := 0.0
	var km := -z / KMH_FACTOR
	for p in _places:
		if String(p.get("type", "")) != "town":
			continue
		var dkm := absf(km - float(p.get("km", -999.0)))
		town_w = maxf(town_w, 1.0 - smoothstep(0.18, 0.62, dkm))
	for s in _settlement_centers:
		var kind := String(s.get("kind", ""))
		if kind != "town" and kind != "village":
			continue
		var dz := absf(z - float(s.get("z", 0.0)))
		var r := float(s.get("r", 70.0))
		var w := 1.0 - smoothstep(r * 0.45, r, dz)
		if kind == "village":
			w *= 0.72
		town_w = maxf(town_w, w)

	var half := 7.0
	half = lerpf(half, 5.35, mountain_w)
	if city_w > 0.001:
		half = lerpf(half, 8.35, city_w)
	else:
		half = lerpf(half, 6.15, town_w)

	var road_class := "highway"
	if city_w >= 0.5:
		road_class = "city"
	elif town_w >= 0.5:
		road_class = "town"
	elif mountain_w >= 0.55:
		road_class = "mountain"
	return {
		"class": road_class,
		"half": half,
		"urban": maxf(city_w, town_w),
		"mountain": mountain_w,
		"city": city_w,
		"town": town_w,
	}

## 点是否落在水面碟形包络内（与 terrain.gd _water 同一确定性公式，岸边留 2m 干地）；树等景物据此避水
func _in_water(wx: float, z: float) -> bool:
	if is_inf(wx) or is_inf(z) or is_nan(wx) or is_nan(z):
		return false
	var zone := zone_at(z)
	if zone != "lake" and zone != "coast":
		return false
	var rx: float = road_x(z)
	var side := 1.0 if wx >= rx else -1.0
	var d: float = (wx - rx) * side
	var phase := z * 0.0062 + (2.1 if side > 0.0 else 0.0)
	var env: float = clampf(sin(phase) * 2.2 - 0.55, 0.0, 1.0)
	var center := 150.0
	var half := 30.0 * env
	var zw: float = zone_weight(z)
	if zone == "coast":
		if side < 0.0:
			return false
		center = 90.0
		half = maxf(half, 80.0 * zw)
	else:
		center = 95.0
		half = maxf(half, 55.0 * zw)
	return half > 0.0 and d >= center - half - 2.0 and d <= center + half

## 水面世界高度（与 terrain.gd _water 同一碟形包络）；点不在水面内返回 -INF。
## 房车水陆两栖据此浮起：水面高于湖床地面时车身贴水面而非地面。
func water_surface_height(wx: float, z: float) -> float:
	if is_inf(wx) or is_inf(z) or is_nan(wx) or is_nan(z):
		return -INF
	var rx: float = road_x(z)
	var side := 1.0 if wx >= rx else -1.0
	var d: float = (wx - rx) * side
	var phase := z * 0.0062 + (2.1 if side > 0.0 else 0.0)
	var env: float = clampf(sin(phase) * 2.2 - 0.55, 0.0, 1.0)
	var center := 150.0
	var half := 30.0 * env
	var sink := 0.22 * env
	var zw: float = zone_weight(z)
	match zone_at(z):
		"coast":
			if side < 0.0:
				return -INF
			center = 90.0
			half = maxf(half, 80.0 * zw)
			sink = maxf(sink, 1.5 * zw)
		"lake":
			center = 95.0
			half = maxf(half, 55.0 * zw)
			sink = maxf(sink, 0.8 * zw)
		_:
			pass
	if half <= 0.0:
		return -INF
	var local := d - center
	if absf(local) > half:
		return -INF
	var t := (local + half) / (2.0 * half)
	return ground_y(z) - sin(t * PI) * sink

## 固定路线控制点之间的海拔平滑插值
func _elev_at(z: float) -> float:
	if _route.is_empty():
		return 0.0
	var km := -z / KMH_FACTOR
	if km <= float(_route[0].get("km", 0.0)):
		return float(_route[0].get("elev", 0.0))
	for i in range(1, _route.size()):
		var b: Dictionary = _route[i]
		if km <= float(b.get("km", GOAL_KM)):
			var a: Dictionary = _route[i - 1]
			var t := smoothstep(0.0, 1.0, inverse_lerp(float(a.get("km", 0.0)), float(b.get("km", GOAL_KM)), km))
			return lerpf(float(a.get("elev", 0.0)), float(b.get("elev", 0.0)), t)
	return float(_route.back().get("elev", 0.0))

## 公路走廊外地势：山段隆起、湖海段下沉成床、丘陵缓坡（zone 可预传，批量采样免重复查段）
func side_elev(z: float, dist: float, zone := "") -> float:
	var d := maxf(dist - 24.0, 0.0)
	if zone.is_empty():
		zone = zone_at(z)
	match zone:
		"mountain":
			return d * 0.55 + sin(z * 0.02 + dist * 0.05) * d * 0.12
		"hills":
			return d * 0.18
		"lake", "coast":
			return -minf(d * 0.35, 2.5)
		_:
			return sin(z * 0.05 + dist * 0.11) * minf(d * 0.05, 1.2)

# ---------- 景观段景物生成 ----------
func _side() -> float:
	return 1.0 if randf() < 0.5 else -1.0

## 按景观段在公路两侧持续生成景物（consumable 组，过后即焚）
func _spawn_scenery(z: float) -> void:
	var zone := zone_at(z)
	var rx: float = road_x(z)
	var tree_p := 0.45
	var tree_n := 1
	var green_p := 0.85
	match zone:
		"city":
			if randf() < 0.75:
				var side := _side()
				var bx: float = rx + side * randf_range(26.0, 42.0)
				if loop_road_distance(bx, z) >= 11.0:
					var building := _make_ruin_building(false)
					building.scale = Vector3(1.15, randf_range(1.1, 1.6), 1.15)
					building.position = Vector3(bx, ground_height(bx, z), z)
					building.rotation.y = -side * PI * 0.5 + randf_range(-0.12, 0.12)
					building.add_to_group("consumable")
					add_child(building)
			if randf() < 0.22:
				_place_scenery(BUILDING_SCENE, rx + _side() * randf_range(24.0, 34.0), z, randf_range(9.0, 16.0))
			if randf() < 0.25:
				_place_scenery(JUNK_SCENE, rx + _side() * randf_range(22.5, 28.0), z + randf_range(-5.0, 5.0), randf_range(2.4, 3.0))
			if randf() < 0.08:
				var wx: float = rx + _side() * randf_range(23.0, 29.0)
				_wreck_solid(WCAR_SCENE, 1.0, Vector3(2.8, 1.75, 4.05), Vector3(0, 1.43, 0), Vector3(wx, 0, z), randf() * TAU)
			tree_p = 0.08
		"forest":
			tree_p = 0.95
			tree_n = 3
			if randf() < 0.55:
				_spawn_shrub(rx + _side() * randf_range(10.0, 19.0), z + randf_range(-5.0, 5.0))
			if randf() < 0.22:
				_spawn_dead_trunk(rx + _side() * randf_range(12.0, 26.0), z + randf_range(-6.0, 6.0))
		"mountain":
			tree_p = 0.45
			green_p = 0.95
			if randf() < 0.48:
				if randf() < 0.6:
					_spawn_rock_real(rx + _side() * randf_range(23.0, 45.0), z + randf_range(-6.0, 6.0), randf_range(2.2, 5.0))
				else:
					_spawn_rock(rx + _side() * randf_range(23.0, 45.0), z + randf_range(-6.0, 6.0), randf_range(1.4, 2.4))
			if randf() < 0.14:
				_spawn_dead_trunk(rx + _side() * randf_range(11.0, 24.0), z + randf_range(-6.0, 6.0))
		"hills", "lake", "coast":
			tree_p = 0.45
			if zone != "coast" and randf() < 0.25:
				_spawn_shrub(rx + _side() * randf_range(10.0, 19.0), z + randf_range(-5.0, 5.0))
		_:
			if randf() < 0.32:
				_spawn_shrub(rx + _side() * randf_range(10.0, 19.0), z + randf_range(-5.0, 5.0))
	_spawn_roadside_facility(z, zone)
	for i in range(tree_n):
		if randf() >= tree_p:
			continue
		# coast 段右侧是海（水面 10~170m），树只生左岸
		var ts: float = -1.0 if zone == "coast" else _side()
		var tx: float = rx + ts * randf_range(23.0, 65.0)
		var tz: float = z + randf_range(-6.0, 6.0)
		if loop_road_distance(tx, tz) < 3.0 or _in_water(tx, tz):
			continue
		if randf() > green_p:
			_place_scenery(TREE_SCENE, tx, tz, randf_range(7.0, 13.0))
			continue
		var tree: Node3D = _make_pine() if zone == "mountain" or randf() < 0.32 else _make_broadleaf()
		tree.position = Vector3(tx, ground_height(tx, tz), tz)
		_solid_box(tree, Vector3(0.6, 5.5, 0.6), Vector3(0, 2.75, 0))
		tree.add_to_group("consumable")
		add_child(tree)

## 灌木：废弃了原来的深绿球体拼贴，改用工程内已有的 CC0 实景灌木模型（带风摆变体缓存）
## 首次使用时把 _apply_glb_tree_wind 的结果打包成 PackedScene 缓存，避免每株都重算顶点
var _veg_cache: Dictionary = {}

func _veg_variant(scene: PackedScene) -> PackedScene:
	if _veg_cache.has(scene):
		return _veg_cache[scene]
	var out := scene
	var src: Node3D = scene.instantiate()
	if src != null:
		_apply_glb_tree_wind(src)
		var ps := PackedScene.new()
		if ps.pack(src) == OK:
			out = ps
		src.free()
	_veg_cache[scene] = out
	return out

func _spawn_shrub(x: float, z: float) -> void:
	# 主力用 shrub_03（≈3k 三角面），大叶丛只偶尔出现，控住总面数
	var i := 0
	var r := randf()
	if r < 0.16:
		i = 1
	elif r < 0.30:
		i = 2
	_place_scenery(_veg_variant(SHRUB_SCENES[i]), x, z, randf_range(0.55, 1.35))

## 倒木：扁平物体按长度归一，横躺在路肩外侧 3~7m
func _spawn_dead_trunk(x: float, z: float) -> void:
	_place_scenery(DEADTRUNK_SCENE, x, z, randf_range(3.2, 6.0), true)

## 实景岩石：rock_07 是扁平石板、boulder_01 是立石，都按水平尺寸归一
func _spawn_rock_real(x: float, z: float, target_w := 3.2) -> void:
	var scene: PackedScene = ROCK_SCENES[1] if randf() < 0.35 else ROCK_SCENES[0]
	_place_scenery(scene, x, z, target_w, true)

# ---------- 程序化路边设施与车残骸（全部代码生成，无外部资产） ----------
var _poster_cache: Dictionary = {}
var _grid_cache: Texture2D

var _bevel_cache: Dictionary = {}

## 盒体倒角网格：6 面内缩 + 12 条棱面 + 8 个角面，窄倒角让硬边盒子吃光有高光过渡
func _bevel_box_mesh(size: Vector3) -> ArrayMesh:
	var min_dim := minf(size.x, minf(size.y, size.z))
	# 倒角不能超过半厚度，薄纸片/薄板也保持正体积
	var b := minf(clampf(min_dim * 0.12, 0.006, 0.04), min_dim * 0.3)
	var key := "%s|%.4f" % [size, b]
	if _bevel_cache.has(key):
		return _bevel_cache[key]
	if _bevel_cache.size() > 512:
		_bevel_cache.clear()
	var h := size * 0.5
	var dx := h.x - b
	var dy := h.y - b
	var dz := h.z - b
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	# 6 个大面（内缩一个倒角宽）
	_bevel_quad(verts, normals, indices, Vector3(h.x, -dy, -dz), Vector3(h.x, dy, -dz), Vector3(h.x, dy, dz), Vector3(h.x, -dy, dz))
	_bevel_quad(verts, normals, indices, Vector3(-h.x, -dy, -dz), Vector3(-h.x, -dy, dz), Vector3(-h.x, dy, dz), Vector3(-h.x, dy, -dz))
	_bevel_quad(verts, normals, indices, Vector3(-dx, h.y, -dz), Vector3(dx, h.y, -dz), Vector3(dx, h.y, dz), Vector3(-dx, h.y, dz))
	_bevel_quad(verts, normals, indices, Vector3(-dx, -h.y, -dz), Vector3(-dx, -h.y, dz), Vector3(dx, -h.y, dz), Vector3(dx, -h.y, -dz))
	_bevel_quad(verts, normals, indices, Vector3(-dx, -dy, h.z), Vector3(dx, -dy, h.z), Vector3(dx, dy, h.z), Vector3(-dx, dy, h.z))
	_bevel_quad(verts, normals, indices, Vector3(-dx, -dy, -h.z), Vector3(-dx, dy, -h.z), Vector3(dx, dy, -h.z), Vector3(dx, -dy, -h.z))
	# 12 条棱面（沿 Z / Y / X 三种方向，各四组正负号）
	_bevel_quad(verts, normals, indices, Vector3(h.x, dy, -dz), Vector3(dx, h.y, -dz), Vector3(dx, h.y, dz), Vector3(h.x, dy, dz))
	_bevel_quad(verts, normals, indices, Vector3(h.x, -dy, -dz), Vector3(dx, -h.y, -dz), Vector3(dx, -h.y, dz), Vector3(h.x, -dy, dz))
	_bevel_quad(verts, normals, indices, Vector3(-h.x, dy, -dz), Vector3(-dx, h.y, -dz), Vector3(-dx, h.y, dz), Vector3(-h.x, dy, dz))
	_bevel_quad(verts, normals, indices, Vector3(-h.x, -dy, -dz), Vector3(-dx, -h.y, -dz), Vector3(-dx, -h.y, dz), Vector3(-h.x, -dy, dz))
	_bevel_quad(verts, normals, indices, Vector3(h.x, dy, dz), Vector3(dx, h.y, dz), Vector3(dx, -h.y, dz), Vector3(h.x, -dy, dz))
	_bevel_quad(verts, normals, indices, Vector3(h.x, dy, -dz), Vector3(dx, h.y, -dz), Vector3(dx, -h.y, -dz), Vector3(h.x, -dy, -dz))
	_bevel_quad(verts, normals, indices, Vector3(-h.x, dy, dz), Vector3(-dx, h.y, dz), Vector3(-dx, -h.y, dz), Vector3(-h.x, -dy, dz))
	_bevel_quad(verts, normals, indices, Vector3(-h.x, dy, -dz), Vector3(-dx, h.y, -dz), Vector3(-dx, -h.y, -dz), Vector3(-h.x, -dy, -dz))
	_bevel_quad(verts, normals, indices, Vector3(dx, h.y, dz), Vector3(dx, dy, h.z), Vector3(-dx, dy, h.z), Vector3(-dx, h.y, dz))
	_bevel_quad(verts, normals, indices, Vector3(dx, h.y, -dz), Vector3(dx, dy, -h.z), Vector3(-dx, dy, -h.z), Vector3(-dx, h.y, -dz))
	_bevel_quad(verts, normals, indices, Vector3(dx, -h.y, dz), Vector3(dx, -dy, h.z), Vector3(-dx, -dy, h.z), Vector3(-dx, -h.y, dz))
	_bevel_quad(verts, normals, indices, Vector3(dx, -h.y, -dz), Vector3(dx, -dy, -h.z), Vector3(-dx, -dy, -h.z), Vector3(-dx, -h.y, -dz))
	# 8 个角面
	_bevel_tri(verts, normals, indices, Vector3(h.x, dy, dz), Vector3(dx, h.y, dz), Vector3(dx, dy, h.z))
	_bevel_tri(verts, normals, indices, Vector3(h.x, -dy, dz), Vector3(dx, -h.y, dz), Vector3(dx, -dy, h.z))
	_bevel_tri(verts, normals, indices, Vector3(-h.x, dy, dz), Vector3(-dx, h.y, dz), Vector3(-dx, dy, h.z))
	_bevel_tri(verts, normals, indices, Vector3(-h.x, -dy, dz), Vector3(-dx, -h.y, dz), Vector3(-dx, -dy, h.z))
	_bevel_tri(verts, normals, indices, Vector3(h.x, dy, -dz), Vector3(dx, h.y, -dz), Vector3(dx, dy, -h.z))
	_bevel_tri(verts, normals, indices, Vector3(h.x, -dy, -dz), Vector3(dx, -h.y, -dz), Vector3(dx, -dy, -h.z))
	_bevel_tri(verts, normals, indices, Vector3(-h.x, dy, -dz), Vector3(-dx, h.y, -dz), Vector3(-dx, dy, -h.z))
	_bevel_tri(verts, normals, indices, Vector3(-h.x, -dy, -dz), Vector3(-dx, -h.y, -dz), Vector3(-dx, -dy, -h.z))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normals
	arr[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_bevel_cache[key] = mesh
	return mesh

## 倒角面：按“法线朝外”自动修正绕序，盒体中心在原点
func _bevel_quad(verts: PackedVector3Array, normals: PackedVector3Array, indices: PackedInt32Array,
		p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3) -> void:
	var n := (p1 - p0).cross(p2 - p0).normalized()
	var cen := (p0 + p1 + p2 + p3) * 0.25
	if n.dot(cen) < 0.0:
		var t := p1
		p1 = p3
		p3 = t
		n = -n
	var base := verts.size()
	for p in [p0, p1, p2, p3]:
		verts.append(p)
		normals.append(n)
	indices.append_array(PackedInt32Array([base, base + 1, base + 2, base, base + 2, base + 3]))

func _bevel_tri(verts: PackedVector3Array, normals: PackedVector3Array, indices: PackedInt32Array,
		p0: Vector3, p1: Vector3, p2: Vector3) -> void:
	var n := (p1 - p0).cross(p2 - p0).normalized()
	var cen := (p0 + p1 + p2) / 3.0
	if n.dot(cen) < 0.0:
		var t := p1
		p1 = p2
		p2 = t
		n = -n
	var base := verts.size()
	for p in [p0, p1, p2]:
		verts.append(p)
		normals.append(n)
	indices.append_array(PackedInt32Array([base, base + 1, base + 2]))

## 通用盒体零件（程序化噪声 + 三平面：混凝土/木板/锈铁都有表面斑驳）
func _prop_box(parent: Node3D, p_size: Vector3, pos: Vector3, col: Color, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _bevel_box_mesh(p_size)
	mi.position = pos
	mi.rotation = rot
	mi.material_override = _prop_detail_mat(col, 1.8)
	parent.add_child(mi)
	return mi

## 通用圆柱零件（锥筒/灯柱/轮胎等）
func _prop_cyl(parent: Node3D, top_r: float, bot_r: float, h: float, pos: Vector3, col: Color, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bot_r
	cm.height = h
	mi.mesh = cm
	mi.position = pos
	mi.rotation = rot
	mi.material_override = _prop_detail_mat(col, 2.6)
	parent.add_child(mi)
	return mi

var _prop_noise_tex: NoiseTexture2D
var _prop_normal_tex: NoiseTexture2D
var _prop_macro_tex: NoiseTexture2D

## 路边道具的做旧材质：细噪声斑驳 + 颗粒法线 + 低频脏污，三平面适配任意盒体/圆柱
func _prop_detail_mat(col: Color, scale: float) -> StandardMaterial3D:
	if _prop_noise_tex == null:
		var n := FastNoiseLite.new()
		n.noise_type = FastNoiseLite.TYPE_CELLULAR
		n.frequency = 0.045
		n.fractal_type = FastNoiseLite.FRACTAL_FBM
		n.fractal_octaves = 4
		var t := NoiseTexture2D.new()
		t.width = 256
		t.height = 256
		t.seamless = true
		t.seamless_blend_skirt = 0.1
		t.generate_mipmaps = true
		t.noise = n
		var ramp := Gradient.new()
		ramp.set_color(0, Color(0.78, 0.78, 0.78))
		ramp.set_color(1, Color(1.0, 1.0, 1.0))
		ramp.add_point(0.55, Color(0.90, 0.90, 0.90))
		t.color_ramp = ramp
		_prop_noise_tex = t
		var nn := FastNoiseLite.new()
		nn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		nn.frequency = 0.075
		nn.fractal_type = FastNoiseLite.FRACTAL_FBM
		nn.fractal_octaves = 4
		nn.fractal_gain = 0.55
		var nt := NoiseTexture2D.new()
		nt.width = 256
		nt.height = 256
		nt.seamless = true
		nt.seamless_blend_skirt = 0.1
		nt.generate_mipmaps = true
		nt.as_normal_map = true
		nt.noise = nn
		_prop_normal_tex = nt
		var mn := FastNoiseLite.new()
		mn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		mn.frequency = 0.008
		mn.fractal_type = FastNoiseLite.FRACTAL_FBM
		mn.fractal_octaves = 3
		var mt := NoiseTexture2D.new()
		mt.width = 128
		mt.height = 128
		mt.seamless = true
		mt.seamless_blend_skirt = 0.14
		mt.generate_mipmaps = true
		mt.noise = mn
		var mramp := Gradient.new()
		mramp.set_color(0, Color(0.66, 0.64, 0.60))
		mramp.set_color(1, Color(1.0, 1.0, 1.0))
		mramp.add_point(0.5, Color(0.86, 0.85, 0.82))
		mt.color_ramp = mramp
		_prop_macro_tex = mt
	var m := _mat(col)
	m.albedo_texture = _prop_noise_tex
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(scale, scale, scale)
	m.normal_enabled = true
	m.normal_texture = _prop_normal_tex
	m.normal_scale = 0.9
	m.detail_enabled = true
	m.detail_albedo = _prop_macro_tex
	m.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
	m.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2
	m.uv2_triplanar = true
	m.uv2_scale = Vector3(0.08, 0.08, 0.08)
	# 边缘微高光：硬边盒子/圆柱在逆光时有轮廓亮度，削弱方块感
	m.rim_enabled = true
	m.rim = 0.16
	m.rim_tint = 0.45
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m

## 程序化褪色海报贴图：底色 + 随机色块 + 标题条，四种随机结果缓存复用
func _poster_tex(variant: int) -> Texture2D:
	var key := str(variant % 4)
	if _poster_cache.has(key):
		return _poster_cache[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = 4100 + variant % 4
	var img := Image.create(64, 48, false, Image.FORMAT_RGBA8)
	var bgs := [Color(0.72, 0.62, 0.45), Color(0.30, 0.42, 0.50), Color(0.55, 0.30, 0.28), Color(0.42, 0.46, 0.36)]
	img.fill(bgs[variant % 4])
	for i in rng.randi_range(2, 3):
		var w := rng.randi_range(10, 28)
		var h := rng.randi_range(8, 18)
		var x0 := rng.randi_range(2, 64 - w - 2)
		var y0 := rng.randi_range(2, 48 - h - 2)
		var c := Color(rng.randf_range(0.6, 0.95), rng.randf_range(0.5, 0.8), rng.randf_range(0.3, 0.55))
		for px in range(x0, x0 + w):
			for py in range(y0, y0 + h):
				img.set_pixel(px, py, c)
	for px in range(4, 60):
		for py in range(38, 43):
			img.set_pixel(px, py, Color(0.92, 0.90, 0.84))
	var tex := ImageTexture.create_from_image(img)
	_poster_cache[key] = tex
	return tex

## 铁网围栏贴图：透明底 + 细网格线
func _grid_tex() -> Texture2D:
	if _grid_cache != null:
		return _grid_cache
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for i in 32:
		if i % 8 == 0:
			for j in 32:
				img.set_pixel(i, j, Color(0.58, 0.60, 0.56, 0.8))
				img.set_pixel(j, i, Color(0.58, 0.60, 0.56, 0.8))
	_grid_cache = ImageTexture.create_from_image(img)
	return _grid_cache

## 程序化涂鸦贴图：透明底 + 白色喷漆描边 + 彩色手写笔画 + 滴漆，三种变体缓存
var _graffiti_cache: Dictionary = {}
func _graffiti_tex(variant: int) -> Texture2D:
	var key := str(variant % 3)
	if _graffiti_cache.has(key):
		return _graffiti_cache[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = 7700 + variant % 3
	var img := Image.create(256, 128, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var stamp := func(cx: float, cy: float, r: int, c: Color) -> void:
		for dx in range(-r, r + 1):
			for dy in range(-r, r + 1):
				if dx * dx + dy * dy > r * r:
					continue
				var px := int(cx) + dx
				var py := int(cy) + dy
				if px >= 0 and px < 256 and py >= 0 and py < 128:
					img.set_pixel(px, py, c)
	var stroke := func(c: Color, width: int) -> void:
		var x := rng.randf_range(30.0, 70.0)
		var y := rng.randf_range(45.0, 85.0)
		for k in rng.randi_range(4, 7):
			var nx := clampf(x + rng.randf_range(18.0, 42.0), 20.0, 236.0)
			var ny := clampf(y + rng.randf_range(-38.0, 38.0), 18.0, 112.0)
			var steps := int(maxf(absf(nx - x), absf(ny - y))) + 1
			for t in steps:
				var f := float(t) / float(steps)
				stamp.call(lerpf(x, nx, f), lerpf(y, ny, f), width, c)
			x = nx
			y = ny
	var ink: Color = [Color(0.82, 0.24, 0.42, 0.92), Color(0.22, 0.62, 0.72, 0.92), Color(0.86, 0.68, 0.18, 0.92)][variant % 3]
	stroke.call(Color(0.94, 0.94, 0.9, 0.55), 8)
	stroke.call(ink, 5)
	# 滴漆：笔画下缘的短竖线
	for d in rng.randi_range(3, 6):
		var dx0 := rng.randi_range(30, 220)
		var dy0 := rng.randi_range(60, 105)
		for t in rng.randi_range(8, 26):
			stamp.call(dx0, dy0 + t, 1, ink)
	var tex := ImageTexture.create_from_image(img)
	_graffiti_cache[key] = tex
	return tex

## 把涂鸦贴到道具朝路的一面（局部 -Z），带随机倾斜，避免每块都一样
func _spray_graffiti(root: Node3D, kind: int) -> void:
	var z := 0.0
	var y := 1.0
	var w := 1.8
	match kind:
		0:   # 公交亭背板
			z = 0.785; y = 1.05; w = 2.9
		1:   # 收费亭正面
			z = -1.005; y = 1.15; w = 1.5
		4:   # 垃圾箱正面
			z = -0.585; y = 0.72; w = 1.5
		_:   # 铁网围栏
			z = -0.02; y = 1.1; w = 2.8
	var quad := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(w, w * 0.5)
	quad.mesh = qm
	quad.position = Vector3(randf_range(-0.35, 0.35), y, z)
	quad.rotation = Vector3(0.0, PI, randf_range(-0.07, 0.07))
	var m := StandardMaterial3D.new()
	m.albedo_texture = _graffiti_tex(randi())
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	quad.material_override = m
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(quad)

## 每公里道具密度预算（大致）：路灯 18、电线杆 21、路边设施/残骸 16、涂鸦墙 4、
## 公交亭 3、广告牌 7、小杂物 40。小杂物均为低模无碰撞，单个点位 2~5 个 mesh；
## 260m 视野内约 10~14 个点位，关闭投影后新增 draw call < 100，换来的近景信息密度显著提高。
var _clutter_shadow_mat: StandardMaterial3D

## 小杂物接地暗片：不投影的低成本接触阴影，避免木托盘/纸箱远处像贴地色块
func _clutter_contact_shadow(root: Node3D) -> void:
	if _clutter_shadow_mat == null:
		_clutter_shadow_mat = StandardMaterial3D.new()
		_clutter_shadow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_clutter_shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_clutter_shadow_mat.albedo_color = Color(0.02, 0.025, 0.03, 0.28)
		_clutter_shadow_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(1.7, 1.5)
	q.mesh = qm
	q.rotation.x = -PI * 0.5
	q.position.y = 0.006
	q.material_override = _clutter_shadow_mat
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(q)

func _spawn_road_clutter(z: float) -> void:
	if _h1(z, 61) > 0.38:
		return
	var side := 1.0 if _h1(z, 62) > 0.5 else -1.0
	var x: float = road_x(z) + side * (ROAD_HALF + 0.9 + _h1(z, 63) * 4.2)
	if loop_road_distance(x, z) < 3.0 or _in_water(x, z):
		return
	var root := Node3D.new()
	root.name = "RoadClutter"
	root.position = Vector3(x, ground_height(x, z), z)
	root.rotation.y = _h1(z, 64) * TAU
	root.add_to_group("consumable")
	add_child(root)
	_clutter_contact_shadow(root)
	match int(_h1(z, 65) * 11.0):
		0:
			# 纸箱堆：三只不同大小的潮湿纸箱
			var k := 0
			for b in 3:
				var h := 0.42 + _h1(z + float(b), 66) * 0.22
				var w := 0.5 + _h1(z + float(b), 67) * 0.25
				_prop_box(root, Vector3(w, h, w * 0.8),
					Vector3(k * 0.55 - 0.5, h * 0.5, float(b) * 0.12),
					Color(0.42, 0.32, 0.22).darkened(_h1(z, 68) * 0.25),
					Vector3(0, _h1(z, 69) * 0.5, 0))
				k += 1
		1:
			# 施工锥：三只锥筒沿路肩斜排
			for c in 3:
				_prop_cyl(root, 0.06, 0.17, 0.62, Vector3(float(c) * 0.5 - 0.5, 0.31, -float(c) * 0.35),
					Color(0.86, 0.34, 0.10))
				_prop_cyl(root, 0.112, 0.125, 0.10, Vector3(float(c) * 0.5 - 0.5, 0.42, -float(c) * 0.35),
					Color(0.92, 0.9, 0.82))
		2:
			# 碎石与裸露钢筋
			_prop_box(root, Vector3(0.9, 0.18, 0.6), Vector3(0, 0.09, 0), Color(0.35, 0.34, 0.31), Vector3(0, 0.4, 0.1))
			_prop_box(root, Vector3(0.55, 0.12, 0.45), Vector3(0.5, 0.06, 0.3), Color(0.30, 0.29, 0.27), Vector3(0, 1.1, 0))
			for r in 3:
				_prop_cyl(root, 0.015, 0.015, 1.1 + _h1(z, 70) * 0.5,
					Vector3(-0.3 + float(r) * 0.25, 0.28, 0.1),
					Color(0.34, 0.18, 0.10), Vector3(1.35, _h1(z, 71) * TAU, 0.2))
		3:
			# 垃圾袋与散落纸片
			for b in 3:
				var mi := MeshInstance3D.new()
				var sm := SphereMesh.new()
				sm.radius = 0.22 + _h1(z + float(b), 72) * 0.12
				sm.height = sm.radius * 1.7
				mi.mesh = sm
				mi.position = Vector3(float(b) * 0.34 - 0.34, sm.radius * 0.8, _h1(z, 73) * 0.4)
				mi.material_override = _prop_detail_mat(Color(0.10, 0.11, 0.10), 4.0)
				root.add_child(mi)
			for p in 4:
				_prop_box(root, Vector3(0.22, 0.01, 0.3), Vector3(_h1(z + float(p), 74) * 1.2 - 0.6, 0.02, _h1(z + float(p), 75) * 0.9 - 0.45),
					Color(0.62, 0.60, 0.50), Vector3(0, _h1(z, 76) * TAU, 0))
		4:
			# 木托盘：三条纵梁 + 四条横板留缝，散一块板；不做整块实心，避免远处看成地面色块
			for r in 3:
				_prop_box(root, Vector3(0.10, 0.10, 0.85), Vector3(-0.45 + float(r) * 0.45, 0.05, 0), Color(0.31, 0.25, 0.18))
			for s in 4:
				_prop_box(root, Vector3(1.10, 0.04, 0.14), Vector3(0, 0.12, -0.30 + float(s) * 0.20), Color(0.36, 0.29, 0.21))
			_prop_box(root, Vector3(0.08, 0.04, 1.15), Vector3(0.72, 0.04, 0.22), Color(0.34, 0.27, 0.19), Vector3(0, 0.8, 0.08))
		5:
			# 锈蚀油桶：一只立着、一只倒下
			_prop_cyl(root, 0.30, 0.30, 0.92, Vector3(0, 0.46, 0), Color(0.40, 0.24, 0.12))
			_prop_cyl(root, 0.30, 0.30, 0.92, Vector3(0.9, 0.30, 0.2), Color(0.36, 0.22, 0.11), Vector3(0, 0, PI * 0.5))
		7:
			# 翻倒的购物车：钢丝筐 + 四轮 + 推把
			var steel := Color(0.56, 0.58, 0.57)
			_prop_box(root, Vector3(0.86, 0.05, 0.56), Vector3(0, 0.46, 0), steel)
			for sz in [-0.27, 0.27]:
				_prop_box(root, Vector3(0.86, 0.48, 0.04), Vector3(0, 0.7, sz), steel)
				_prop_box(root, Vector3(0.04, 0.48, 0.56), Vector3(0.43, 0.7, 0), steel)
			_prop_box(root, Vector3(0.9, 0.04, 0.04), Vector3(0, 1.02, 0.3), Color(0.2, 0.2, 0.2))
			for wx in [-0.36, 0.36]:
				for wz in [-0.22, 0.22]:
					_prop_cyl(root, 0.055, 0.055, 0.09, Vector3(wx, 0.06, wz), Color(0.09, 0.09, 0.1), Vector3(PI * 0.5, 0, 0))
		8:
			# 被丢弃的床垫与枕头，布面被雨泡得发灰
			_prop_box(root, Vector3(1.8, 0.18, 0.92), Vector3(0, 0.12, 0), Color(0.74, 0.72, 0.64), Vector3(0, 0.12, 0.02))
			_prop_box(root, Vector3(1.0, 0.06, 0.8), Vector3(0.2, 0.23, 0), Color(0.44, 0.48, 0.42), Vector3(0, 0.3, 0))
			_prop_box(root, Vector3(0.42, 0.12, 0.3), Vector3(-0.55, 0.26, 0.05), Color(0.82, 0.8, 0.72), Vector3(0, -0.3, 0.05))
		9:
			# 没电的自动售货机：柜体 + 发光面板 + 底部散落饮料
			_prop_box(root, Vector3(1.05, 1.9, 0.78), Vector3(0, 0.95, 0), Color(0.58, 0.18, 0.16))
			_prop_box(root, Vector3(0.9, 1.35, 0.03), Vector3(0, 1.12, 0.41), Color(0.16, 0.3, 0.34))
			_prop_box(root, Vector3(0.8, 0.16, 0.04), Vector3(0, 0.34, 0.42), Color(0.1, 0.1, 0.1))
			for i in 6:
				_prop_cyl(root, 0.045, 0.045, 0.14, Vector3(-0.3 + float(i % 3) * 0.3, 0.08, 0.62 + float(i / 3) * 0.22),
					Color(0.2, 0.48, 0.7) if i % 2 == 0 else Color(0.7, 0.3, 0.2), Vector3(PI * 0.5, 0, 0))
		10:
			# 倒在路肩的自行车：两只车轮 + 三角车架
			for wz in [-0.55, 0.55]:
				var wheel := MeshInstance3D.new()
				var tm := TorusMesh.new()
				tm.inner_radius = 0.25
				tm.outer_radius = 0.36
				wheel.mesh = tm
				wheel.position = Vector3(0, 0.34, wz)
				wheel.rotation = Vector3(PI * 0.5, 0, 0)
				wheel.material_override = _mat(Color(0.1, 0.1, 0.11))
				root.add_child(wheel)
			var frame_col := Color(0.24, 0.42, 0.5)
			_prop_box(root, Vector3(0.05, 0.05, 1.0), Vector3(0.05, 0.52, 0), frame_col, Vector3(0.35, 0, 0))
			_prop_box(root, Vector3(0.05, 0.55, 0.05), Vector3(0.05, 0.7, -0.18), frame_col, Vector3(0.2, 0, 0))
			_prop_box(root, Vector3(0.5, 0.04, 0.04), Vector3(0, 0.98, -0.2), Color(0.18, 0.18, 0.18))
		_:
			# 歪斜的黄色警示牌
			for px in [-0.35, 0.35]:
				_prop_box(root, Vector3(0.05, 0.95, 0.05), Vector3(px, 0.47, 0), Color(0.34, 0.33, 0.30), Vector3(0.05, 0, 0.03))
			_prop_box(root, Vector3(0.9, 0.65, 0.04), Vector3(0, 0.95, 0), Color(0.82, 0.66, 0.18), Vector3(0.05, 0, 0.03))
	# 近景小杂物不投影：数量多、体量小，关掉 shadow pass 直接省掉一半 draw call
	for c in root.get_children():
		if c is MeshInstance3D:
			c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## 流式路边设施：按区域概率在护栏外 16–20m 投放设施或车残骸
func _spawn_roadside_facility(z: float, zone: String) -> void:
	var chance := 0.20
	match zone:
		"city": chance = 0.30
		"forest": chance = 0.09
		"mountain": chance = 0.06
		"hills", "lake", "coast": chance = 0.15
	if randf() > chance:
		return
	var side := _side()
	var x: float = road_x(z) + side * randf_range(ROAD_HALF + 9.0, ROAD_HALF + 13.0)
	if loop_road_distance(x, z) < 5.0 or _in_water(x, z):
		return
	var root := Node3D.new()
	root.position = Vector3(x, ground_height(x, z), z)
	# 本地 -Z 朝向公路：+X 侧路右转 +90°
	root.rotation.y = side * PI * 0.5 + randf_range(-0.12, 0.12)
	root.add_to_group("consumable")
	add_child(root)
	if randf() < 0.32:
		root.name = "RoadWreck"
		_build_wreck(root)
	else:
		var kind := randi() % 6
		root.name = ["BusStopProp", "TollBoothProp", "ConeProp", "TireProp", "DumpsterProp", "FenceProp"][kind]
		_build_facility(root, kind)

func _build_facility(root: Node3D, kind: int) -> void:
	match kind:
		0: _prop_bus_stop(root)
		1: _prop_toll_booth(root)
		2: _prop_cones(root)
		3: _prop_tire_stack(root)
		4: _prop_dumpster(root)
		_: _prop_fence(root)
	# 混凝土/金属墙面涂鸦：只贴在朝路的实体面上，避开锥桶等无墙道具
	if kind in [0, 1, 4, 5] and randf() < 0.72:
		_spray_graffiti(root, kind)

## 叙事小场景：护栏外 8-12m 的一处手工点位，驶近 16m 时触发一句旁白（只触发一次）
func _spawn_vignette(z: float, idx: int) -> void:
	var entries: Array = _vignettes_cfg.get("entries", [])
	if entries.is_empty():
		return
	var entry: Dictionary = entries[idx % entries.size()]
	var side := 1.0 if idx % 2 == 0 else -1.0
	var x: float = road_x(z) + side * randf_range(ROAD_HALF + 8.0, ROAD_HALF + 12.0)
	if loop_road_distance(x, z) < 5.0 or _in_water(x, z):
		return
	var root := Node3D.new()
	root.name = "Vignette"
	root.position = Vector3(x, ground_height(x, z), z)
	root.rotation.y = side * PI * 0.5 + randf_range(-0.1, 0.1)
	root.add_to_group("consumable")
	add_child(root)
	_build_vignette(root, String(entry.get("kind", "crash")), idx)
	_vignette_live.append({"node": root, "entry": entry, "shown": false})

func _update_vignettes() -> void:
	for i in range(_vignette_live.size() - 1, -1, -1):
		var v: Dictionary = _vignette_live[i]
		if not is_instance_valid(v["node"]):
			_vignette_live.remove_at(i)
			continue
		var n: Node3D = v["node"]
		if bool(v["shown"]):
			continue
		if n.global_position.distance_to(rv.global_position) < 16.0:
			v["shown"] = true
			hud.toast("%s · %s" % [String(v["entry"].get("title", "")), String(v["entry"].get("text", ""))])

func _build_vignette(root: Node3D, kind: String, idx: int) -> void:
	match kind:
		"checkpoint":
			_prop_cones(root)
			for bx in [-2.4, 2.4]:
				_prop_box(root, Vector3(0.22, 1.0, 0.22), Vector3(bx, 0.5, -1.0), Color(0.55, 0.53, 0.48))
			_prop_box(root, Vector3(5.2, 0.20, 0.18), Vector3(0, 1.0, -1.0), Color(0.86, 0.70, 0.24), Vector3(0.06, 0, 0))
			_prop_box(root, Vector3(1.5, 1.8, 1.3), Vector3(3.4, 0.9, 1.4), Color(0.46, 0.47, 0.42))
			_prop_box(root, Vector3(1.6, 0.12, 1.4), Vector3(3.4, 1.86, 1.4), Color(0.22, 0.24, 0.24))
			_prop_box(root, Vector3(1.2, 0.75, 0.06), Vector3(3.4, 1.35, 0.74), Color(0.14, 0.17, 0.19))
			_solid_box(root, Vector3(1.5, 1.8, 1.3), Vector3(3.4, 0.9, 1.4))
		"camp":
			_prop_box(root, Vector3(2.8, 0.10, 2.6), Vector3(0, 0.05, 0), Color(0.26, 0.28, 0.22))
			var tent := MeshInstance3D.new()
			var pm := PrismMesh.new()
			pm.size = Vector3(2.6, 1.7, 2.4)
			tent.mesh = pm
			tent.position = Vector3(0, 0.85, 0)
			tent.material_override = _mat(Color(0.36, 0.42, 0.30))
			root.add_child(tent)
			_prop_box(root, Vector3(0.9, 0.02, 1.6), Vector3(0, 0.12, -1.4), Color(0.18, 0.18, 0.16))
			for a in 7:
				var ang := TAU * float(a) / 7.0
				_prop_cyl(root, 0.09, 0.11, 0.12, Vector3(cos(ang) * 0.55, 0.06, -1.4 + sin(ang) * 0.55), Color(0.42, 0.40, 0.36))
			for l in 3:
				_prop_cyl(root, 0.05, 0.05, 0.8, Vector3(0, 0.16, -1.4), Color(0.24, 0.16, 0.10), Vector3(PI * 0.5, l * PI / 3.0, 0))
			_prop_box(root, Vector3(0.55, 0.42, 0.55), Vector3(-1.8, 0.21, -1.9), Color(0.30, 0.26, 0.20))
			_prop_box(root, Vector3(0.55, 0.42, 0.55), Vector3(1.7, 0.21, -2.0), Color(0.30, 0.26, 0.20))
		"memorial":
			for c in 3:
				var cx := -1.7 + float(c) * 1.7
				_prop_box(root, Vector3(0.14, 1.05, 0.14), Vector3(cx, 0.53, 0), Color(0.50, 0.38, 0.26))
				_prop_box(root, Vector3(0.62, 0.12, 0.07), Vector3(cx, 0.82, 0), Color(0.50, 0.38, 0.26))
				_prop_cyl(root, 0.05, 0.07, 0.16, Vector3(cx, 0.08, 0.34), Color(0.72, 0.55, 0.20) if c % 2 == 0 else Color(0.62, 0.24, 0.22))
			_prop_box(root, Vector3(1.4, 1.0, 0.10), Vector3(0, 1.1, -0.9), Color(0.34, 0.28, 0.22))
			var board := MeshInstance3D.new()
			var qm := QuadMesh.new()
			qm.size = Vector2(1.15, 0.72)
			board.mesh = qm
			board.position = Vector3(0, 1.18, -0.95)
			board.rotation.y = PI
			var pm2 := StandardMaterial3D.new()
			pm2.albedo_texture = _poster_tex(idx)
			pm2.cull_mode = BaseMaterial3D.CULL_DISABLED
			board.material_override = pm2
			root.add_child(board)
		"note":
			# 歪斜木牌 + 被雨泡皱的字条 + 靠在牌脚的背包
			for px in [-0.72, 0.72]:
				_prop_box(root, Vector3(0.09, 1.9, 0.09), Vector3(px, 0.95, 0), Color(0.40, 0.32, 0.24), Vector3(0.06, 0, 0.04))
			_prop_box(root, Vector3(1.8, 1.0, 0.07), Vector3(0, 1.28, 0), Color(0.34, 0.28, 0.22), Vector3(0.05, 0, 0.03))
			var paper := MeshInstance3D.new()
			var qp := QuadMesh.new()
			qp.size = Vector2(0.5, 0.64)
			paper.mesh = qp
			paper.position = Vector3(0.12, 1.3, -0.06)
			paper.rotation = Vector3(0.04, PI, 0.04)
			var ppm := StandardMaterial3D.new()
			ppm.albedo_texture = _poster_tex(idx)
			ppm.cull_mode = BaseMaterial3D.CULL_DISABLED
			ppm.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
			paper.material_override = ppm
			root.add_child(paper)
			_prop_box(root, Vector3(0.62, 0.82, 0.38), Vector3(1.15, 0.41, 0.42), Color(0.24, 0.30, 0.34), Vector3(0.1, 0.35, 0.08))
		"leftover":
			# 摊开的行李箱、散落衣物与一只相框：只留生活痕迹，不铺满
			_prop_box(root, Vector3(1.0, 0.14, 0.66), Vector3(0, 0.10, 0), Color(0.28, 0.21, 0.14))
			_prop_box(root, Vector3(1.0, 0.52, 0.07), Vector3(-0.5, 0.32, 0), Color(0.30, 0.23, 0.15), Vector3(0, 0, 0.42))
			_prop_box(root, Vector3(1.0, 0.52, 0.07), Vector3(0.5, 0.32, 0), Color(0.30, 0.23, 0.15), Vector3(0, 0, -0.42))
			var cloth_cols := [Color(0.46, 0.30, 0.28), Color(0.34, 0.38, 0.30), Color(0.52, 0.48, 0.36)]
			for k in 3:
				_prop_box(root, Vector3(randf_range(0.25, 0.5), 0.05, randf_range(0.2, 0.4)), Vector3(randf_range(-0.9, 0.9), 0.06, randf_range(0.3, 1.0)), cloth_cols[k], Vector3(0, randf() * TAU, 0))
			_prop_box(root, Vector3(0.28, 0.36, 0.03), Vector3(-1.1, 0.2, 0.7), Color(0.52, 0.42, 0.28), Vector3(0.1, 0.5, 0.12))
			var photo := MeshInstance3D.new()
			var qph := QuadMesh.new()
			qph.size = Vector2(0.2, 0.26)
			photo.mesh = qph
			photo.position = Vector3(-1.09, 0.21, 0.68)
			photo.rotation = Vector3(0.1, 0.5, 0.12)
			var phm := StandardMaterial3D.new()
			phm.albedo_color = Color(0.78, 0.72, 0.58)
			phm.cull_mode = BaseMaterial3D.CULL_DISABLED
			phm.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
			photo.material_override = phm
			root.add_child(photo)
			_prop_box(root, Vector3(0.12, 0.1, 0.3), Vector3(1.0, 0.05, 0.9), Color(0.16, 0.14, 0.12), Vector3(0, 0.4, 0))
		_:
			_build_wreck(root)
			_prop_box(root, Vector3(0.82, 0.52, 0.46), Vector3(-2.2, 0.26, 1.2), Color(0.50, 0.34, 0.22), Vector3(0, 0.4, 0))
			_prop_box(root, Vector3(0.62, 0.42, 0.40), Vector3(2.3, 0.21, -0.7), Color(0.28, 0.33, 0.42), Vector3(0, -0.3, 0))

## 公交站：混凝土台 + 背板 + 顶棚 + 长椅 + 侧灯箱海报
func _prop_bus_stop(root: Node3D) -> void:
	var steel := Color(0.30, 0.32, 0.33)
	var concrete := Color(0.45, 0.44, 0.40)
	_prop_box(root, Vector3(4.2, 0.10, 1.9), Vector3(0, 0.05, 0), concrete)
	_prop_box(root, Vector3(4.0, 1.55, 0.06), Vector3(0, 1.10, 0.82), Color(0.26, 0.28, 0.27))
	for px in [-1.95, 1.95]:
		_prop_box(root, Vector3(0.10, 2.25, 0.10), Vector3(px, 1.13, 0.78), steel)
	_prop_box(root, Vector3(4.4, 0.09, 2.15), Vector3(0, 2.28, 0.30), steel, Vector3(-0.05, 0, 0))
	_prop_box(root, Vector3(2.8, 0.09, 0.42), Vector3(0, 0.56, 0.42), Color(0.42, 0.30, 0.20))
	for bx in [-1.2, 1.2]:
		_prop_box(root, Vector3(0.08, 0.52, 0.36), Vector3(bx, 0.28, 0.42), steel)
	_prop_box(root, Vector3(0.10, 1.55, 1.10), Vector3(2.12, 1.18, 0.10), steel)
	var poster := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1.0, 1.4)
	poster.mesh = pm
	poster.position = Vector3(2.17, 1.18, 0.10)
	poster.rotation.y = PI * 0.5
	var pmat := StandardMaterial3D.new()
	pmat.albedo_texture = _poster_tex(randi())
	pmat.roughness = 1.0
	pmat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	pmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	poster.material_override = pmat
	root.add_child(poster)
	_solid_box(root, Vector3(4.0, 1.6, 0.10), Vector3(0, 1.10, 0.82))
	_solid_box(root, Vector3(0.14, 1.6, 1.15), Vector3(2.12, 1.18, 0.10))

## 收费亭：底座 + 小 cabin + 环窗 + 顶板
func _prop_toll_booth(root: Node3D) -> void:
	var concrete := Color(0.52, 0.50, 0.45)
	_prop_box(root, Vector3(2.6, 0.18, 2.6), Vector3(0, 0.09, 0), concrete)
	_prop_box(root, Vector3(2.0, 2.3, 2.0), Vector3(0, 1.33, 0), Color(0.62, 0.60, 0.54))
	_prop_box(root, Vector3(2.06, 0.85, 2.06), Vector3(0, 1.62, 0), Color(0.16, 0.22, 0.26))
	_prop_box(root, Vector3(2.45, 0.16, 2.45), Vector3(0, 2.52, 0), concrete)
	_prop_box(root, Vector3(0.10, 1.35, 0.90), Vector3(-1.02, 1.10, 0), Color(0.30, 0.26, 0.20))
	_solid_box(root, Vector3(2.1, 2.6, 2.1), Vector3(0, 1.3, 0))

## 锥桶阵：施工管制残留，沿路肩排成斜线
func _prop_cones(root: Node3D) -> void:
	var orange := Color(0.86, 0.34, 0.10)
	var white := Color(0.90, 0.88, 0.80)
	for i in randi_range(5, 8):
		var cx := randf_range(-0.7, 0.7)
		var cz := 0.4 + float(i) * 0.85
		_prop_box(root, Vector3(0.34, 0.04, 0.34), Vector3(cx, 0.02, cz), Color(0.16, 0.15, 0.14))
		_prop_cyl(root, 0.03, 0.13, 0.55, Vector3(cx, 0.31, cz), orange)
		_prop_cyl(root, 0.095, 0.105, 0.07, Vector3(cx, 0.34, cz), white)

## 轮胎堆：平叠 + 一只靠着的斜胎
func _prop_tire_stack(root: Node3D) -> void:
	var rubber := Color(0.10, 0.10, 0.11)
	for i in randi_range(3, 5):
		var t := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.22
		tm.outer_radius = 0.42
		t.mesh = tm
		t.position = Vector3(randf_range(-0.05, 0.05), 0.14 + float(i) * 0.21, randf_range(-0.05, 0.05))
		t.rotation.y = randf() * TAU
		t.material_override = _mat(rubber)
		root.add_child(t)
	var lean := MeshInstance3D.new()
	var lm := TorusMesh.new()
	lm.inner_radius = 0.22
	lm.outer_radius = 0.42
	lean.mesh = lm
	lean.position = Vector3(0.8, 0.40, 0.15)
	lean.rotation = Vector3(PI * 0.5, 0.0, 0.25)
	lean.material_override = _mat(rubber)
	root.add_child(lean)
	_solid_box(root, Vector3(0.9, 1.0, 0.9), Vector3(0, 0.5, 0))

## 垃圾箱：柜体 + 掀开的盖 + 轮子
func _prop_dumpster(root: Node3D) -> void:
	var green := Color(0.20, 0.34, 0.27)
	var dark := Color(0.14, 0.14, 0.14)
	_prop_box(root, Vector3(1.9, 1.0, 1.15), Vector3(0, 0.62, 0), green)
	_prop_box(root, Vector3(2.0, 0.10, 1.22), Vector3(0, 1.16, 0), green.darkened(0.15), Vector3(0, 0, 0.06))
	_prop_box(root, Vector3(1.2, 0.16, 0.05), Vector3(0, 1.24, 0.61), dark)
	for wx in [-0.75, 0.75]:
		_prop_box(root, Vector3(0.18, 0.18, 0.18), Vector3(wx, 0.09, 0.45), dark)
	_solid_box(root, Vector3(2.0, 1.25, 1.2), Vector3(0, 0.62, 0))

## 铁网围栏：四根立柱 + 顶部横杆 + 网格贴图片段
func _prop_fence(root: Node3D) -> void:
	var post_col := Color(0.30, 0.31, 0.30)
	for i in 4:
		_prop_box(root, Vector3(0.08, 2.05, 0.08), Vector3(-3.0 + float(i) * 2.0, 1.02, 0), post_col)
	_prop_box(root, Vector3(6.1, 0.06, 0.06), Vector3(0, 1.92, 0), post_col)
	var mesh_mat := StandardMaterial3D.new()
	mesh_mat.albedo_color = Color(0.55, 0.58, 0.55)
	mesh_mat.albedo_texture = _grid_tex()
	mesh_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh_mat.roughness = 0.9
	for i in 3:
		var p := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(2.0, 1.75)
		p.mesh = pm
		p.position = Vector3(-2.0 + float(i) * 2.0, 1.02, 0)
		p.material_override = mesh_mat
		root.add_child(p)
	_solid_box(root, Vector3(6.1, 2.05, 0.12), Vector3(0, 1.02, 0))

## 车轮零件（默认半径 0.34，巴士/货车可加大）
func _wreck_wheel(root: Node3D, x: float, z: float, radius := 0.34) -> MeshInstance3D:
	var w := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = 0.24
	w.mesh = cyl
	w.rotation.z = PI * 0.5
	w.position = Vector3(x, radius, z)
	w.material_override = _mat(Color(0.09, 0.09, 0.10))
	root.add_child(w)
	return w

## 程序化低模车残骸：轿车/皮卡/巴士/货车，随机褪色车漆，近似碰撞盒
func _build_wreck(root: Node3D) -> void:
	var r := randf()
	var kind := 0 if r < 0.40 else (1 if r < 0.70 else (2 if r < 0.82 else 3))
	var paints := [
		Color(0.55, 0.20, 0.18), Color(0.20, 0.32, 0.45),
		Color(0.62, 0.58, 0.48), Color(0.30, 0.38, 0.28),
		Color(0.48, 0.42, 0.30),
	]
	var paint: Color = paints[randi() % paints.size()].darkened(randf_range(0.05, 0.25))
	var rust := Color(0.34, 0.20, 0.12)
	var glass := Color(0.12, 0.15, 0.17)
	var wreck_size := Vector3(2.0, 1.6, 4.4)
	match kind:
		0:
			_prop_box(root, Vector3(1.8, 0.55, 4.2), Vector3(0, 0.62, 0), paint)
			_prop_box(root, Vector3(1.62, 0.62, 2.0), Vector3(0, 1.18, 0.18), paint.darkened(0.08))
			_prop_box(root, Vector3(1.50, 0.42, 1.86), Vector3(0, 1.22, 0.18), glass)
			for wx in [-0.86, 0.86]:
				for wz in [-1.35, 1.35]:
					_wreck_wheel(root, wx, wz)
			# 掀起的锈蚀引擎盖
			_prop_box(root, Vector3(1.7, 0.05, 1.0), Vector3(0, 0.95, -1.6), rust, Vector3(-0.12, 0.05, 0.03))
		1:
			_prop_box(root, Vector3(1.95, 0.62, 4.8), Vector3(0, 0.66, 0), paint)
			_prop_box(root, Vector3(1.80, 0.68, 1.7), Vector3(0, 1.26, -0.95), paint.darkened(0.06))
			_prop_box(root, Vector3(1.66, 0.44, 1.56), Vector3(0, 1.30, -0.95), glass)
			_prop_box(root, Vector3(1.70, 0.34, 2.1), Vector3(0, 1.06, 1.25), rust)
			for wx in [-0.92, 0.92]:
				for wz in [-1.55, 1.55]:
					_wreck_wheel(root, wx, wz)
			wreck_size = Vector3(2.1, 1.7, 4.9)
		2:
			_prop_box(root, Vector3(2.35, 2.5, 9.4), Vector3(0, 1.55, 0), paint)
			_prop_box(root, Vector3(2.40, 0.85, 8.4), Vector3(0, 2.0, 0), glass)
			_prop_box(root, Vector3(2.30, 0.22, 9.0), Vector3(0, 2.86, 0), paint.lightened(0.15))
			for wx in [-1.05, 1.05]:
				for wz in [-3.3, 0.0, 3.2]:
					_wreck_wheel(root, wx, wz, 0.42)
			wreck_size = Vector3(2.45, 3.0, 9.5)
		_:
			_prop_box(root, Vector3(2.15, 2.25, 2.7), Vector3(0, 1.55, -2.6), paint)
			_prop_box(root, Vector3(2.02, 0.72, 1.2), Vector3(0, 2.05, -3.55), glass)
			_prop_box(root, Vector3(2.30, 2.45, 4.6), Vector3(0, 1.65, 1.3), Color(0.44, 0.42, 0.38))
			for wx in [-1.02, 1.02]:
				for wz in [-2.9, 1.3, 2.6]:
					_wreck_wheel(root, wx, wz, 0.40)
			wreck_size = Vector3(2.4, 2.9, 8.3)
	_solid_box(root, wreck_size, Vector3(0, wreck_size.y * 0.5, 0))

var _scene_aabbs: Dictionary = {}

## 实例化景物：按 AABB 缩放到目标高度、脚底落地（源资产包围盒只计算一次）
## by_width=true 时按「最大水平尺寸」归一：倒木/横躺的车残骸这类扁平物体按高度缩放会炸成大块
func _place_scenery(scene: PackedScene, x: float, z: float, target_h: float, by_width := false) -> void:
	# 废墟楼不得落入湖/海（剧情小镇支路伸进水面时整楼舍弃，避免楼泡在水里）
	if scene == BUILDING_SCENE and _in_water(x, z):
		return
	var aabb: AABB
	if _scene_aabbs.has(scene):
		aabb = _scene_aabbs[scene]
	else:
		var source: Node3D = scene.instantiate()
		aabb = _merged_aabb(source)
		source.free()
		_scene_aabbs[scene] = aabb
	var basis_len: float = maxf(aabb.size.x, aabb.size.z) if by_width else aabb.size.y
	var scale_factor := 1.0
	var ground_offset_y := 0.0
	if basis_len > 0.01:
		scale_factor = target_h / basis_len
		if scene == BUILDING_SCENE or scene == JUNK_SCENE:
			# 随机旋转后最大水平半径 = 底面半对角线：封顶，保证主路/支路走廊永远可通行
			var hd := Vector2(aabb.size.x, aabb.size.z).length() * 0.5 * scale_factor
			var max_hd := 9.5 if scene == BUILDING_SCENE else 3.0
			if hd > max_hd:
				scale_factor *= max_hd / hd
		ground_offset_y = -aabb.position.y * scale_factor
	var radius := 0.0
	if scene == BUILDING_SCENE or scene == JUNK_SCENE:
		radius = Vector2(aabb.size.x * scale_factor, aabb.size.z * scale_factor).length() * 0.5
	# 旧判定只留半径+3m：主路景物由专门的车道占位逻辑负责，这里保持原强度，避免误删支路旁的手工点位。
	# 必须在实例化和材质处理之前舍弃：旧路径先做材质复制，再 free 未进树的 GLB 实例，
	# 枯树干贴近道路生成时会稳定刷渲染层 material 空 RID。
	if loop_road_distance(x, z) < radius + 3.0:
		return
	var node: Node3D = scene.instantiate()
	node.scale = Vector3.ONE * scale_factor
	node.position.y = ground_offset_y
	_style_env_model(node)
	var tint := _scene_tint(scene)
	if tint != Color.WHITE:
		_tint_model(node, tint)
	node.position = Vector3(x, ground_height(x, z) + ground_offset_y, z)
	node.rotation.y = randf() * TAU
	if scene == BUILDING_SCENE or scene == JUNK_SCENE:
		# 楼/集装箱：整体实心（本地坐标，随 node.scale 自动缩放）
		_solid_box(node, aabb.size, aabb.get_center(), true)
	elif scene == TREE_SCENE:
		# 树：只挡树干，树冠可穿
		var trunk_w := maxf(0.35, aabb.size.x * 0.08)
		_solid_box(node, Vector3(trunk_w, aabb.size.y, trunk_w), Vector3(aabb.get_center().x, aabb.get_center().y, aabb.get_center().z), true)
		_apply_glb_tree_wind(node)
	node.add_to_group("consumable")
	add_child(node)

## 递归合并子树 AABB 到 node 本地空间
func _merged_aabb(node: Node, xform := Transform3D.IDENTITY) -> AABB:
	var aabb := AABB()
	var first := true
	if node is MeshInstance3D:
		aabb = xform * node.get_aabb()
		first = false
	for c in node.get_children():
		if c is Node3D:
			var ca := _merged_aabb(c, xform * (c as Node3D).transform)
			if first:
				aabb = ca
				first = false
			else:
				aabb = aabb.merge(ca)
	return aabb

var _rock_tex: Texture2D

## 共用石纹：低频石斑双线性放大 + 高频颗粒（64² 一张，缓存复用）
func _rock_texture() -> Texture2D:
	if _rock_tex:
		return _rock_tex
	var px := 64
	var img := Image.create(px, px, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7713
	var grid: Array = []
	for gy in 9:
		var row: Array = []
		for gx in 9:
			row.append(rng.randf())
		grid.append(row)
	for y in px:
		for x in px:
			var fx := float(x) * 8.0 / px
			var fy := float(y) * 8.0 / px
			var x0 := int(fx)
			var y0 := int(fy)
			var tx := fx - x0
			var ty := fy - y0
			var v: float = lerpf(
				lerpf(float(grid[y0][x0]), float(grid[y0][x0 + 1]), tx),
				lerpf(float(grid[y0 + 1][x0]), float(grid[y0 + 1][x0 + 1]), tx), ty)
			v = v * 0.72 + rng.randf() * 0.28
			img.set_pixel(x, y, Color(0.2, 0.21, 0.2).lerp(Color(0.62, 0.61, 0.56), v))
	img.generate_mipmaps()
	_rock_tex = ImageTexture.create_from_image(img)
	return _rock_tex

## 山段巨岩：低面数球体压成不规则椭球 + 程序化石纹，随机翻转半埋
func _spawn_rock(x: float, z: float, size_scale := 1.0) -> void:
	if loop_road_distance(x, z) < 14.0:
		return
	var rock := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = 9
	mesh.rings = 6
	rock.mesh = mesh
	var s := randf_range(1.3, 2.9) * size_scale
	var sx := s * randf_range(1.0, 1.35)
	var sy := s * randf_range(0.72, 1.12)
	var sz := s * randf_range(0.9, 1.3)
	rock.scale = Vector3(sx, sy, sz)
	rock.rotation = Vector3(randf_range(-0.35, 0.35), randf() * TAU, randf_range(-0.35, 0.35))
	var m := StandardMaterial3D.new()
	m.albedo_texture = _rock_texture()
	m.uv1_scale = Vector3(2.0, 1.5, 1.0)
	var t := randf_range(0.82, 1.12)
	m.albedo_color = Color(t, t, t * 0.97)
	m.roughness = 1.0
	rock.material_override = m
	# 侧面再叠一块小石，破掉光滑蛋形轮廓
	var lump := MeshInstance3D.new()
	lump.mesh = mesh
	lump.material_override = m
	lump.scale = Vector3(randf_range(0.45, 0.75), randf_range(0.4, 0.7), randf_range(0.45, 0.75))
	lump.position = Vector3(randf_range(0.45, 0.8) * (1 if randf() < 0.5 else -1), randf_range(0.1, 0.5), randf_range(-0.6, 0.6))
	rock.add_child(lump)
	# 大岩块按占地最低点贴地，避免山坡下坡侧悬空
	var base_y := ground_height(x, z)
	for dx in [-sx * 0.75, sx * 0.75]:
		for dz in [-sz * 0.75, sz * 0.75]:
			base_y = minf(base_y, ground_height(x + dx, z + dz))
	rock.position = Vector3(x, base_y + sy * randf_range(0.5, 0.7), z)
	_solid_box(rock, Vector3(1.4, 1.45, 1.4), Vector3.ZERO, true)
	rock.add_to_group("consumable")
	add_child(rock)
