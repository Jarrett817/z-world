extends CanvasLayer
## HUD：状态面板 + 车速表 + 驾驶摇杆 + toast + 结算界面。
## 末世暖调：篝火橙 #e8862e / 面板 #2a2320 / 主文字 #e8ded2 / 次文字 #8a7d6d。

const ACCENT := Color("e8862e")
const TEXT_MAIN := Color("e8ded2")
const TEXT_DIM := Color("8a7d6d")
const BAR_W := 240.0
const RESOLUTIONS: Array = [[1280, 720], [1600, 900], [1920, 1080], [2560, 1440]]
## 触屏（导出到手机）才显示虚拟按键；桌面端把屏幕让给画面（笔记本自带触摸屏也按桌面处理）
var _touch_ui: bool = OS.has_feature("mobile")
## 手机上一次放大虚拟键：1600×900 逻辑画布压到 6.7 寸屏，64×44 的键只有 3mm 宽，拇指点不到
const TOUCH_SCALE := 1.35
## 安全区缩进（逻辑画布坐标）：挖孔、曲面边缘、底部手势条
var _safe_ins := Vector4.ZERO
## 设置面板可重绑定键位（action, 显示名）
const KEY_BINDINGS: Array = [
	["forward", "前进"], ["back", "后退"], ["left", "左转"], ["right", "右转"],
	["park", "驻车/出发"], ["combat", "上下车"], ["roof", "天窗/车顶"], ["interact", "互动/设施"],
	["crouch", "视角/下蹲"], ["rvwalk", "车内起身"], ["reload", "换弹"], ["jump", "跳跃"],
	["sprint", "冲刺"], ["grenade", "手雷"], ["first_person", "第一人称"],
]

## 车内管理页左侧竖排圆钮的图形（纯 _draw 画锤子/箭头/箱子/清单，不赌字体符号）
class FacGlyph:
	extends Control
	var kind := 0
	const GOLD := Color(0.94, 0.75, 0.28, 0.95)

	func _draw() -> void:
		var c := size * 0.5
		var col := GOLD
		match kind:
			0:  # 建造：锤子
				draw_line(c + Vector2(-9, 10), c + Vector2(2, -1), col, 3.0)
				draw_rect(Rect2(c + Vector2(0, -11), Vector2(13, 8)), col)
			1:  # 升级：向上箭头
				draw_line(c + Vector2(0, 10), c + Vector2(0, -9), col, 3.0)
				draw_line(c + Vector2(0, -9), c + Vector2(-8, -1), col, 3.0)
				draw_line(c + Vector2(0, -9), c + Vector2(8, -1), col, 3.0)
			2:  # 仓库：箱子
				draw_rect(Rect2(c + Vector2(-10, -8), Vector2(20, 17)), col, false, 2.5)
				draw_line(c + Vector2(-10, -1), c + Vector2(10, -1), col, 2.0)
				draw_line(c + Vector2(0, -8), c + Vector2(0, 9), col, 2.0)
			3:  # 任务：清单
				draw_rect(Rect2(c + Vector2(-9, -10), Vector2(18, 20)), col, false, 2.5)
				draw_line(c + Vector2(-4, -4), c + Vector2(5, -4), col, 2.0)
				draw_line(c + Vector2(-4, 2), c + Vector2(5, 2), col, 2.0)
				draw_line(c + Vector2(-4, 8), c + Vector2(3, 8), col, 2.0)
			4:  # 车顶堡垒：机枪塔（转台 + 枪管 + 护盾）
				var k := minf(size.x, size.y)
				var u := k / 96.0
				draw_rect(Rect2(c + Vector2(-22, 18) * u, Vector2(44, 14) * u), col, false, 2.5 * u)
				draw_line(c + Vector2(0, 18) * u, c + Vector2(0, -6) * u, col, 3.0 * u)
				draw_rect(Rect2(c + Vector2(-14, -12) * u, Vector2(28, 22) * u), col, false, 2.5 * u)
				draw_line(c + Vector2(10, -8) * u, c + Vector2(38, -14) * u, col, 5.0 * u)
				draw_line(c + Vector2(38, -14) * u, c + Vector2(44, -14) * u, col, 3.0 * u)
			5:  # 派遣：背包 + 一串脚印（人出门了）
				var k := minf(size.x, size.y)
				var u := k / 96.0
				# 背包本体 + 顶盖 + 双侧带
				draw_rect(Rect2(c + Vector2(-19, -24) * u, Vector2(38, 34) * u), col, false, 3.0 * u)
				draw_line(c + Vector2(-19, -12) * u, c + Vector2(19, -12) * u, col, 2.5 * u)
				draw_line(c + Vector2(-8, -24) * u, c + Vector2(-8, -31) * u, col, 2.5 * u)
				draw_line(c + Vector2(8, -24) * u, c + Vector2(8, -31) * u, col, 2.5 * u)
				# 脚印：两个斜着踩出去的鞋印
				draw_circle(c + Vector2(-9, 19) * u, 4.5 * u, col)
				draw_circle(c + Vector2(7, 26) * u, 4.5 * u, col)

## 动态虚拟摇杆：手指在 touch_zone 内任意位置按下，底盘就在落点出现；多指按 index 区分
## 输出 -1..1 向量（推满自动奔跑由 player 判定）
class Joystick:
	extends Control
	const RADIUS := 62.0       # 底盘半径
	const DEAD := 38.0         # 归一化死区半径（手指移动距离）
	const KNOB_CLAMP := 46.0   # 摇杆头相对底盘最大偏移
	var touch_zone := Rect2()  # 可唤起摇杆的屏幕区域（本控件本地坐标）
	var knob := Vector2.ZERO
	var base := Vector2.ZERO
	var _active := false
	var _touch_idx := -1
	signal moved(v: Vector2)

	func _draw() -> void:
		if not _active:
			return
		draw_circle(base, RADIUS, Color(0, 0, 0, 0.28))
		draw_arc(base, RADIUS, 0.0, TAU, 48, Color(0.91, 0.53, 0.18, 0.85), 3.0)
		draw_circle(base + knob * KNOB_CLAMP, 26.0, Color(0.91, 0.53, 0.18, 0.75))

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventScreenTouch:
			if e.pressed and not _active and touch_zone.has_point(e.position):
				_active = true
				_touch_idx = e.index
				base = e.position
				_update(e.position)
			elif not e.pressed and e.index == _touch_idx:
				release()
		elif e is InputEventScreenDrag and e.index == _touch_idx:
			_update(e.position)

	func release() -> void:
		if not _active and knob == Vector2.ZERO:
			return
		_active = false
		_touch_idx = -1
		knob = Vector2.ZERO
		moved.emit(knob)
		queue_redraw()

	func _update(p: Vector2) -> void:
		var v := (p - base) / DEAD
		if v.length() > 1.0:
			v = v.normalized()
		knob = v
		moved.emit(knob)
		queue_redraw()

var rv: Node
var hud_root: Control   # 游戏内 HUD 根（剧情全屏对话时整体隐藏）
var speed_label: Label
var res_label: Label
var info_label: Label
var weather_label: Label
var journey_label: Label
var drive_hint: Label
var dur_fill: ColorRect
var fuel_fill: ColorRect
var battery_fill: ColorRect
var energy_label: Label
var toast_label: Label
var over_root: ColorRect
var over_stats: Label
var victory_root: ColorRect
var victory_stats: Label
var crew_panel: Panel
var crew_rows: VBoxContainer
var crew_visible := false
var facilities_root: Panel
var facilities_rows: VBoxContainer
var facilities_title: Label
var facility_dots_root: VBoxContainer   # 第 3 格：管理页左侧竖排四圆钮
var _facility_cards: Array = []         # 每张设施卡的 {node,id,lv,maxlv,cost}，圆钮跳转用
var _fac_scroll: ScrollContainer
var _storage_panel: Panel               # 仓库圆钮打开：物资明细（负重口径同 main.carry_weight）
var _storage_rows: VBoxContainer
var _roof_card: Panel                   # 第 5 格：车顶堡垒 Lv.N → Lv.N+1 升级大卡
var _roof_card_rows: VBoxContainer
var _roof_card_lv: Label
var _roof_card_icon: FacGlyph
var _roof_card_up: Button
var _roof_card_tip: Label
var _dispatch_panel: Panel              # 派遣圆钮打开：三条路 + 读条 + 产出预览
var _dispatch_rows: VBoxContainer
var _dispatch_head: Label
var _dispatch_bar: ProgressBar
var _dispatch_tip: Label
var tutorial_panel: PanelContainer   # 开局引导条（驾驶/驻车/搜刮/营地）
var tutorial_label: Label
var interact_label: Label            # 步行靠近搜刮点时的 E 提示
var loot_root: Panel                 # 搜刮面板
var loot_title: Label
var loot_rows: VBoxContainer
var _loot_head := ""
var credits_root: Panel
var credits_rows: VBoxContainer
var pause_root: ColorRect
var start_root: ColorRect
var _start_continue_btn: Button
var _start_new_btn: Button
var settings_root: ColorRect
var keys_root: ColorRect
var _keys_rows: VBoxContainer
var _key_buttons: Dictionary = {}             # action -> Button（显示当前键位）
var _rebind_action := ""
var _rebind_btn: Button
var _settings_origin_start := false           # 设置面板从开始菜单打开，返回时回开始菜单
var confirm_root: ColorRect
var _confirm_label: Label
var _confirm_cb: Callable
var _pause_save_btn: Button
var _setting_sliders: Dictionary = {}         # key -> HSlider
var _setting_value_labels: Dictionary = {}   # key -> 百分比 Label
var _fullscreen_btn: Button
var _res_opt: OptionButton
var drive_joystick: Control
var drive_view_btn: Button
var rvwalk_btn: Button
var crew_drive_btn: Button
var combat_exit_btn: Button
var drive_misc_buttons: Array[Button] = []   # 视角/驻车/天窗/下车/车内（战斗时连同驾驶摇杆一起收起）
var combat_fire_buttons: Array[Button] = []   # 车内行走时要藏起来的开火类按钮
var menu_buttons: Array[Button] = []          # 手机顶部菜单行（任务/署名/队伍/设施/菜单），战斗时收起避免压战斗键
var rvwalk_fire_buttons: Array[Button] = []   # 车内射击点附近开放的开火/换弹
var combat_stance_buttons: Array[Button] = [] # 跳跃/下蹲：车顶卧姿时隐藏
var combat_joystick: Control
var rvwalk_roof_btn: Button   # 车内行走时专用：爬上车顶守卫（队友继续代驾）
var _tab_down := false
var _toast_tween: Tween

# 下车/天窗战斗层
var combat_root: Control
var crosshair: Label
var combat_hint: Label
var ammo_label: Label
var gun_label: Label
var _cur_gun_name := ""
var _grenade_count := 0
var _cur_mag: int = 12
var combat_hp_fill: ColorRect
var combat_hp_label: Label
var _hit_tween: Tween
var _cross_spread := 1.0     # 准星扩散倍率（移动/连发放大，ADS 收拢）
var _combat_hp := 100.0
var _dmg_flash := 0.0        # 受击红晕强度，逐帧衰减
var _dmg_overlay: ColorRect
var _dmg_tick: ColorRect     # 指向攻击来源的红色短条

# 电台剧情对话框
var story_node: Node
var story_root: Panel
var story_pic: TextureRect          # 左半屏全身立绘
var story_divider: ColorRect        # 立绘/对话分隔线
var story_right: Control            # 右半屏对话区（无立绘时铺满）
var story_speaker: Label
var story_km: Label
var story_text: Label
var story_options_scroll: ScrollContainer
var story_options: VBoxContainer
var story_event_id := ""
var _story_has_pic := false
var _full_text := ""
var _shown := 0
var _type_t := 0.0
var _skip_down := false
var morale_fill: ColorRect

# 任务追踪 + 日志面板
var quest_node: Node
var quest_track: PanelContainer
var quest_track_rows: VBoxContainer
var quest_log: ColorRect
var quest_log_rows: VBoxContainer
var quest_log_visible := false
var _quest_key_down := false

# ---------- 参考图风格 HUD 字段（小地图/目标卡/资源条/表盘） ----------
var _mini                       # Minimap（自定义绘制）
var _speedo                     # Speedo（自定义绘制）
var _fuel_pan: Control
var info_line: Label
var obj_name: Label
var obj_dist: Label
var spd_num: Label
var spd_unit: Label
var _chip_labels: Array = []
var _fuel_bar: ColorRect
var _batt_bar: ColorRect
var _fuel_txt: Label
var _batt_txt: Label
var crew_chip: Panel
var _crew_txt: Label
var _crew_sub: Label
var horde_label: Label
var _horde_tween: Tween
var _horde_panel: Panel
var _horde_icon: Control
var _ammo_disc: Control
# 招募卡（参考图第 4 格）
var recruit_open := false
var _recruit_dim: ColorRect
var _recruit_card: Panel
var _recruit_pic: TextureRect
var _recruit_name: Label
var _recruit_bond: Label
var _recruit_skill: Label
var _recruit_passive: Label
var _recruit_quote: Label
var _recruit_cost: Label
var _recruit_ok: Button
var _recruit_accept_cb: Callable
var _recruit_decline_cb: Callable

