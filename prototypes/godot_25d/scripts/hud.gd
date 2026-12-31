extends Node2D

const W := 1280.0
const H := 720.0
const GOLD := Color("#e8c886")
const TEXT := Color("#eef3e7")
const MUTED := Color("#9db3a7")
const DANGER := Color("#e0654a")

var main
var combat := false
var dusk := false
var clock := 0.0
var _font: SystemFont
var _bold: SystemFont

func _ready() -> void:
	_font = SystemFont.new()
	_font.font_names = PackedStringArray(["Microsoft YaHei UI", "Segoe UI", "Noto Sans SC"])
	_font.font_weight = 400
	_bold = SystemFont.new()
	_bold.font_names = _font.font_names
	_bold.font_weight = 700

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	if main == null:
		return
	_draw_brand()
	_draw_time()
	if combat:
		_draw_objective()
	else:
		_draw_compass()
		if bool(main.junction_prompt):
			_draw_route_choice()
	_draw_status()
	_draw_hints()
	_draw_badge()

func _draw_brand() -> void:
	var rect := Rect2(26, 22, 366, 78)
	_panel(rect, 12, 0.80)
	draw_rect(Rect2(26, 34, 4, 54), GOLD)
	var pips := 3
	for i in range(pips):
		_ellipse(Vector2(48 + i * 13, 40), Vector2(4.5, 4.5), Color(GOLD, 0.9 - i * 0.22))
	_text_bold("末世：我要当救世主", Vector2(46, 68), 23, TEXT)
	_text("公路巡航 · 第 1 天     2.5D 视觉小样", Vector2(47, 90), 13, MUTED)

func _draw_time() -> void:
	var rect := Rect2(1034, 22, 220, 54)
	_panel(rect, 12, 0.74)
	var icon := Vector2(1059, 49)
	if dusk:
		draw_circle(icon, 9.0, Color("#ffcf8d"))
		draw_circle(icon + Vector2(4, -3), 8.0, Color(0.06, 0.10, 0.10, 0.85))
	else:
		draw_circle(icon, 7.0, Color("#ffe089"))
		for i in range(8):
			var ang := i * TAU / 8.0
			draw_line(icon + Vector2(cos(ang), sin(ang)) * 10.0,
				icon + Vector2(cos(ang), sin(ang)) * 14.0, Color("#ffe089"), 1.8)
	_text_bold("黄昏 18:30" if dusk else "正午 12:00", Vector2(1080, 52), 19, Color("#ffe6bd") if dusk else Color("#eaf4e0"))
	_text("晴 · 微风", Vector2(1081, 69), 12, Color(MUTED, 0.9))

func _draw_compass() -> void:
	var rect := Rect2(486, 22, 308, 46)
	_panel(rect, 12, 0.56)
	var cx := rect.position.x + rect.size.x * 0.5
	var heading := fposmod(rad_to_deg(float(main.heading_now)), 360.0)
	for deg in range(0, 360, 15):
		var delta := fposmod(float(deg) - heading + 180.0, 360.0) - 180.0
		var x := cx + delta * 2.0
		if x < rect.position.x + 10.0 or x > rect.end.x - 10.0:
			continue
		var major := deg % 90 == 0
		var mid := deg % 45 == 0
		var h := 8.0 if major else (4.5 if mid else 2.5)
		draw_line(Vector2(x, rect.position.y + 10), Vector2(x, rect.position.y + 10 + h),
			Color(1, 1, 1, 0.48 if major else 0.22), 1.0)
		if major:
			var label: String = String(["N", "E", "S", "W"][int(deg / 90)])
			_text_bold(label, Vector2(x - 4.5, rect.position.y + 33), 13,
				Color("#ffe3a8") if label == "N" else TEXT)
		elif mid:
			_text(str(deg), Vector2(x - 7.5, rect.position.y + 27), 9, Color(MUTED, 0.7))
	draw_colored_polygon(PackedVector2Array([
		Vector2(cx, rect.position.y + 34), Vector2(cx - 4.5, rect.position.y + 41), Vector2(cx + 4.5, rect.position.y + 41),
	]), GOLD)
	draw_rect(Rect2(cx - 0.5, rect.position.y + 34, 1.0, 8.0), Color(GOLD, 0.7))

