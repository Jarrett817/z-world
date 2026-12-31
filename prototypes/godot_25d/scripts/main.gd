extends Node2D

const W := 1280.0
const H := 720.0
const HORIZON := 196.0
const FAR := 340.0
const FOCAL := 58.0
const Q_FAR := 1.0 / (1.0 + FAR / FOCAL)
const NEAR_PPM_DRIVE := 64.0
const NEAR_PPM_COMBAT := 78.0
const ROAD_HALF := 6.0
const RAIL_X := 6.9

const TEX := {
	"rv": preload("res://assets/rv.png"),
	"hero": preload("res://assets/hero.png"),
	"zombie_0": preload("res://assets/zombie_0.png"),
	"zombie_1": preload("res://assets/zombie_1.png"),
	"zombie_2": preload("res://assets/zombie_2.png"),
	"zombie_3": preload("res://assets/zombie_3.png"),
	"zombie_atk": preload("res://assets/zombie_atk.png"),
	"zombieb_0": preload("res://assets/zombieb_0.png"),
	"zombieb_1": preload("res://assets/zombieb_1.png"),
	"zombieb_atk": preload("res://assets/zombieb_atk.png"),
	"brute_0": preload("res://assets/brute_0.png"),
	"brute_1": preload("res://assets/brute_1.png"),
	"brute_atk": preload("res://assets/brute_atk.png"),
	"crawler_0": preload("res://assets/crawler_0.png"),
	"crawler_1": preload("res://assets/crawler_1.png"),
	"crawler_atk": preload("res://assets/crawler_atk.png"),
	"tree": preload("res://assets/tree.png"),
	"bush": preload("res://assets/bush.png"),
	"bush_flower": preload("res://assets/bush_flower.png"),
	"rock": preload("res://assets/rock.png"),
	"building_a": preload("res://assets/building_a.png"),
	"building_b": preload("res://assets/building_b.png"),
	"building_c": preload("res://assets/building_c.png"),
	"building_d": preload("res://assets/building_d.png"),
	"wreck": preload("res://assets/wreck.png"),
	"barriers": preload("res://assets/barriers.png"),
	"junk": preload("res://assets/junk.png"),
	"pickup_truck": preload("res://assets/pickup_truck.png"),
	"sports_car": preload("res://assets/sports_car.png"),
	"van": preload("res://assets/van.png"),
	"bus": preload("res://assets/bus.png"),
	"car": preload("res://assets/car.png"),
	"container_green": preload("res://assets/container_green.png"),
	"container_red": preload("res://assets/container_red.png"),
	"cinder_block": preload("res://assets/cinder_block.png"),
	"barrel": preload("res://assets/barrel.png"),
	"wheels_stack": preload("res://assets/wheels_stack.png"),
	"traffic_barrier": preload("res://assets/traffic_barrier.png"),
	"plastic_barrier": preload("res://assets/plastic_barrier.png"),
	"pallet_broken": preload("res://assets/pallet_broken.png"),
	"pipes": preload("res://assets/pipes.png"),
	"trash_bags": preload("res://assets/trash_bags.png"),
	"metal_fence": preload("res://assets/metal_fence.png"),
	"rocks": preload("res://assets/rocks.png"),
	"traffic_light": preload("res://assets/traffic_light.png"),
	"traffic_cone": preload("res://assets/traffic_cone.png"),
	"fire_hydrant": preload("res://assets/fire_hydrant.png"),
}

const SINK := {
	"rv": 0.42, "wreck": 0.16, "barriers": 0.06, "junk": 0.1, "building_a": 0.0, "building_b": 0.0,
	"tree": 0.04, "bush": 0.05, "bush_flower": 0.05, "rock": 0.06,
	"pickup_truck": 0.06, "sports_car": 0.05, "van": 0.06, "bus": 0.07, "car": 0.05,
	"container_green": 0.05, "container_red": 0.05, "cinder_block": 0.03, "barrel": 0.03,
	"wheels_stack": 0.03, "traffic_barrier": 0.04, "plastic_barrier": 0.04, "pallet_broken": 0.02,
	"pipes": 0.03, "trash_bags": 0.03, "metal_fence": 0.04, "rocks": 0.04,
	"traffic_light": 0.02, "traffic_cone": 0.02, "fire_hydrant": 0.02,
}

const SHADOW := {
	"rv": Vector2(4.1, 1.05),
	"hero": Vector2(0.5, 0.18),
	"zombie": Vector2(0.48, 0.19),
	"brute": Vector2(0.88, 0.28),
	"crawler": Vector2(1.05, 0.30),
	"tree": Vector2(1.7, 0.55),
	"bush": Vector2(1.05, 0.36),
	"rock": Vector2(0.68, 0.28),
	"wreck": Vector2(2.1, 0.66),
	"barriers": Vector2(2.2, 0.5),
	"junk": Vector2(2.2, 0.68),
	"building_a": Vector2(8.5, 2.6),
	"building_b": Vector2(6.0, 2.0),
	"building_c": Vector2(6.5, 2.2),
	"building_d": Vector2(4.4, 1.6),
	"pickup_truck": Vector2(2.7, 0.7),
	"sports_car": Vector2(2.4, 0.65),
	"van": Vector2(2.9, 0.72),
	"bus": Vector2(4.3, 0.9),
	"car": Vector2(2.3, 0.65),
	"container_green": Vector2(3.3, 0.8),
	"container_red": Vector2(3.3, 0.8),
	"cinder_block": Vector2(1.1, 0.32),
	"barrel": Vector2(0.75, 0.26),
	"wheels_stack": Vector2(0.95, 0.3),
	"traffic_barrier": Vector2(2.5, 0.6),
	"plastic_barrier": Vector2(2.3, 0.55),
	"pallet_broken": Vector2(1.5, 0.4),
	"pipes": Vector2(1.7, 0.42),
	"trash_bags": Vector2(1.05, 0.3),
	"metal_fence": Vector2(2.7, 0.5),
	"rocks": Vector2(1.7, 0.5),
	"traffic_light": Vector2(0.6, 0.2),
	"traffic_cone": Vector2(0.5, 0.18),
	"fire_hydrant": Vector2(0.5, 0.2),
}

var meta: Dictionary
var objects: Array[Dictionary] = []
var road_marks: Array[Dictionary] = []
var ground_marks: Array[Dictionary] = []
var ground_patches: Array[Dictionary] = []
var enemies: Array[Dictionary] = []
var travel := 0.0
var clock := 0.0
var near_ppm := NEAR_PPM_DRIVE
var combat := false
var dusk := false
var dusk_mix := 0.0
var shot_path := ""
var shot_elapsed := 0.0
var saving := false
var capture_mode := 0
var shake := Vector2.ZERO
var shake_power := 0.0
var fire_clock := 99.0
var fire_target := 0
var hero_recoil := 0.0
var ammo := 24
var reload_timer := 0.0
var hud
var _shadow_tex: ImageTexture
var _grain_grass: ImageTexture
var _asphalt: Array[Vector4] = []
var segs: Array[Dictionary] = []
var seg_start: Array[float] = []
var seg_head: Array[float] = []
var seg_pos: Array[Vector2] = []
var undecided_turn := -1
var next_turn_idx := 1
var heading_now := 0.0
var current_region := "郊区公路"
var junction_dist := 999.0
var junction_prompt := false
var map_pts := PackedVector2Array()
var player_map := Vector2.ZERO
var junction_map := Vector2.ZERO
var _lat := PackedFloat32Array()
var _force_route := -1
var _fx_mat: ShaderMaterial
var _rng := RandomNumberGenerator.new()
var _flash_strength := 0.0
var _amb := {"active": true, "depth": 75.0, "x": -3.45, "kind": "van", "timer": 13.0}
var _bird: Array[Dictionary] = []

func _ready() -> void:
	_rng.seed = 90210
	meta = JSON.parse_string(FileAccess.get_file_as_string("res://assets/sprites.json"))
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			shot_path = arg.trim_prefix("--shot=")
		elif arg == "--combat":
			combat = true
			capture_mode = 1
		elif arg == "--dusk":
			dusk = true
			dusk_mix = 1.0
		elif arg == "--route=left":
			_force_route = 0
		elif arg == "--route=right":
			_force_route = 2
	_shadow_tex = _build_shadow_texture()
	_grain_grass = _build_grass_texture()
	_build_asphalt()
	_init_route()
	if _force_route >= 0:
		_choose_branch(_force_route)
	_update_route()
	_build_world()
	_add_post_fx()
	hud = preload("res://scripts/hud.gd").new()
	var layer := CanvasLayer.new()
	layer.layer = 3
	add_child(layer)
	layer.add_child(hud)
	hud.main = self

func _build_shadow_texture() -> ImageTexture:
	var n := 96
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var d := Vector2((x + 0.5) / n * 2.0 - 1.0, (y + 0.5) / n * 2.0 - 1.0).length()
			var a := clampf(1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(0, 0, 0, a * a * (3.0 - 2.0 * a)))
	return ImageTexture.create_from_image(img)

func _build_grass_texture() -> ImageTexture:
	var n := 256
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7717
	for i in range(3200):
		var x := rng.randi_range(0, n - 1)
		var y := rng.randi_range(0, n - 1)
		var r := rng.randf()
		var col: Color
		if r > 0.58:
			col = Color(0.08, 0.18, 0.06, rng.randf_range(0.12, 0.30))
		elif r > 0.26:
			col = Color(0.42, 0.54, 0.24, rng.randf_range(0.10, 0.22))
		else:
			col = Color(0.70, 0.74, 0.44, rng.randf_range(0.03, 0.09))
		img.set_pixel(x, y, col)
		if i % 5 == 0:
			for k in range(2):
				img.set_pixel(x, (y + k) % n, Color(0.11, 0.22, 0.07, 0.14))
	return ImageTexture.create_from_image(img)

func _build_asphalt() -> void:
	_asphalt.clear()
	for i in range(950):
		var x := _rng.randf_range(-5.85, 5.85)
		var d := _rng.randf_range(1.5, FAR)
		var sz := _rng.randf_range(0.015, 0.07)
		_asphalt.append(Vector4(x, d, sz, _rng.randf()))
	_asphalt.sort_custom(func(a: Vector4, b: Vector4) -> bool: return a.y > b.y)

func _add_post_fx() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 2
	add_child(layer)
	var copy := BackBufferCopy.new()
	copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	layer.add_child(copy)
	var rect := ColorRect.new()
	rect.size = Vector2(W, H)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = _post_shader()
	rect.material = mat
	_fx_mat = mat
	layer.add_child(rect)

func _post_shader() -> Shader:
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform float bloom_amount = 0.55;
uniform float bloom_threshold = 0.58;
uniform float vignette_strength = 0.52;
uniform float grain_amount = 0.018;
uniform float exposure = 1.08;
uniform float contrast = 1.24;
uniform float saturation = 1.18;
uniform float sharpen = 0.34;
uniform float chromatic = 0.0016;
uniform float warm_mix : hint_range(0.0, 1.0) = 0.0;
uniform float focus_y = 0.66;
uniform float focus_range = 0.17;
uniform float dof_amount = 0.70;
uniform float dof_max = 0.0082;
uniform vec2 sun_uv = vec2(0.80, 0.133);
uniform float flare_strength = 0.085;
uniform float heat_shimmer = 1.0;