func build(rv_node: Node) -> void:
	rv = rv_node
	# Esc 暂停菜单需要暂停期间仍能响应点击
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a == "--touchui":
			# --touchui：桌面上按手机版排布跑（触屏键 + 安全区），做 20:9 布局验收
			_touch_ui = true
	var th := Theme.new()
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Microsoft YaHei UI", "Microsoft YaHei", "SimHei", "sans-serif"])
	th.default_font = f
	th.default_font_size = 16

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = th
	add_child(root)
	hud_root = root

	# 左上生存卡：车况四栏 + 资源/里程/车速（紧凑，任务卡贴其下不重叠）
	var panel := _panel(Vector2(12, 12), Vector2(310, 178))
	root.add_child(panel)
	info_label = _label("里程 0.0 km · 第 1 天 09:00", 13, TEXT_DIM, Vector2(14, 8))
	info_label.size = Vector2(200, 20)
	panel.add_child(info_label)
	speed_label = _label("0 km/h", 26, TEXT_MAIN, Vector2(196, 2))
	speed_label.size = Vector2(100, 30)
	speed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	panel.add_child(speed_label)
	panel.add_child(_label("车况", 13, TEXT_DIM, Vector2(14, 32)))
	dur_fill = _add_bar(panel, Vector2(58, 32))
	panel.add_child(_label("燃料", 13, TEXT_DIM, Vector2(14, 56)))
	fuel_fill = _add_bar(panel, Vector2(58, 56))
	panel.add_child(_label("电量", 13, TEXT_DIM, Vector2(14, 80)))
	battery_fill = _add_bar(panel, Vector2(58, 80))
	panel.add_child(_label("士气", 13, TEXT_DIM, Vector2(14, 104)))
	morale_fill = _add_bar(panel, Vector2(58, 104))
	res_label = _label("食物 0 · 队伍 0 人", 13, TEXT_MAIN, Vector2(14, 128))
	panel.add_child(res_label)
	energy_label = _label("燃料 0/0 · 电量 0/0", 12, TEXT_DIM, Vector2(14, 148))
	panel.add_child(energy_label)
	# 旧生存卡降级为数据源：数值改由小地图/目标卡/资源条/表盘承载，避免左上堆两套信息
	panel.visible = false

	# ---------- 参考图 HUD：圆形小地图 + 目标卡 ----------
	_mini = Minimap.new()
	_mini.position = Vector2(16, 16)
	_mini.size = Vector2(132, 132)
	_mini.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_mini)

	var obj := _panel(Vector2(16, 156), Vector2(238, 58))
	root.add_child(obj)
	obj.add_child(_label("◆", 17, Color(1.0, 0.78, 0.2), Vector2(10, 6)))
	obj_name = _label("前往 未知", 15, TEXT_MAIN, Vector2(32, 6))
	obj_name.size = Vector2(196, 20)
	obj.add_child(obj_name)
	obj_dist = _label("距离 0 km", 13, TEXT_DIM, Vector2(32, 30))
	obj.add_child(obj_dist)
	info_line = _label("里程 0.0 km · 第 1 天 09:00", 13, TEXT_DIM, Vector2(18, 222))
	info_line.add_theme_constant_override("outline_size", 3)
	info_line.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.72))
	root.add_child(info_line)

	# ---------- 参考图 HUD：右上资源条（图标 + 数值） ----------
	var chips := HBoxContainer.new()
	chips.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	chips.offset_left = -448
	chips.offset_right = -14
	chips.offset_top = 12
	chips.offset_bottom = 46
	chips.add_theme_constant_override("separation", 8)
	chips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(chips)
	var chip_defs := [
		[Color(0.72, 0.56, 0.34), "食物"],
		[Color(0.35, 0.62, 0.86), "水"],
		[Color(0.62, 0.63, 0.58), "建材"],
		[Color(0.78, 0.66, 0.32), "零件"],
		[Color(0.85, 0.45, 0.28), "弹药"],
	]
	for cd in chip_defs:
		var pc := _panel(Vector2.ZERO, Vector2(84, 32))
		pc.custom_minimum_size = Vector2(84, 32)
		var ic := ColorRect.new()
		ic.color = cd[0]
		ic.position = Vector2(8, 10)
		ic.size = Vector2(12, 12)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pc.add_child(ic)
		var lb := _label("0", 14, TEXT_MAIN, Vector2(26, 5))
		lb.size = Vector2(54, 22)
		pc.add_child(lb)
		_chip_labels.append(lb)
		chips.add_child(pc)

	# 队伍卡：士气 + 车厢耐久（参考图右上 5/12、85%、92% 三组读数）
	crew_chip = _panel(Vector2.ZERO, Vector2(228, 46))
	crew_chip.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	crew_chip.offset_left = -242
	crew_chip.offset_right = -14
	crew_chip.offset_top = 54
	crew_chip.offset_bottom = 100
	root.add_child(crew_chip)
	_crew_txt = _label("队伍 0/12", 14, TEXT_MAIN, Vector2(12, 4))
	crew_chip.add_child(_crew_txt)
	_crew_sub = _label("士气 0% · 车厢 0%", 12, TEXT_DIM, Vector2(12, 24))
	crew_chip.add_child(_crew_sub)

	# ---------- 参考图 HUD：左下速度表盘 + 燃料/电量细条 ----------
	_speedo = Speedo.new()
	_speedo.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_speedo.offset_left = 14
	_speedo.offset_right = 214
	_speedo.offset_top = -214
	_speedo.offset_bottom = -14
	_speedo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_speedo)
	spd_num = _label("0", 34, TEXT_MAIN)
	spd_num.set_anchors_preset(Control.PRESET_CENTER)
	spd_num.offset_left = -46
	spd_num.offset_right = 46
	spd_num.offset_top = -30
	spd_num.offset_bottom = 14
	spd_num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	spd_num.add_theme_constant_override("outline_size", 6)
	spd_num.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_speedo.add_child(spd_num)
	spd_unit = _label("km/h", 12, TEXT_DIM)
	spd_unit.set_anchors_preset(Control.PRESET_CENTER)
	spd_unit.offset_left = -30
	spd_unit.offset_right = 30
	spd_unit.offset_top = 14
	spd_unit.offset_bottom = 30
	spd_unit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_speedo.add_child(spd_unit)

	var fpan := _panel(Vector2.ZERO, Vector2(214, 76))
	fpan.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	fpan.offset_left = 222
	fpan.offset_right = 436
	fpan.offset_top = -94
	fpan.offset_bottom = -18
	root.add_child(fpan)
	_fuel_pan = fpan
	fpan.add_child(_label("燃料", 12, TEXT_DIM, Vector2(10, 4)))
	_fuel_txt = _label("0/0", 12, TEXT_MAIN, Vector2(140, 4))
	_fuel_txt.size = Vector2(64, 18)
	fpan.add_child(_fuel_txt)
	_fuel_bar = _bar_pair(fpan, Vector2(10, 22), 194, Color(0.92, 0.66, 0.28))
	fpan.add_child(_label("电量", 12, TEXT_DIM, Vector2(10, 38)))
	_batt_txt = _label("0/0", 12, TEXT_MAIN, Vector2(140, 38))
	_batt_txt.size = Vector2(64, 18)
	fpan.add_child(_batt_txt)
	_batt_bar = _bar_pair(fpan, Vector2(10, 56), 194, Color(0.32, 0.74, 0.86))

	# 尸潮横幅：参考图顶栏那根暗红条 + 金色描边 + 骷髅图标（宽度随文案自适应）
	_horde_panel = Panel.new()
	_horde_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_horde_panel.offset_left = -150
	_horde_panel.offset_right = 150
	_horde_panel.offset_top = 112
	_horde_panel.offset_bottom = 158
	_horde_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_horde_panel.modulate.a = 0.0
	var hsb := StyleBoxFlat.new()
	hsb.bg_color = Color(0.52, 0.055, 0.045, 0.90)
	hsb.set_border_width_all(2)
	hsb.border_color = Color(1.0, 0.71, 0.28, 0.82)
	hsb.corner_radius_top_left = 5
	hsb.corner_radius_top_right = 5
	hsb.corner_radius_bottom_left = 5
	hsb.corner_radius_bottom_right = 5
	hsb.shadow_color = Color(0.50, 0.04, 0.03, 0.40)
	hsb.shadow_size = 9
	_horde_panel.add_theme_stylebox_override("panel", hsb)
	root.add_child(_horde_panel)
	_horde_icon = SkullIcon.new()
	_horde_icon.position = Vector2(12, 9)
	_horde_icon.size = Vector2(28, 28)
	_horde_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_horde_panel.add_child(_horde_icon)
	horde_label = _label("尸潮来袭！", 22, Color(1.0, 0.96, 0.92), Vector2(48, 6))
	horde_label.size = Vector2(240, 30)
	horde_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	horde_label.add_theme_constant_override("outline_size", 4)
	horde_label.add_theme_color_override("font_outline_color", Color(0.26, 0.015, 0.015, 0.92))
	_horde_panel.add_child(horde_label)

	# 底部单行操作提示（不再与右上按钮抢顶栏）；手机上换成触屏提示
	drive_hint = _label("左手摇杆 驾驶 · 右下 驻车/天窗/下车 · 右边缘 任务/队伍/设施/菜单", 13, TEXT_DIM) if _touch_ui else _label("WASD 驾驶 · F 驻车 · G 战斗 · T 天窗 · Q 起身 · E 设施 · V 视角 · J 任务 · Tab 队伍 · Esc 菜单", 13, TEXT_DIM)
	drive_hint.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	drive_hint.offset_left = 448
	drive_hint.offset_right = -16
	drive_hint.offset_top = -26
	drive_hint.offset_bottom = -6
	# 明亮路面/白车道线上也要能读：加暗描边而不是压暗整条底栏
	drive_hint.add_theme_constant_override("outline_size", 3)
	drive_hint.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.72))
	root.add_child(drive_hint)

	# 开局引导条：左下角常驻，随流程推进替换文案
	tutorial_panel = PanelContainer.new()
	tutorial_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	tutorial_panel.offset_left = 16
	tutorial_panel.offset_right = 616
	tutorial_panel.offset_top = -132
	tutorial_panel.offset_bottom = -44
	tutorial_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tsb := StyleBoxFlat.new()
	tsb.bg_color = Color(0.105, 0.085, 0.07, 0.9)
	tsb.set_border_width_all(1)
	tsb.border_color = Color(0.91, 0.53, 0.18, 0.55)
	tsb.set_corner_radius_all(8)
	tsb.content_margin_left = 14
	tsb.content_margin_right = 14
	tsb.content_margin_top = 8
	tsb.content_margin_bottom = 8
	tutorial_panel.add_theme_stylebox_override("panel", tsb)
	tutorial_panel.visible = false
	tutorial_label = _label("", 16, TEXT_MAIN)
	tutorial_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tutorial_panel.add_child(tutorial_label)
	root.add_child(tutorial_panel)

	# 天气
	weather_label = _label("天气 晴", 13, TEXT_DIM)
	weather_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	weather_label.offset_left = -220
	weather_label.offset_right = -14
	weather_label.offset_top = 106
	weather_label.offset_bottom = 126
	weather_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	weather_label.add_theme_constant_override("outline_size", 3)
	weather_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.72))
	root.add_child(weather_label)

	# 顶部旅程条：前方地点 + 距离（单行细条，右侧留给按钮）
	journey_label = _label("", 14, TEXT_DIM)
	journey_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	journey_label.offset_left = -215
	journey_label.offset_right = 215
	journey_label.offset_top = 14
	journey_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	journey_label.add_theme_constant_override("outline_size", 3)
	journey_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.72))
	root.add_child(journey_label)

	# toast 提示
	toast_label = _label("", 20, ACCENT)
	toast_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toast_label.offset_left = -320
	toast_label.offset_right = 320
	toast_label.offset_top = 92
	toast_label.offset_bottom = 128
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.modulate.a = 0.0
	root.add_child(toast_label)

	# 左侧驾驶摇杆（动态）：左半屏任意位置按下即出现，前推前进，后拉先刹停再倒车，左右转向
	# 矩形只覆盖左半屏：全屏 PASS 会截断右半屏下层按钮的触摸（PASS 不穿透兄弟节点）
	drive_joystick = Joystick.new()
	drive_joystick.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	drive_joystick.anchor_right = 0.5
	drive_joystick.anchor_top = 0.42
	drive_joystick.mouse_filter = Control.MOUSE_FILTER_PASS
	root.add_child(drive_joystick)
	drive_joystick.touch_zone = Rect2(0.0, 0.0, drive_joystick.size.x, drive_joystick.size.y)
	drive_joystick.resized.connect(func() -> void:
		drive_joystick.touch_zone = Rect2(0.0, 0.0, drive_joystick.size.x, drive_joystick.size.y))
	drive_joystick.moved.connect(func(v: Vector2) -> void:
		rv.touch_throttle = -v.y
		rv.touch_steer = -v.x)
	drive_view_btn = _touch_button(root, "视角", Control.PRESET_BOTTOM_RIGHT, Rect2(-148, -116, 64, 44), "view", 15)
	drive_misc_buttons.append(drive_view_btn)
	drive_misc_buttons.append(_touch_button(root, "驻车", Control.PRESET_BOTTOM_RIGHT, Rect2(-76, -116, 64, 44), "park", 15))
	drive_misc_buttons.append(_touch_button(root, "天窗", Control.PRESET_BOTTOM_RIGHT, Rect2(-148, -66, 64, 44), "sunroof", 15))
	drive_misc_buttons.append(_touch_button(root, "下车", Control.PRESET_BOTTOM_RIGHT, Rect2(-76, -66, 64, 44), "exitveh", 15))
	rvwalk_btn = _touch_button(root, "起身", Control.PRESET_BOTTOM_RIGHT, Rect2(-148, -166, 64, 44), "rvwalk", 15)
	drive_misc_buttons.append(rvwalk_btn)
	crew_drive_btn = _touch_button(root, "队友开", Control.PRESET_BOTTOM_RIGHT, Rect2(-76, -166, 64, 44), "crewdrive", 15)
	drive_misc_buttons.append(crew_drive_btn)
	# 右上：任务 / 署名 / 队伍 / 设施 / 菜单（手游触屏替代 J/Tab/E/Esc 快捷键）
	# 手机竖排在右边缘空档(y 140..452)：上面是资源条+队伍卡+天气，下面是驾驶键与弹药盘，中间这一段是干净的
	var mb_a := _touch_button(root, "任务", Control.PRESET_TOP_RIGHT, Rect2(-108, 140, 92, 56), "quest", 18, true)
	var mb_b := _touch_button(root, "队伍", Control.PRESET_TOP_RIGHT, Rect2(-108, 204, 92, 56), "crew", 18, true)
	var mb_c := _touch_button(root, "设施", Control.PRESET_TOP_RIGHT, Rect2(-108, 268, 92, 56), "fac", 18, true)
	var mb_d := _touch_button(root, "署名", Control.PRESET_TOP_RIGHT, Rect2(-108, 332, 92, 56), "credits", 18, true)
	var mb_e := _touch_button(root, "菜单", Control.PRESET_TOP_RIGHT, Rect2(-108, 396, 92, 56), "menu", 18, true)
	menu_buttons.append(mb_a)
	menu_buttons.append(mb_b)
	menu_buttons.append(mb_c)
	menu_buttons.append(mb_d)
	menu_buttons.append(mb_e)

	# 队伍面板（Tab 开关）
	crew_panel = _panel(Vector2.ZERO, Vector2.ZERO)
	crew_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	crew_panel.offset_left = -342
	crew_panel.offset_top = 78
	crew_panel.offset_right = -14
	crew_panel.offset_bottom = 470
	crew_panel.visible = false
	root.add_child(crew_panel)
	# 成员多时滚动：面板高度封顶，列表包 ScrollContainer
	var crew_scroll := ScrollContainer.new()
	crew_scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	crew_scroll.offset_left = 12
	crew_scroll.offset_top = 12
	crew_scroll.offset_right = -12
	crew_scroll.offset_bottom = -12
	crew_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	crew_panel.add_child(crew_scroll)
	crew_rows = VBoxContainer.new()
	crew_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	crew_rows.add_theme_constant_override("separation", 10)
	crew_scroll.add_child(crew_rows)

	# 房车设施面板（驻车时 E 开关，底部居中）
	facilities_root = Panel.new()
	facilities_root.anchor_left = 0.5
	facilities_root.anchor_right = 0.5
	facilities_root.anchor_top = 1.0
	facilities_root.anchor_bottom = 1.0
	facilities_root.offset_left = -306
	facilities_root.offset_right = 306
	facilities_root.offset_top = -512
	facilities_root.offset_bottom = -28
	facilities_root.mouse_filter = Control.MOUSE_FILTER_STOP
	var fsb := StyleBoxFlat.new()
	fsb.bg_color = Color(0.105, 0.085, 0.07, 0.96)
	fsb.set_border_width_all(2)
	fsb.border_color = Color(0.91, 0.53, 0.18, 0.75)
	fsb.set_corner_radius_all(12)
	fsb.content_margin_left = 16
	fsb.content_margin_right = 16
	fsb.content_margin_top = 12
	fsb.content_margin_bottom = 12
	facilities_root.add_theme_stylebox_override("panel", fsb)
	facilities_root.visible = false
	root.add_child(facilities_root)
	var fac_margin := MarginContainer.new()
	fac_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	fac_margin.add_theme_constant_override("margin_left", 16)
	fac_margin.add_theme_constant_override("margin_right", 16)
	fac_margin.add_theme_constant_override("margin_top", 12)
	fac_margin.add_theme_constant_override("margin_bottom", 12)
	fac_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	facilities_root.add_child(fac_margin)
	var fac_vbox := VBoxContainer.new()
	fac_vbox.add_theme_constant_override("separation", 8)
	fac_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fac_margin.add_child(fac_vbox)
	# 标题行：标题 + 显式收起按钮（手机端无 E 键，必须有点击入口）
	var fac_title_row := HBoxContainer.new()
	fac_title_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fac_vbox.add_child(fac_title_row)
	facilities_title = _label("", 18, ACCENT, Vector2.ZERO)
	facilities_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	facilities_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	fac_title_row.add_child(facilities_title)
	var fac_close := _facility_button("收起", true)
	fac_close.pressed.connect(func() -> void: rv.main_node.set_facilities_ui(false))
	fac_title_row.add_child(fac_close)
	# 设施条目已到 7 项，面板改成可滚动，避免新条目掉到屏幕外
	var fac_scroll := ScrollContainer.new()
	fac_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fac_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	fac_vbox.add_child(fac_scroll)
	facilities_rows = VBoxContainer.new()
	facilities_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	facilities_rows.add_theme_constant_override("separation", 6)
	facilities_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fac_scroll.add_child(facilities_rows)
	_fac_scroll = fac_scroll

	# 参考图第 3 格：管理页左侧竖排四圆钮（派遣 / 升级 / 仓库 / 任务）
	facility_dots_root = VBoxContainer.new()
	facility_dots_root.anchor_left = 0.5
	facility_dots_root.anchor_right = 0.5
	facility_dots_root.anchor_top = 1.0
	facility_dots_root.anchor_bottom = 1.0
	facility_dots_root.offset_left = -398.0
	facility_dots_root.offset_right = -306.0
	facility_dots_root.offset_top = -512.0
	facility_dots_root.offset_bottom = -28.0
	facility_dots_root.alignment = BoxContainer.ALIGNMENT_CENTER
	facility_dots_root.add_theme_constant_override("separation", 12)
	facility_dots_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	facility_dots_root.visible = false
	root.add_child(facility_dots_root)
	for d in [["派遣", 5], ["升级", 1], ["仓库", 2], ["任务", 3]]:
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", 3)
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(72, 72)
		btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var dsb := StyleBoxFlat.new()
		dsb.bg_color = Color(0.11, 0.095, 0.08, 0.94)
		dsb.set_border_width_all(2)
		dsb.border_color = Color(0.94, 0.75, 0.28, 0.60)
		dsb.set_corner_radius_all(36)
		dsb.shadow_color = Color(0, 0, 0, 0.35)
		dsb.shadow_size = 6
		btn.add_theme_stylebox_override("normal", dsb)
		var dsb_h := dsb.duplicate() as StyleBoxFlat
		dsb_h.bg_color = Color(0.18, 0.15, 0.12, 0.96)
		dsb_h.border_color = Color(0.94, 0.75, 0.28, 0.95)
		btn.add_theme_stylebox_override("hover", dsb_h)
		btn.add_theme_stylebox_override("pressed", dsb_h)
		btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		cell.add_child(btn)
		var g := FacGlyph.new()
		g.kind = int(d[1])
		g.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(g)
		g.set_anchors_preset(Control.PRESET_FULL_RECT)
		btn.pressed.connect(_on_facility_dot.bind(int(d[1])))
		var lab := _label(String(d[0]), 13, TEXT_DIM)
		lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(lab)
		facility_dots_root.add_child(cell)

	# 仓库圆钮打开的物资明细（右侧一列，与设施面板同高）
	_storage_panel = Panel.new()
	_storage_panel.anchor_left = 0.5
	_storage_panel.anchor_right = 0.5
	_storage_panel.anchor_top = 1.0
	_storage_panel.anchor_bottom = 1.0
	_storage_panel.offset_left = 306.0
	_storage_panel.offset_right = 606.0
	_storage_panel.offset_top = -512.0
	_storage_panel.offset_bottom = -28.0
	var ssb := StyleBoxFlat.new()
	ssb.bg_color = Color(0.105, 0.085, 0.07, 0.96)
	ssb.set_border_width_all(2)
	ssb.border_color = Color(0.91, 0.53, 0.18, 0.75)
	ssb.set_corner_radius_all(12)
	_storage_panel.add_theme_stylebox_override("panel", ssb)
	_storage_panel.visible = false
	root.add_child(_storage_panel)
	var st_margin := MarginContainer.new()
	st_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	st_margin.add_theme_constant_override("margin_left", 16)
	st_margin.add_theme_constant_override("margin_right", 16)
	st_margin.add_theme_constant_override("margin_top", 12)
	st_margin.add_theme_constant_override("margin_bottom", 12)
	_storage_panel.add_child(st_margin)
	_storage_rows = VBoxContainer.new()
	_storage_rows.add_theme_constant_override("separation", 8)
	st_margin.add_child(_storage_rows)

	# 参考图第 3 格的「派遣」：右侧一列，和物资明细同一个位置（互斥，开一个关另一个）
	_dispatch_panel = Panel.new()
	_dispatch_panel.anchor_left = 0.5
	_dispatch_panel.anchor_right = 0.5
	_dispatch_panel.anchor_top = 1.0
	_dispatch_panel.anchor_bottom = 1.0
	_dispatch_panel.offset_left = 306.0
	_dispatch_panel.offset_right = 606.0
	_dispatch_panel.offset_top = -512.0
	_dispatch_panel.offset_bottom = -28.0
	var dsb := StyleBoxFlat.new()
	dsb.bg_color = Color(0.105, 0.085, 0.07, 0.96)
	dsb.set_border_width_all(2)
	dsb.border_color = Color(0.91, 0.53, 0.18, 0.75)
	dsb.set_corner_radius_all(12)
	_dispatch_panel.add_theme_stylebox_override("panel", dsb)
	_dispatch_panel.visible = false
	_dispatch_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(_dispatch_panel)
	var dp_margin := MarginContainer.new()
	dp_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	dp_margin.add_theme_constant_override("margin_left", 16)
	dp_margin.add_theme_constant_override("margin_right", 16)
	dp_margin.add_theme_constant_override("margin_top", 12)
	dp_margin.add_theme_constant_override("margin_bottom", 12)
	_dispatch_panel.add_child(dp_margin)
	var dp_vbox := VBoxContainer.new()
	dp_vbox.add_theme_constant_override("separation", 6)
	dp_margin.add_child(dp_vbox)
	_dispatch_head = _label("派遣", 18, ACCENT)
	dp_vbox.add_child(_dispatch_head)
	_dispatch_tip = _label("", 13, TEXT_DIM)
	_dispatch_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dp_vbox.add_child(_dispatch_tip)
	_dispatch_bar = ProgressBar.new()
	_dispatch_bar.custom_minimum_size = Vector2(0, 10)
	_dispatch_bar.show_percentage = false
	var pbg := StyleBoxFlat.new()
	pbg.bg_color = Color(0.18, 0.14, 0.11, 0.95)
	pbg.set_corner_radius_all(5)
	_dispatch_bar.add_theme_stylebox_override("background", pbg)
	var pfg := StyleBoxFlat.new()
	pfg.bg_color = ACCENT
	pfg.set_corner_radius_all(5)
	_dispatch_bar.add_theme_stylebox_override("fill", pfg)
	_dispatch_bar.visible = false
	dp_vbox.add_child(_dispatch_bar)
	var dp_scroll := ScrollContainer.new()
	dp_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dp_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dp_vbox.add_child(dp_scroll)
	_dispatch_rows = VBoxContainer.new()
	_dispatch_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dispatch_rows.add_theme_constant_override("separation", 8)
	dp_scroll.add_child(_dispatch_rows)

	# 参考图第 5 格：车顶堡垒升级大卡（右下角弹出，Lv.N → Lv.N+1 + 三行数值 + 升级钮）
	_roof_card = Panel.new()
	_roof_card.anchor_left = 1.0
	_roof_card.anchor_right = 1.0
	_roof_card.anchor_top = 1.0
	_roof_card.anchor_bottom = 1.0
	_roof_card.offset_left = -486.0
	_roof_card.offset_right = -26.0
	_roof_card.offset_top = -534.0
	_roof_card.offset_bottom = -40.0
	var rsb := StyleBoxFlat.new()
	rsb.bg_color = Color(0.10, 0.085, 0.07, 0.97)
	rsb.set_border_width_all(2)
	rsb.border_color = Color(0.91, 0.53, 0.18, 0.8)
	rsb.set_corner_radius_all(12)
	rsb.shadow_color = Color(0, 0, 0, 0.45)
	rsb.shadow_size = 10
	_roof_card.add_theme_stylebox_override("panel", rsb)
	_roof_card.visible = false
	_roof_card.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(_roof_card)
	var rc_margin := MarginContainer.new()
	rc_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	rc_margin.add_theme_constant_override("margin_left", 18)
	rc_margin.add_theme_constant_override("margin_right", 18)
	rc_margin.add_theme_constant_override("margin_top", 14)
	rc_margin.add_theme_constant_override("margin_bottom", 14)
	_roof_card.add_child(rc_margin)
	_roof_card_rows = VBoxContainer.new()
	_roof_card_rows.add_theme_constant_override("separation", 10)
	rc_margin.add_child(_roof_card_rows)

	# 交互提示：步行靠近搜刮点时出现（不挡底部操作条）
	interact_label = _label("", 18, ACCENT)
	interact_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	interact_label.offset_left = -260
	interact_label.offset_right = 260
	interact_label.offset_top = -96
	interact_label.offset_bottom = -66
	interact_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	interact_label.visible = false
	root.add_child(interact_label)

	# 搜刮面板：世界不暂停（丧尸仍会靠近），点选拿取或全部拿取
	loot_root = Panel.new()
	loot_root.set_anchors_preset(Control.PRESET_CENTER)
	loot_root.offset_left = -270
	loot_root.offset_top = -190
	loot_root.offset_right = 270
	loot_root.offset_bottom = 190
	loot_root.mouse_filter = Control.MOUSE_FILTER_STOP
	var lsb := StyleBoxFlat.new()
	lsb.bg_color = Color(0.105, 0.085, 0.07, 0.97)
	lsb.set_border_width_all(2)
	lsb.border_color = Color(0.91, 0.53, 0.18, 0.75)
	lsb.set_corner_radius_all(12)
	loot_root.add_theme_stylebox_override("panel", lsb)
	loot_root.visible = false
	root.add_child(loot_root)
	var lm := MarginContainer.new()
	lm.set_anchors_preset(Control.PRESET_FULL_RECT)
	lm.add_theme_constant_override("margin_left", 18)
	lm.add_theme_constant_override("margin_right", 18)
	lm.add_theme_constant_override("margin_top", 14)
	lm.add_theme_constant_override("margin_bottom", 14)
	loot_root.add_child(lm)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 10)
	lm.add_child(lv)
	loot_title = _label("", 19, ACCENT)
	lv.add_child(loot_title)
	var lscroll := ScrollContainer.new()
	lscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lv.add_child(lscroll)
	loot_rows = VBoxContainer.new()
	loot_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	loot_rows.add_theme_constant_override("separation", 6)
	lscroll.add_child(loot_rows)
	var lbtns := HBoxContainer.new()
	lbtns.add_theme_constant_override("separation", 10)
	lv.add_child(lbtns)
	var lall := _facility_button("全部拿取", true)
	lall.pressed.connect(func() -> void: rv.main_node.take_loot_all())
	lbtns.add_child(lall)
	var lclose := _facility_button("离开", true)
	lclose.pressed.connect(func() -> void: rv.main_node.close_loot())
	lbtns.add_child(lclose)

	# 素材署名面板（居中，右上「署名」按钮开关）
	credits_root = Panel.new()
	credits_root.set_anchors_preset(Control.PRESET_CENTER)
	credits_root.offset_left = -320
	credits_root.offset_top = -290
	credits_root.offset_right = 320
	credits_root.offset_bottom = 290
	credits_root.mouse_filter = Control.MOUSE_FILTER_STOP
	var crsb := StyleBoxFlat.new()
	crsb.bg_color = Color(0.105, 0.085, 0.07, 0.97)
	crsb.set_border_width_all(2)
	crsb.border_color = Color(0.91, 0.53, 0.18, 0.75)
	crsb.set_corner_radius_all(12)
	credits_root.add_theme_stylebox_override("panel", crsb)
	credits_root.visible = false
	root.add_child(credits_root)
	var cr_margin := MarginContainer.new()
	cr_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	cr_margin.add_theme_constant_override("margin_left", 20)
	cr_margin.add_theme_constant_override("margin_right", 20)
	cr_margin.add_theme_constant_override("margin_top", 14)
	cr_margin.add_theme_constant_override("margin_bottom", 14)
	credits_root.add_child(cr_margin)
	var cr_vbox := VBoxContainer.new()
	cr_vbox.add_theme_constant_override("separation", 8)
	cr_margin.add_child(cr_vbox)
	var cr_title := _label("素材署名", 20, ACCENT, Vector2.ZERO)
	cr_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cr_vbox.add_child(cr_title)
	var cr_scroll := ScrollContainer.new()
	cr_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cr_vbox.add_child(cr_scroll)
	credits_rows = VBoxContainer.new()
	credits_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	credits_rows.add_theme_constant_override("separation", 5)
	cr_scroll.add_child(credits_rows)
	var cr_close := Button.new()
	cr_close.text = "关闭"
	cr_close.custom_minimum_size = Vector2(160, 44)
	cr_close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	cr_close.add_theme_font_size_override("font_size", 20)
	cr_close.pressed.connect(func() -> void: set_credits_visible(false))
	cr_vbox.add_child(cr_close)

	# 结算遮罩（隐藏）
	over_root = ColorRect.new()
	over_root.color = Color(0.05, 0.03, 0.02, 0.85)
	over_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	over_root.mouse_filter = Control.MOUSE_FILTER_STOP
	over_root.visible = false
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over_root.add_child(cc)
	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 14)
	cc.add_child(vb)
	var title := _label("车辆损毁", 46, ACCENT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)
	var sub := _label("尸群围攻下，房车抛锚了……", 20, TEXT_DIM)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(sub)
	over_stats = _label("", 22, TEXT_MAIN)
	over_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(over_stats)
	var retry := Button.new()
	retry.text = "重新出发"
	retry.custom_minimum_size = Vector2(260, 64)
	retry.add_theme_font_size_override("font_size", 26)
	retry.pressed.connect(func() -> void: get_tree().reload_current_scene())
	vb.add_child(retry)
	var over_new := Button.new()
	over_new.text = "从头开始"
	over_new.custom_minimum_size = Vector2(260, 48)
	over_new.add_theme_font_size_override("font_size", 20)
	over_new.pressed.connect(func() -> void: rv.main_node.new_game())
	vb.add_child(over_new)
	root.add_child(over_root)

	# 通关遮罩（隐藏）：暖金色调
	victory_root = ColorRect.new()
	victory_root.color = Color(0.08, 0.05, 0.01, 0.88)
	victory_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	victory_root.mouse_filter = Control.MOUSE_FILTER_STOP
	victory_root.visible = false
	var vcc := CenterContainer.new()
	vcc.set_anchors_preset(Control.PRESET_FULL_RECT)
	vcc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	victory_root.add_child(vcc)
	var vvb := VBoxContainer.new()
	vvb.alignment = BoxContainer.ALIGNMENT_CENTER
	vvb.add_theme_constant_override("separation", 14)
	vcc.add_child(vvb)
	var vtitle := _label("抵达方舟", 46, Color("f0c060"))
	vtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vvb.add_child(vtitle)
	var vsub := _label("钢制大门在身后合拢，680 公里的狂奔终于结束", 20, TEXT_DIM)
	vsub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vvb.add_child(vsub)
	victory_stats = _label("", 22, TEXT_MAIN)
	victory_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vvb.add_child(victory_stats)
	var vretry := Button.new()
	vretry.text = "再来一局"
	vretry.custom_minimum_size = Vector2(260, 64)
	vretry.add_theme_font_size_override("font_size", 26)
	vretry.pressed.connect(func() -> void: rv.main_node.new_game())
	vvb.add_child(vretry)
	root.add_child(victory_root)

	_build_start_menu()

	# 暂停菜单（Esc）：继续 / 保存进度 / 设置 / 退出 / 从头开始
	pause_root = ColorRect.new()
	pause_root.color = Color(0.05, 0.03, 0.02, 0.82)
	pause_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_root.mouse_filter = Control.MOUSE_FILTER_STOP
	pause_root.visible = false
	var pcc := CenterContainer.new()
	pcc.set_anchors_preset(Control.PRESET_FULL_RECT)
	pcc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pause_root.add_child(pcc)
	var pvb := VBoxContainer.new()
	pvb.alignment = BoxContainer.ALIGNMENT_CENTER
	pvb.add_theme_constant_override("separation", 14)
	pcc.add_child(pvb)
	var ptitle := _label("暂停", 46, ACCENT)
	ptitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pvb.add_child(ptitle)
	var presume := Button.new()
	presume.text = "继续游戏"
	presume.custom_minimum_size = Vector2(260, 60)
	presume.add_theme_font_size_override("font_size", 26)
	presume.pressed.connect(func() -> void: set_pause_visible(false))
	pvb.add_child(presume)
	var pset := Button.new()
	pset.text = "设置"
	pset.custom_minimum_size = Vector2(260, 48)
	pset.add_theme_font_size_override("font_size", 20)
	pset.pressed.connect(func() -> void:
		pause_root.visible = false
		_settings_origin_start = false
		set_settings_visible(true))
	pvb.add_child(pset)
	_pause_save_btn = Button.new()
	_pause_save_btn.text = "保存进度"
	_pause_save_btn.custom_minimum_size = Vector2(260, 48)
	_pause_save_btn.add_theme_font_size_override("font_size", 20)
	_pause_save_btn.pressed.connect(func() -> void:
		rv.main_node.save_game()
		_pause_save_btn.text = "进度已保存")
	pvb.add_child(_pause_save_btn)
	var pquit := Button.new()
	pquit.text = "退出游戏"
	pquit.custom_minimum_size = Vector2(260, 48)
	pquit.add_theme_font_size_override("font_size", 20)
	pquit.pressed.connect(func() -> void:
		show_confirm("退出游戏？当前进度会自动保存。", func() -> void:
			rv.main_node.save_game()
			get_tree().quit()))
	pvb.add_child(pquit)
	var pnew := Button.new()
	pnew.text = "从头开始"
	pnew.custom_minimum_size = Vector2(260, 48)
	pnew.add_theme_font_size_override("font_size", 20)
	pnew.pressed.connect(func() -> void:
		show_confirm("放弃当前进度，重新开始旅程？", func() -> void: rv.main_node.new_game()))
	pvb.add_child(pnew)
	root.add_child(pause_root)

	# 设置面板（暂停菜单 → 设置）：三档音量 + 显示模式 + 分辨率
	settings_root = ColorRect.new()
	settings_root.color = Color(0.05, 0.03, 0.02, 0.9)
	settings_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	settings_root.mouse_filter = Control.MOUSE_FILTER_STOP
	settings_root.visible = false
	var stcc := CenterContainer.new()
	stcc.set_anchors_preset(Control.PRESET_FULL_RECT)
	stcc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	settings_root.add_child(stcc)
	var sp := Panel.new()
	sp.custom_minimum_size = Vector2(600, 470)
	var spsb := StyleBoxFlat.new()
	spsb.bg_color = Color(0.105, 0.085, 0.07, 0.97)
	spsb.set_border_width_all(2)
	spsb.border_color = Color(0.91, 0.53, 0.18, 0.75)
	spsb.set_corner_radius_all(12)
	sp.add_theme_stylebox_override("panel", spsb)
	stcc.add_child(sp)
	var sm := MarginContainer.new()
	sm.set_anchors_preset(Control.PRESET_FULL_RECT)
	sm.add_theme_constant_override("margin_left", 32)
	sm.add_theme_constant_override("margin_right", 32)
	sm.add_theme_constant_override("margin_top", 20)
	sm.add_theme_constant_override("margin_bottom", 20)
	sp.add_child(sm)
	var svb := VBoxContainer.new()
	svb.add_theme_constant_override("separation", 16)
	sm.add_child(svb)
	var stitle := _label("设置", 34, ACCENT)
	stitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	svb.add_child(stitle)
	_add_setting_slider(svb, "master", "总音量")
	_add_setting_slider(svb, "music", "音乐")
	_add_setting_slider(svb, "sfx", "音效")
	var drow := HBoxContainer.new()
	drow.add_theme_constant_override("separation", 12)
	svb.add_child(drow)
	var dl := _label("显示", 19, TEXT_MAIN, Vector2.ZERO)
	dl.custom_minimum_size.x = 96
	dl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	drow.add_child(dl)
	_fullscreen_btn = Button.new()
	_fullscreen_btn.custom_minimum_size = Vector2(200, 42)
	_fullscreen_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fullscreen_btn.add_theme_font_size_override("font_size", 19)
	_fullscreen_btn.pressed.connect(_on_fullscreen_toggle)
	drow.add_child(_fullscreen_btn)
	var rrow := HBoxContainer.new()
	rrow.add_theme_constant_override("separation", 12)
	svb.add_child(rrow)
	var rl := _label("分辨率", 19, TEXT_MAIN, Vector2.ZERO)
	rl.custom_minimum_size.x = 96
	rl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rrow.add_child(rl)
	_res_opt = OptionButton.new()
	_res_opt.custom_minimum_size = Vector2(200, 42)
	_res_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_res_opt.add_theme_font_size_override("font_size", 18)
	for r in RESOLUTIONS:
		_res_opt.add_item("%d × %d" % [r[0], r[1]])
	_res_opt.item_selected.connect(_on_res_selected)
	rrow.add_child(_res_opt)
	var skeys := Button.new()
	skeys.text = "按键设置"
	skeys.custom_minimum_size = Vector2(200, 44)
	skeys.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	skeys.add_theme_font_size_override("font_size", 19)
	skeys.pressed.connect(func() -> void:
		settings_root.visible = false
		set_keys_visible(true))
	svb.add_child(skeys)
	var sback := Button.new()
	sback.text = "返回"
	sback.custom_minimum_size = Vector2(200, 48)
	sback.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	sback.add_theme_font_size_override("font_size", 20)
	sback.pressed.connect(func() -> void: set_settings_visible(false))
	svb.add_child(sback)
	root.add_child(settings_root)
	_build_keys_panel()
	_build_confirm()

	_build_combat(root)
	_build_story(root)
	_build_quests(root)
	_build_recruit_card(root)
	_apply_safe_area()
	get_viewport().size_changed.connect(_apply_safe_area)