func _draw_route_choice() -> void:
	var rect := Rect2(396, 82, 488, 84)
	_panel(rect, 12, 0.78, GOLD)
	_text_bold("前方路口 %d m · 选择行进方向" % int(maxf(0.0, float(main.junction_dist))), Vector2(420, 106), 15, TEXT)
	var labels := ["左转 · 老城区", "直行 · 商业区", "右转 · 工业区"]
	for i in range(3):
		var x := 420.0 + i * 152.0
		_keycap(Vector2(x, 122), str(i + 1), 20.0)
		_text(labels[i], Vector2(x + 28, 139), 12, Color("#ffe3a8") if i == 1 else MUTED)

func _draw_objective() -> void:
	var rect := Rect2(452, 20, 372, 44)
	_panel(rect, 10, 0.78, DANGER)
	draw_circle(Vector2(476, 42), 9.0, Color(DANGER, 0.9))
	_text_bold("!", Vector2(473, 48), 15, Color("#161010"))
	_text_bold("尸群接近 · 保护房车", Vector2(495, 48), 17, Color("#ffd9c6"))
	var info := "AK 步枪 · 剩余 24 发"
	var ammo := 24
	if main != null:
		ammo = int(main.ammo)
		if float(main.reload_timer) > 0.0:
			info = "AK 步枪 · 换弹中…"
		else:
			info = "AK 步枪 · 剩余 %d 发" % ammo
	_text(info, Vector2(676, 47), 13, Color(1.0, 0.86, 0.76, 0.85))

func _draw_status() -> void:
	var rect := Rect2(26, 604, 262, 84)
	_panel(rect, 12, 0.78)
	if combat:
		_text_bold("AK 步枪", Vector2(46, 636), 19, TEXT)
		_text("威胁等级", Vector2(46, 660), 13, MUTED)
		for i in range(4):
			draw_rect(Rect2(112 + i * 17, 651, 12, 9), Color(DANGER, 0.9 - i * 0.16))
		var ammo := 24
		if main != null:
			ammo = int(main.ammo)
		for i in range(24):
			var on := i < ammo
			var col := Color(GOLD, 0.9) if on else Color(1, 1, 1, 0.10)
			var bx := 46.0 + i * 8.8
			draw_rect(Rect2(bx, 676, 3.4, 9), col)
			draw_rect(Rect2(bx + 1.0, 674, 1.4, 2), col)
	else:
		_text_bold("巡航 49 km/h", Vector2(46, 636), 19, TEXT)
		if main != null:
			var km := 1284.0 + float(main.travel) * 0.001
			_text("%.1f km" % km, Vector2(222, 636), 12, Color(MUTED, 0.9))
		_text("车况", Vector2(46, 661), 13, MUTED)
		_bar(Vector2(84, 654), 176.0, 0.86, Color("#8fc46a"))
		_text("燃料", Vector2(46, 682), 13, MUTED)
		_bar(Vector2(84, 675), 176.0, 0.62, Color("#e0b45f"))

func _bar(pos: Vector2, width: float, value: float, color: Color) -> void:
	draw_rect(Rect2(pos, Vector2(width, 6)), Color(1, 1, 1, 0.12))
	draw_rect(Rect2(pos, Vector2(width * value, 6)), color)

func _draw_hints() -> void:
	var rect := Rect2(430, 664, 420, 38)
	_panel(rect, 9, 0.7)
	_keycap(Vector2(448, 674), "空格", 40.0)
	_text("下车 / 返回", Vector2(494, 691), 13, MUTED)
	_keycap(Vector2(590, 674), "T", 20.0)
	_text("光照", Vector2(616, 691), 13, MUTED)
	_keycap(Vector2(668, 674), "左键", 40.0)
	_text("射击", Vector2(714, 691), 13, MUTED)
	_text("Esc 退出", Vector2(790, 691), 12, Color(MUTED, 0.7))