vec3 aces(vec3 x) {
	return clamp((x * (2.51 * x + 0.03)) / (x * (2.43 * x + 0.59) + 0.14), 0.0, 1.0);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float hz = smoothstep(0.37, 0.275, uv.y) * smoothstep(0.185, 0.245, uv.y);
	uv.x += sin(uv.y * 240.0 + TIME * 2.6) * 0.0011 * hz * heat_shimmer;
	vec2 q = uv - vec2(0.5);
	vec2 ca = q * chromatic;
	vec3 c;
	c.r = texture(screen_tex, uv + ca).r;
	c.g = texture(screen_tex, uv).g;
	c.b = texture(screen_tex, uv - ca).b;
	float dof = smoothstep(focus_range, focus_range + 0.42, abs(uv.y - focus_y)) * dof_amount;
	if (dof > 0.012) {
		vec3 acc = c;
		float wsum = 1.0;
		for (int i = 0; i < 16; i++) {
			float fi = float(i) + 0.5;
			float rr = sqrt(fi / 16.0);
			float aa = fi * 2.39996323;
			vec2 off = vec2(cos(aa), sin(aa)) * rr * dof_max * dof;
			vec3 s = texture(screen_tex, uv + off).rgb;
			float w = 1.0 + 2.6 * max(s.r, max(s.g, s.b));
			acc += s * w;
			wsum += w;
		}
		c = acc / wsum;
	}
	vec3 blur = vec3(0.0);
	for (int i = 0; i < 8; i++) {
		float a = float(i) * 0.7853982;
		blur += texture(screen_tex, uv + vec2(cos(a), sin(a)) * 0.0018).rgb;
	}
	blur /= 8.0;
	c += (c - blur) * sharpen * (1.0 - dof);
	vec3 bloom = vec3(0.0);
	for (int i = 0; i < 14; i++) {
		float a = float(i) * 0.448799;
		vec2 off = vec2(cos(a), sin(a)) * (0.004 + float(i % 3) * 0.005);
		off += vec2(cos(a * 1.7 + 1.3), sin(a * 1.7 + 1.3)) * 0.003;
		vec3 s = texture(screen_tex, uv + off).rgb;
		float lum = max(s.r, max(s.g, s.b));
		bloom += s * smoothstep(bloom_threshold, 1.15, lum);
	}
	bloom /= 14.0;
	c += bloom * bloom_amount;
	float streak = exp(-abs(uv.y - sun_uv.y) * 240.0) * exp(-abs(uv.x - sun_uv.x) * 2.0);
	c += vec3(1.0, 0.87, 0.66) * streak * flare_strength * (0.55 + 0.65 * warm_mix);
	vec2 sa = sun_uv - vec2(0.5);
	float halo = smoothstep(0.30, 0.0, length(q - sa)) * 0.06;
	c += vec3(1.0, 0.91, 0.72) * halo;
	c += vec3(1.0, 0.86, 0.62) * smoothstep(0.085, 0.0, length(q - sa * 0.58)) * 0.030;
	c += vec3(1.0, 0.80, 0.55) * smoothstep(0.135, 0.02, length(q + sa * 0.92)) * 0.020;
	c *= exposure;
	c = aces(c);
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	vec3 shadow_t = mix(vec3(0.82, 0.94, 1.10), vec3(0.90, 0.82, 0.92), warm_mix);
	vec3 light_t = mix(vec3(1.10, 1.02, 0.90), vec3(1.18, 0.92, 0.72), warm_mix);
	c *= mix(shadow_t, light_t, smoothstep(0.10, 0.92, l));
	c = mix(vec3(l), c, saturation);
	c = (c - 0.5) * contrast + 0.5;
	float vig = 1.0 - dot(q * vec2(1.0, 1.18), q * vec2(1.0, 1.18)) * vignette_strength * 2.45;
	c *= clamp(vig, 0.0, 1.0);
	float g = fract(sin(dot(uv * vec2(1920.0, 1080.0) + TIME * 47.0, vec2(12.9898, 78.233))) * 43758.5453);
	c += (g - 0.5) * grain_amount;
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}
"""
	return sh

func _init_route() -> void:
	segs.clear()
	seg_start.clear()
	seg_head.clear()
	seg_pos.clear()
	_append_seg(90.0, 0.0, "郊区公路", "straight")
	_append_seg(55.0, 0.0, "商业区", "turn")
	_append_seg(200.0, 0.0, "商业区", "straight")
	undecided_turn = 1
	next_turn_idx = 1
	_rebuild_route_from(0)

func _append_seg(length: float, turn: float, region: String, kind: String) -> void:
	segs.append({"len": length, "turn": turn, "region": region, "kind": kind})
	seg_start.append(0.0)
	seg_head.append(0.0)
	seg_pos.append(Vector2.ZERO)

func _seg_index(w: float) -> int:
	for i in range(segs.size() - 1, -1, -1):
		if w >= seg_start[i]:
			return i
	return 0

func _integrate(i: int, s: float) -> Vector2:
	var pos: Vector2 = seg_pos[i]
	var h0: float = seg_head[i]
	var turn: float = float(segs[i].turn)
	var len: float = float(segs[i].len)
	var steps := maxi(1, int(s / 5.0))
	var ds := s / steps
	for k in range(steps):
		var t := (float(k) + 0.5) / steps
		var h := h0 + turn * (0.5 - 0.5 * cos(PI * t * s / len))
		pos += Vector2(sin(h), -cos(h)) * ds
	return pos

func _rebuild_route_from(i0: int) -> void:
	var start := 0.0
	var head := 0.0
	var pos := Vector2.ZERO
	if i0 > 0:
		start = seg_start[i0 - 1] + float(segs[i0 - 1].len)
		head = seg_head[i0 - 1] + float(segs[i0 - 1].turn)
		pos = _integrate(i0 - 1, float(segs[i0 - 1].len))
	for i in range(i0, segs.size()):
		seg_start[i] = start
		seg_head[i] = head
		seg_pos[i] = pos
		start += float(segs[i].len)
		head += float(segs[i].turn)
		pos = _integrate(i, float(segs[i].len))
	map_pts.clear()
	for i in range(segs.size()):
		var steps := int(float(segs[i].len) / 10.0) + 1
		for k in range(steps):
			map_pts.append(_integrate(i, float(k) * 10.0))

func _heading_at(w: float) -> float:
	var i := _seg_index(w)
	var len: float = float(segs[i].len)
	var t := clampf((w - seg_start[i]) / len, 0.0, 1.0)
	return seg_head[i] + float(segs[i].turn) * (0.5 - 0.5 * cos(PI * t))

func _world_pos_at(w: float) -> Vector2:
	var i := _seg_index(w)
	return _integrate(i, clampf(w - seg_start[i], 0.0, float(segs[i].len)))

func _update_route() -> void:
	var h0 := _heading_at(travel)
	heading_now = h0
	var steps := int(FAR / 4.0) + 2
	_lat.resize(steps)
	var acc := 0.0
	_lat[0] = 0.0
	for i in range(1, steps):
		var h := _heading_at(travel + float(i) * 4.0 - 2.0)
		acc += sin(h - h0) * 4.0
		_lat[i] = acc
	var ci := _seg_index(travel)
	current_region = String(segs[ci].region)
	player_map = _world_pos_at(travel)
	next_turn_idx = -1
	for i in range(segs.size()):
		if String(segs[i].kind) == "turn" and seg_start[i] > travel - 2.0:
			next_turn_idx = i
			break
	if next_turn_idx >= 0:
		junction_dist = seg_start[next_turn_idx] - travel
		junction_map = seg_pos[next_turn_idx]
	else:
		junction_dist = 999.0
	if undecided_turn >= 0 and undecided_turn < segs.size():
		var ud := seg_start[undecided_turn] - travel
		junction_prompt = ud > 0.0 and ud < 78.0
		if ud <= 0.0:
			_choose_branch(1)
	else:
		junction_prompt = false

func _choose_branch(option: int) -> void:
	if undecided_turn < 0 or undecided_turn >= segs.size():
		return
	var idx := undecided_turn
	var turns := [-PI / 3.0, 0.0, PI / 3.0]
	var regions := ["老城区", "商业区", "工业区"]
	segs[idx].turn = turns[option]
	segs[idx].region = regions[option]
	if idx + 1 < segs.size():
		segs[idx + 1].region = regions[option]
	_append_seg(55.0, 0.0, "商业区", "turn")
	_append_seg(_rng.randf_range(125.0, 175.0), 0.0, "商业区", "straight")
	undecided_turn = idx + 2
	_rebuild_route_from(idx)
	junction_prompt = false

func _build_world() -> void:
	for i in range(82):
		var obj := _make_prop(_rng.randf_range(6.0, FAR))
		objects.append(obj)
	for i in range(26):
		var side := -1.0 if i % 2 == 0 else 1.0
		var vd := 5.0 + float(i) * (FAR - 5.0) / 26.0 + _rng.randf_range(-2.5, 2.5)
		objects.append({
			"group": "prop",
			"kind": "bush_flower" if i % 3 == 0 else "bush",
			"x": side * _rng.randf_range(7.1, 9.6),
			"depth": vd,
			"flip": _rng.randf() < 0.5,
			"phase": _rng.randf() * TAU,
			"scale": _rng.randf_range(0.7, 1.05),
		})
	var car_kinds := ["pickup_truck", "sports_car", "van", "bus", "car"]
	for i in range(8):
		var side := -1.0 if i % 2 == 0 else 1.0
		objects.append({
			"group": "prop", "kind": car_kinds[i % car_kinds.size()],
			"x": side * _rng.randf_range(7.6, 10.6),
			"depth": 9.0 + float(i) * 15.0 + _rng.randf_range(-2.5, 2.5),
			"phase": _rng.randf() * TAU, "scale": _rng.randf_range(0.92, 1.1),
			"flip": side > 0.0,
		})
	var tl_depth := 24.0
	var tl_side := 1.0
	while tl_depth < FAR:
		objects.append({"group": "prop", "kind": "traffic_light", "x": tl_side * 7.6, "depth": tl_depth, "phase": 0.0, "scale": 1.0, "flip": false})
		tl_depth += 66.0
		tl_side = -tl_side
	var building_ids := ["building_a", "building_b", "building_c", "building_d"]
	for i in range(8):
		var side := -1.0 if i % 2 == 0 else 1.0
		var kind: String = building_ids[i % building_ids.size()]
		var depth := 95.0 + i * 21.0
		if kind == "building_d":
			depth = 200.0 + (i % 2) * 20.0
		objects.append({"group": "prop", "kind": kind, "x": side * (26.0 + (i % 3) * 8.0), "depth": depth, "phase": 0.0, "scale": 1.0, "flip": side > 0.0})
	for i in range(2):
		var side := -1.0 if i == 0 else 1.0
		var start := 0.0
		while start < FAR:
			objects.append({"group": "rail", "x": side * RAIL_X, "depth": start + 6.0, "phase": 0.0, "scale": 1.0, "flip": false})
			start += 6.0
	var lamp_depth := 12.0
	var lamp_side := 1.0
	while lamp_depth < FAR:
		objects.append({"group": "lamp", "x": lamp_side * 8.3, "depth": lamp_depth, "phase": 0.0, "scale": 1.0, "flip": false})
		lamp_depth += 52.0
		lamp_side = -lamp_side
	var post_depth := 6.0
	var post_side := 1.0
	while post_depth < FAR:
		objects.append({"group": "delineator", "x": post_side * 6.05, "depth": post_depth, "phase": 0.0, "scale": 1.0, "flip": false})
		post_depth += 9.0
		post_side = -post_side
	for gd in [92.0, 204.0, 316.0]:
		objects.append({"group": "gantry", "x": 0.0, "depth": gd, "phase": float(gd), "scale": 1.0, "flip": false})
	var sign_depth := 46.0
	while sign_depth < FAR:
		objects.append({"group": "sign", "x": (1.0 if int(sign_depth) % 2 == 0 else -1.0) * 7.7, "depth": sign_depth, "phase": 0.0, "scale": 1.0, "flip": false})
		sign_depth += 96.0
	for i in range(64):
		road_marks.append({
			"kind": ["patch", "crack", "stain", "puddle", "gravel", "weed", "rubble", "scorch", "skid", "puddle", "manhole", "patch"][i % 12],
			"x": _rng.randf_range(-5.6, 5.6),
			"depth": _rng.randf_range(4.0, FAR),
			"size": _rng.randf_range(0.6, 2.4),
			"phase": _rng.randf() * TAU,
		})
	for i in range(300):
		var side := -1.0 if i % 2 == 0 else 1.0
		ground_marks.append({
			"type": ["tuft", "tuft", "tuft", "flower", "stone", "patch", "weed", "rubble", "trash"][i % 9],
			"x": side * _rng.randf_range(6.4, 24.0),
			"depth": _rng.randf_range(3.0, FAR),
			"size": _rng.randf_range(0.7, 1.8),
			"phase": _rng.randf() * TAU,
		})
	for i in range(26):
		var side := -1.0 if i % 2 == 0 else 1.0
		ground_patches.append({
			"x": side * _rng.randf_range(8.0, 34.0),
			"depth": _rng.randf_range(6.0, FAR),
			"size": _rng.randf_range(3.0, 9.0),
			"dry": _rng.randf() < 0.4,
			"phase": _rng.randf() * TAU,
		})
	for i in range(10):
		_bird.append({"x": _rng.randf_range(0.0, W), "y": _rng.randf_range(56.0, 156.0), "speed": _rng.randf_range(9.0, 18.0), "phase": _rng.randf() * TAU})
	enemies = [
		{"kind": "zombie", "x": -1.2, "depth": 12.0, "phase": 0.0, "frame": 0.0, "hit": 0.0},
		{"kind": "zombieb", "x": 2.6, "depth": 18.0, "phase": 1.9, "frame": 0.4, "hit": 0.0},
		{"kind": "crawler", "x": 4.8, "depth": 13.0, "phase": 3.4, "frame": 0.9, "hit": 0.0},
		{"kind": "brute", "x": -4.2, "depth": 30.0, "phase": 4.6, "frame": 0.2, "hit": 0.0},
		{"kind": "zombie", "x": 1.0, "depth": 37.0, "phase": 5.8, "frame": 0.6, "hit": 0.0},
		{"kind": "zombieb", "x": -2.8, "depth": 44.0, "phase": 2.8, "frame": 0.3, "hit": 0.0},
	]

const PROP_TABLE := [
	{"kind": "tree", "w": 0.22, "x0": 9.0, "x1": 24.0},
	{"kind": "bush", "w": 0.10, "x0": 7.4, "x1": 18.0},
	{"kind": "bush_flower", "w": 0.05, "x0": 7.4, "x1": 16.0},
	{"kind": "rock", "w": 0.04, "x0": 7.2, "x1": 15.0},
	{"kind": "pickup_truck", "w": 0.06, "x0": 7.6, "x1": 11.0},
	{"kind": "sports_car", "w": 0.05, "x0": 7.6, "x1": 10.5},
	{"kind": "van", "w": 0.04, "x0": 7.8, "x1": 11.0},
	{"kind": "bus", "w": 0.03, "x0": 8.0, "x1": 11.5},
	{"kind": "car", "w": 0.05, "x0": 7.6, "x1": 10.5},
	{"kind": "container_green", "w": 0.04, "x0": 8.0, "x1": 12.0},
	{"kind": "container_red", "w": 0.03, "x0": 8.0, "x1": 12.0},
	{"kind": "cinder_block", "w": 0.04, "x0": 7.2, "x1": 11.0},
	{"kind": "barrel", "w": 0.05, "x0": 7.2, "x1": 11.0},
	{"kind": "wheels_stack", "w": 0.04, "x0": 7.2, "x1": 11.0},
	{"kind": "traffic_barrier", "w": 0.04, "x0": 7.0, "x1": 10.0},
	{"kind": "plastic_barrier", "w": 0.03, "x0": 7.0, "x1": 10.0},
	{"kind": "pallet_broken", "w": 0.03, "x0": 7.4, "x1": 11.0},
	{"kind": "pipes", "w": 0.03, "x0": 7.6, "x1": 12.0},
	{"kind": "trash_bags", "w": 0.03, "x0": 7.4, "x1": 11.0},
	{"kind": "metal_fence", "w": 0.03, "x0": 8.5, "x1": 16.0},
	{"kind": "rocks", "w": 0.03, "x0": 7.6, "x1": 15.0},
	{"kind": "traffic_light", "w": 0.02, "x0": 7.2, "x1": 8.4},
	{"kind": "traffic_cone", "w": 0.04, "x0": 6.6, "x1": 9.0},
	{"kind": "fire_hydrant", "w": 0.03, "x0": 6.8, "x1": 8.6},
	{"kind": "junk", "w": 0.04, "x0": 8.0, "x1": 11.5},
	{"kind": "barriers", "w": 0.05, "x0": 7.6, "x1": 10.0},
	{"kind": "wreck", "w": 0.04, "x0": 8.0, "x1": 11.0},
	{"kind": "building_a", "w": 0.02, "x0": 30.0, "x1": 48.0},
	{"kind": "building_b", "w": 0.02, "x0": 30.0, "x1": 48.0},
	{"kind": "building_c", "w": 0.02, "x0": 32.0, "x1": 50.0},
	{"kind": "building_d", "w": 0.02, "x0": 34.0, "x1": 52.0},
]

func _make_prop(depth: float) -> Dictionary:
	var total := 0.0
	for entry in PROP_TABLE:
		total += float(entry.w)
	var r := _rng.randf() * total
	var acc := 0.0
	var kind := "tree"
	var x0 := 9.0
	var x1 := 24.0
	for entry in PROP_TABLE:
		acc += float(entry.w)
		if r <= acc:
			kind = String(entry.kind)
			x0 = float(entry.x0)
			x1 = float(entry.x1)
			break
	if current_region == "工业区" and _rng.randf() < 0.5:
		kind = ["container_green", "container_red", "barrel", "pipes", "cinder_block", "wheels_stack"][_rng.randi_range(0, 5)]
	elif current_region == "老城区" and _rng.randf() < 0.45:
		kind = ["building_a", "building_b", "building_c", "wreck", "junk", "barriers"][_rng.randi_range(0, 5)]
	var side := -1.0 if _rng.randf() < 0.5 else 1.0
	var x := side * _rng.randf_range(x0, x1)
	if kind.begins_with("building"):
		depth += _rng.randf_range(120.0, 210.0)
		if depth > FAR:
			depth = _rng.randf_range(220.0, FAR - 20.0)
			x = side * _rng.randf_range(30.0, 50.0)
	return {
		"group": "prop", "kind": kind, "x": x, "depth": depth,
		"flip": _rng.randf() < 0.5, "phase": _rng.randf() * TAU,
		"scale": _rng.randf_range(0.9, 1.12),
	}

func _process(delta: float) -> void:
	clock += delta
	dusk_mix = move_toward(dusk_mix, 1.0 if dusk else 0.0, delta * 1.6)
	near_ppm = lerpf(near_ppm, NEAR_PPM_COMBAT if combat else NEAR_PPM_DRIVE, minf(1.0, delta * 4.0))
	shake_power = maxf(0.0, shake_power - delta * 4.0)
	hero_recoil = maxf(0.0, hero_recoil - delta * 2.4)
	shake = Vector2(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-0.7, 1.0)) * shake_power
	_flash_strength = maxf(0.0, _flash_strength - delta * 6.0)
	for bird in _bird:
		bird.x -= bird.speed * delta
		if bird.x < -30.0:
			bird.x = W + 30.0
			bird.y = _rng.randf_range(60.0, 150.0)
	if combat:
		for enemy in enemies:
			enemy.hit = maxf(0.0, float(enemy.hit) - delta * 4.5)
		if reload_timer > 0.0:
			reload_timer -= delta
			if reload_timer <= 0.0:
				ammo = 24
				fire_clock = 0.3
		else:
			fire_clock += delta
			if fire_clock >= 0.58:
				fire_clock = 0.0
				fire_target = (fire_target + 1) % enemies.size()
				shake_power = 1.6
				hero_recoil = 1.0
				_flash_strength = 1.0
				ammo -= 1
				enemies[fire_target]["hit"] = 0.18
				if ammo <= 0:
					reload_timer = 1.5
					fire_clock = 99.0
	else:
		var step := delta * 13.0
		travel += step
		for obj in objects:
			obj.depth -= step
			if obj.depth < -10.0:
				if obj.group == "prop":
					var fresh := _make_prop(obj.depth + FAR + _rng.randf_range(6.0, 30.0))
					for key in fresh:
						obj[key] = fresh[key]
				elif obj.group == "sign":
					obj.depth += FAR
					obj.x = -float(obj.x)
				else:
					obj.depth += FAR
		for mark in road_marks:
			mark.depth -= step
			if mark.depth < 2.0:
				mark.depth += FAR
				mark.x = _rng.randf_range(-5.2, 5.2)
		for mark in ground_marks:
			mark.depth -= step
			if mark.depth < 2.0:
				mark.depth += FAR
				mark.x = (-1.0 if _rng.randf() < 0.5 else 1.0) * _rng.randf_range(6.4, 22.0)
		for patch in ground_patches:
			patch.depth -= step
			if patch.depth < 2.0:
				patch.depth += FAR
				patch.x = (-1.0 if _rng.randf() < 0.5 else 1.0) * _rng.randf_range(8.0, 34.0)
		_amb.timer -= delta
		if not _amb.active and _amb.timer <= 0.0:
			_amb.active = true
			_amb.depth = FAR
			_amb.x = -3.45
			_amb.kind = ["car", "van", "sports_car"][_rng.randi_range(0, 2)]
			_amb.timer = _rng.randf_range(10.0, 17.0)
		elif _amb.active:
			_amb.depth -= delta * 36.0
			if _amb.depth < 4.0:
				_amb.active = false
	if hud != null:
		hud.combat = combat
		hud.dusk = dusk
		hud.clock = clock
	if _fx_mat != null:
		_fx_mat.set_shader_parameter("warm_mix", dusk_mix * 0.75)
		var sun := Vector2(1024.0, 96.0).lerp(Vector2(1052.0, 168.0), dusk_mix)
		_fx_mat.set_shader_parameter("sun_uv", Vector2(sun.x / W, sun.y / H))
	_update_route()
	if not shot_path.is_empty() and not saving:
		shot_elapsed += delta
		if shot_elapsed >= 1.35:
			saving = true
			call_deferred("_capture")
	queue_redraw()

func _capture() -> void:
	if combat:
		fire_clock = 0.02
		_flash_strength = 1.0
		hero_recoil = 1.0
		queue_redraw()
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var err := get_viewport().get_texture().get_image().save_png(shot_path)
	print("SHOT ", shot_path, " EXIT=", err)
	get_tree().quit(err)

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_ESCAPE:
			get_tree().quit()
		KEY_T:
			dusk = not dusk
		KEY_SPACE:
			combat = not combat
			fire_clock = 0.3

func _unhandled_input(event: InputEvent) -> void:
	if junction_prompt and event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1:
				_choose_branch(0)
			KEY_2:
				_choose_branch(1)
			KEY_3:
				_choose_branch(2)
	if combat and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if reload_timer > 0.0 or ammo <= 0:
			return
		fire_clock = 0.0
		fire_target = (fire_target + 1) % enemies.size()
		shake_power = 1.8
		hero_recoil = 1.0
		_flash_strength = 1.0
		ammo -= 1
		enemies[fire_target]["hit"] = 0.18
		if ammo <= 0:
			reload_timer = 1.5
			fire_clock = 99.0

func _persp(depth: float) -> float:
	var q := 1.0 / (1.0 + maxf(0.0, depth) / FOCAL)
	return clampf((q - Q_FAR) / (1.0 - Q_FAR), 0.0, 1.0)

func _road_center(depth: float) -> float:
	var p := _persp(depth)
	if _lat.is_empty():
		return W * 0.5
	var idx := clampf(depth / 4.0, 0.0, float(_lat.size() - 1))
	var i0 := int(idx)
	var i1 := mini(i0 + 1, _lat.size() - 1)
	var lat := lerpf(_lat[i0], _lat[i1], idx - i0)
	return W * 0.5 + lat * 5.5 * (1.0 - p)

func _project(x: float, depth: float) -> Vector2:
	var p := _persp(depth)
	var lateral := maxf(p, 0.0008)
	return Vector2(_road_center(depth) + x * lateral * near_ppm, HORIZON + (H + 14.0 - HORIZON) * p) + shake

func _point(x: float, depth: float, height: float) -> Vector2:
	var pos := _project(x, depth)
	pos.y -= height * _persp(depth) * near_ppm
	return pos

func _palette(day: String, night: String) -> Color:
	return Color(day).lerp(Color(night), dusk_mix)

func _frac(v: float) -> float:
	return absf(v - floor(v))

func _fog_tint(base: Color, p: float) -> Color:
	var haze := _palette("#d9ecdd", "#c99b8c")
	var amount := pow(1.0 - p, 2.2) * 0.62
	var tint := base.lerp(haze, amount * 0.35)
	tint.a = clampf(p * 7.0, 0.0, 1.0)
	return tint

# ---------------- draw ----------------

func _draw() -> void:
	_draw_sky()
	_draw_ground()
	_draw_ground_patches()
	_draw_ground_marks()
	_draw_road()
	_draw_cloud_shadows()
	_draw_sorted_objects()
	_draw_ambient()
	_draw_atmosphere()
	_draw_foreground()

func _draw_ambient() -> void:
	if combat or not _amb.active:
		return
	var d: float = _amb.depth
	if d < 4.5 or d > FAR:
		return
	var x: float = _amb.x
	var kind: String = _amb.kind
	var p := _persp(d)
	if dusk_mix > 0.04:
		var pool := _project(x, d - 3.8)
		_ellipse(pool, Vector2(62, 11) * p, Color(1.0, 0.88, 0.62, 0.07 * dusk_mix))
	_draw_sprite(kind, x, d, true, 1.0, 0.0, Color.WHITE)
	var warm := Color(1.0, 0.88, 0.62, 0.24 + 0.42 * dusk_mix)
	var lp := _point(x - 0.72, d, 0.5)
	var rp := _point(x + 0.72, d, 0.5)
	_ellipse(lp, Vector2(3.6, 2.6) * p * (1.0 + dusk_mix * 0.6), warm)
	_ellipse(rp, Vector2(3.6, 2.6) * p * (1.0 + dusk_mix * 0.6), warm)

func _draw_atmosphere() -> void:
	var sun := Vector2(1024, 96).lerp(Vector2(1052, 168), dusk_mix)
	var ray_col := Color(1.0, 0.92, 0.70, 0.055 - dusk_mix * 0.012)
	for i in range(7):
		var base := Vector2(80.0 + i * 190.0 - fposmod(travel * 0.012, 190.0), H + 20.0)
		var right := base + Vector2(90.0, -120.0)
		draw_colored_polygon(PackedVector2Array([sun, base, right]), ray_col)
	for i in range(70):
		var rx := _frac(sin(float(i) * 12.9898) * 43758.5453)
		var ry := _frac(sin(float(i) * 78.233) * 43758.5453)
		var rz := _frac(sin(float(i) * 37.719) * 43758.5453)
		var x := fposmod(rx * W * 1.4 + travel * (0.08 + rz * 0.12), W + 80.0) - 40.0
		var y := HORIZON + 20.0 + ry * (H - HORIZON - 20.0)
		var a := 0.04 + 0.05 * sin(clock * 0.7 + i)
		draw_circle(Vector2(x, y), maxf(0.6, 1.2 + rz), Color(1.0, 0.95, 0.78, a))
	var leaf := _palette("#7fae4a", "#9a6f45")
	for i in range(14):
		var rx := _frac(sin(float(i) * 91.3) * 4137.7)
		var ry := _frac(sin(float(i) * 17.7) * 3911.3)
		var rz := _frac(sin(float(i) * 53.9) * 2711.9)
		var lx := fposmod(rx * W * 1.3 + travel * (0.10 + rz * 0.24), W + 60.0) - 30.0
		var ly := HORIZON + 30.0 + ry * (H - HORIZON - 60.0) + sin(clock * 1.1 + i * 1.7) * 18.0
		var ang := clock * (2.0 + rz * 3.0) + i
		var sz := (1.8 + rz * 2.8) * (0.55 + 0.45 * sin(clock * 0.8 + i))
		draw_set_transform(Vector2(lx, ly), ang, Vector2(sz, sz * 0.5))
		draw_rect(Rect2(-1.0, -0.7, 2.0, 1.4), Color(leaf, 0.26 + 0.18 * rz))
		draw_set_transform(Vector2.ZERO)
	for i in range(6):
		var rx := _frac(sin(float(i) * 71.9) * 4291.7)
		var ry := _frac(sin(float(i) * 33.1) * 3701.3)
		var rz := _frac(sin(float(i) * 17.3) * 2111.9)
		var bx := 220.0 + rx * 840.0 + sin(clock * (0.55 + rz * 0.4) + i * 2.1) * (16.0 + rz * 22.0)
		var by := 300.0 + ry * 300.0 + cos(clock * (0.8 + rz * 0.5) + i * 1.3) * (10.0 + rz * 14.0)
		var flap := 0.25 + 0.75 * absf(sin(clock * (9.0 + rz * 5.0) + i))
		var wcol: Color = _palette("#f6e7a8", "#f0c48f")
		if i % 3 == 1:
			wcol = _palette("#f3c3cf", "#e8a98f")
		elif i % 3 == 2:
			wcol = _palette("#dfeec4", "#d8bd8e")
		var wspan := 3.0 + rz * 2.6
		_ellipse(Vector2(bx - wspan * 0.55, by), Vector2(wspan * flap, wspan * 0.6), Color(wcol, 0.82))
		_ellipse(Vector2(bx + wspan * 0.55, by), Vector2(wspan * flap, wspan * 0.6), Color(wcol, 0.82))
		draw_line(Vector2(bx, by - 1.4), Vector2(bx, by + 1.8), Color(0.25, 0.22, 0.18, 0.55), 1.0)
	for i in range(3):
		var t := fposmod(clock * (0.045 + i * 0.017) + i * 0.33, 1.0)
		var y := 442.0 + i * 74.0 + sin(clock * 0.5 + i) * 6.0
		var x := -260.0 + t * (W + 520.0)
		_ellipse(Vector2(x, y), Vector2(120.0 + i * 34.0, 9.0), Color(1.0, 0.96, 0.84, 0.026))

func _draw_sky() -> void:
	var top := _palette("#4fa9df", "#2f3054")
	var mid := _palette("#a6d8ea", "#7a5a76")
	var bottom := _palette("#e9f3dd", "#f2a271")
	var strips := 56
	for i in range(strips):
		var t := float(i) / (strips - 1)
		var y := t * (HORIZON + 12.0)
		var col: Color
		if t < 0.55:
			col = top.lerp(mid, t / 0.55)
		else:
			col = mid.lerp(bottom, (t - 0.55) / 0.45)
		draw_rect(Rect2(0, y, W, (HORIZON + 12.0) / strips + 1.5), col)
	var sun := Vector2(1024, 96).lerp(Vector2(1052, 168), dusk_mix)
	var sun_col := _palette("#fff6c4", "#ffcf8d")
	for r in range(120, 18, -17):
		_ellipse(sun, Vector2.ONE * float(r), Color(sun_col, 0.018))
	_ellipse(sun, Vector2.ONE * 26.0, sun_col)
	_ellipse(sun, Vector2.ONE * 16.0, Color(1, 1, 0.93, 0.9))
	for k in range(8):
		var ang := k * TAU / 8.0 + 0.18
		var ln := (54.0 + 17.0 * sin(clock * 0.6 + k)) * (1.0 - dusk_mix * 0.22)
		draw_line(sun, sun + Vector2(cos(ang), sin(ang)) * ln, Color(sun_col, 0.032), 2.0)
		draw_line(sun, sun + Vector2(cos(ang), sin(ang)) * ln * 0.45, Color(1, 0.98, 0.86, 0.05), 1.2)
	_cloud(210.0 - fposmod(travel * 0.035, 1480.0), 74.0, 1.15, 0.9)
	_cloud(760.0 - fposmod(travel * 0.026, 1600.0), 118.0, 0.78, 0.72)
	_cloud(1230.0 - fposmod(travel * 0.018, 1700.0), 52.0, 0.95, 0.8)
	_cloud(470.0 - fposmod(travel * 0.014, 1650.0), 148.0, 0.62, 0.5)
	for bird in _bird:
		var flap := sin(clock * 7.0 + bird.phase) * 2.4
		var c := Color(0.16, 0.20, 0.22, 0.55)
		draw_line(Vector2(bird.x - 5, bird.y - flap), Vector2(bird.x, bird.y), c, 1.4)
		draw_line(Vector2(bird.x, bird.y), Vector2(bird.x + 5, bird.y - flap), c, 1.4)
	_draw_power_lines()
	_draw_skyline()
	_mountain(206.0, 58.0, _palette("#9fbdb5", "#7b6476"), 0.6)
	_mountain(220.0, 40.0, _palette("#7fa494", "#655468"), 2.3)
	var haze := _palette("#dceddb", "#d9a08b")
	for i in range(10):
		draw_rect(Rect2(0, HORIZON - 26.0 + i * 5.0, W, 5.0), Color(haze, 0.05 + i * 0.012))
	_draw_far_smoke()

func _cloud(x: float, y: float, s: float, alpha: float) -> void:
	var lit := Color(1.0, 0.99, 0.95, alpha * lerpf(0.82, 0.5, dusk_mix))
	var shade := Color(0.72, 0.80, 0.86, alpha * 0.5 * lerpf(0.7, 0.4, dusk_mix))
	_ellipse(Vector2(x + 4 * s, y + 7 * s), Vector2(70, 15) * s, shade)
	_ellipse(Vector2(x, y), Vector2(64, 17) * s, lit)
	_ellipse(Vector2(x - 34 * s, y + 5 * s), Vector2(38, 13) * s, lit)
	_ellipse(Vector2(x + 36 * s, y + 6 * s), Vector2(44, 12) * s, lit)
	_ellipse(Vector2(x - 10 * s, y - 12 * s), Vector2(30, 21) * s, lit)
	_ellipse(Vector2(x + 18 * s, y - 8 * s), Vector2(22, 15) * s, lit)

func _mountain(base_y: float, amp: float, color: Color, phase: float) -> void:
	var points := PackedVector2Array([Vector2(-60, base_y + 60)])
	for i in range(20):
		var x := -60.0 + i * 72.0
		var ridge := 0.32 + 0.68 * absf(sin(i * 1.31 + phase))
		points.append(Vector2(x, base_y - amp * ridge))
	points.append(Vector2(W + 60, base_y + 60))
	draw_colored_polygon(points, color)
	for i in range(20):
		if i % 2 == 0:
			continue
		var x := -60.0 + i * 72.0
		var ridge := 0.32 + 0.68 * absf(sin(i * 1.31 + phase))
		var y := base_y - amp * ridge
		for j in range(3):
			_ellipse(Vector2(x + j * 13.0 - 8.0, y + 8.0), Vector2(11, 8), Color(color.darkened(0.12), 0.85))

func _draw_power_lines() -> void:
	var col := Color(0.16, 0.20, 0.22, 0.32)
	var left := Vector2(-80, HORIZON + 46)
	var right := Vector2(W + 70, HORIZON - 94)
	draw_line(left, right, col, 1.2)
	draw_line(left + Vector2(0, 10), right + Vector2(0, 9), col, 1.0)
	draw_line(left + Vector2(0, 20), right + Vector2(0, 18), col, 0.8)
	for pole: float in [120.0, 620.0, 1080.0]:
		var t: float = pole / W
		var top := left.lerp(right, t)
		draw_line(Vector2(pole - 14, top.y + 58), top, col, 1.6)
		draw_line(top + Vector2(-16, 0), top + Vector2(16, 0), col, 1.6)
		draw_line(top + Vector2(0, 0), top + Vector2(10, -12), col, 1.2)

func _draw_skyline() -> void:
	var far := _palette("#7f9fa2", "#4e4557")
	var mid := far.lightened(0.10)
	for i in range(46):
		var x := -30.0 + i * 31.0
		var width := 18.0 + 28.0 * (0.35 + 0.65 * absf(sin(i * 1.73 + 0.7)))
		var height := 18.0 + 96.0 * (0.25 + 0.75 * absf(sin(i * 1.08 + 1.3)))
		var y := HORIZON + 20.0 - height
		var broken := absf(sin(i * 2.41)) < 0.42
		var top := PackedVector2Array([
			Vector2(x, HORIZON + 22), Vector2(x, y + 8),
			Vector2(x + width * (0.18 if broken else 0.24), y + (10.0 if broken else 5.0)),
			Vector2(x + width * (0.34 if broken else 0.37), y - (6.0 if broken else 0.0)),
			Vector2(x + width * 0.55, y + 4),
			Vector2(x + width * (0.70 if broken else 0.76), y - (4.0 if broken else 1.0)),
			Vector2(x + width, y + (12.0 if broken else 8.0)),
			Vector2(x + width, HORIZON + 22),
		])
		draw_colored_polygon(top, far)
		var shade := PackedVector2Array([
			Vector2(x + width * 0.62, HORIZON + 22),
			Vector2(x + width * 0.62, y + 10.0),
			Vector2(x + width, y + 10.0),
			Vector2(x + width, HORIZON + 22),
		])
		draw_colored_polygon(shade, Color(0, 0, 0, 0.14))
		if i % 3 == 0:
			draw_line(Vector2(x + width * 0.52, y - 20), Vector2(x + width * 0.52, y + 4), mid, 2.0)
			draw_line(Vector2(x + width * 0.32, y - 10), Vector2(x + width * 0.72, y - 10), mid, 1.4)
		for wy in range(6):
			for wx in range(3):
				var lit := dusk_mix > 0.42 and (i * 7 + wx * 3 + wy * 5) % 5 == 0
				var col := Color(1.0, 0.78, 0.42, 0.65 * dusk_mix) if lit else Color(0.78, 0.90, 0.89, 0.12)
				draw_rect(Rect2(x + 4 + wx * 8, y + 14 + wy * 12, 3.5, 5.0), col)

func _draw_far_smoke() -> void:
	var col := _palette("#8e9a94", "#8a736e")
	for i in range(3):
		var bx := float([180.0, 690.0, 1030.0][i])
		var drift := sin(clock * 0.05 + i * 2.0) * 12.0
		for j in range(7):
			var t := float(j) / 6.0
			var y := HORIZON + 16.0 - t * 118.0
			var x := bx + drift * t + sin(clock * 0.3 + i + j * 0.7) * (3.0 + t * 9.0)
			_ellipse(Vector2(x, y), Vector2(10.0 + t * 22.0, 8.0 + t * 18.0), Color(col, 0.13 * (1.0 - t * 0.55)))

func _draw_ground() -> void:
	var far := _palette("#a8c883", "#a3846a")
	var near := _palette("#4f8a3a", "#3f4734")
	draw_polygon(PackedVector2Array([
		Vector2(-2, HORIZON - 2), Vector2(W + 2, HORIZON - 2), Vector2(W + 2, H + 2), Vector2(-2, H + 2),
	]), PackedColorArray([far, far, near, near]))
	var g_tint := Color(1.0, 1.0, 1.0, 0.92)
	if dusk_mix > 0.01:
		g_tint = Color(1.04, 0.93, 0.84, 0.92)
	draw_texture_rect(_grain_grass, Rect2(0, HORIZON - 2, W, H - HORIZON + 4), true, g_tint)
	for i in range(16):
		var x := 20.0 + i * 84.0
		var y := HORIZON + 12.0 + sin(i * 2.4) * 3.0
		_ellipse(Vector2(x, y), Vector2(44, 9), Color(_palette("#6d9257", "#605a48"), 0.5))
	for i in range(9):
		var x := 90.0 + i * 132.0
		_ellipse(Vector2(x, HORIZON + 8.0), Vector2(60, 6), Color(_palette("#c9dcb0", "#c9a894"), 0.18))

func _draw_ground_patches() -> void:
	var list := ground_patches.duplicate()
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.depth > b.depth)
	var wet := _palette("#4f7d3c", "#484b37")
	var dry := _palette("#96a463", "#8a7458")
	for patch in list:
		var p := _persp(float(patch.depth))
		if p < 0.03:
			continue
		var pos := _project(float(patch.x), float(patch.depth))
		if pos.y < HORIZON - 4.0 or pos.y > H + 30.0:
			continue
		var radius := float(patch.size) * p * near_ppm
		var col := dry if bool(patch.dry) else wet
		_ellipse(pos, Vector2(radius, radius * 0.30), Color(col, 0.16))

func _draw_ground_marks() -> void:
	var list := ground_marks.duplicate()
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.depth > b.depth)
	var tuft := _palette("#3d7433", "#444a33")
	var dry := _palette("#7d9a52", "#6d6a4c")
	for mark in list:
		var p := _persp(float(mark.depth))
		if p < 0.02:
			continue
		var pos := _project(float(mark.x), float(mark.depth))
		if pos.y < HORIZON or pos.y > H + 24.0:
			continue
		var s := float(mark.size)
		match String(mark.type):
			"patch":
				_ellipse(pos + Vector2(0, -4 * p), Vector2(42, 12) * p * s, Color(dry, 0.16))
			"flower":
				var petal := _palette("#f2e7b4", "#e8b98f")
				for j in range(3):
					var off := Vector2((j - 1) * 5.0 * p * s, -3.0 * p)
					draw_circle(pos + off, maxf(0.6, 1.5 * p * s), Color(petal, 0.75))
			"stone":
				_ellipse(pos, Vector2(4.5, 2.4) * p * s, Color(_palette("#9aa08a", "#8d7f72"), 0.8))
				_ellipse(pos + Vector2(-1.0, -1.4) * p, Vector2(3.0, 1.6) * p * s, Color(1, 1, 1, 0.18))
			"weed":
				var weed := _palette("#5f9c44", "#556a38")
				for j in range(5):
					var ox := (j - 2.0) * 1.8 * p * s
					var sw := sin(clock * 1.7 + float(mark.phase) + j * 0.9) * 4.5 * p
					draw_line(pos + Vector2(ox, 0), pos + Vector2(ox * 1.6 + sw, -16.0 * p * s * (0.8 + (j % 2) * 0.4)), weed, maxf(0.5, 0.9 * p), true)
			"rubble":
				var rub := _palette("#8b8476", "#706458")
				_ellipse(pos + Vector2(0, -1.0 * p), Vector2(18, 6) * p * s, Color(0, 0, 0, 0.18))
				for j in range(5):
					var ox := (j - 2.0) * 4.2 * p * s
					draw_circle(pos + Vector2(ox, -5.0 * p - absf(j - 2.0) * 2.0 * p), maxf(0.8, 2.6 * p * s), Color(rub, 0.85))
			"trash":
				_ellipse(pos + Vector2(0, -2.0 * p), Vector2(10, 4) * p * s, Color(0, 0, 0, 0.16))
				draw_rect(Rect2(pos + Vector2(-6.0 * p * s, -7.0 * p * s), Vector2(12.0, 6.0) * p * s), Color(_palette("#a87d56", "#7a5f4b"), 0.72))
			_:
				var h := 11.0 * p * s
				for j in range(3):
					var dx := (j - 1) * 3.4 * p
					var sway := sin(clock * 1.6 + float(mark.phase) + j) * 1.6 * p
					draw_line(pos + Vector2(dx, 0), pos + Vector2(dx * 2.0 + sway, -h * (0.7 + j * 0.16)), tuft, maxf(0.7, 1.5 * p), true)

func _draw_road() -> void:
	var edge := _palette("#b8ae86", "#8b7764")
	draw_colored_polygon(_road_poly(8.2), edge)
	draw_colored_polygon(_road_poly(7.0), Color(_palette("#8d8a6f", "#6f6255"), 0.9))
	var asphalt_far := _palette("#727879", "#5d565c")
	var asphalt_near := _palette("#4a4f52", "#3c3941")
	_road_mesh(ROAD_HALF, asphalt_far, asphalt_near)
	for dot in _asphalt:
		var p := _persp(dot.y)
		if p < 0.05:
			continue
		var pos := _project(dot.x, dot.y)
		var r := maxf(0.55, dot.z * p * near_ppm)
		var col := Color(0.07, 0.08, 0.09, 0.16) if dot.w < 0.52 else Color(0.76, 0.79, 0.80, 0.09)
		if dusk_mix > 0.05:
			col = col.lerp(Color(0.94, 0.74, 0.58, col.a), dusk_mix * 0.45)
		draw_rect(Rect2(pos - Vector2(r, r * 0.55), Vector2(r * 2.0, r * 1.1)), col)
	for i in range(7):
		var base_x := -4.8 + i * 1.55 + sin(i * 3.7) * 0.4
		var seam := PackedVector2Array()
		for j in range(11):
			var d := 2.5 + float(j) * 13.5
			seam.append(_project(base_x + sin(d * 0.21 + i) * 0.22, d))
		draw_polyline(seam, Color(0.05, 0.06, 0.07, 0.18), maxf(0.7, 1.2 - i * 0.05), true)
	var sheen := _palette("#cfe4ec", "#f2c79a")
	for i in range(30):
		var a := 0.055 * pow(1.0 - float(i) / 29.0, 1.7)
		if a < 0.004:
			continue
		var d_far := FAR * (1.0 - float(i) / 30.0)
		var d_near := FAR * (1.0 - float(i + 1) / 30.0)
		draw_colored_polygon(PackedVector2Array([
			_project(-ROAD_HALF, d_far), _project(ROAD_HALF, d_far),
			_project(ROAD_HALF, d_near), _project(-ROAD_HALF, d_near),
		]), Color(sheen, a))
	for band in [-3.9, -1.3, 1.3, 3.9]:
		_road_strip(band, 0.0, FAR, 0.7, Color(0.16, 0.18, 0.19, 0.10))
	_draw_road_marks()
	_road_strip(-5.45, 0.0, FAR, 0.14, _palette("#e8e3cb", "#cdb198"))
	_road_strip(5.45, 0.0, FAR, 0.14, _palette("#e8e3cb", "#cdb198"))
	_road_strip(-5.28, 0.0, FAR, 0.04, Color(0, 0, 0, 0.16))
	_road_strip(5.28, 0.0, FAR, 0.04, Color(0, 0, 0, 0.16))
	var offset := fposmod(travel, 16.0)
	for i in range(24, -1, -1):
		var near_d := i * 16.0 - offset
		if near_d >= 0.0 and near_d + 7.5 < FAR:
			_road_strip(0.0, near_d, near_d + 7.5, 0.16, _palette("#f0d489", "#d2a878"))
	for side in [-2.0, 2.0]:
		var off2 := fposmod(travel + 8.0, 16.0)
		for i in range(24, -1, -1):
			var near_d := i * 16.0 - off2
			if near_d >= 0.0 and near_d + 6.0 < FAR:
				_road_strip(side, near_d, near_d + 6.0, 0.12, Color(_palette("#e6e8e2", "#cbb3a0"), 0.75))
	var glare := _palette("#fff4d2", "#ffbe84")
	for i in range(16):
		var t := float(i) / 15.0
		var d0 := 2.0 + t * 46.0
		var d1 := d0 + 3.4
		var w := lerpf(2.6, 0.8, t)
		var wob := sin(travel * 0.55 + t * 9.0) * 0.3 * (1.0 - t)
		var ga := (0.045 + 0.025 * sin(clock * 1.6 + i * 0.7)) * (1.0 - t) * (0.7 + dusk_mix * 0.8)
		if ga <= 0.0:
			continue
		draw_colored_polygon(PackedVector2Array([
			_project(0.4 + wob - w * 0.5, d0), _project(0.4 + wob + w * 0.5, d0),
			_project(0.4 + wob + w * 0.34, d1), _project(0.4 + wob - w * 0.34, d1),
		]), Color(glare, ga))
	_draw_junction()

func _draw_junction() -> void:
	var jd := junction_dist
	if jd < 7.0 or jd > 200.0:
		return
	var pj := _persp(jd + 6.0)
	if pj < 0.02:
		return
	var asph := _palette("#6d7274", "#575058")
	var shoulder := Color(_palette("#b8ae86", "#8b7764"), 0.7)
	for side in [-1.0, 1.0]:
		var n := 12
		var left := PackedVector2Array()
		var right := PackedVector2Array()
		for i in range(n + 1):
			var t := float(i) / n
			var cx: float = side * (9.2 + 44.0 * t)
			var cd := jd + 2.0 + 56.0 * t
			var w := 3.9 - 0.5 * t
			left.append(_project(cx - w, cd))
			right.append(_project(cx + w, cd))
		var poly := PackedVector2Array(left)
		for i in range(n, -1, -1):
			poly.append(right[i])
		draw_colored_polygon(poly, asph)
		draw_polyline(left, shoulder, maxf(0.6, 0.10 * pj * near_ppm))
		draw_polyline(right, shoulder, maxf(0.6, 0.10 * pj * near_ppm))
		for i in range(6):
			var t0 := 0.14 + float(i) * 0.14
			var t1 := t0 + 0.065
			var c0 := _project(side * (9.2 + 44.0 * t0), jd + 2.0 + 56.0 * t0)
			var c1 := _project(side * (9.2 + 44.0 * t1), jd + 2.0 + 56.0 * t1)
			draw_line(c0, c1, Color(0.92, 0.88, 0.70, 0.55), maxf(0.8, 0.09 * pj * near_ppm))
	var white := _palette("#ece6cf", "#d3b69c")
	draw_line(_project(-5.4, jd - 1.0), _project(5.4, jd - 1.0), Color(white, 0.7), maxf(1.2, 0.16 * pj * near_ppm))
	for i in range(5):
		var d0 := jd - 2.2 - float(i) * 0.85
		var d1 := d0 - 0.42
		draw_colored_polygon(PackedVector2Array([
			_project(-5.2, d0), _project(5.2, d0), _project(5.2, d1), _project(-5.2, d1),
		]), Color(white, 0.45))
	var sq := _point(-7.3, jd + 1.4, 0.0)
	var st := _point(-7.3, jd + 1.4, 2.3)
	var pp := _persp(jd + 1.4)
	var sw := maxf(1.0, 0.09 * pp * near_ppm)
	draw_line(sq, st, Color(0.35, 0.36, 0.34, 0.9), sw)
	var sc := _point(-7.3, jd + 1.4, 2.55)
	var sr := maxf(2.6, 0.38 * pp * near_ppm)
	var oct := PackedVector2Array()
	for i in range(8):
		var ang := PI / 8.0 + float(i) * PI / 4.0
		oct.append(sc + Vector2(cos(ang), sin(ang) * 0.92) * sr)
	draw_colored_polygon(oct, Color(0.74, 0.16, 0.12, 0.92))
	for i in range(8):
		draw_line(oct[i], oct[(i + 1) % 8], Color(0.95, 0.94, 0.88, 0.85), maxf(0.6, sr * 0.10))
	var fs := maxi(6, int(sr * 0.62))
	draw_string(ThemeDB.fallback_font, sc + Vector2(-sr * 0.82, sr * 0.12), "STOP",
		HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, 0.92))

func _road_poly(half_width: float) -> PackedVector2Array:
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in range(49):
		var d := FAR * (1.0 - float(i) / 48.0)
		left.append(_project(-half_width, d))
		right.append(_project(half_width, d))
	for i in range(right.size() - 1, -1, -1):
		left.append(right[i])
	return left

func _road_mesh(half_width: float, far_col: Color, near_col: Color) -> void:
	var n := 40
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	for i in range(n + 1):
		var d := FAR * (1.0 - float(i) / n)
		var c := far_col.lerp(near_col, pow(float(i) / n, 1.25))
		pts.append(_project(-half_width, d))
		cols.append(c)
	for i in range(n, -1, -1):
		var d := FAR * (1.0 - float(i) / n)
		var c := far_col.lerp(near_col, pow(float(i) / n, 1.25))
		pts.append(_project(half_width, d))
		cols.append(c)
	draw_polygon(pts, cols)

func _road_strip(x: float, near_d: float, far_d: float, width: float, color: Color) -> void:
	var a := clampf(near_d, 0.0, FAR)
	var b := clampf(far_d, 0.0, FAR)
	if b >= FAR - 0.5:
		b = FAR - 0.5
	if a >= b:
		return
	if width * _persp((a + b) * 0.5) * near_ppm < 0.8:
		return
	draw_colored_polygon(PackedVector2Array([
		_project(x - width * 0.5, b), _project(x + width * 0.5, b),
		_project(x + width * 0.5, a), _project(x - width * 0.5, a),
	]), color)

func _draw_road_marks() -> void:
	var list := road_marks.duplicate()
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.depth > b.depth)
	for mark in list:
		var p := _persp(mark.depth)
		if p < 0.03:
			continue
		var pos := _project(mark.x, mark.depth)
		var s := float(mark.size) * p
		match String(mark.kind):
			"patch":
				var w := 34.0 * s
				var h := 13.0 * s
				draw_colored_polygon(PackedVector2Array([
					pos + Vector2(-w * 0.5, 0), pos + Vector2(w * 0.5, -h * 0.18),
					pos + Vector2(w * 0.46, -h), pos + Vector2(-w * 0.54, -h * 0.84),
				]), Color(0.10, 0.11, 0.12, 0.28))
			"crack":
				var last := pos
				for j in range(4):
					var nxt := pos + Vector2((j - 1.5) * 5.0 * s, -j * 4.0 * s)
					draw_line(last, nxt, Color(0.06, 0.07, 0.08, 0.35), maxf(0.7, 1.2 * s))
					last = nxt
			"stain":
				_ellipse(pos + Vector2(0, -3.0 * s), Vector2(26, 8) * s, Color(0.05, 0.06, 0.07, 0.22))
			"gravel":
				for j in range(3):
					draw_circle(pos + Vector2(j * 4.0 * s - 4.0 * s, -j * 1.2 * s), maxf(0.6, 1.1 * s), Color(0.36, 0.35, 0.31, 0.4))
			"weed":
				var weed := _palette("#68a747", "#4f6a34")
				for j in range(5):
					var ox := (j - 2.0) * 4.0 * s
					var sw := sin(clock * 1.9 + float(mark.phase) + j * 0.8) * 5.0 * s
					draw_line(pos + Vector2(ox, 0), pos + Vector2(ox * 1.3 + sw, -15.0 * s * (0.7 + (j % 2) * 0.5)), weed, maxf(0.6, 1.1 * s), true)
			"rubble":
				_ellipse(pos + Vector2(0, -1.0 * s), Vector2(24, 8) * s, Color(0, 0, 0, 0.22))
				for j in range(6):
					var ox := (j - 2.5) * 5.2 * s
					draw_circle(pos + Vector2(ox, -5.0 * s - absf(j - 2.5) * 2.2 * s), maxf(0.8, 3.0 * s), Color(_palette("#8f8777", "#6e6054"), 0.88))
			"scorch":
				_ellipse(pos + Vector2(0, -3.0 * s), Vector2(42, 14) * s, Color(0.02, 0.02, 0.03, 0.24))
				_ellipse(pos + Vector2(0, -6.0 * s), Vector2(22, 7) * s, Color(0.01, 0.01, 0.02, 0.22))
			"skid":
				for sd in [-1.0, 1.0]:
					var pts := PackedVector2Array()
					for j in range(5):
						var t2 := float(j) / 4.0
						pts.append(_project(float(mark.x) + sd * 0.85 + sin(t2 * 3.1) * 0.55, float(mark.depth) + t2 * 6.0))
					draw_polyline(pts, Color(0.03, 0.03, 0.045, 0.30), maxf(1.0, 2.6 * s))
			"puddle":
				var sky := _palette("#cfe7ef", "#f0c39a")
				_ellipse(pos + Vector2(0, -1.0 * s), Vector2(20, 5.6) * s, Color(sky, 0.18))
				_ellipse(pos + Vector2(-4.0 * s, -2.2 * s), Vector2(9, 2.2) * s, Color(1, 1, 1, 0.11))
				var tw := 0.5 + 0.5 * sin(clock * 2.2 + float(mark.phase))
				draw_line(pos + Vector2(-12.0 * s, -3.2 * s), pos + Vector2(8.0 * s, -4.6 * s), Color(1, 1, 0.97, 0.11 * tw), maxf(0.5, 1.0 * s), true)
			"manhole":
				var mr := 10.0 * s
				_ellipse(pos, Vector2(mr, mr * 0.44), Color(0.16, 0.17, 0.18, 0.36))
				_ellipse(pos + Vector2(0, -mr * 0.10), Vector2(mr * 0.84, mr * 0.34), Color(0.30, 0.31, 0.31, 0.50))
				_ellipse(pos + Vector2(0, -mr * 0.30), Vector2(mr * 0.66, mr * 0.07), Color(0.62, 0.64, 0.60, 0.10))
				for j in range(5):
					var rr := mr * (0.20 + j * 0.14)
					if j % 2 == 0:
						draw_line(pos + Vector2(-rr, -mr * 0.10), pos + Vector2(rr, -mr * 0.10), Color(0.16, 0.17, 0.18, 0.45), maxf(0.5, 0.8 * s))
					else:
						draw_line(pos + Vector2(0, -mr * 0.10 - rr * 0.34), pos + Vector2(0, -mr * 0.10 + rr * 0.34), Color(0.16, 0.17, 0.18, 0.45), maxf(0.5, 0.8 * s))

func _draw_sorted_objects() -> void:
	var list := objects.duplicate()
	if combat:
		for enemy in enemies:
			var item := enemy.duplicate()
			item["group"] = "enemy"
			item.depth -= 0.4 + sin(clock * 0.9 + float(item.phase)) * 0.35
			list.append(item)
		list.append({"group": "hero", "depth": 6.6, "x": -3.4})
		list.append({"group": "rv", "depth": 17.5, "x": 3.4, "phase": 0.0})
	else:
		list.append({"group": "rv", "depth": 15.0, "x": 0.55, "phase": 0.0})
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.depth > b.depth)
	for obj in list:
		match String(obj.group):
			"rail":
				_draw_rail(obj)
			"lamp":
				_draw_lamp(obj)
			"sign":
				_draw_sign(obj)
			"delineator":
				_draw_delineator(obj)
			"gantry":
				_draw_gantry(obj)
			"rv":
				_draw_rv(obj)
			"hero":
				_draw_hero(obj)
			"prop":
				_draw_prop(obj)
			_:
				_draw_enemy(obj)

func _draw_rail(obj: Dictionary) -> void:
	var d_far: float = float(obj.depth)
	var d_near: float = d_far - 6.0
	if d_far < 0.0 or d_near > FAR:
		return
	if d_near < 0.4:
		d_near = 0.4
	if d_far > FAR:
		d_far = FAR
	var rx: float = float(obj.x)
	var jd := junction_dist
	if jd > 5.0 and d_far > jd - 3.0 and d_near < jd + 14.0:
		return
	var metal := _palette("#c3cfd0", "#b39b8f")
	var dark := _palette("#8b989b", "#77685f")
	_bar(rx, d_near, d_far, 0.78, 0.13, metal)
	_bar(rx, d_near, d_far, 0.52, 0.09, dark)
	_post(rx, d_far, 0.0, 0.92, 0.13, dark)
	_post(rx, d_far - 3.0, 0.0, 0.92, 0.11, dark)
	var p := _persp(d_far)
	var base := _project(rx, d_far)
	draw_line(base, _point(rx, d_far, 0.9), Color(0.15, 0.18, 0.16, 0.22), maxf(0.6, 3.0 * p))

func _post(x: float, d: float, h0: float, h1: float, width: float, color: Color) -> void:
	var p := _persp(d)
	var w := width * p * near_ppm
	if w < 0.9:
		return
	draw_line(_point(x, d, h0), _point(x, d, h1), color, w)

func _bar(x: float, d_near: float, d_far: float, height: float, thick: float, color: Color) -> void:
	if d_far <= d_near:
		return
	var w := thick * (_persp(d_near) + _persp(d_far)) * 0.5 * near_ppm
	if w < 0.9:
		return
	draw_line(_point(x, d_near, height), _point(x, d_far, height), color, w, true)

func _draw_lamp(obj: Dictionary) -> void:
	var d: float = float(obj.depth)
	var p := _persp(d)
	if p < 0.03:
		return
	var lx: float = float(obj.x)
	var side := signf(lx)
	var arm_x: float = lx - side * 1.7
	var pole := _palette("#8f9a9c", "#7a6b62")
	var base := _project(lx, d)
	draw_line(base, _point(lx, d, 7.4), pole, maxf(1.4, 4.0 * p))
	var tip := _point(arm_x, d, 7.4)
	var pole_top := _point(lx, d, 7.4)
	draw_line(pole_top, tip, pole, maxf(1.1, 3.0 * p))
	var bulb := _point(arm_x, d, 7.25)
	var glow := _palette("#ffe2a2", "#ffbf7a")
	var hw := maxf(4.0, 0.55 * p * near_ppm)
	draw_rect(Rect2(bulb + Vector2(-hw * 0.5, -3.0 * p), Vector2(hw, maxf(2.4, 6.0 * p))), _palette("#5f6a6c", "#4d4340"))
	for r in range(4, 0, -1):
		draw_circle(bulb, (4.0 + r * 3.4) * p, Color(glow, 0.05 * r * (0.35 + dusk_mix * 1.1)))
	draw_circle(bulb, maxf(1.2, 2.6 * p), Color(glow, 0.9))
	var pool := _project(arm_x, d)
	_ellipse(pool, Vector2(46, 14) * p, Color(glow, 0.02 + 0.10 * dusk_mix))

func _draw_sign(obj: Dictionary) -> void:
	var d: float = float(obj.depth)
	var p := _persp(d)
	if p < 0.02:
		return
	var sx: float = float(obj.x)
	var base := _project(sx, d)
	var top := _point(sx, d, 4.4)
	draw_line(base, top, _palette("#8b9494", "#73655d"), maxf(1.0, 3.0 * p))
	var panel_top := _point(sx, d, 4.6)
	var panel_bottom := _point(sx, d, 3.2)
	var half := 1.15 * p * near_ppm
	var panel := PackedVector2Array([
		panel_top + Vector2(-half, 0), panel_top + Vector2(half, 0),
		panel_bottom + Vector2(half, 0), panel_bottom + Vector2(-half, 0),
	])
	if half < 0.8:
		return
	draw_colored_polygon(panel, Color(_palette("#4e7a5b", "#4c5b4a"), 0.95))
	var border := Color(_palette("#e6efe2", "#e0cdb8"), 0.85)
	draw_polyline(PackedVector2Array([panel[0], panel[1], panel[2], panel[3], panel[0]]), border, maxf(0.7, 1.4 * p))
	var rows := 2
	for i in range(rows):
		var y0 := 3.95 - i * 0.36
		var a := _point(sx - 0.85, d, y0)
		var b := _point(sx + 0.35, d, y0)
		draw_line(a, b, Color(border, 0.7), maxf(0.6, 3.2 * p))
	var cy := (panel_top.y + panel_bottom.y) * 0.5
	var ax := (panel[0].x + panel[1].x) * 0.5 + half * 0.55
	var ay := maxf(3.0, 5.0 * p)
	draw_polyline(PackedVector2Array([
		Vector2(ax - ay * 1.4, cy - ay), Vector2(ax, cy), Vector2(ax - ay * 1.4, cy + ay),
	]), border, maxf(1.0, 2.2 * p))

func _draw_gantry(obj: Dictionary) -> void:
	var d: float = float(obj.depth)
	var p := _persp(d)
	if p < 0.025:
		return
	var ppm: float = p * near_ppm
	var metal := _palette("#8d918c", "#6d6259")
	var span := 7.6
	var h := 6.2
	var lx := _project(-span, d)
	var rx := _project(span, d)
	var ltop := _point(-span, d, h)
	var rtop := _point(span, d, h)
	var thick := maxf(1.0, 0.18 * ppm)
	draw_line(lx, ltop, Color(0.14, 0.16, 0.15, 0.92), thick + maxf(0.8, 0.5 * p))
	draw_line(rx, rtop, Color(0.14, 0.16, 0.15, 0.92), thick + maxf(0.8, 0.5 * p))
	draw_line(lx, ltop, metal, thick)
	draw_line(rx, rtop, metal, thick)
	draw_line(ltop, rtop, metal, thick * 0.85)
	for i in range(9):
		var a := ltop.lerp(rtop, float(i) / 9.0)
		var b := ltop.lerp(rtop, float(i + 1) / 9.0)
		draw_line(a + Vector2(0, -thick * 0.7), b + Vector2(0, thick * 0.7), Color(metal, 0.45), maxf(0.6, 0.7 * p))
	var tl := _point(-2.9, d, 5.95)
	var tr := _point(2.9, d, 5.95)
	var br := _point(2.9, d, 5.0)
	var bl := _point(-2.9, d, 5.0)
	draw_colored_polygon(PackedVector2Array([tl, tr, br, bl]), _palette("#1d5a42", "#234c3c"))
	draw_polyline(PackedVector2Array([tl, tr, br, bl, tl]), Color(0.86, 0.90, 0.82, 0.32), maxf(0.7, 1.0 * p))
	for i in range(2):
		var y := 5.72 - i * 0.24
		draw_line(_point(-2.5, d, y), _point(0.6 + i * 0.5, d, y), Color(0.9, 0.93, 0.86, 0.55), maxf(0.8, 0.10 * ppm))
	draw_line(_point(1.9, d, 5.46), _point(2.3, d, 5.46), Color(0.9, 0.93, 0.86, 0.6), maxf(0.8, 0.10 * ppm))
	draw_line(_point(2.3, d, 5.46), _point(2.1, d, 5.58), Color(0.9, 0.93, 0.86, 0.6), maxf(0.8, 0.10 * ppm))
	draw_line(_point(2.3, d, 5.46), _point(2.1, d, 5.34), Color(0.9, 0.93, 0.86, 0.6), maxf(0.8, 0.10 * ppm))
	if dusk_mix > 0.05:
		var lp := _point(0.0, d, h + 0.18)
		var blink := 0.6 + 0.4 * sin(clock * 2.4 + float(obj.phase))
		_ellipse(lp, Vector2(4.0, 4.0) * p * 2.2, Color(1.0, 0.30, 0.16, 0.16 * dusk_mix * blink))
		draw_circle(lp, maxf(0.7, 1.3 * p), Color(1.0, 0.38, 0.22, 0.85 * dusk_mix * blink))

func _draw_delineator(obj: Dictionary) -> void:
	var d: float = float(obj.depth)
	var p := _persp(d)
	if p < 0.02:
		return
	var px: float = float(obj.x)
	var white := _palette("#eae7d9", "#dcc7b0")
	draw_line(_project(px, d), _point(px, d, 0.30), Color(0.10, 0.12, 0.10, 0.22 * p), maxf(0.6, 2.6 * p))
	_post(px, d, 0.0, 1.03, 0.14, Color(0.22, 0.24, 0.23, 0.55))
	_post(px, d, 0.0, 0.98, 0.09, white)
	_post(px, d, 0.98, 1.04, 0.11, Color(0.28, 0.30, 0.29))
	var band := _point(px, d, 0.74)
	var bh := maxf(1.0, 0.07 * p * near_ppm)
	draw_rect(Rect2(band + Vector2(-bh, -bh * 0.5), Vector2(bh * 2.0, bh)), Color(0.12, 0.14, 0.14, 0.9))
	var glint := _palette("#e0654a", "#ff8a4e")
	var glow := 0.55 + 0.45 * dusk_mix
	_ellipse(band, Vector2(bh * 0.55, bh * 0.55), Color(glint, glow))
	if dusk_mix > 0.05:
		_ellipse(band, Vector2(bh * 1.8, bh * 1.8), Color(glint, 0.14 * dusk_mix))

func _draw_prop(obj: Dictionary) -> void:
	var kind: String = obj.kind
	var d: float = float(obj.depth)
	var sway := 0.0
	if kind == "tree" or kind == "bush" or kind == "bush_flower":
		sway = sin(clock * 1.1 + float(obj.phase)) * 0.008
	var tint := Color.WHITE
	if kind.begins_with("building"):
		tint = Color(0.80, 0.85, 0.80)
	elif kind == "tree" or kind == "bush" or kind == "bush_flower":
		var v := 0.5 + 0.5 * sin(float(obj.phase) * 2.3)
		tint = Color(1.0 + 0.06 * (1.0 - v), 0.98 + 0.03 * v, 0.86 + 0.14 * v)
	_draw_sprite(kind, float(obj.x), d, bool(obj.flip), float(obj.scale), sway, tint)
	if kind == "wreck":
		var sp := _persp(d)
		if sp > 0.02:
			for i in range(4):
				var tt := fposmod(clock * 0.14 + float(obj.phase) * 0.16 + i * 0.25, 1.0)
				var pt := _point(float(obj.x) + 0.3 * tt + sin(clock * 0.8 + i * 1.7) * 0.18, d, 0.8 + tt * 2.6)
				_ellipse(pt, Vector2(10, 8) * sp * (0.55 + tt * 1.7), Color(0.74, 0.75, 0.74, 0.08 * (1.0 - tt) * (1.0 - dusk_mix * 0.4)))
	if kind == "traffic_light" and dusk_mix > 0.05:
		var lp := _persp(d)
		if lp > 0.02:
			var lamp := _point(float(obj.x), d, 4.35)
			var halo := Color(1.0, 0.66, 0.28, 0.18 * dusk_mix)
			_ellipse(lamp, Vector2(0.95, 0.95) * lp * near_ppm, halo)
			_ellipse(lamp, Vector2(0.18, 0.18) * lp * near_ppm, Color(1.0, 0.86, 0.56, 0.62 * dusk_mix))
	if kind.begins_with("building"):
		_draw_building_ruin(float(obj.x), d, float(obj.phase), bool(obj.flip))

func _draw_building_ruin(x: float, d: float, phase: float, flip: bool) -> void:
	var p := _persp(d)
	if p < 0.02:
		return
	var ppm := p * near_ppm
	var base := _project(x, d)
	var width := (9.0 + 6.0 * absf(sin(phase * 3.1))) * ppm
	var side := -1.0 if flip else 1.0
	for i in range(7):
		var ox := (i - 3.0) / 3.0 * width
		var h := (5.0 + absf(sin(phase * 1.7 + i)) * 9.0) * ppm
		var top := _point(x + ox / ppm * 0.4, d, 2.0 + absf(sin(phase + i)) * 3.0)
		draw_line(base + Vector2(ox, 0), top + Vector2(ox * 0.25, -h * 0.4), Color(0, 0, 0, 0.18 * p), maxf(0.6, 1.4 * p))
	_ellipse(base + Vector2(0, -1.0 * ppm), Vector2(width * 0.7, 8.0 * p), Color(0, 0, 0, 0.22))
	for i in range(10):
		var r := (0.9 + absf(sin(phase * 2.3 + i * 1.7))) * 2.4 * p
		var ox := (i - 4.5) / 4.5 * width * 0.72
		var oy := -absf(i - 4.5) * 3.2 * p
		draw_circle(base + Vector2(ox + side * r, oy), maxf(0.7, r), Color(_palette("#8f8777", "#665a4d"), 0.82))
	for i in range(3):
		var ox := (-1.0 + i) * width * 0.22
		draw_rect(Rect2(base + Vector2(ox, -14.0 * p), Vector2(width * 0.12, 10.0 * p)), Color(_palette("#5b6358", "#4d4336"), 0.35))

func _draw_rv(obj: Dictionary) -> void:
	var rx: float = float(obj.x)
	var rd: float = float(obj.depth)
	_draw_sprite("rv", rx, rd, false, 1.0, 0.0, Color.WHITE)
	var p := _persp(rd)
	if not combat and p > 0.2:
		var back := _project(rx, rd + 2.3)
		for i in range(3):
			var tt := fposmod(clock * 0.85 + float(i) * 0.33, 1.0)
			var dp := back + Vector2(-16.0 - tt * 24.0, -4.0 * p - tt * 5.0)
			_ellipse(dp, Vector2(15, 5.5) * p * (0.7 + tt * 0.9), Color(0.84, 0.82, 0.72, 0.085 * (1.0 - tt)))
	if dusk_mix > 0.05 and not combat:
		var pool := _project(rx, rd + 6.2)
		_ellipse(pool, Vector2(76, 21) * p, Color(1.0, 0.87, 0.60, 0.17 * dusk_mix))
		_ellipse(pool, Vector2(34, 9) * p, Color(1.0, 0.92, 0.72, 0.14 * dusk_mix))
		var tl := _point(rx - 0.95, rd, 0.62)
		var tr := _point(rx + 0.95, rd, 0.62)
		var tail := Color(1.0, 0.24, 0.13, 0.72 * dusk_mix)
		_ellipse(tl, Vector2(9, 6.5) * p, Color(1.0, 0.30, 0.16, 0.17 * dusk_mix))
		_ellipse(tr, Vector2(9, 6.5) * p, Color(1.0, 0.30, 0.16, 0.17 * dusk_mix))
		_ellipse(tl, Vector2(4.2, 3.2) * p, tail)
		_ellipse(tr, Vector2(4.2, 3.2) * p, tail)
		var back := _project(rx, rd - 2.0)
		_ellipse(back, Vector2(30, 9) * p, Color(1.0, 0.24, 0.14, 0.05 * dusk_mix))
	if p > 0.05 and not combat:
		var wheel := _project(rx, rd + 4.6)
		for i in range(3):
			var t := fposmod(clock * 0.85 + i * 0.33, 1.0)
			_ellipse(wheel + Vector2(-18.0 * p - t * 44.0 * p, -4.0 * p - t * 16.0 * p),
				Vector2(10, 7) * p * (0.6 + t * 1.3), Color(0.86, 0.89, 0.85, 0.12 * (1.0 - t)))
		for i in range(5):
			var t := fposmod(clock * 1.05 + i * 0.16, 1.0)
			var dd := rd + 2.0 + t * 7.0
			var dp := _project(rx - 0.2, dd)
			_ellipse(dp + Vector2(-8.0 * p, -5.0 * p), Vector2(20, 7) * p * (0.55 + t * 1.8), Color(0.82, 0.76, 0.60, 0.10 * (1.0 - t)))

func _draw_hero(obj: Dictionary) -> void:
	var recoil := hero_recoil
	if _flash_strength > 0.03:
		var p := _persp(float(obj.depth))
		var g := _project(float(obj.x) - 0.6, float(obj.depth) + 0.3)
		_ellipse(g, Vector2(52, 17) * p * (0.8 + 0.45 * _flash_strength), Color(1.0, 0.84, 0.5, 0.11 * _flash_strength))
		_ellipse(g, Vector2(24, 8) * p, Color(1.0, 0.92, 0.62, 0.10 * _flash_strength))
	var tint := Color(1.20, 1.16, 1.10)
	if _flash_strength > 0.03:
		tint = Color(1.24, 1.18, 1.06)
	_draw_sprite("hero", float(obj.x) - recoil * 0.05, float(obj.depth) + recoil * 0.12, true, 1.30, 0.0, tint)

func _draw_enemy(obj: Dictionary) -> void:
	var kind := String(obj.kind)
	var frame_count := 4 if kind == "zombie" else 2
	var frame := int(clock * 3.2 + obj.phase) % frame_count
	var tex_kind: String = kind + "_" + str(frame)
	if _flash_strength > 0.35 and absf(float(obj.x) - float(enemies[fire_target].x)) < 0.01:
		tex_kind = kind + "_atk"
	var hit := float(obj.hit)
	var tint := Color.WHITE
	var push := 0.0
	if hit > 0.01:
		var k := clampf(hit / 0.18, 0.0, 1.0)
		tint = Color.WHITE.lerp(Color(1.5, 0.84, 0.84), k)
		push = 0.32 * k
	_draw_sprite(tex_kind, float(obj.x) + push, float(obj.depth), float(obj.x) < -0.3, 1.0, 0.0, tint)

func _draw_sprite(kind: String, x: float, d: float, flip: bool, scale_mul: float, sway: float, tint_base: Color) -> void:
	if d < 0.4 or d > FAR:
		return
	if not TEX.has(kind) or not meta.has(kind):
		return
	var p := _persp(d)
	if p <= 0.002:
		return
	var ppm: float = p * near_ppm
	var s: float = ppm / float(meta[kind].ppm) * scale_mul
	var pos := _project(x, d)
	var shadow_key := kind
	if kind.begins_with("zombie"):
		shadow_key = "zombie"
	elif kind.begins_with("brute"):
		shadow_key = "brute"
	elif kind.begins_with("crawler"):
		shadow_key = "crawler"
	var shadow: Vector2 = SHADOW.get(shadow_key, Vector2(0.6, 0.2)) * scale_mul
	var alpha := clampf(p * 6.0, 0.0, 1.0)
	var sink: float = float(SINK.get(shadow_key, 0.0))
	pos.y += sink * ppm
	var is_actor := kind == "hero" or kind.begins_with("zombie") or kind.begins_with("brute") or kind.begins_with("crawler")
	var sh_alpha := 0.20
	if kind.begins_with("building"):
		sh_alpha = 0.055
	elif shadow_key == "tree":
		sh_alpha = 0.085
	elif shadow_key == "bus" or shadow_key == "rv":
		sh_alpha = 0.12
	var sh_radius := shadow * ppm
	if shadow_key == "tree":
		sh_radius *= 0.68
	_shadow(pos + Vector2(-shadow.x * ppm * 0.12, 0), sh_radius, sh_alpha * alpha)
	if shadow_key == "tree" or shadow_key == "traffic_light":
		var long_r := Vector2(shadow.x * ppm * (1.5 if shadow_key == "tree" else 2.1), shadow.y * ppm * 0.55)
		var long_a := 0.05 if shadow_key == "tree" else 0.085
		_shadow_dir(pos + Vector2(-shadow.x * ppm * 0.52, shadow.y * ppm * 0.5), long_r, long_a * alpha, 2.37)
	elif is_actor:
		var cast_r := Vector2(shadow.x * ppm * 1.75, shadow.y * ppm * 0.72)
		_shadow_dir(pos + Vector2(-shadow.x * ppm * 0.44, shadow.y * ppm * 0.24), cast_r, 0.19 * alpha, 2.42)
	var tint := _fog_tint(tint_base, p)
	if kind.begins_with("building"):
		tint = tint.lerp(_palette("#cfe2d6", "#c49c8c"), 0.42)
	if dusk_mix > 0.01:
		tint = tint.lerp(Color(1.08, 0.88, 0.76, tint.a), dusk_mix * 0.42)
	var scale_vec := Vector2(-s if flip else s, s)
	if kind == "hero":
		scale_vec.y *= 1.0 + 0.008 * sin(clock * 1.7)
		sway += sin(clock * 0.9) * 0.008
	draw_set_transform(pos, sway, scale_vec)
	var foot := Vector2(float(meta[kind].foot[0]), float(meta[kind].foot[1]))
	if is_actor and p > 0.04:
		var ow := clampf(p * 2.7, 0.8, 2.7)
		var out_col := Color(0.04, 0.05, 0.06, 0.60 * alpha)
		for off in [Vector2(-ow, 0.0), Vector2(ow, 0.0), Vector2(0.0, -ow), Vector2(0.0, ow),
				Vector2(ow * 0.7, -ow * 0.7), Vector2(-ow * 0.7, -ow * 0.7),
				Vector2(ow * 0.7, ow * 0.7), Vector2(-ow * 0.7, ow * 0.7)]:
			var o: Vector2 = off
			draw_texture(TEX[kind], -foot + Vector2(o.x / scale_vec.x, o.y / scale_vec.y), out_col)
		var rim := Color(1.0, 0.92, 0.74, (0.30 + 0.30 * dusk_mix) * alpha)
		draw_texture(TEX[kind], -foot + Vector2(1.3 / scale_vec.x, -1.5 / scale_vec.y), rim)
	draw_texture(TEX[kind], -foot, tint)
	draw_set_transform(Vector2.ZERO)
	if kind == "hero":
		_draw_gunfire(pos, ppm, flip)

func _shadow(pos: Vector2, radius: Vector2, alpha: float) -> void:
	if radius.x <= 0.5:
		return
	draw_set_transform(pos, 0.0, Vector2(radius.x / 48.0, radius.y / 48.0))
	draw_texture(_shadow_tex, Vector2(-48, -48), Color(0.05, 0.10, 0.07, alpha))
	draw_set_transform(Vector2.ZERO)

func _shadow_dir(pos: Vector2, radius: Vector2, alpha: float, ang: float) -> void:
	if radius.x <= 0.5 or alpha <= 0.004:
		return
	draw_set_transform(pos, ang, Vector2(radius.x / 48.0, radius.y / 48.0))
	draw_texture(_shadow_tex, Vector2(-48, -48), Color(0.05, 0.10, 0.07, alpha))
	draw_set_transform(Vector2.ZERO)

func _draw_cloud_shadows() -> void:
	if combat:
		return
	var tint := Color(0.10, 0.16, 0.14, 0.014 * (1.0 - dusk_mix * 0.55))
	for i in range(3):
		var w := 270.0 + 95.0 * float(i)
		var x := fposmod(float(i) * 470.0 + travel * (0.06 + 0.02 * float(i)), W + 760.0) - 380.0
		var y := 340.0 + float(i) * 128.0
		draw_set_transform(Vector2(x, y), 0.0, Vector2(w / 48.0, w * 0.27 / 48.0))
		draw_texture(_shadow_tex, Vector2(-48, -48), tint)
	draw_set_transform(Vector2.ZERO)

func _draw_gunfire(pos: Vector2, ppm: float, flip: bool) -> void:
	if _flash_strength <= 0.02:
		return
	var local := Vector2(-0.473, 1.167)
	if meta.has("hero") and meta["hero"].has("muzzle"):
		var m: Array = meta["hero"]["muzzle"]
		local = Vector2(float(m[0]), float(m[1]))
	if flip:
		local.x = -local.x
	var muzzle := pos + Vector2(local.x, -local.y) * ppm
	var target_obj: Dictionary = enemies[fire_target]
	var target := _point(float(target_obj.x), float(target_obj.depth), 1.25)
	var alpha := _flash_strength
	for i in range(4):
		var ang := i * TAU / 4.0 + 0.5
		draw_line(muzzle, muzzle + Vector2(cos(ang), sin(ang)) * 26.0 * alpha,
			Color(1.0, 0.74, 0.34, 0.18 * alpha), 7.0, true)
	draw_line(muzzle, target, Color(1.0, 0.66, 0.24, 0.30 * alpha), 4.0, true)
	draw_line(muzzle, target, Color(1.0, 0.95, 0.72, 0.9 * alpha), 1.4, true)
	for i in range(6):
		var ang2 := i * TAU / 6.0 + 0.3
		var dir := Vector2(cos(ang2), sin(ang2))
		draw_line(muzzle + dir * 3.0, muzzle + dir * (9.0 + (i % 3) * 4.0), Color(1.0, 0.80, 0.32, alpha), 2.2, true)
	draw_circle(muzzle, 4.5 * alpha, Color(1.0, 0.96, 0.78, 0.85 * alpha))
	for i in range(5):
		var dir2 := Vector2(cos(i * 1.7 + 0.3), sin(i * 1.7 + 0.3))
		draw_line(target, target + dir2 * 11.0, Color(1.0, 0.82, 0.46, 0.75 * alpha), 1.6, true)
	draw_arc(target, 10.0, 0.0, TAU, 24, Color(1.0, 0.92, 0.74, 0.6 * alpha), 1.2, true)
	var smoke_dir := Vector2(-local.x * 0.65, -0.25)
	for i in range(6):
		var t := fposmod(clock * 7.2 + i * 0.18, 1.0)
		var sp := muzzle + smoke_dir * t * 34.0 * ppm + Vector2(sin(i * 2.1 + t * 4.0), -1.0) * (6.0 + t * 16.0)
		draw_circle(sp, maxf(1.0, (3.0 + t * 9.0) * ppm * 0.22), Color(0.78, 0.80, 0.74, 0.08 * (1.0 - t) * alpha * 5.0))
	for i in range(12):
		var ang := -1.2 + i * 0.29
		var len := 7.0 + (i % 4) * 5.0
		draw_line(target, target + Vector2(cos(ang), sin(ang)) * len * (0.5 + alpha), Color(0.34, 0.05, 0.07, 0.45 * alpha), 1.5, true)
	for i in range(6):
		var ang := i * 1.45
		draw_circle(target + Vector2(cos(ang), sin(ang)) * (6.0 + i % 3 * 4.0), maxf(0.7, 1.3 * alpha), Color(0.32, 0.22, 0.14, 0.55 * alpha))
	var br := 15.0 + 2.0 * sin(clock * 12.0)
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			var corner := target + Vector2(sx * br, sy * br * 0.55)
			draw_line(corner, corner - Vector2(sx * 6.0, 0.0), Color(1.0, 0.55, 0.35, 0.55 * alpha), 1.4, true)
			draw_line(corner, corner - Vector2(0.0, sy * 4.0), Color(1.0, 0.55, 0.35, 0.55 * alpha), 1.4, true)
	if fire_clock < 2.0:
		for k in range(2):
			var t := fposmod(fire_clock + float(k) * 0.16, 0.58)
			if t > 0.46:
				continue
			var ca := clampf(1.0 - t * 2.2, 0.0, 1.0)
			var origin := muzzle + Vector2(-0.02 * ppm, -0.10 * ppm)
			var cp := origin + Vector2(-46.0 * t, -120.0 * t + 240.0 * t * t)
			var cw := maxf(1.4, 2.8 * ppm / 68.6)
			draw_set_transform(cp, t * 18.0 + float(k) * 1.7, Vector2.ONE)
			draw_rect(Rect2(-cw * 0.5, -cw * 0.16, cw, cw * 0.32), Color(0.86, 0.68, 0.32, 0.9 * ca))
			draw_rect(Rect2(-cw * 0.5, -cw * 0.16, cw * 0.3, cw * 0.32), Color(0.98, 0.86, 0.52, 0.95 * ca))
			draw_set_transform(Vector2.ZERO)

func _draw_foreground() -> void:
	var dark := Color(0.05, 0.10, 0.06, 0.94)
	var mid := Color(0.09, 0.16, 0.08, 0.90)
	var lit := Color(0.16, 0.25, 0.10, 0.84)
	var clusters := [[-40.0, 1.0, 0.0, 16], [W + 30.0, -1.0, 1.7, 16], [96.0, 1.0, 3.1, 10], [W - 118.0, -1.0, 4.4, 9], [636.0, 1.0, 5.2, 6]]
	for cluster in clusters:
		var base_x: float = cluster[0]
		var dir: float = cluster[1]
		var phase: float = cluster[2]
		var count: int = cluster[3]
		for i in range(count):
			var bx := base_x + dir * (i * 17.0 + sin(float(phase) + i) * 6.0)
			var h := (112.0 - i * 3.5) * (0.7 + 0.3 * absf(sin(i * 2.3 + float(phase))))
			var sway := sin(clock * 1.3 + float(phase) + i) * (6.0 + h * 0.03)
			var w := 3.0 + (i % 3) * 2.2
			var tip := Vector2(bx + sway, H - h)
			var col := dark
			if i % 3 == 1:
				col = mid
			elif i % 3 == 2:
				col = lit
			draw_colored_polygon(PackedVector2Array([
				Vector2(bx - w, H + 12), Vector2(bx + w, H + 12), tip,
			]), col)
			if i % 4 == 0:
				draw_line(tip + Vector2(0, 3), tip + Vector2(sway * 0.15, -7), Color(0.34, 0.40, 0.17, 0.55), 1.0, true)
	draw_rect(Rect2(0, H - 30, W, 30), Color(0.03, 0.06, 0.04, 0.16))
	for i in range(38):
		var x := fposmod(float(i) * 97.3 + clock * (4.0 + i % 5) + sin(clock * 0.4 + i) * 22.0, W)
		var y := 210.0 + fposmod(float(i) * 53.7 + sin(clock * 0.5 + float(i)) * 14.0, 400.0)
		var a := 0.10 + 0.16 * absf(sin(clock * 0.9 + i * 1.7))
		draw_circle(Vector2(x, y), 1.1 + (i % 3) * 0.5, Color(1.0, 0.96, 0.82, a))

func _ellipse(center: Vector2, radius: Vector2, color: Color) -> void:
	if radius.x < 0.25 or radius.y < 0.25:
		return
	var points := PackedVector2Array()
	for i in range(26):
		var a := i * TAU / 26.0
		points.append(center + Vector2(cos(a) * radius.x, sin(a) * radius.y))
	draw_colored_polygon(points, color)