## ---------- 手机安全区 ----------
## 真实安全区：DisplayServer 给的屏幕像素矩形，按"画布像素 / 窗口像素"折算回逻辑坐标
func _safe_insets() -> Vector4:
	var ins := Vector4.ZERO
	if _touch_ui and DisplayServer.get_name() != "headless":
		var win := Vector2(DisplayServer.window_get_size())
		var safe := DisplayServer.get_display_safe_area()
		if win.x > 0.0 and win.y > 0.0 and safe.size.x > 0 and safe.size.y > 0:
			var s := get_viewport().get_visible_rect().size.x / win.x
			ins = Vector4(
				maxf(0.0, float(safe.position.x) * s),
				maxf(0.0, float(safe.position.y) * s),
				maxf(0.0, (win.x - float(safe.end.x)) * s),
				maxf(0.0, (win.y - float(safe.end.y)) * s))
	# --notch=NN：桌面上假装顶部有 NN（画布像素）挖孔，验收抬头/低头不被切
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--notch="):
			ins.y = maxf(ins.y, float(a.trim_prefix("--notch=")))
			ins.w = maxf(ins.w, 12.0)   # 顺带模拟底部手势条
	return ins

## 整块 HUD 收进安全区：左上生存卡、右上圆钮、右下战斗键、底部设施面板都跟着挪
func _apply_safe_area() -> void:
	if hud_root == null:
		return
	var ins := _safe_insets()
	if ins.is_equal_approx(_safe_ins):
		return
	_safe_ins = ins
	hud_root.offset_left = ins.x
	hud_root.offset_top = ins.y
	hud_root.offset_right = -ins.z
	hud_root.offset_bottom = -ins.w

# ---------- 开始菜单 / 按键设置 / 确认框 ----------
func _menu_button(text: String, fs := 24) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(320, 56)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override("font_size", fs)
	return b

func _build_start_menu() -> void:
	start_root = ColorRect.new()
	start_root.color = Color(0.05, 0.04, 0.03, 0.94)
	start_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	start_root.mouse_filter = Control.MOUSE_FILTER_STOP
	start_root.visible = false
	add_child(start_root)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	start_root.add_child(cc)
	var panel := Panel.new()
	panel.custom_minimum_size = Vector2(640, 560)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.105, 0.085, 0.07, 0.98)
	sb.set_border_width_all(2)
	sb.border_color = Color(0.91, 0.53, 0.18, 0.75)
	sb.set_corner_radius_all(14)
	panel.add_theme_stylebox_override("panel", sb)
	cc.add_child(panel)
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left", 44)
	m.add_theme_constant_override("margin_right", 44)
	m.add_theme_constant_override("margin_top", 34)
	m.add_theme_constant_override("margin_bottom", 30)
	panel.add_child(m)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	m.add_child(vb)
	var title := _label("末世：我要当救世主", 42, ACCENT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)
	var sub := _label("南方 680 公里 · 方舟集结点", 19, TEXT_DIM)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(sub)
	var line := ColorRect.new()
	line.color = Color(0.91, 0.53, 0.18, 0.5)
	line.custom_minimum_size = Vector2(0, 2)
	vb.add_child(line)
	_start_continue_btn = _menu_button("继续旅程", 25)
	_start_continue_btn.pressed.connect(func() -> void: rv.main_node.close_start_menu())
	vb.add_child(_start_continue_btn)
	_start_new_btn = _menu_button("新的旅程", 22)
	_start_new_btn.pressed.connect(func() -> void:
		if _start_continue_btn.disabled:
			rv.main_node.new_game()
		else:
			show_confirm("当前存档将被覆盖，确定重新开始？", func() -> void: rv.main_node.new_game()))
	vb.add_child(_start_new_btn)
	var setb := _menu_button("设置", 22)
	setb.pressed.connect(func() -> void:
		start_root.visible = false
		_settings_origin_start = true
		set_settings_visible(true))
	vb.add_child(setb)
	var quitb := _menu_button("退出游戏", 22)
	quitb.pressed.connect(func() -> void:
		show_confirm("退出游戏？", func() -> void: get_tree().quit()))
	vb.add_child(quitb)
	var tip := _label("左手摇杆 驾驶 · 右下 驻车 · 左半屏 摇杆 · 右边缘 菜单", 14, TEXT_DIM) if _touch_ui else _label("WASD 驾驶 · F 驻车 · G 下车 · E 互动 · Esc 菜单", 14, TEXT_DIM)
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(tip)