func _draw_badge() -> void:
	var rect := Rect2(1082, 586, 172, 106)
	_panel(rect, 10, 0.60)
	_text(String(main.current_region), Vector2(1098, 608), 12, Color("#ffe3a8"))
	_text("N", Vector2(1234, 608), 10, Color(MUTED, 0.8))
	var center := Vector2(1168, 652)
	var pmap: Vector2 = main.player_map
	var inner := rect.grow(-6.0)
	var pts := PackedVector2Array()
	for wp in main.map_pts:
		pts.append(center + (wp - pmap) * 0.30)
	for i in range(pts.size() - 1):
		if not inner.has_point(pts[i]) and not inner.has_point(pts[i + 1]):
			continue
		draw_line(pts[i], pts[i + 1], Color(GOLD, 0.72), 1.8, true)
	var jp := center + (Vector2(main.junction_map) - pmap) * 0.30
	if inner.has_point(jp):
		draw_circle(jp, 3.0, Color("#e0654a"))
	draw_circle(center, 4.4, Color(0.10, 0.14, 0.12, 0.9))
	draw_circle(center, 2.8, Color("#ffd98a"))
	_text("自由路网", Vector2(1098, 684), 10, Color(MUTED, 0.75))

func _keycap(pos: Vector2, label: String, width: float) -> void:
	var rect := Rect2(pos, Vector2(width, 22))
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.16, 0.24, 0.24, 0.92)
	style.corner_radius_top_left = 5
	style.corner_radius_top_right = 5
	style.corner_radius_bottom_left = 5
	style.corner_radius_bottom_right = 5
	style.border_width_bottom = 2
	style.border_color = Color(0.06, 0.09, 0.09, 0.9)
	draw_style_box(style, rect)
	draw_rect(Rect2(pos.x + 1, pos.y + 1, width - 2, 1), Color(1, 1, 1, 0.16))
	var size := 11
	var text_w := _bold.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	draw_string(_bold, Vector2(pos.x + (width - text_w) * 0.5, pos.y + 15), label,
		HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0.92, 0.95, 0.9))

func _panel(rect: Rect2, radius: int, alpha: float, accent: Color = GOLD) -> void:
	var shadow := StyleBoxFlat.new()
	shadow.bg_color = Color(0.02, 0.05, 0.05, alpha * 0.5)
	shadow.corner_radius_top_left = radius
	shadow.corner_radius_top_right = radius
	shadow.corner_radius_bottom_left = radius
	shadow.corner_radius_bottom_right = radius
	draw_style_box(shadow, Rect2(rect.position + Vector2(0, 3), rect.size))
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.045, 0.085, 0.09, alpha)
	style.corner_radius_top_left = radius
	style.corner_radius_top_right = radius
	style.corner_radius_bottom_left = radius
	style.corner_radius_bottom_right = radius
	style.border_width_left = 1
	style.border_width_right = 1
	style.border_width_top = 1
	style.border_width_bottom = 1
	style.border_color = Color(accent, 0.22)
	draw_style_box(style, rect)
	draw_rect(Rect2(rect.position + Vector2(radius, 1), Vector2(rect.size.x - radius * 2, 1)), Color(1, 1, 1, 0.10))

func _text(text: String, pos: Vector2, size: int, color: Color) -> void:
	draw_string(_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

func _text_bold(text: String, pos: Vector2, size: int, color: Color) -> void:
	draw_string(_bold, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

func _ellipse(center: Vector2, radius: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i in range(20):
		var a := i * TAU / 20.0
		points.append(center + Vector2(cos(a) * radius.x, sin(a) * radius.y))
	draw_colored_polygon(points, color)