func show_start_menu(has_save: bool) -> void:
	_start_continue_btn.disabled = not has_save
	_start_continue_btn.text = "继续旅程" if has_save else "暂无存档"
	_start_new_btn.text = "新的旅程" if has_save else "开始旅程"
	hud_root.visible = false
	start_root.visible = true

func hide_start_menu() -> void:
	start_root.visible = false
	hud_root.visible = true

func _build_keys_panel() -> void:
	keys_root = ColorRect.new()
	keys_root.color = Color(0.05, 0.04, 0.03, 0.94)
	keys_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	keys_root.mouse_filter = Control.MOUSE_FILTER_STOP
	keys_root.visible = false
	add_child(keys_root)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	keys_root.add_child(cc)
	var panel := Panel.new()
	panel.custom_minimum_size = Vector2(660, 620)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.105, 0.085, 0.07, 0.98)
	sb.set_border_width_all(2)
	sb.border_color = Color(0.91, 0.53, 0.18, 0.75)
	sb.set_corner_radius_all(14)
	panel.add_theme_stylebox_override("panel", sb)
	cc.add_child(panel)
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left", 28)
	m.add_theme_constant_override("margin_right", 28)
	m.add_theme_constant_override("margin_top", 18)
	m.add_theme_constant_override("margin_bottom", 18)
	panel.add_child(m)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	m.add_child(vb)
	var title := _label("按键设置", 30, ACCENT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)
	_keys_rows = VBoxContainer.new()
	_keys_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_keys_rows.add_theme_constant_override("separation", 6)
	scroll.add_child(_keys_rows)
	for pair in KEY_BINDINGS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		_keys_rows.add_child(row)
		var l := _label(String(pair[1]), 18, TEXT_MAIN)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(l)
		var b := Button.new()
		b.custom_minimum_size = Vector2(180, 38)
		b.add_theme_font_size_override("font_size", 18)
		b.pressed.connect(_begin_rebind.bind(String(pair[0]), b))
		row.add_child(b)
		_key_buttons[String(pair[0])] = b
	var btns := HBoxContainer.new()
	btns.add_theme_constant_override("separation", 12)
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(btns)
	var resetb := _facility_button("恢复默认", true)
	resetb.pressed.connect(func() -> void:
		rv.main_node.reset_keys()
		rv.main_node.save_settings()
		_sync_keys_ui())
	btns.add_child(resetb)
	var backb := _facility_button("返回", true)
	backb.pressed.connect(func() -> void: set_keys_visible(false))
	btns.add_child(backb)
	_sync_keys_ui()

func _sync_keys_ui() -> void:
	for action in _key_buttons:
		(_key_buttons[action] as Button).text = rv.main_node.key_name(String(action))

func set_keys_visible(v: bool) -> void:
	keys_root.visible = v
	if v:
		_sync_keys_ui()
	else:
		_cancel_rebind()
		rv.main_node.save_settings()
		settings_root.visible = true

func _begin_rebind(action: String, btn: Button) -> void:
	_cancel_rebind()
	_rebind_action = action
	_rebind_btn = btn
	btn.text = "请按新键…"

func _cancel_rebind() -> void:
	if _rebind_action != "":
		_rebind_action = ""
		_sync_keys_ui()

func _build_confirm() -> void:
	confirm_root = ColorRect.new()
	confirm_root.color = Color(0.03, 0.02, 0.02, 0.72)
	confirm_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	confirm_root.mouse_filter = Control.MOUSE_FILTER_STOP
	confirm_root.visible = false
	add_child(confirm_root)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	confirm_root.add_child(cc)
	var panel := Panel.new()
	panel.custom_minimum_size = Vector2(560, 250)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.105, 0.085, 0.07, 0.99)
	sb.set_border_width_all(2)
	sb.border_color = Color(0.91, 0.53, 0.18, 0.85)
	sb.set_corner_radius_all(14)
	panel.add_theme_stylebox_override("panel", sb)
	cc.add_child(panel)
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left", 32)
	m.add_theme_constant_override("margin_right", 32)
	m.add_theme_constant_override("margin_top", 24)
	m.add_theme_constant_override("margin_bottom", 24)
	panel.add_child(m)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 22)
	m.add_child(vb)
	_confirm_label = _label("", 21, TEXT_MAIN)
	_confirm_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_confirm_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_confirm_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(_confirm_label)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 20)
	vb.add_child(row)
	var ok := _facility_button("确认", true)
	ok.custom_minimum_size = Vector2(150, 46)
	ok.pressed.connect(_on_confirm_ok)
	row.add_child(ok)
	var cancel := _facility_button("取消", true)
	cancel.custom_minimum_size = Vector2(150, 46)
	cancel.pressed.connect(hide_confirm)
	row.add_child(cancel)

func show_confirm(text: String, cb: Callable) -> void:
	_confirm_label.text = text
	_confirm_cb = cb
	confirm_root.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func hide_confirm() -> void:
	confirm_root.visible = false
	_confirm_cb = Callable()

func _on_confirm_ok() -> void:
	var cb := _confirm_cb
	hide_confirm()
	if cb.is_valid():
		cb.call()

# ---------- 下车 / 天窗战斗层 ----------
func _build_combat(root: Control) -> void:
	combat_root = Control.new()
	combat_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	combat_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	combat_root.visible = false
	root.add_child(combat_root)
	# 受击红晕：全屏径向渐变（着色器算边缘暗角，中心完全透明），放在准星之下
	var vsh := Shader.new()
	vsh.code = """
shader_type canvas_item;
uniform float strength : hint_range(0.0, 1.0) = 0.0;
void fragment() {
	vec2 p = (UV - vec2(0.5)) * vec2(1.15, 1.0);
	float d = length(p);
	COLOR = vec4(0.70, 0.02, 0.02, smoothstep(0.25, 0.72, d) * strength);
}
"""
	var vmat := ShaderMaterial.new()
	vmat.shader = vsh
	_dmg_overlay = ColorRect.new()
	_dmg_overlay.color = Color(1, 1, 1, 1)
	_dmg_overlay.material = vmat
	_dmg_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dmg_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	combat_root.add_child(_dmg_overlay)
	# 受击方向短条：绕准星指向攻击来源
	_dmg_tick = ColorRect.new()
	_dmg_tick.color = Color(0.95, 0.25, 0.18)
	_dmg_tick.set_anchors_preset(Control.PRESET_CENTER)
	_dmg_tick.offset_left = -3
	_dmg_tick.offset_right = 3
	_dmg_tick.offset_top = -17
	_dmg_tick.offset_bottom = 17
	_dmg_tick.pivot_offset = Vector2(3, 17)
	_dmg_tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dmg_tick.modulate.a = 0.0
	combat_root.add_child(_dmg_tick)
	# 屏幕中心准星
	crosshair = _label("+", 34, TEXT_MAIN)
	crosshair.set_anchors_preset(Control.PRESET_CENTER)
	crosshair.offset_left = -16
	crosshair.offset_right = 16
	crosshair.offset_top = -24
	crosshair.offset_bottom = 8
	crosshair.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	crosshair.pivot_offset = Vector2(16, 16)  # 击杀放大时绕中心缩放
	combat_root.add_child(crosshair)
	# 常驻操作提示（准星下方）：手雷等按键不再只靠入场 toast 一闪而过
	combat_hint = _label("左键 开火 · R 换弹 · X 手雷 · 1-4 换枪 · C 下蹲 · V 视角 · G 上车", 14, TEXT_DIM)
	combat_hint.set_anchors_preset(Control.PRESET_CENTER)
	combat_hint.offset_left = -220
	combat_hint.offset_right = 220
	combat_hint.offset_top = 26
	combat_hint.offset_bottom = 50
	combat_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	combat_hint.add_theme_constant_override("outline_size", 3)
	combat_hint.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.72))
	combat_root.add_child(combat_hint)
	# 右下：参考图式圆形弹药盘（金弧 = 余弹比例）+ 弹匣数字在盘右
	_ammo_disc = AmmoDisc.new()
	_ammo_disc.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_ammo_disc.offset_left = -476
	_ammo_disc.offset_right = -388
	_ammo_disc.offset_top = -302
	_ammo_disc.offset_bottom = -214
	_ammo_disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	combat_root.add_child(_ammo_disc)
	ammo_label = _label("12/12", 30, ACCENT)
	ammo_label.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	ammo_label.offset_left = -380
	ammo_label.offset_right = -176
	ammo_label.offset_top = -292
	ammo_label.offset_bottom = -238
	ammo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	ammo_label.add_theme_constant_override("outline_size", 4)
	ammo_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.78))
	combat_root.add_child(ammo_label)
	gun_label = _label("", 16, TEXT_DIM)
	gun_label.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	gun_label.offset_left = -380
	gun_label.offset_right = -176
	gun_label.offset_top = -318
	gun_label.offset_bottom = -292
	gun_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	combat_root.add_child(gun_label)
	# 触屏战斗按钮组：开火（大）/ 跳跃 / 换弹 / 换枪 / 下蹲 / 上车撤离
	var fire_btn := _touch_button(combat_root, "开火", Control.PRESET_BOTTOM_RIGHT, Rect2(-170, -140, 146, 116), "fire")
	combat_fire_buttons.append(fire_btn)
	rvwalk_fire_buttons.append(fire_btn)
	var jump_btn := _touch_button(combat_root, "跳跃", Control.PRESET_BOTTOM_RIGHT, Rect2(-170, -262, 146, 62), "jump")
	combat_fire_buttons.append(jump_btn)
	combat_stance_buttons.append(jump_btn)
	var reload_btn := _touch_button(combat_root, "换弹", Control.PRESET_BOTTOM_RIGHT, Rect2(-336, -204, 150, 54), "reload")
	combat_fire_buttons.append(reload_btn)
	rvwalk_fire_buttons.append(reload_btn)
	combat_fire_buttons.append(_touch_button(combat_root, "换枪", Control.PRESET_BOTTOM_RIGHT, Rect2(-336, -140, 150, 54), "swapgun"))
	var crouch_btn := _touch_button(combat_root, "下蹲", Control.PRESET_BOTTOM_RIGHT, Rect2(-336, -76, 150, 54), "crouch")
	combat_fire_buttons.append(crouch_btn)
	combat_stance_buttons.append(crouch_btn)
	combat_exit_btn = _touch_button(combat_root, "上车", Control.PRESET_TOP_RIGHT, Rect2(-170, 64, 146, 54), "exitcombat")
	rvwalk_roof_btn = _touch_button(combat_root, "车顶", Control.PRESET_TOP_RIGHT, Rect2(-170, 128, 146, 54), "rvwalkroof")
	rvwalk_roof_btn.visible = false
	combat_fire_buttons.append(_touch_button(combat_root, "视角", Control.PRESET_TOP_RIGHT, Rect2(-170, 128, 146, 54), "fps"))
	combat_fire_buttons.append(_touch_button(combat_root, "手雷", Control.PRESET_TOP_RIGHT, Rect2(-170, 192, 146, 54), "grenade"))
	# 左下：动态虚拟摇杆（左半屏按下即在落点出现）。矩形只限左半屏，全屏 PASS 会吞掉右半屏下层驾驶按钮
	var js := Joystick.new()
	combat_joystick = js
	js.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	js.anchor_right = 0.5
	js.anchor_top = 0.42
	js.mouse_filter = Control.MOUSE_FILTER_PASS
	js.touch_zone = Rect2(0.0, 0.0, js.size.x, js.size.y)
	js.resized.connect(func() -> void:
		js.touch_zone = Rect2(0.0, 0.0, js.size.x, js.size.y))
	js.moved.connect(func(v: Vector2) -> void:
		var p: Node3D = rv.main_node.get_player_body()
		if p != null:
			p.touch_move = v)
	combat_root.add_child(js)
	# 生命条（摇杆上方，避免遮挡）
	var hp_title := _label("生命", 15, TEXT_DIM, Vector2(24, -258))
	hp_title.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	combat_root.add_child(hp_title)
	var hp_bg := ColorRect.new()
	hp_bg.color = Color(0, 0, 0, 0.55)
	hp_bg.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	hp_bg.offset_left = 70
	hp_bg.offset_top = -252
	hp_bg.offset_right = 280
	hp_bg.offset_bottom = -228
	combat_root.add_child(hp_bg)
	combat_hp_fill = ColorRect.new()
	combat_hp_fill.color = Color(0.55, 0.8, 0.45)
	combat_hp_fill.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	combat_hp_fill.offset_left = 72
	combat_hp_fill.offset_top = -250
	combat_hp_fill.offset_right = 278
	combat_hp_fill.offset_bottom = -230
	combat_root.add_child(combat_hp_fill)
	combat_hp_label = _label("100", 14, TEXT_MAIN, Vector2(286, -256))
	combat_hp_label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	combat_root.add_child(combat_hp_label)

## ADS 时收起准星下方的长操作提示，避免挡住瞄准画面
func set_ads_mode(active: bool) -> void:
	combat_hint.visible = not active

func set_combat_active(active: bool, ammo: int, hp: float) -> void:
	combat_root.visible = active
	# 战斗右上按钮是竖列，会压住天气；战斗期间收起天气
	weather_label.visible = not active
	# 底部一行是驾驶键位，战斗中有中央战斗提示，收起避免误导
	drive_hint.visible = not active
	rvwalk_roof_btn.visible = false
	# 战斗时收起整个驾驶面板；结束按驻车状态恢复
	drive_joystick.visible = not active and not _is_parked() and not rv.main_node.crew_driving
	if active:
		drive_joystick.release()
	for b in drive_misc_buttons:
		b.visible = not active
	# 手机顶部菜单行战斗时收起：战斗键占右上竖列，两排叠一起会互相盖住
	for b in menu_buttons:
		b.visible = _touch_ui and not active
	if active:
		var roof: bool = rv.main_node.get_player_body().mode == 1
		for b in combat_stance_buttons:
			b.visible = _touch_ui and not roof
		combat_joystick.visible = _touch_ui and not roof
		combat_hint.text = "左键 开火 · R 换弹 · X 手雷 · 1-4 换枪 · V 视角 · G 上车" if roof else "左键 开火 · R 换弹 · X 手雷 · 1-4 换枪 · C 下蹲 · V 视角 · G 上车"
		set_combat_ammo(ammo, 0)
		set_combat_hp(hp)

func _is_parked() -> bool:
	return rv != null and rv.main_node != null and rv.main_node.parked
## 车内行走：复用战斗 HUD 底板，只留移动与底部「回座」，射击点附近再开放开火/换弹
func set_rv_walk_active(v: bool) -> void:
	combat_root.visible = v
	combat_exit_btn.visible = not v
	if v:
		combat_joystick.visible = _touch_ui
		# 行走时相机由玩家接管，驾驶视角循环无效，藏「视角」避免点了没反应
		drive_view_btn.visible = false
		rvwalk_btn.text = "回座"
		rvwalk_btn.visible = _touch_ui
	else:
		drive_view_btn.visible = _touch_ui and not _is_parked()
		rvwalk_btn.text = "起身"
	for b in combat_fire_buttons:
		b.visible = _touch_ui and not v
	for b in menu_buttons:
		b.visible = _touch_ui and not v
	ammo_label.visible = not v
	gun_label.visible = not v
	_ammo_disc.visible = not v
	combat_hint.visible = not v
	rvwalk_roof_btn.visible = v

func set_rv_walk_fire_enabled(v: bool) -> void:
	for b in rvwalk_fire_buttons:
		b.visible = v
	ammo_label.visible = v
	gun_label.visible = v
	_ammo_disc.visible = v
	combat_hint.text = "射击点 · 左键 开火 · R 换弹"
	combat_hint.visible = v

## 瞄准数据（相机已直接朝向，准星居中即可；保留接口）
func set_combat_aim(_dir: Vector3, _pos: Vector3) -> void:
	pass

func set_combat_ammo(ammo: int, reloading: int, reserve := -1) -> void:
	if reloading != 0:
		ammo_label.text = "换弹中……"
	elif reserve >= 0:
		ammo_label.text = "%d/%d · 备弹 %d" % [ammo, _cur_mag, reserve]
	else:
		ammo_label.text = "%d/%d" % [ammo, _cur_mag]
	if _ammo_disc != null:
		var d := _ammo_disc as AmmoDisc
		d.ratio = 0.0 if reloading != 0 else clampf(float(ammo) / maxf(1.0, float(_cur_mag)), 0.0, 1.0)
		d.queue_redraw()

## 切枪：刷新枪名与弹匣上限
func set_combat_gun(gun_name: String, ammo: int, mag: int) -> void:
	_cur_mag = mag
	_cur_gun_name = gun_name
	gun_label.text = _cur_gun_name + (" · 手雷×%d" % _grenade_count if _grenade_count > 0 else "")
	set_combat_ammo(ammo, 0, int(rv.main_node.ammo_reserve))

## 手雷余量：拼在枪名行尾
func set_combat_grenades(n: int) -> void:
	_grenade_count = n
	gun_label.text = _cur_gun_name + (" · 手雷×%d" % _grenade_count if _grenade_count > 0 else "")

func set_combat_hp(hp: float) -> void:
	_combat_hp = hp
	var ratio := clampf(hp / 100.0, 0.0, 1.0)
	combat_hp_fill.size.x = 206.0 * ratio
	combat_hp_fill.offset_right = 72.0 + 206.0 * ratio
	combat_hp_fill.color = Color(0.75, 0.3, 0.2).lerp(Color(0.55, 0.8, 0.45), ratio)
	combat_hp_label.text = "%d" % int(round(hp))

## 命中丧尸：准星闪橙；击杀闪红放大，爆头击杀更醒目
func flash_hit_marker(killed := true, headshot := false) -> void:
	if killed:
		crosshair.modulate = Color(1.0, 0.25, 0.15) if headshot else Color(1.0, 0.45, 0.2)
		crosshair.scale = Vector2(1.35, 1.35) * _cross_spread
	else:
		crosshair.modulate = ACCENT
		crosshair.scale = Vector2(1.15, 1.15) * _cross_spread
	if _hit_tween != null:
		_hit_tween.kill()
	_hit_tween = create_tween()
	_hit_tween.set_parallel(true)
	_hit_tween.tween_interval(0.08)
	_hit_tween.tween_property(crosshair, "modulate", TEXT_MAIN, 0.18).set_delay(0.08)
	_hit_tween.tween_property(crosshair, "scale", Vector2.ONE * _cross_spread, 0.18).set_delay(0.08)

## 准星扩散：移动/连发时放大，ADS 时收拢；命中反馈动画期间不打断
func set_crosshair_spread(v: float) -> void:
	_cross_spread = v
	if _hit_tween == null or not _hit_tween.is_running():
		crosshair.scale = Vector2.ONE * v

## 玩家受击：屏幕边缘红晕 + 准星外围指向攻击来源的短条
func flash_damage(dmg: float, from: Vector3, yaw: float, origin: Vector3) -> void:
	_dmg_flash = minf(0.6, 0.22 + dmg * 0.012)
	if from == Vector3.ZERO or _dmg_tick == null:
		return
	var to := from - origin
	var flat := Vector2(to.x, to.z)
	if flat.length() < 0.01:
		return
	var rel := atan2(flat.dot(Vector2(cos(yaw), -sin(yaw))), flat.dot(Vector2(-sin(yaw), -cos(yaw))))
	_dmg_tick.rotation = rel
	var dx := sin(rel) * 130.0
	var dy := -cos(rel) * 130.0
	_dmg_tick.offset_left = -3 + dx
	_dmg_tick.offset_right = 3 + dx
	_dmg_tick.offset_top = -17 + dy
	_dmg_tick.offset_bottom = 17 + dy

## 电台剧情对话框：全屏沉浸，左侧全身立绘 + 右侧说话人名、打字机正文与选项
func _build_story(root: Control) -> void:
	story_root = Panel.new()
	# 全屏沉浸对话：整屏暗色遮罩（明媚末日里把视线收回人物与台词）
	story_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	story_root.offset_left = 0
	story_root.offset_top = 0
	story_root.offset_right = 0
	story_root.offset_bottom = 0
	story_root.mouse_filter = Control.MOUSE_FILTER_STOP
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.06, 0.05, 0.97)
	story_root.add_theme_stylebox_override("panel", sb)
	story_root.visible = false
	story_root.theme = root.theme
	# 挂 CanvasLayer 本体而非 hud_root：剧情显示时 hud_root 整体隐藏，对话框仍在
	add_child(story_root)

	# 右上里程徽标：把当前旅途进度收进对话画面
	story_km = _label("", 15, TEXT_DIM)
	story_km.anchor_left = 1.0
	story_km.anchor_right = 1.0
	story_km.offset_left = -240
	story_km.offset_right = -40
	story_km.offset_top = 24
	story_km.offset_bottom = 48
	story_km.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	story_root.add_child(story_km)

	# 左半屏全身立绘（3:4 原图几乎铺满左半，COVERED 只裁极小边）
	story_pic = TextureRect.new()
	story_pic.anchor_left = 0.0
	story_pic.anchor_right = 0.42
	story_pic.anchor_top = 0.0
	story_pic.anchor_bottom = 1.0
	story_pic.offset_left = 40
	story_pic.offset_top = 24
	story_pic.offset_right = -24
	story_pic.offset_bottom = -24
	story_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	story_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	story_pic.clip_contents = true
	story_pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	story_pic.visible = false
	story_root.add_child(story_pic)

	# 立绘右缘暖色分隔线（0.42 屏宽处，宽 3px）
	story_divider = ColorRect.new()
	story_divider.anchor_left = 0.42
	story_divider.anchor_right = 0.42
	story_divider.anchor_top = 0.0
	story_divider.anchor_bottom = 1.0
	story_divider.offset_left = 0
	story_divider.offset_right = 3
	story_divider.color = Color(0.91, 0.53, 0.18, 0.65)
	story_divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	story_divider.visible = false
	story_root.add_child(story_divider)

	# 右半屏对话区（无立绘时左右扩边铺满）
	story_right = Control.new()
	story_right.anchor_left = 0.46
	story_right.anchor_right = 1.0
	story_right.anchor_top = 0.0
	story_right.anchor_bottom = 1.0
	story_right.offset_right = -56
	story_right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	story_root.add_child(story_right)

	story_speaker = _label("", 30, ACCENT, Vector2(0, 96))
	story_right.add_child(story_speaker)
	# 名字下的暖色短杠
	var accent_bar := ColorRect.new()
	accent_bar.position = Vector2(2, 142)
	accent_bar.size = Vector2(64, 3)
	accent_bar.color = ACCENT
	accent_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	story_right.add_child(accent_bar)

	story_text = _label("", 21, TEXT_MAIN, Vector2(0, 168))
	story_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	story_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	story_right.add_child(story_text)

	story_options_scroll = ScrollContainer.new()
	story_options_scroll.position = Vector2(0, 336)
	story_options_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	story_options_scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	story_right.add_child(story_options_scroll)
	story_options = VBoxContainer.new()
	story_options.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	story_options.add_theme_constant_override("separation", 10)
	story_options.mouse_filter = Control.MOUSE_FILTER_IGNORE
	story_options_scroll.add_child(story_options)

	var hint := _label("点击 / 空格 继续", 14, TEXT_DIM)
	hint.anchor_left = 1.0
	hint.anchor_top = 1.0
	hint.anchor_right = 1.0
	hint.anchor_bottom = 1.0
	hint.offset_left = -200
	hint.offset_top = -40
	hint.offset_right = -28
	hint.offset_bottom = -14
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	story_right.add_child(hint)
	story_root.gui_input.connect(_on_story_gui_input)
	story_root.resized.connect(_layout_story_right)

## 打字机效果：正文逐字显示，显示完再放出选项按钮
func _process(delta: float) -> void:
	var tab := Input.is_physical_key_pressed(KEY_TAB)
	if tab and not _tab_down:
		crew_visible = not crew_visible
		crew_panel.visible = crew_visible
	_tab_down = tab
	# J：任务日志开关（剧情对话框打开时禁用）
	var jk := Input.is_physical_key_pressed(KEY_J)
	if jk and not _quest_key_down and quest_node != null and not story_root.visible:
		set_quest_log_visible(not quest_log_visible)
	_quest_key_down = jk
	if rv == null:
		return
	speed_label.text = ("R · %d km/h" if rv.reversing else "%d km/h") % int(rv.speed_kmh)
	# 空格/回车：打字机直接出全文

	var skip := Input.is_physical_key_pressed(KEY_SPACE) or Input.is_physical_key_pressed(KEY_ENTER)
	if story_root.visible and story_root.is_inside_tree() and _shown < _full_text.length():
		if skip and not _skip_down:
			_shown = _full_text.length()
			story_text.text = _full_text
			_show_options()
		else:
			_type_t += delta
			# 中文按整字推进
			while _type_t >= 0.02 and _shown < _full_text.length():
				_type_t -= 0.02
				_shown += 1
			story_text.text = _full_text.substr(0, _shown)
			if _shown >= _full_text.length():
				_show_options()
	_skip_down = skip
	# 受击红晕：衰减 + 低血量常驻脉动；方向短条跟随红晕淡出
	_dmg_flash = maxf(0.0, _dmg_flash - delta * 0.9)
	var low := 0.0
	if combat_root != null and combat_root.visible and _combat_hp < 30.0:
		low = (0.10 + 0.05 * sin(Time.get_ticks_msec() * 0.006)) * (1.0 - _combat_hp / 30.0)
	if _dmg_overlay != null:
		(_dmg_overlay.material as ShaderMaterial).set_shader_parameter("strength", maxf(_dmg_flash, low))
	if _dmg_tick != null:
		_dmg_tick.modulate.a = minf(1.0, _dmg_flash * 2.2)

## 点击对话框空白处：打字机直接出全文
func _on_story_gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		if _shown < _full_text.length():
			_shown = _full_text.length()
			story_text.text = _full_text
			_show_options()

## 按有无立绘重排右侧对话区：有立绘收在右半屏，无立绘横向铺满；选项超出高度时滚动
func _layout_story_right() -> void:
	story_right.anchor_left = 0.46 if _story_has_pic else 0.06
	story_right.offset_left = 0
	# 同帧锚点改动尚未触发布局，直接按全屏尺寸推算右区宽度（anchor_right=1，offset_right=-56）
	var w: float = story_root.size.x * (1.0 - story_right.anchor_left) - 56.0
	story_text.size.x = w
	story_options_scroll.size.x = w
	# 选项区顶在正文下方，底部留出右下提示
	story_options_scroll.size.y = maxf(120.0, story_root.size.y - 336.0 - 48.0)

func show_story(ev: Dictionary) -> void:
	story_event_id = String(ev.get("id", ""))
	_full_text = String(ev.get("text", ""))
	_shown = 0
	_type_t = 0.0
	story_text.text = ""
	# 剧情面板会盖住驾驶摇杆吞掉松手事件：清零触摸输入，防止油门/转向卡死
	drive_joystick.release()
	rv.touch_throttle = 0.0
	rv.touch_steer = 0.0
	story_speaker.text = String(ev.get("speaker", ""))
	for c in story_options.get_children():
		c.queue_free()
	# 有全身立绘时左侧铺图，右半屏对话；无立绘（电台旁白）时对话区横向铺满
	var pic := String(ev.get("portrait", ""))
	var path := "res://assets/portraits/" + pic
	_story_has_pic = pic != "" and ResourceLoader.exists(path)
	story_pic.visible = _story_has_pic
	story_divider.visible = _story_has_pic
	if _story_has_pic:
		story_pic.texture = load(path)
	var first_show := not story_root.visible
	hud_root.visible = false
	story_root.visible = true
	story_km.text = "旅途 · 第 %d 公里" % int(rv.main_node.dist_km)
	story_root.modulate.a = 1.0
	if first_show:
		story_root.modulate.a = 0.0
		create_tween().tween_property(story_root, "modulate:a", 1.0, 0.18)
	_layout_story_right()
	story_options_scroll.scroll_vertical = 0

## 正文显示完毕后生成选项按钮（条件不足置灰）
func _show_options() -> void:
	for c in story_options.get_children():
		c.queue_free()
	var ev: Dictionary = story_node.events.get(story_event_id, {})
	var opts: Array = ev.get("options", [])
	for i in opts.size():
		var b := Button.new()
		b.text = "  " + String(opts[i].get("t", "")) + "  "
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 18)
		var usable: bool = story_node.option_available(opts[i])
		if not usable:
			b.text += "（条件不足）"
			b.disabled = true
			b.modulate = Color(0.62, 0.58, 0.54)
		var sbn := StyleBoxFlat.new()
		sbn.bg_color = Color(0.17, 0.14, 0.12, 0.9)
		sbn.set_border_width_all(1)
		sbn.border_color = Color(0.91, 0.53, 0.18, 0.5 if usable else 0.18)
		sbn.set_corner_radius_all(8)
		sbn.content_margin_left = 12
		sbn.content_margin_top = 8
		sbn.content_margin_bottom = 8
		b.add_theme_stylebox_override("normal", sbn)
		b.add_theme_stylebox_override("hover", sbn)
		b.add_theme_color_override("font_color", TEXT_MAIN if usable else TEXT_DIM)
		b.pressed.connect(story_node.choose.bind(i))
		story_options.add_child(b)

func hide_story() -> void:
	story_root.visible = false
	story_root.modulate.a = 1.0
	hud_root.visible = true

# ---------- 招募卡（参考图第 4 格：立绘 + 好感度 + 擅长/特长 + 加入队伍） ----------
func _build_recruit_card(root: Control) -> void:
	_recruit_dim = ColorRect.new()
	_recruit_dim.color = Color(0.02, 0.02, 0.025, 0.45)
	_recruit_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_recruit_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_recruit_dim.visible = false
	root.add_child(_recruit_dim)

	_recruit_card = Panel.new()
	_recruit_card.set_anchors_preset(Control.PRESET_CENTER)
	_recruit_card.offset_left = -404
	_recruit_card.offset_right = 404
	_recruit_card.offset_top = -222
	_recruit_card.offset_bottom = 222
	_recruit_card.mouse_filter = Control.MOUSE_FILTER_STOP
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.078, 0.072, 0.066, 0.96)
	sb.set_border_width_all(2)
	sb.border_color = Color(0.86, 0.68, 0.32, 0.55)
	sb.set_corner_radius_all(10)
	sb.shadow_color = Color(0, 0, 0, 0.55)
	sb.shadow_size = 20
	_recruit_card.add_theme_stylebox_override("panel", sb)
	_recruit_card.visible = false
	root.add_child(_recruit_card)

	# 右侧立绘（参考图里她就是画面主体，先摆、文字不会压到她）
	_recruit_pic = TextureRect.new()
	_recruit_pic.position = Vector2(522, 14)
	_recruit_pic.size = Vector2(268, 394)
	_recruit_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_recruit_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_recruit_pic.clip_contents = true
	_recruit_pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_recruit_card.add_child(_recruit_pic)

	var tag := _label("招募", 17, Color(0.84, 0.82, 0.76), Vector2(26, 18))
	_recruit_card.add_child(tag)
	var line := ColorRect.new()
	line.color = Color(0.86, 0.68, 0.32, 0.34)
	line.position = Vector2(26, 48)
	line.size = Vector2(68, 2)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_recruit_card.add_child(line)
	_recruit_name = _label("", 40, Color(1.0, 0.98, 0.94), Vector2(26, 58))
	_recruit_card.add_child(_recruit_name)
	var heart := HeartIcon.new()
	heart.position = Vector2(28, 126)
	heart.size = Vector2(18, 18)
	heart.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_recruit_card.add_child(heart)
	_recruit_bond = _label("", 18, Color(1.0, 0.63, 0.58), Vector2(54, 118))
	_recruit_card.add_child(_recruit_bond)
	_recruit_skill = _label("", 16, Color(0.90, 0.88, 0.82), Vector2(26, 158))
	_recruit_card.add_child(_recruit_skill)
	_recruit_passive = _label("", 16, Color(0.90, 0.88, 0.82), Vector2(26, 184))
	_recruit_card.add_child(_recruit_passive)
	_recruit_quote = _label("", 16, Color(0.70, 0.68, 0.64), Vector2(26, 222))
	_recruit_quote.size = Vector2(466, 64)
	_recruit_quote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_recruit_card.add_child(_recruit_quote)
	_recruit_cost = _label("", 14, Color(0.70, 0.68, 0.64), Vector2(26, 296))
	_recruit_card.add_child(_recruit_cost)

	_recruit_ok = Button.new()
	_recruit_ok.text = "加入队伍"
	_recruit_ok.position = Vector2(26, 344)
	_recruit_ok.size = Vector2(182, 52)
	_recruit_ok.add_theme_font_size_override("font_size", 20)
	var osb := StyleBoxFlat.new()
	osb.bg_color = Color(0.94, 0.75, 0.28)
	osb.set_corner_radius_all(6)
	_recruit_ok.add_theme_stylebox_override("normal", osb)
	var ohb := StyleBoxFlat.new()
	ohb.bg_color = Color(1.0, 0.84, 0.42)
	ohb.set_corner_radius_all(6)
	_recruit_ok.add_theme_stylebox_override("hover", ohb)
	_recruit_ok.add_theme_stylebox_override("pressed", osb)
	_recruit_ok.add_theme_color_override("font_color", Color(0.13, 0.09, 0.05))
	_recruit_ok.add_theme_color_override("font_disabled_color", Color(0.42, 0.36, 0.28))
	_recruit_ok.pressed.connect(recruit_accept)
	_recruit_card.add_child(_recruit_ok)

	var no := Button.new()
	no.text = "稍后再说"
	no.position = Vector2(222, 344)
	no.size = Vector2(150, 52)
	no.add_theme_font_size_override("font_size", 18)
	var nsb := StyleBoxFlat.new()
	nsb.bg_color = Color(0.14, 0.13, 0.12, 0.9)
	nsb.set_border_width_all(1)
	nsb.border_color = Color(0.62, 0.52, 0.38, 0.55)
	nsb.set_corner_radius_all(6)
	no.add_theme_stylebox_override("normal", nsb)
	no.add_theme_stylebox_override("hover", nsb)
	no.add_theme_color_override("font_color", Color(0.80, 0.78, 0.72))
	no.pressed.connect(recruit_decline)
	_recruit_card.add_child(no)

func show_recruit_card(m: Dictionary, bond: int, cost: int, can_afford: bool, portrait: String,
		on_accept: Callable, on_decline: Callable) -> void:
	_recruit_accept_cb = on_accept
	_recruit_decline_cb = on_decline
	_recruit_name.text = String(m.get("name", "幸存者"))
	_recruit_bond.text = "好感度：%d%%" % bond
	_recruit_skill.text = "擅长：%s" % String(m.get("skill", "杂活"))
	_recruit_passive.text = "特长：%s" % String(m.get("passive", "—"))
	_recruit_quote.text = "「%s」" % String(m.get("desc", ""))
	if can_afford:
		_recruit_cost.text = "分食 %d 份食物 · E 入队 / Q 稍后" % cost
	else:
		_recruit_cost.text = "食物不足（需 %d 份）· 先去搜刮" % cost
	_recruit_ok.disabled = not can_afford
	if portrait != "" and ResourceLoader.exists(portrait):
		_recruit_pic.texture = load(portrait)
		_recruit_pic.visible = true
	else:
		_recruit_pic.texture = null
		_recruit_pic.visible = false
	_recruit_dim.visible = true
	_recruit_card.visible = true
	recruit_open = true

func recruit_accept() -> void:
	if not recruit_open or _recruit_ok.disabled:
		return
	recruit_open = false
	_recruit_card.visible = false
	_recruit_dim.visible = false
	var cb := _recruit_accept_cb
	_recruit_accept_cb = Callable()
	if cb.is_valid():
		cb.call()

func recruit_decline() -> void:
	if not recruit_open:
		return
	recruit_open = false
	_recruit_card.visible = false
	_recruit_dim.visible = false
	var cb := _recruit_decline_cb
	_recruit_decline_cb = Callable()
	if cb.is_valid():
		cb.call()

# ---------- 任务追踪 + 日志 ----------
func _build_quests(root: Control) -> void:
	# 左上常驻追踪条：生存卡（底边 y≈190）下方
	quest_track = PanelContainer.new()
	quest_track.position = Vector2(12, 250)
	quest_track.custom_minimum_size = Vector2(310, 0)
	quest_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tsb := StyleBoxFlat.new()
	tsb.bg_color = Color(0.105, 0.085, 0.07, 0.82)
	tsb.set_border_width_all(1)
	tsb.border_color = Color(0.91, 0.53, 0.18, 0.4)
	tsb.set_corner_radius_all(8)
	tsb.content_margin_left = 12
	tsb.content_margin_right = 12
	tsb.content_margin_top = 8
	tsb.content_margin_bottom = 8
	quest_track.add_theme_stylebox_override("panel", tsb)
	quest_track_rows = VBoxContainer.new()
	quest_track_rows.add_theme_constant_override("separation", 5)
	quest_track_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quest_track.add_child(quest_track_rows)
	root.add_child(quest_track)

	# J 键任务日志：居中大面板
	quest_log = ColorRect.new()
	quest_log.set_anchors_preset(Control.PRESET_FULL_RECT)
	quest_log.color = Color(0.04, 0.03, 0.03, 0.72)
	quest_log.visible = false
	root.add_child(quest_log)
	var log_panel := Panel.new()
	log_panel.set_anchors_preset(Control.PRESET_CENTER)
	log_panel.offset_left = -380
	log_panel.offset_top = -300
	log_panel.offset_right = 380
	log_panel.offset_bottom = 300
	var lsb := StyleBoxFlat.new()
	lsb.bg_color = Color(0.105, 0.085, 0.07, 0.98)
	lsb.set_border_width_all(2)
	lsb.border_color = Color(0.91, 0.53, 0.18, 0.7)
	lsb.set_corner_radius_all(12)
	lsb.content_margin_left = 22
	lsb.content_margin_right = 22
	lsb.content_margin_top = 18
	lsb.content_margin_bottom = 18
	log_panel.add_theme_stylebox_override("panel", lsb)
	quest_log.add_child(log_panel)
	var log_title := _label("任务日志 · J 关闭", 24, ACCENT, Vector2(22, 0))
	log_panel.add_child(log_title)
	var log_scroll := ScrollContainer.new()
	log_scroll.position = Vector2(22, 44)
	log_scroll.size = Vector2(716, 510)
	log_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	log_panel.add_child(log_scroll)
	quest_log_rows = VBoxContainer.new()
	quest_log_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	quest_log_rows.add_theme_constant_override("separation", 10)
	log_scroll.add_child(quest_log_rows)

## 刷新左上追踪条与（打开中的）日志
func refresh_quests() -> void:
	if quest_node == null:
		return
	for c in quest_track_rows.get_children():
		c.queue_free()
	var goals: Array = quest_node.active_goals()
	quest_track.visible = not goals.is_empty()
	for g in goals:
		var name_col := ACCENT if String(g.kind) == "main" else TEXT_MAIN
		quest_track_rows.add_child(_label(String(g.get("name", "")), 16, name_col))
		quest_track_rows.add_child(_label("　▸ " + String(g.get("text", "")), 15, TEXT_MAIN))
	if quest_log_visible:
		_refresh_quest_log()

func _refresh_quest_log() -> void:
	for c in quest_log_rows.get_children():
		c.queue_free()
	for q in quest_node.all_quests():
		var box := VBoxContainer.new()
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.add_theme_constant_override("separation", 3)
		var kind_tag := "主线" if String(q.get("kind", "")) == "main" else "支线"
		var title_col := ACCENT if String(q.get("kind", "")) == "main" else TEXT_MAIN
		var state := "已完成" if q.get("done", false) else "进行中"
		box.add_child(_label("[%s] %s · %s" % [kind_tag, String(q.get("name", "")), state], 19, title_col))
		var desc := _label(String(q.get("desc", "")), 15, TEXT_DIM)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.custom_minimum_size.x = 690
		box.add_child(desc)
		var goals: Array = q.get("goals", [])
		var gi: int = int(q.get("goal_i", 0))
		for i in goals.size():
			var done: bool = q.get("done", false) or i < gi
			var mark := "✓ " if done else "▸ "
			var gc := Color(0.55, 0.62, 0.5) if done else TEXT_MAIN
			var gl := _label(mark + String(goals[i].get("text", "")), 15, gc)
			gl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			gl.custom_minimum_size.x = 690
			box.add_child(gl)
		quest_log_rows.add_child(box)

func set_quest_log_visible(v: bool) -> void:
	quest_log_visible = v
	quest_log.visible = v
	if v:
		_refresh_quest_log()

# ---------- 暂停菜单 ----------
## Esc 开关暂停菜单（HUD 常驻处理：暂停时本体收不到输入，HUD 才能关）
func _unhandled_input(event: InputEvent) -> void:
	# 按键重绑定：捕获下一个按键，Esc 取消
	if _rebind_action != "":
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode == KEY_ESCAPE:
				_cancel_rebind()
			else:
				var code: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
				rv.main_node.set_key(_rebind_action, code)
				rv.main_node.save_settings()
				_key_buttons[_rebind_action].text = rv.main_node.key_name(_rebind_action)
				_rebind_action = ""
			get_viewport().set_input_as_handled()
		return
	if confirm_root.visible:
		if event.is_action_pressed("ui_cancel"):
			hide_confirm()
			get_viewport().set_input_as_handled()
		return
	if not event.is_action_pressed("ui_cancel"):
		return
	if keys_root.visible:
		set_keys_visible(false)
	elif settings_root.visible:
		set_settings_visible(false)
	elif start_root.visible:
		pass   # 开始菜单不允许 Esc 直接进游戏，必须明确选择
	elif pause_root.visible:
		set_pause_visible(false)
	elif rv.main_node != null and not rv.main_node.story_active and not rv.main_node.game_over:
		set_pause_visible(true)
	get_viewport().set_input_as_handled()

func set_pause_visible(v: bool) -> void:
	if v and start_root.visible:
		return
	pause_root.visible = v
	get_tree().paused = v
	if v:
		_pause_save_btn.text = "保存进度"
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif rv.main_node != null and rv.main_node.combat_active:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

# ---------- 设置面板 ----------
func set_settings_visible(v: bool) -> void:
	settings_root.visible = v
	if v:
		# 设置面板挂在 HUD 根下；从开始菜单进入时先恢复根节点可见性
		if _settings_origin_start:
			hud_root.visible = true
		_sync_settings_ui()
	else:
		rv.main_node.save_settings()
		if get_tree().paused:
			if _settings_origin_start:
				hud_root.visible = false
				start_root.visible = true
			else:
				pause_root.visible = true

## 即时生效的音量滑条（值域 0-100，写入 0..1 到 main.settings）
func _add_setting_slider(parent: VBoxContainer, key: String, text: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)
	var l := _label(text, 19, TEXT_MAIN, Vector2.ZERO)
	l.custom_minimum_size.x = 96
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(l)
	var s := HSlider.new()
	s.max_value = 100.0
	s.step = 1.0
	s.custom_minimum_size.y = 26
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.26, 0.22, 0.18, 0.95)
	track.set_corner_radius_all(4)
	track.content_margin_top = 5
	track.content_margin_bottom = 5
	s.add_theme_stylebox_override("slider", track)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.91, 0.53, 0.18, 0.85)
	fill.set_corner_radius_all(4)
	fill.content_margin_top = 5
	fill.content_margin_bottom = 5
	s.add_theme_stylebox_override("grabber_area", fill)
	s.add_theme_stylebox_override("grabber_area_highlight", fill)
	row.add_child(s)
	var vl := _label("100%", 17, TEXT_DIM, Vector2.ZERO)
	vl.custom_minimum_size.x = 56
	vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	vl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(vl)
	_setting_sliders[key] = s
	_setting_value_labels[key] = vl
	s.value_changed.connect(func(v: float) -> void:
		vl.text = "%d%%" % int(v)
		rv.main_node.apply_setting(key, v / 100.0))

func _sync_settings_ui() -> void:
	var st: Dictionary = rv.main_node.settings
	for key in _setting_sliders:
		var pct := float(st[key]) * 100.0
		_setting_sliders[key].set_value_no_signal(pct)
		_setting_value_labels[key].text = "%d%%" % int(pct)
	var fs := bool(st["fullscreen"])
	_fullscreen_btn.text = "全屏" if fs else "窗口"
	_res_opt.disabled = fs
	_res_opt.select(maxi(RESOLUTIONS.find([int(st["res_w"]), int(st["res_h"])]), 0))

func _on_fullscreen_toggle() -> void:
	var on := not bool(rv.main_node.settings["fullscreen"])
	rv.main_node.apply_setting("fullscreen", on)
	_fullscreen_btn.text = "全屏" if on else "窗口"
	_res_opt.disabled = on

func _on_res_selected(i: int) -> void:
	rv.main_node.apply_setting("res_w", int(RESOLUTIONS[i][0]))
	rv.main_node.apply_setting("res_h", int(RESOLUTIONS[i][1]))

# ---------- 素材署名面板 ----------
func set_credits_visible(v: bool) -> void:
	credits_root.visible = v
	if v:
		_refresh_credits()

func _refresh_credits() -> void:
	for c in credits_rows.get_children():
		c.queue_free()
	var data: Dictionary = rv.main_node.credits_data
	_credit_header("CC-BY 许可素材（依许可要求署名）")
	for it in data.get("cc_by", []):
		_credit_line("· %s\n  %s · %s" % [it.get("asset", ""), it.get("author", ""), it.get("license", "")])
	var pend: Array = data.get("pending", [])
	if not pend.is_empty():
		_credit_header("来源信息待补")
		for it in pend:
			_credit_line("· %s\n  %s" % [it.get("asset", ""), it.get("note", "")])
	_credit_header("CC0 公共领域素材（致谢）")
	for it in data.get("cc0", []):
		_credit_line("· %s\n  %s" % [it.get("asset", ""), it.get("author", "")])

func _credit_header(text: String) -> void:
	var l := _label(text, 17, ACCENT, Vector2.ZERO)
	l.custom_minimum_size.y = 30
	l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	credits_rows.add_child(l)

func _credit_line(text: String) -> void:
	var l := _label(text, 15, TEXT_MAIN, Vector2.ZERO)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 560
	credits_rows.add_child(l)

# ---------- 房车设施面板 ----------
func set_facilities_visible(v: bool) -> void:
	facilities_root.visible = v
	if facility_dots_root != null:
		facility_dots_root.visible = v
	if not v and _storage_panel != null:
		_storage_panel.visible = false
	if not v and _roof_card != null:
		_roof_card.visible = false
	if not v and _dispatch_panel != null:
		_dispatch_panel.visible = false
	if v:
		_refresh_facilities()

## 步行搜刮交互提示（空字符串隐藏）
func set_interact_prompt(text: String) -> void:
	interact_label.text = text
	interact_label.visible = text != ""

## 开局引导条（空字符串隐藏）
func set_tutorial(text: String) -> void:
	tutorial_label.text = text
	tutorial_panel.visible = text != ""

func hide_tutorial() -> void:
	tutorial_panel.visible = false

func show_loot(title: String, items: Array) -> void:
	_loot_head = title
	loot_title.text = title
	_fill_loot(items)
	loot_root.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func update_loot(title: String, items: Array) -> void:
	_loot_head = title
	loot_title.text = title
	_fill_loot(items)

func hide_loot() -> void:
	loot_root.visible = false
	for c in loot_rows.get_children():
		c.queue_free()

func _fill_loot(items: Array) -> void:
	for c in loot_rows.get_children():
		c.queue_free()
	if items.is_empty():
		loot_rows.add_child(_label("已经搜空了", 16, TEXT_DIM))
		return
	for i in items.size():
		var it: Dictionary = items[i]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var nm := String(it.get("label", ""))
		if nm == "":
			nm = _resource_name(String(it["kind"]))
		var l := _label("%s +%d" % [nm, int(it["amount"])], 17, TEXT_MAIN)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		var b := _facility_button("拿取", true)
		b.custom_minimum_size = Vector2(96, 0)
		b.pressed.connect(rv.main_node.take_loot.bind(i))
		row.add_child(b)
		loot_rows.add_child(row)

func _resource_name(kind: String) -> String:
	return {"fuel": "燃料", "food": "食物", "water": "饮水", "materials": "建材",
		"parts": "零件", "ammo": "弹药", "repair": "车况"}.get(kind, kind)

## 驻车时隐藏驾驶摇杆，避免与设施面板重叠
func set_drive_buttons_visible(v: bool) -> void:
	drive_joystick.visible = v
	if not v:
		drive_joystick.release()
		rv.touch_throttle = 0.0
		rv.touch_steer = 0.0

func refresh_facilities() -> void:
	if facilities_root.visible:
		_refresh_facilities()

func _refresh_facilities() -> void:
	for c in facilities_rows.get_children():
		c.queue_free()
	_facility_cards.clear()
	var main: Node = rv.main_node
	facilities_title.text = "房车设施 · 建材 %d" % int(main.materials)
	# 参考图第 3 格顶部那排读数：队伍人数 / 心情 / 车辆耐久
	facilities_rows.add_child(_label("队伍 %d/%d · 心情 %d%% · 车辆耐久 %d%%" % [
		int(main.crew), int(main.crew_cap()), int(round(main.morale)), int(round(main.durability))],
		13, Color(0.88, 0.78, 0.56)))
	var upkeep := _label(main.camp_upkeep_text(), 13, TEXT_DIM)
	facilities_rows.add_child(upkeep)
	for f in main.facilities_data.get("facilities", []):
		var id := String(f.get("id", ""))
		var lv := int(main.facility_levels.get(id, 0))
		var max_lv := int(f.get("max_level", 1))
		var act: Dictionary = f.get("action", {})
		# 卡片底
		var card := PanelContainer.new()
		var csb := StyleBoxFlat.new()
		csb.bg_color = Color(0.15, 0.12, 0.1, 0.85)
		csb.set_border_width_all(1)
		csb.border_color = Color(0.91, 0.53, 0.18, 0.28)
		csb.set_corner_radius_all(8)
		csb.content_margin_left = 12
		csb.content_margin_right = 12
		csb.content_margin_top = 8
		csb.content_margin_bottom = 8
		card.add_theme_stylebox_override("panel", csb)
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 3)
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(col)
		# 第一行：名称 · 等级点 · 描述 · 按钮们
		var top := HBoxContainer.new()
		top.add_theme_constant_override("separation", 10)
		var dots := ""
		# max_level 含"未改装"这一级，所以圆点只画 max_level-1 档（车顶/装甲都是 3 档）
		for i in maxi(1, max_lv - 1):
			dots += "●" if i < lv else "○"
		var head := _label("%s %s" % [String(f.get("name", "")), dots], 16, ACCENT)
		head.custom_minimum_size = Vector2(128, 0)
		top.add_child(head)
		var desc_lab := _label(String(f.get("desc", "")), 14, TEXT_DIM)
		desc_lab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		desc_lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		desc_lab.clip_text = true   # 长描述不许把右边的操作按钮顶出面板（截帧里"加筑工事"被切掉就是这么来的）
		top.add_child(desc_lab)
		if not act.is_empty():
			var can: bool = main.food >= float(act.get("food", 0)) and main.water >= float(act.get("water", 0)) and main.parts >= float(act.get("parts", 0))
			var b := _facility_button(String(act.get("label", "使用")), can)
			b.custom_minimum_size = Vector2(104, 0)
			b.pressed.connect(main.facility_action.bind(id))
			top.add_child(b)
		var up_cost := 0
		if lv < max_lv - 1:
			var costs: Array = f.get("upgrade", {}).get("materials", [])
			up_cost = int(costs[lv])
			var ub := _facility_button("%s ·%d建材" % [String(f.get("upgrade", {}).get("label", "升级")), up_cost], main.materials >= up_cost)
			ub.custom_minimum_size = Vector2(118, 0)
			# 车顶堡垒不走一键升级：打开第 5 格那张 Lv.N → Lv.N+1 大卡，看清楚三行数值再确认
			if id == "roof":
				ub.text = "查看 ·%d建材" % up_cost
				ub.disabled = false
				ub.pressed.connect(open_roof_card)
			else:
				ub.pressed.connect(main.facility_upgrade.bind(id))
			top.add_child(ub)
		else:
			var max_lab := _label("已满级", 13, TEXT_DIM)
			max_lab.custom_minimum_size = Vector2(64, 0)
			max_lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			max_lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			top.add_child(max_lab)
		col.add_child(top)
		# 第二行：动作明细 / 燃料上限
		if not act.is_empty():
			col.add_child(_label(_action_detail(main, act, lv), 13, TEXT_MAIN))
		elif f.has("fuel_cap"):
			var caps: Array = f["fuel_cap"]
			col.add_child(_label("当前燃料上限 %d" % int(caps[lv]), 13, TEXT_MAIN))
		elif f.has("detail"):
			var det: Array = f["detail"]
			var txt: String = String(det[mini(lv, det.size() - 1)])
			col.add_child(_label(txt, 13, TEXT_MAIN))
		facilities_rows.add_child(card)
		_facility_cards.append({"node": card, "id": id, "lv": lv, "maxlv": max_lv, "cost": up_cost})
	if _storage_panel != null and _storage_panel.visible:
		_refresh_storage()

## 左侧四圆钮：派遣开派遣卡，升级跳到对应设施卡，仓库看物资明细，任务开任务簿
func _on_facility_dot(kind: int) -> void:
	if kind == 5:
		if dispatch_panel_visible():
			close_dispatch_panel()
		else:
			open_dispatch_panel()
		return
	if kind == 2:
		_storage_panel.visible = not _storage_panel.visible
		if _storage_panel.visible:
			_dispatch_panel.visible = false
			_refresh_storage()
		return
	if kind == 3:
		set_quest_log_visible(true)
		return
	var main: Node = rv.main_node
	var target := -1
	var first_up := -1
	for i in _facility_cards.size():
		var c: Dictionary = _facility_cards[i]
		var lv := int(c["lv"])
		var maxlv := int(c["maxlv"])
		if lv >= maxlv - 1:
			continue
		if first_up < 0:
			first_up = i
		if kind == 0:
			if lv == 0:
				target = i
				break
		elif int(main.materials) >= int(c["cost"]):
			target = i
			break
	if kind == 0 and target < 0:
		toast("所有设施都已建造，下一步是升级")
		return
	if kind == 1 and target < 0:
		if first_up < 0:
			toast("全部设施已满级")
			return
		target = first_up
		toast("建材不够，先把能升的升了")
	_jump_to_facility_card(target)

## 滚到指定的设施卡并闪一下，避免玩家在一长串卡里翻
func _jump_to_facility_card(idx: int) -> void:
	if idx < 0 or idx >= _facility_cards.size():
		return
	var card: Control = _facility_cards[idx]["node"]
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_instance_valid(card):
		return
	if _fac_scroll != null:
		_fac_scroll.scroll_vertical = int(card.position.y)
	card.modulate = Color(1.35, 1.22, 0.95)
	var tw := create_tween()
	tw.tween_property(card, "modulate", Color(1, 1, 1), 0.9)

## 物资明细：查的是 main 的真实口径（负重按 WEIGHT_PER 折算，上限随队伍涨）
func _refresh_storage() -> void:
	for c in _storage_rows.get_children():
		c.queue_free()
	var main: Node = rv.main_node
	_storage_rows.add_child(_label("物资明细", 18, ACCENT))
	_storage_rows.add_child(_label(main.camp_upkeep_text(), 13, TEXT_DIM))
	var rows := [
		["食物", int(main.food)],
		["饮水", int(main.water)],
		["建材", int(main.materials)],
		["零件", int(main.parts)],
		["备弹", int(main.ammo_reserve)],
	]
	for r in rows:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 8)
		var k := _label(String(r[0]), 15, TEXT_MAIN)
		k.custom_minimum_size.x = 84
		line.add_child(k)
		var v := _label(str(int(r[1])), 15, ACCENT)
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(v)
		_storage_rows.add_child(line)
	var w := float(main.carry_weight())
	var cap := float(main.weight_cap())
	var over := w > cap
	var wl := _label("负重  %d/%d" % [int(w), int(cap)], 15, Color(0.86, 0.32, 0.26) if over else TEXT_MAIN)
	_storage_rows.add_child(wl)
	var hint := "超重：步行/冲刺掉速，且不许读条搜刮" if over else "未超重 · 队伍每多 1 人上限 +15"
	_storage_rows.add_child(_label(hint, 13, TEXT_DIM))

## 直接开/关物资明细（左侧"仓库"圆钮、截帧验收都走这里）
func show_storage_panel(v: bool) -> void:
	_storage_panel.visible = v
	if v:
		_refresh_storage()

# ---------- 派遣（参考图第 3 格那颗「派遣」圆钮打开的卡）----------
func dispatch_panel_visible() -> bool:
	return _dispatch_panel != null and _dispatch_panel.visible

func open_dispatch_panel() -> void:
	_dispatch_panel.visible = true
	# 和物资明细/车顶大卡同占右侧一列，开一个就关另一个
	_storage_panel.visible = false
	_roof_card.visible = false
	_refresh_dispatch()

func close_dispatch_panel() -> void:
	_dispatch_panel.visible = false

func refresh_dispatch_card() -> void:
	if dispatch_panel_visible():
		_refresh_dispatch()

func _refresh_dispatch() -> void:
	for c in _dispatch_rows.get_children():
		c.queue_free()
	var main: Node = rv.main_node
	var active: bool = main.dispatch_active()
	_dispatch_head.text = "派遣"
	var crew_n := int(main.crew)
	var crew_max := int(main.CREW_MAX)
	if active:
		var st: Dictionary = main.dispatch_state
		var left := maxi(0, int(ceil(float(st.get("dur", 0.0)) - float(st.get("t", 0.0)))))
		_dispatch_tip.text = "%s 正在外面 · 还剩 %d 秒 · 车上 %d/%d" % [
			String(st.get("name", "队友")), left, crew_n - 1, crew_max]
		_dispatch_bar.visible = true
		_dispatch_bar.value = float(main.dispatch_progress()) * 100.0
	else:
		_dispatch_tip.text = "车上 %d/%d 人 · 派一人出门，回来才有东西上桌" % [crew_n, crew_max]
		_dispatch_bar.visible = false
	if not main.parked:
		_dispatch_tip.text += "\n先驻车才能派人"
	for s in main.dispatch_sites():
		var sid := String(s.get("id", ""))
		var card := PanelContainer.new()
		var csb := StyleBoxFlat.new()
		csb.bg_color = Color(0.15, 0.12, 0.1, 0.85)
		csb.set_border_width_all(1)
		csb.border_color = Color(0.91, 0.53, 0.18, 0.28)
		csb.set_corner_radius_all(8)
		csb.content_margin_left = 10
		csb.content_margin_right = 10
		csb.content_margin_top = 7
		csb.content_margin_bottom = 7
		card.add_theme_stylebox_override("panel", csb)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 3)
		card.add_child(col)
		var top := HBoxContainer.new()
		top.add_theme_constant_override("separation", 8)
		var nm := _label(String(s.get("name", "")), 16, ACCENT)
		nm.custom_minimum_size = Vector2(102, 0)
		top.add_child(nm)
		var risk := float(s.get("risk", 0.2))
		if main.is_night():
			risk = minf(0.9, risk * 1.8)
		var rk := _label("风险 %d%%" % int(round(risk * 100.0)), 13,
			Color(0.86, 0.32, 0.26) if risk >= 0.35 else TEXT_DIM)
		rk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rk.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		top.add_child(rk)
		var why := String(main.dispatch_block_reason(sid))
		var b := _facility_button("派人去", why == "")
		b.custom_minimum_size = Vector2(74, 0)
		b.pressed.connect(main.dispatch_start.bind(sid))
		top.add_child(b)
		col.add_child(top)
		var desc := _label(String(s.get("desc", "")), 13, TEXT_DIM)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.custom_minimum_size.x = 250
		col.add_child(desc)
		var cost: Dictionary = s.get("cost", {})
		var yield_txt := []
		var names := {"food": "食物", "water": "饮水", "materials": "建材", "parts": "零件",
			"ammo": "备弹", "fuel": "燃料"}
		for k in (s.get("loot", {}) as Dictionary).keys():
			var r: Array = s["loot"][k]
			yield_txt.append("%s %d–%d" % [String(names.get(k, k)), int(r[0]), int(r[1])])
		col.add_child(_label("食物 %d · 水 %d · %d 秒  →  %s" % [
			int(cost.get("food", 0)), int(cost.get("water", 0)), int(s.get("secs", 0)),
			" · ".join(yield_txt)], 13, TEXT_MAIN))
		if why != "":
			col.add_child(_label(why, 12, Color(0.78, 0.55, 0.42)))
		_dispatch_rows.add_child(card)

## 拼接动作当前收益描述
func _action_detail(_main: Node, act: Dictionary, lv: int) -> String:
	var cost_parts := []
	if float(act.get("food", 0)) > 0:
		cost_parts.append("食物 -%d" % int(act["food"]))
	if float(act.get("water", 0)) > 0:
		cost_parts.append("水 -%d" % int(act["water"]))
	if float(act.get("parts", 0)) > 0:
		cost_parts.append("零件 -%d" % int(act["parts"]))
	cost_parts.append("%d 小时" % int(act.get("hours", 0)))
	var s := " · ".join(cost_parts)
	if act.has("fx_morale"):
		s += "  →  士气 +%d" % int((act["fx_morale"] as Array)[lv])
	if act.has("fx_dur"):
		s += "  →  车况 +%d" % int((act["fx_dur"] as Array)[lv])
	if act.has("fx_food"):
		s += "  →  食物 +%d" % int((act["fx_food"] as Array)[lv])
	if act.has("fx_parts"):
		s += "  →  零件 +%d" % int((act["fx_parts"] as Array)[lv])
	if act.has("fx_ammo"):
		s += "  →  子弹 +%d" % int((act["fx_ammo"] as Array)[lv])
	return s

func _facility_button(text: String, enabled: bool) -> Button:
	var b := Button.new()
	b.text = text
	b.disabled = not enabled
	b.add_theme_font_size_override("font_size", 14)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.17, 0.14, 0.12, 0.92)
	sb.set_border_width_all(1)
	sb.border_color = Color(0.91, 0.53, 0.18, 0.55 if enabled else 0.18)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 5
	sb.content_margin_bottom = 5
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", sb)
	b.add_theme_stylebox_override("disabled", sb)
	b.add_theme_color_override("font_color", TEXT_MAIN if enabled else TEXT_DIM)
	b.modulate = Color(1, 1, 1, 1 if enabled else 0.7)
	return b

## 第 5 格：车顶堡垒升级大卡。数值全部读 main 的真实系数（改平衡只改 main 的 roof_*_pct）
func open_roof_card() -> void:
	_roof_card.visible = true
	_refresh_roof_card()

func close_roof_card() -> void:
	if _roof_card != null:
		_roof_card.visible = false

func refresh_roof_card() -> void:
	if _roof_card != null and _roof_card.visible:
		_refresh_roof_card()

func _refresh_roof_card() -> void:
	for c in _roof_card_rows.get_children():
		c.queue_free()
	var main: Node = rv.main_node
	var f: Dictionary = {}
	for it in main.facilities_data.get("facilities", []):
		if String(it.get("id", "")) == "roof":
			f = it
			break
	if f.is_empty():
		return
	var lv := int(main.facility_levels.get("roof", 0))
	var max_lv := int(f.get("max_level", 4))
	var full := lv >= max_lv - 1
	var nx := mini(lv + 1, max_lv - 1)
	# 标题行 + 关闭
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	var t := _label("车顶堡垒", 20, ACCENT)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_child(t)
	head.add_child(_label("哨位掩体 · 车顶火力", 12, TEXT_DIM))
	var cls := _facility_button("关闭", true)
	cls.pressed.connect(close_roof_card)
	head.add_child(cls)
	_roof_card_rows.add_child(head)
	# 炮塔图标
	var icon_wrap := CenterContainer.new()
	_roof_card_icon = FacGlyph.new()
	_roof_card_icon.kind = 4
	_roof_card_icon.custom_minimum_size = Vector2(180, 104)
	_roof_card_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_wrap.add_child(_roof_card_icon)
	_roof_card_rows.add_child(icon_wrap)
	# 等级：Lv.N → Lv.N+1
	var lv_row := HBoxContainer.new()
	lv_row.alignment = BoxContainer.ALIGNMENT_CENTER
	lv_row.add_theme_constant_override("separation", 10)
	lv_row.add_child(_label("Lv.%d" % lv, 26, TEXT_MAIN))
	if full:
		lv_row.add_child(_label("已满级", 18, TEXT_DIM))
	else:
		lv_row.add_child(_label("→", 24, ACCENT))
		lv_row.add_child(_label("Lv.%d" % (lv + 1), 26, ACCENT))
	_roof_card_rows.add_child(lv_row)
	# 三行数值：当前 → 升级后（同一套百分比公式，减伤是负数所以不带 +）
	var stats := [
		["攻击力", "+%d%%" % main.roof_atk_pct(lv), "+%d%%" % main.roof_atk_pct(nx)],
		["射速", "+%d%%" % main.roof_rate_pct(lv), "+%d%%" % main.roof_rate_pct(nx)],
		["减伤", "%d%%" % main.roof_cover_pct(lv), "%d%%" % main.roof_cover_pct(nx)],
	]
	for s in stats:
		var row := HBoxContainer.new()
		var k := _label(String(s[0]), 15, TEXT_DIM)
		k.custom_minimum_size = Vector2(96, 0)
		row.add_child(k)
		var cur := _label(String(s[1]), 15, TEXT_DIM)
		cur.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cur.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(cur)
		if not full:
			row.add_child(_label("→", 15, TEXT_DIM))
			var val2 := _label(String(s[2]), 18, ACCENT)
			val2.custom_minimum_size = Vector2(72, 0)
			val2.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			row.add_child(val2)
		_roof_card_rows.add_child(row)
	# 说明 + 消耗
	_roof_card_tip = _label("", 12, TEXT_DIM)
	_roof_card_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_roof_card_rows.add_child(_roof_card_tip)
	# 升级按钮
	var cost := 0
	if not full:
		var costs: Array = f.get("upgrade", {}).get("materials", [])
		cost = int(costs[lv])
	var can: bool = (not full) and int(main.materials) >= cost
	_roof_card_up = Button.new()
	_roof_card_up.text = "已满级" if full else "升级 · %d 建材" % cost
	_roof_card_up.custom_minimum_size = Vector2(0, 46)
	_roof_card_up.add_theme_font_size_override("font_size", 18)
	var ub := StyleBoxFlat.new()
	ub.bg_color = Color(0.78, 0.44, 0.14, 0.96) if can else Color(0.24, 0.20, 0.17, 0.9)
	ub.set_border_width_all(2)
	ub.border_color = Color(1.0, 0.78, 0.34, 0.95) if can else Color(0.5, 0.44, 0.36, 0.5)
	ub.set_corner_radius_all(8)
	_roof_card_up.add_theme_stylebox_override("normal", ub)
	var ubh := ub.duplicate() as StyleBoxFlat
	ubh.bg_color = Color(0.88, 0.52, 0.18, 1.0) if can else ub.bg_color
	_roof_card_up.add_theme_stylebox_override("hover", ubh)
	_roof_card_up.add_theme_stylebox_override("pressed", ubh)
	_roof_card_up.add_theme_stylebox_override("disabled", ub)
	_roof_card_up.add_theme_color_override("font_color", Color(0.09, 0.07, 0.05) if can else TEXT_DIM)
	_roof_card_up.disabled = not can
	_roof_card_up.pressed.connect(func() -> void: rv.main_node.facility_upgrade("roof"))
	_roof_card_rows.add_child(_roof_card_up)
	# 提示文字：满级 / 建材不够 / 弹药提醒
	if full:
		_roof_card_tip.text = "车顶堡垒已升到顶：哨位攻击 +%d%%、射速 +%d%%、减伤 %d%%。" % [main.roof_atk_pct(lv), main.roof_rate_pct(lv), main.roof_cover_pct(lv)]
	elif not can:
		_roof_card_tip.text = "建材还差 %d，先去搜刮路边废车。" % maxi(0, cost - int(main.materials))
	else:
		_roof_card_tip.text = "升级后工事平台立刻补一段上去，回到车顶（T）就能站进新哨位。"
func set_crew(members: Array) -> void:
	for c in crew_rows.get_children():
		c.queue_free()
	if members.is_empty():
		crew_rows.add_child(_label("车上还没有同伴", 15, TEXT_DIM))
		return
	# 每行 72 头像 + 10 间距；内容高超 540 后固定面板高度，滚动查看
	crew_panel.offset_bottom = 70.0 + 24.0 + minf(members.size() * 82.0, 540.0)
	for i in members.size():
		var m: Dictionary = members[i]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var pic := TextureRect.new()
		pic.custom_minimum_size = Vector2(56, 72)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pic.clip_contents = true
		var path := "res://assets/portraits/" + String(m.get("avatar", "")).get_file()
		if ResourceLoader.exists(path):
			pic.texture = load(path)
		row.add_child(pic)
		var box := VBoxContainer.new()
		box.alignment = BoxContainer.ALIGNMENT_CENTER
		box.add_theme_constant_override("separation", 2)
		var name_row := HBoxContainer.new()
		name_row.add_theme_constant_override("separation", 8)
		name_row.add_child(_label(String(m.get("name", "")), 18, TEXT_MAIN))
		var hearts := 0
		if rv != null and rv.main_node != null:
			hearts = rv.main_node.bond_hearts(String(m.get("id", "")))
		name_row.add_child(_label("★".repeat(hearts) + "☆".repeat(3 - hearts), 15, ACCENT))
		box.add_child(name_row)
		# 岗位第一行：岗位上写清"这个位置到底给车带来什么"，不写就等于摆设
		var sid := String(m.get("id", ""))
		var role_name := "待岗"
		var role_bonus := "尚未指派岗位"
		if rv != null and rv.main_node != null:
			var rid := String(rv.main_node.role_id_of(sid))
			var rdef: Dictionary = rv.main_node.role_def(rid)
			role_name = String(rdef.get("name", "待岗"))
			role_bonus = String(rdef.get("bonus", role_bonus))
		box.add_child(_label("%s · %s" % [role_name, role_bonus], 13, ACCENT))
		var duty := "生活"
		if rv != null and rv.main_node != null and i < rv.main_node.crew_figures.size():
			duty = String(rv.main_node.crew_figures[i].get_meta("duty_label", "生活"))
		var fatigue := float(rv.main_node.crew_fatigue.get(sid, 0.0)) if rv != null and rv.main_node != null else 0.0
		var fatigue_label := _label("%s · %s · 疲劳 %d%%" % [String(m.get("skill", "")), duty, int(fatigue)], 13, TEXT_DIM)
		box.add_child(fatigue_label)
		# 换岗入口放在整行上（面板宽度已经吃紧，再塞按钮会溢出到面板外）
		row.mouse_filter = Control.MOUSE_FILTER_STOP
		row.gui_input.connect(func(ev: InputEvent) -> void:
			var pressed := false
			if ev is InputEventMouseButton:
				pressed = ev.pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT
			elif ev is InputEventScreenTouch:
				pressed = (ev as InputEventScreenTouch).pressed
			if pressed and rv != null and rv.main_node != null:
				rv.main_node.cycle_role(sid))
		row.set_meta("member_id", sid)
		row.set_meta("duty", duty)
		row.set_meta("role", role_name)
		row.set_meta("fatigue_label", fatigue_label)
		row.add_child(box)
		crew_rows.add_child(row)

func update_stats(main: Node3D) -> void:
	var ratio: float = main.durability / 100.0
	dur_fill.size.x = (BAR_W - 4.0) * ratio
	dur_fill.color = Color(0.75, 0.3, 0.2).lerp(Color(0.55, 0.8, 0.45), ratio)
	fuel_fill.size.x = (BAR_W - 4.0) * main.fuel / main.fuel_cap()
	var br: float = main.battery / main.battery_cap()
	battery_fill.size.x = (BAR_W - 4.0) * br
	battery_fill.color = Color(0.75, 0.3, 0.2).lerp(Color(0.30, 0.75, 0.85), br)
	var mr: float = main.morale / 100.0
	morale_fill.size.x = (BAR_W - 4.0) * mr
	morale_fill.color = Color(0.75, 0.3, 0.2).lerp(Color(0.91, 0.53, 0.18), mr)
	var wtot: float = main.carry_weight()
	var wcap: float = main.weight_cap()
	res_label.text = "食物 %d · 水 %d · 建材 %d · 零件 %d · 负重 %d/%d%s" % [int(main.food), int(main.water),
		int(main.materials), int(main.parts), int(wtot), int(wcap), " 超重" if wtot > wcap else ""]
	energy_label.text = "燃料 %d/%d · 电量 %d/%d · 弹 %d · 队 %d" % [int(main.fuel), int(main.fuel_cap()), int(main.battery), int(main.battery_cap()), int(main.ammo_reserve), main.crew]
	var h := int(main.hour)
	var m := int((main.hour - h) * 60.0)
	info_label.text = "里程 %.1f km · 第 %d 天 %02d:%02d%s" % [main.dist_km, main.day, h, m, " · 驻车中" if main.parked else ""]
	crew_drive_btn.visible = not main.crew_members.is_empty() and not main.combat_active
	crew_drive_btn.text = "自己开" if main.crew_driving else "队友开"
	if main.crew_driving and not main.parked:
		energy_label.text += " · %s代驾中" % String(main.crew_members[0].get("name", ""))
	var legs := PackedStringArray()
	for pl in main.next_places(3):
		legs.append("%s %.0fkm" % [pl[0], pl[1]])
	journey_label.text = " → ".join(legs)
	# ---------- 参考图 HUD 同步 ----------
	info_line.text = info_label.text
	_chip_labels[0].text = "%d" % int(main.food)
	_chip_labels[1].text = "%d" % int(main.water)
	_chip_labels[2].text = "%d" % int(main.materials)
	_chip_labels[3].text = "%d" % int(main.parts)
	_chip_labels[4].text = "%d" % int(main.ammo_reserve)
	var fr: float = clampf(main.fuel / maxf(main.fuel_cap(), 1.0), 0.0, 1.0)
	_fuel_bar.size.x = 190.0 * fr
	_fuel_txt.text = "%d/%d" % [int(main.fuel), int(main.fuel_cap())]
	_batt_bar.size.x = 190.0 * clampf(main.battery / maxf(main.battery_cap(), 1.0), 0.0, 1.0)
	_batt_txt.text = "%d/%d" % [int(main.battery), int(main.battery_cap())]
	_crew_txt.text = "队伍 %d/%d" % [int(main.crew), int(main.crew_cap())]
	var rapport: float = float(main.crew_avg_hearts())
	var pet_n: int = int(main.pets_rescued)
	# 副行末尾按需追加"宠物 N 只"与默契加成，宠物数量也是这辆车像家的证据
	var pet_tail := (" · 宠物 %d 只" % pet_n) if pet_n > 0 else ""
	if rapport > 0.05:
		_crew_sub.text = "士气 %d%% · 车厢 %d%% · 默契 +%d%%%s" % [
			int(main.morale), int(main.durability), int(round(rapport * 4.0)), pet_tail]
	else:
		_crew_sub.text = "士气 %d%% · 车厢 %d%%%s" % [int(main.morale), int(main.durability), pet_tail]
	if main.rv != null:
		_mini.rv_pos = main.rv.global_position
		_mini.heading = main.rv.rotation.y
		var map_pb: Node3D = main.get_player_body()
		var on_foot_map: bool = bool(main.get("combat_active")) and map_pb != null and int(map_pb.get("mode")) == 0
		_mini.on_foot = on_foot_map
		if on_foot_map:
			_mini.center_pos = map_pb.global_position
			_mini.player_heading = float(map_pb.get("aim_yaw"))
		else:
			_mini.center_pos = main.rv.global_position
			_mini.player_heading = main.rv.rotation.y
		_mini.road_center_x = main.road_x(_mini.center_pos.z)
		_mini.zombies = main.get("zombies")
		_mini.beacons = main.get_tree().get_nodes_in_group("branch_beacon")
		var nxt: Array = main.next_places(1)
		if not nxt.is_empty():
			obj_name.text = "前往 " + String(nxt[0][0])
			obj_dist.text = "距离 %.0f km" % float(nxt[0][1])
			# 目标点按里程换算到世界坐标（main 的 KMH_FACTOR），只用于小地图指向
			var oz: float = main.rv.global_position.z - float(nxt[0][1]) * 250.0
			_mini.obj_pos = Vector3(main.road_x(oz), 0.0, oz)
			_mini.obj_ok = true
		_mini.queue_redraw()
		var kmh: float = float(main.rv.speed_kmh)
		_speedo.kmh = kmh
		_speedo.queue_redraw()
		# 车厢视角（view_mode==2）下表盘无意义，让位给内饰视野
		var drv_view: bool = int(main.view_mode) != 2
		_speedo.visible = drv_view
		spd_num.visible = not main.parked
		spd_unit.visible = not main.parked
		spd_num.text = "%d" % int(absf(kmh))
	if crew_visible:
		for row in crew_rows.get_children():
			if not row.has_meta("fatigue_label"):
				continue
			var sid := String(row.get_meta("member_id", ""))
			var fatigue := int(main.crew_fatigue.get(sid, 0.0))
			(row.get_meta("fatigue_label") as Label).text = "%s · 疲劳 %d%%" % [String(row.get_meta("duty", "生活")), fatigue]

func set_weather(w: String) -> void:
	weather_label.text = "天气 " + {"clear": "晴", "rain": "雨", "heavy_rain": "大雨", "snow": "大雪", "fog": "雾"}.get(w, "晴")

func toast(msg: String, danger := false) -> void:
	toast_label.text = msg
	toast_label.add_theme_color_override("font_color", Color(1.0, 0.38, 0.18) if danger else ACCENT)
	if _toast_tween != null:
		_toast_tween.kill()
	toast_label.modulate.a = 1.0
	_toast_tween = create_tween()
	_toast_tween.tween_interval(1.4)
	_toast_tween.tween_property(toast_label, "modulate:a", 0.0, 0.6)

func show_game_over(main: Node3D) -> void:
	over_stats.text = "存活 %d 天 · 里程 %.1f km · 队伍 %d 人" % [main.day, main.dist_km, main.crew]
	over_root.visible = true

func show_victory(main: Node3D) -> void:
	victory_stats.text = "用时 %d 天 · 里程 %.1f km · 队伍 %d 人 · 最终士气 %.0f" % [main.day, main.dist_km, main.crew, main.morale]
	victory_root.visible = true

# ---------- 控件工厂 ----------
func _panel(pos: Vector2, p_size: Vector2) -> Panel:
	var p := Panel.new()
	p.position = pos
	p.size = p_size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.165, 0.137, 0.125, 0.78)
	sb.set_border_width_all(1)
	sb.border_color = Color(0.91, 0.53, 0.18, 0.45)
	sb.corner_radius_top_left = 8
	sb.corner_radius_top_right = 8
	sb.corner_radius_bottom_left = 8
	sb.corner_radius_bottom_right = 8
	p.add_theme_stylebox_override("panel", sb)
	return p

func _label(text: String, f_size: int, col: Color, pos := Vector2.ZERO) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", f_size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	return l

func _add_bar(panel: Control, pos: Vector2) -> ColorRect:
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.5)
	bg.position = pos
	bg.size = Vector2(BAR_W, 16)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(bg)
	var fill := ColorRect.new()
	fill.color = Color(0.55, 0.8, 0.45)
	fill.position = pos + Vector2(2, 2)
	fill.size = Vector2(BAR_W - 4, 12)
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(fill)
	return fill

func _touch_button(parent: Control, text: String, preset: int, rect: Rect2, action: String, fs := 22, no_scale := false) -> Button:
	var b := Button.new()
	b.text = text
	# 桌面端不显示触屏虚拟键：键盘/鼠标已覆盖同样操作，虚拟大按钮只会挡视野
	b.visible = _touch_ui
	# 手机上整组一起放大：只乘 k 不改相对间距，贴角的键仍然贴角
	# no_scale：手机专用键已经按最终尺寸排好（顶部菜单行），再乘一次会越界
	var k := TOUCH_SCALE if (_touch_ui and not no_scale) else 1.0
	b.set_anchors_preset(preset)
	b.offset_left = rect.position.x * k
	b.offset_top = rect.position.y * k
	b.offset_right = rect.end.x * k
	b.offset_bottom = rect.end.y * k
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.165, 0.137, 0.125, 0.6)
	sb.set_border_width_all(2)
	sb.border_color = Color(0.91, 0.53, 0.18, 0.55)
	sb.corner_radius_top_left = 14
	sb.corner_radius_top_right = 14
	sb.corner_radius_bottom_left = 14
	sb.corner_radius_bottom_right = 14
	b.add_theme_stylebox_override("normal", sb)
	var sbp: StyleBoxFlat = sb.duplicate()
	sbp.bg_color = Color(0.91, 0.53, 0.18, 0.35)
	b.add_theme_stylebox_override("pressed", sbp)
	b.add_theme_stylebox_override("hover", sb)
	b.add_theme_font_size_override("font_size", int(round(fs * k)))
	b.add_theme_color_override("font_color", TEXT_MAIN)
	b.button_down.connect(_on_btn_down.bind(action))
	b.button_up.connect(_on_btn_up.bind(action))
	parent.add_child(b)
	return b

## 细进度条（参考图里的燃料/电量胶囊条）：返回 fill 节点
func _bar_pair(parent: Control, pos: Vector2, w: float, col: Color) -> ColorRect:
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.55)
	bg.position = pos
	bg.size = Vector2(w, 10)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(bg)
	var fill := ColorRect.new()
	fill.color = col
	fill.position = pos + Vector2(2, 2)
	fill.size = Vector2(w - 4, 6)
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(fill)
	return fill

func _on_btn_down(action: String) -> void:
	match action:
		"view":
			if rv.main_node != null:
				rv.main_node.view_mode = (rv.main_node.view_mode + 1) % 3
				toast(["车外视角", "驾驶位视角 · 第一人称", "车厢视角 · 按住右键环顾"][rv.main_node.view_mode])
		"park":
			if rv.main_node != null:
				rv.main_node._toggle_park()
		"swapgun":
			if rv.main_node != null and rv.main_node.get_player_body() != null:
				rv.main_node.get_player_body().switch_gun_next()
		"fire":
			if rv.main_node != null and rv.main_node.get_player_body() != null:
				rv.main_node.get_player_body().press_fire()
		"reload":
			if rv.main_node != null and rv.main_node.get_player_body() != null:
				rv.main_node.get_player_body().reload()
		"grenade":
			if rv.main_node != null and rv.main_node.get_player_body() != null:
				rv.main_node.get_player_body().throw_grenade()
		"jump":
			if rv.main_node != null and rv.main_node.get_player_body() != null:
				rv.main_node.get_player_body().jump()
		"crouch":
			if rv.main_node != null and rv.main_node.get_player_body() != null:
				rv.main_node.get_player_body().toggle_crouch()
		"fps":
			if rv.main_node != null and rv.main_node.get_player_body() != null:
				rv.main_node.get_player_body().toggle_fps()
		"exitcombat":
			if rv.main_node != null:
				if rv.main_node.rv_walk_active:
					rv.main_node.end_rv_walk()
				else:
					rv.main_node.end_combat()
		"rvwalk":
			if rv.main_node != null:
				if rv.main_node.rv_walk_active:
					rv.main_node.end_rv_walk()
				else:
					rv.main_node.start_rv_walk()
		"crewdrive":
			if rv.main_node != null:
				rv.main_node.set_crew_driving(not rv.main_node.crew_driving)
		"sunroof":
			if rv.main_node != null:
				if rv.main_node.combat_active:
					rv.main_node.end_combat()
				else:
					rv.main_node.start_combat(1)
		"rvwalkroof":
			if rv.main_node != null:
				rv.main_node.start_combat(1)
		"exitveh":
			if rv.main_node != null and rv.main_node.parked and not rv.main_node.combat_active:
				rv.main_node.start_combat(0)
		"crew":
			crew_visible = not crew_visible
			crew_panel.visible = crew_visible
		"quest":
			if not story_root.visible:
				set_quest_log_visible(not quest_log_visible)
		"credits":
			set_credits_visible(not credits_root.visible)
		"fac":
			if rv.main_node != null and rv.main_node.parked:
				rv.main_node.set_facilities_ui(not rv.main_node.facilities_visible)
		"menu":
			# 手机没有 Esc：这里进暂停菜单（继续游戏 / 设置 / 存档说明）
			if rv.main_node != null:
				rv.main_node.open_pause_menu()

func _on_btn_up(action: String) -> void:
	match action:
		"fire":
			if rv.main_node != null and rv.main_node.get_player_body() != null:
				rv.main_node.get_player_body().release_fire()


# ---------- 参考图 HUD 自绘控件 ----------

## 圆形小地图：北向上、房车三角、红点敌人、琥珀菱形目标（目标出圈钉在边缘指方向）
## 好感度行首的小爱心：纯 _draw，两个圆 + 一个倒三角
class HeartIcon extends Control:
	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		var col := Color(0.96, 0.36, 0.34, 0.98)
		draw_circle(Vector2(w * 0.30, h * 0.34), w * 0.22, col)
		draw_circle(Vector2(w * 0.70, h * 0.34), w * 0.22, col)
		draw_colored_polygon(PackedVector2Array([
			Vector2(w * 0.09, h * 0.40),
			Vector2(w * 0.91, h * 0.40),
			Vector2(w * 0.50, h * 0.94)]), col)

## 参考图尸潮横幅左端的骷髅图标：纯 _draw 画，不依赖字体里有没有 ☠ 字形
class SkullIcon extends Control:
	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		var white := Color(1.0, 0.965, 0.93, 0.97)
		var dark := Color(0.34, 0.05, 0.04, 0.97)
		draw_circle(Vector2(w * 0.5, h * 0.43), w * 0.30, white)
		draw_rect(Rect2(w * 0.31, h * 0.50, w * 0.38, h * 0.26), white)
		draw_circle(Vector2(w * 0.39, h * 0.41), w * 0.095, dark)
		draw_circle(Vector2(w * 0.61, h * 0.41), w * 0.095, dark)
		draw_colored_polygon(PackedVector2Array([
			Vector2(w * 0.50, h * 0.52),
			Vector2(w * 0.45, h * 0.61),
			Vector2(w * 0.55, h * 0.61)]), dark)
		for i in 3:
			draw_rect(Rect2(w * (0.35 + float(i) * 0.11), h * 0.63, w * 0.035, h * 0.13), dark)

## 参考图右下角的圆形弹药按钮：深色圆盘 + 金边 + 弹头 + 按余弹走的金弧
class AmmoDisc extends Control:
	var ratio := 1.0
	func _draw() -> void:
		var c: Vector2 = size * 0.5
		var r: float = minf(size.x, size.y) * 0.5 - 3.0
		draw_circle(c, r, Color(0.055, 0.06, 0.07, 0.62))
		draw_arc(c, r, 0.0, TAU, 64, Color(0.90, 0.69, 0.26, 0.82), 2.2, true)
		var brass := Color(0.87, 0.73, 0.37, 0.96)
		draw_rect(Rect2(c.x - r * 0.16, c.y - r * 0.04, r * 0.32, r * 0.44), brass)
		draw_rect(Rect2(c.x - r * 0.21, c.y + r * 0.38, r * 0.42, r * 0.09), Color(0.66, 0.53, 0.26, 0.96))
		draw_colored_polygon(PackedVector2Array([
			Vector2(c.x - r * 0.16, c.y - r * 0.04),
			Vector2(c.x + r * 0.16, c.y - r * 0.04),
			Vector2(c.x, c.y - r * 0.50)]), brass)
		if ratio < 0.999:
			draw_arc(c, r - 5.5, -PI * 0.5, -PI * 0.5 + TAU * clampf(ratio, 0.0, 1.0), 48, Color(0.95, 0.53, 0.20, 0.92), 3.0, true)

class Minimap extends Control:
	var rv_pos := Vector3.ZERO
	var center_pos := Vector3.ZERO
	var heading := 0.0
	var player_heading := 0.0
	var on_foot := false
	var road_center_x := 0.0
	var obj_pos := Vector3.ZERO
	var obj_ok := false
	var zombies: Array = []
	var beacons: Array = []
	const RNG_M := 130.0
	const BEACON_RANGE := 230.0

	func _draw() -> void:
		var c: Vector2 = size * 0.5
		var r: float = minf(size.x, size.y) * 0.5 - 3.0
		draw_circle(c, r, Color(0.05, 0.06, 0.07, 0.76))
		for i in range(1, 4):
			draw_arc(c, r * float(i) / 4.0, 0.0, TAU, 40, Color(1, 1, 1, 0.05), 1.0, true)
		draw_line(c - Vector2(r, 0), c + Vector2(r, 0), Color(1, 1, 1, 0.07), 1.0)
		draw_line(c - Vector2(0, r), c + Vector2(0, r), Color(1, 1, 1, 0.07), 1.0)
		# 主路：世界 -z 是前方，屏幕竖直向上；步行离路后按玩家横坐标平移简化路面。
		var road_sx := clampf((road_center_x - center_pos.x) / RNG_M * r, -r * 0.9, r * 0.9)
		draw_line(c + Vector2(road_sx, -r * 0.95), c + Vector2(road_sx, r * 0.95), Color(0.66, 0.62, 0.54, 0.30), 7.0)
		for z in zombies:
			if not is_instance_valid(z):
				continue
			var d: Vector3 = (z as Node3D).global_position - center_pos
			var p := Vector2(d.x, d.z) / RNG_M * r
			if p.length() > r - 2.0:
				continue
			draw_circle(c + p, 2.6, Color(0.88, 0.24, 0.18, 0.95))
		for beacon in beacons:
			if not is_instance_valid(beacon):
				continue
			var bd: Vector3 = (beacon as Node3D).global_position - center_pos
			var map_v := Vector2(bd.x, bd.z)
			if map_v.length() > BEACON_RANGE:
				continue
			var bp := map_v / RNG_M * r
			if bp.length() > r - 7.0:
				bp = bp.normalized() * (r - 7.0)
			var depleted: bool = beacon.has_meta("depleted") and bool(beacon.get_meta("depleted"))
			var beacon_col := Color(0.46, 0.44, 0.40, 0.72) if depleted else Color(1.0, 0.63, 0.20, 0.98)
			draw_circle(c + bp, 4.1, Color(0.08, 0.06, 0.04, 0.82))
			if depleted:
				draw_arc(c + bp, 2.7, 0.0, TAU, 20, beacon_col, 1.5, true)
				draw_circle(c + bp, 1.0, beacon_col)
			elif beacon.has_meta("loop") and bool(beacon.get_meta("loop")):
				draw_arc(c + bp, 2.7, 0.0, TAU, 20, beacon_col, 1.7, true)
			else:
				draw_circle(c + bp, 2.5, beacon_col)
		if obj_ok:
			var od: Vector3 = obj_pos - center_pos
			var op := Vector2(od.x, od.z) / RNG_M * r
			if op.length() > r - 9.0:
				op = op.normalized() * (r - 9.0)
			var s := 6.5
			draw_colored_polygon(PackedVector2Array([
				c + op + Vector2(0, -s), c + op + Vector2(s, 0),
				c + op + Vector2(0, s), c + op + Vector2(-s, 0)]), Color(1.0, 0.78, 0.2))
		if on_foot:
			# 步行时中心是玩家；房车用冷色俯视车形标出，边缘钳制避免开出雷达圆。
			var rv_d: Vector3 = rv_pos - center_pos
			var rp := Vector2(rv_d.x, rv_d.z) / RNG_M * r
			var rv_edge := r - 8.0
			if rp.length() > rv_edge:
				rp = rp.normalized() * rv_edge
			var rv_map_col := Color(0.62, 0.82, 0.92, 0.98)
			draw_set_transform(c + rp, heading, Vector2.ONE)
			draw_rect(Rect2(-3.3, -5.6, 6.6, 11.2), Color(0.04, 0.08, 0.10, 0.94), true)
			draw_rect(Rect2(-3.3, -5.6, 6.6, 11.2), rv_map_col, false, 1.4)
			draw_line(Vector2(-2.2, -2.9), Vector2(2.2, -2.9), rv_map_col, 1.1)
			draw_line(Vector2(-2.2, 2.7), Vector2(2.2, 2.7), Color(0.62, 0.82, 0.92, 0.55), 1.0)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var arrow_heading := player_heading if on_foot else heading
		var f := Vector2(sin(arrow_heading), -cos(arrow_heading))
		var rt := Vector2(f.y, -f.x)
		draw_colored_polygon(PackedVector2Array([
			c + f * 9.0, c - f * 5.0 + rt * 6.0, c - f * 5.0 - rt * 6.0]), Color(0.96, 0.95, 0.9))
		draw_arc(c, r, 0.0, TAU, 56, Color(0.91, 0.53, 0.18, 0.55), 2.0, true)

## 速度表盘：270° 刻度弧 + 进度弧 + 指针，数字用叠加 Label
class Speedo extends Control:
	var kmh := 0.0
	const SWEEP := PI * 1.5
	const START := PI * 0.75

	func _draw() -> void:
		var c: Vector2 = size * 0.5
		var r: float = minf(size.x, size.y) * 0.5 - 10.0
		draw_arc(c, r, START, START + SWEEP, 64, Color(0.10, 0.105, 0.115, 0.88), 13.0, true)
		for i in 11:
			var a: float = START + SWEEP * float(i) / 10.0
			var v := Vector2(cos(a), sin(a))
			draw_line(c + v * (r - 13.0), c + v * (r - 6.0), Color(1, 1, 1, 0.34), 2.0, true)
		var k: float = clampf(kmh / 120.0, 0.0, 1.0)
		if k > 0.001:
			draw_arc(c, r, START, START + SWEEP * k, 48, Color(0.93, 0.94, 0.96, 0.92), 13.0, true)
		var a2: float = START + SWEEP * k
		draw_line(c, c + Vector2(cos(a2), sin(a2)) * (r - 8.0), Color(0.95, 0.55, 0.2), 3.0, true)
		draw_circle(c, 5.0, Color(0.95, 0.55, 0.2))

## 尸潮横幅：红字闪入 → 停留 → 淡出
## 截帧验收用：不做淡入淡出，直接把横幅摆到满不透明度
func force_horde_banner(text: String = "尸潮来袭！") -> void:
	horde_label.text = text
	var need: float = horde_label.get_minimum_size().x
	var w: float = maxf(184.0, need + 76.0)
	_horde_panel.offset_left = -w * 0.5
	_horde_panel.offset_right = w * 0.5
	horde_label.size = Vector2(need + 2.0, 30.0)
	if _horde_tween != null:
		_horde_tween.kill()
	_horde_panel.pivot_offset = Vector2(w * 0.5, 23.0)
	_horde_panel.scale = Vector2.ONE
	_horde_panel.modulate.a = 1.0

func show_horde(text: String = "尸潮来袭！") -> void:
	horde_label.text = text
	var need: float = horde_label.get_minimum_size().x
	var w: float = maxf(184.0, need + 76.0)
	_horde_panel.offset_left = -w * 0.5
	_horde_panel.offset_right = w * 0.5
	horde_label.size = Vector2(need + 2.0, 30.0)
	if _horde_tween != null:
		_horde_tween.kill()
	_horde_panel.modulate.a = 0.0
	_horde_panel.pivot_offset = Vector2(w * 0.5, 23.0)
	_horde_panel.scale = Vector2(1.18, 1.18)
	_horde_tween = create_tween()
	_horde_tween.tween_property(_horde_panel, "modulate:a", 1.0, 0.18)
	_horde_tween.parallel().tween_property(_horde_panel, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK)
	_horde_tween.tween_interval(2.2)
	_horde_tween.tween_property(_horde_panel, "modulate:a", 0.0, 0.6)
