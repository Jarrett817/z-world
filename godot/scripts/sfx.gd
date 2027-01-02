class_name Sfx
extends Node
## 音效中心：外部 CC0/CC-BY 素材统一播放（署名见 data/credits.json）。2D 池（UI/枪声/拾取）+ 3D 池（丧尸方位衰减）+ 引擎循环。

const DIR := "res://assets/sfx/"
const KEYS := ["gunshot", "reload", "zombie_die", "zombie_growl", "zombie_bite", "run_over", "zombie_thud", "pickup", "story_open", "engine"]
const POOL_2D := 8
const POOL_3D := 6
const HORDE_INTERVAL := {"zombie_growl": 0.55, "zombie_bite": 0.18, "screamer_screech": 2.4}
const HORDE_LIMIT := {"zombie_growl": 2, "zombie_bite": 3, "screamer_screech": 1}
const MUFFLED_3D_KEYS := ["zombie_growl", "screamer_screech", "bloater_tick", "explosion_blast"]
const SAMPLE_RATE := 22050
const STEP_KINDS := ["asphalt", "gravel", "grass", "metal"]

var _streams: Dictionary = {}
var _pool2d: Array[AudioStreamPlayer] = []
var _i2d := 0
var _pool3d: Array[AudioStreamPlayer3D] = []
var _i3d := 0
var _last_horde_sound: Dictionary = {}
var _missing_warned: Dictionary = {}
var _engine: AudioStreamPlayer
var _ambient: AudioStreamPlayer
var rv_growl_attenuation_db := 0.0
var _rv_interior := false

func _ready() -> void:
	for k in KEYS:
		_streams[k] = load(DIR + k + ".wav")
	for i in POOL_2D:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_pool2d.append(p)
	for i in POOL_3D:
		var p := AudioStreamPlayer3D.new()
		p.bus = "SFX"
		p.max_distance = 55.0
		p.unit_size = 7.0
		add_child(p)
		_pool3d.append(p)
	# 引擎循环：WAV 首尾已交叉淡化为无缝接缝，LOOP_FORWARD 无咔哒
	var eng: AudioStreamWAV = _streams["engine"]
	eng.loop_mode = AudioStreamWAV.LOOP_FORWARD
	eng.loop_begin = 0
	eng.loop_end = eng.get_data().size() / 2
	_engine = AudioStreamPlayer.new()
	_engine.bus = "SFX"
	_engine.stream = eng
	add_child(_engine)
	# 程序化补足缺失音层：环境音 + 分地面脚步（素材缺失时纯代码合成）
	if DisplayServer.get_name() != "headless":
		_build_synth()
		_start_ambient()

## 2D 播放：pitch 基准 + var_ 随机浮动，避免重复感
func play(key: String, pitch := 1.0, var_ := 0.07, vol := 0.0) -> void:
	if DisplayServer.get_name() == "headless" or not _has_stream(key):
		return
	var p := _pool2d[_i2d]
	_i2d = (_i2d + 1) % POOL_2D
	p.bus = _bus_for(key)
	p.stream = _streams[key]
	p.pitch_scale = pitch * (1.0 + randf_range(-var_, var_))
	p.volume_db = vol
	p.play()

## 3D 播放：按世界坐标衰减（Sfx 父链无 3D 变换，global 即世界坐标）
func play3d(key: String, pos: Vector3, pitch := 1.0, var_ := 0.07, vol := 0.0) -> void:
	if DisplayServer.get_name() == "headless" or not _has_stream(key):
		return
	# 尸群声音按整体限流；单只仍保留 3D 方位，几十只围车时不会同帧叠满音池
	if HORDE_INTERVAL.has(key):
		var now := float(Time.get_ticks_msec()) / 1000.0
		if now - float(_last_horde_sound.get(key, -1000.0)) < float(HORDE_INTERVAL[key]):
			return
		var playing := 0
		for voice in _pool3d:
			if voice.playing and voice.stream == _streams[key]:
				playing += 1
		if playing >= int(HORDE_LIMIT[key]):
			return
		_last_horde_sound[key] = now
	var p := _pool3d[_i3d]
	_i3d = (_i3d + 1) % POOL_3D
	p.bus = _bus_for(key)
	p.stream = _streams[key]
	p.global_position = pos
	p.pitch_scale = pitch * (1.0 + randf_range(-var_, var_))
	p.set_meta("base_vol", vol)
	var muffled_world := key in MUFFLED_3D_KEYS
	p.volume_db = vol - (rv_growl_attenuation_db if _rv_interior and muffled_world else 0.0)
	p.play()

## 自检/截帧钩子：确认程序化音色已注册，但不触发缺失警告。
func is_stream_registered(key: String) -> bool:
	return _streams.has(key)

## 单个音效缺失时只警告一次并静音，不能让音效资源问题中断碰撞/战斗结算
func _has_stream(key: String) -> bool:
	if _streams.get(key) != null:
		return true
	if not _missing_warned.has(key):
		_missing_warned[key] = true
		push_warning("Missing SFX stream: " + key)
	return false

## 房车隔音只压车外氛围/怪物声源；切换视角时已播放的对应 3D 音也立即调整，枪械等战斗反馈不变
func set_rv_interior(active: bool) -> void:
	if _rv_interior == active:
		return
	_rv_interior = active
	var muffled_streams: Array[AudioStream] = []
	for key in MUFFLED_3D_KEYS:
		var stream: AudioStream = _streams.get(key)
		if stream != null:
			muffled_streams.append(stream)
	if muffled_streams.is_empty():
		return
	for p in _pool3d:
		if p.stream in muffled_streams:
			p.volume_db = float(p.get_meta("base_vol", 0.0)) - (rv_growl_attenuation_db if active else 0.0)

## 引擎音随车速：speed01 = speed_kmh / 极速
func set_engine(speed01: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if speed01 <= 0.02:
		if _engine.playing:
			_engine.stop()
		return
	if not _engine.playing:
		_engine.play()
	_engine.pitch_scale = 0.75 + speed01 * 0.85
	_engine.volume_db = -21.0 + speed01 * 11.0

## 枪声走独立混响总线，其余音效仍用 SFX
func _bus_for(key: String) -> String:
	return "Gunshot" if key == "gunshot" and AudioServer.get_bus_index("Gunshot") != -1 else "SFX"

## 浮点采样 → 16bit 单声道 WAV；loop=true 时首尾无缝循环
func _make_wav(samples: PackedFloat32Array, loop := false) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = SAMPLE_RATE
	w.stereo = false
	w.data = data
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = samples.size()
	return w

## 生成脚步与环境音流，写入 _streams 供 play/play3d 统一调度
func _build_synth() -> void:
	for k in STEP_KINDS:
		_streams["step_" + k] = _make_step(k)
	_streams["ambient"] = _make_ambient()
	_streams["hit_flesh"] = _make_hit("flesh")
	_streams["hit_head"] = _make_hit("head")
	_streams["player_hurt"] = _make_hit("hurt")
	_streams["rv_crash"] = _make_rv_crash()
	_streams["screamer_screech"] = _make_screech()
	_streams["bloater_tick"] = _make_bloater_tick()
	_streams["explosion_blast"] = _make_explosion_blast()

## 按地面材质合成短促脚步：柏油硬、碎石碎、草地闷、金属脆、木板实
func _make_step(kind: String) -> AudioStreamWAV:
	var dur := 0.2
	match kind:
		"gravel": dur = 0.24
		"metal": dur = 0.32
		"grass": dur = 0.22
	var n := int(SAMPLE_RATE * dur)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(kind)
	var low := 0.0
	var low2 := 0.0
	for i in n:
		var t := float(i) / SAMPLE_RATE
		var white := rng.randf_range(-1.0, 1.0)
		var v := 0.0
		var env := 1.0
		match kind:
			"asphalt":
				low += 0.3 * (white - low)
				v = low * 0.55 + sin(TAU * 92.0 * t) * 0.38
				env = exp(-t * 30.0)
			"gravel":
				low += 0.16 * (white - low)
				var crackle := white if rng.randf() < 0.14 else 0.0
				v = low * 0.7 + crackle * 0.42
				env = exp(-t * 17.0)
			"grass":
				low += 0.06 * (white - low)
				low2 += 0.02 * (low - low2)
				v = low2 * 1.6 + low * 0.25
				env = exp(-t * 13.0)
			"metal":
				low += 0.25 * (white - low)
				v = low * 0.3 + sin(TAU * 1350.0 * t) * 0.26 + sin(TAU * 2050.0 * t) * 0.14
				env = exp(-t * 9.0)
		out[i] = clampf(v * env * 0.62, -1.0, 1.0)
	return _make_wav(out)

## 命中与受伤音：肉体闷响 / 爆头脆裂 / 玩家负伤低喘（纯合成，避免缺素材时静音）
func _make_hit(kind: String) -> AudioStreamWAV:
	var dur := 0.18
	match kind:
		"head": dur = 0.14
		"hurt": dur = 0.42
	var n := int(SAMPLE_RATE * dur)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(kind)
	var low := 0.0
	var low2 := 0.0
	for i in n:
		var t := float(i) / SAMPLE_RATE
		var white := rng.randf_range(-1.0, 1.0)
		var v := 0.0
		var env := 1.0
		match kind:
			"flesh":
				low += 0.22 * (white - low)
				v = low * 0.85 + sin(TAU * 92.0 * t) * 0.5
				env = exp(-t * 26.0)
			"head":
				low += 0.5 * (white - low)
				v = low * 0.55 + sin(TAU * 1650.0 * t) * 0.33 + sin(TAU * 980.0 * t) * 0.2
				env = exp(-t * 42.0)
			"hurt":
				low += 0.05 * (white - low)
				low2 += 0.012 * (low - low2)
				v = low2 * 2.2 + sin(TAU * (118.0 - 26.0 * t) * t) * 0.32
				env = exp(-t * 5.5)
		out[i] = clampf(v * env * 0.7, -1.0, 1.0)
	return _make_wav(out)

## 首领撞车：低频车体轰击 + 破碎噪声 + 非谐金属残响，纯合成避免缺 wav 时打断结算
func _make_rv_crash() -> AudioStreamWAV:
	var dur := 0.72
	var n := int(SAMPLE_RATE * dur)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("rv_crash")
	var low := 0.0
	var crunch := 0.0
	for i in n:
		var t := float(i) / SAMPLE_RATE
		var white := rng.randf_range(-1.0, 1.0)
		low += 0.10 * (white - low)
		crunch += 0.42 * (white - crunch)
		var attack := minf(t * 420.0, 1.0)
		var thump := sin(TAU * (68.0 - 22.0 * t) * t) * exp(-t * 9.5)
		var metal := (sin(TAU * 430.0 * t) + 0.50 * sin(TAU * 647.0 * t) \
			+ 0.28 * sin(TAU * 1180.0 * t)) * exp(-t * 7.0)
		var noise_hit := crunch * exp(-t * 20.0)
		var debris := 0.22 * low * exp(-pow((t - 0.18) * 11.0, 2.0))
		var v := (thump * 0.82 + metal * 0.20 + noise_hit * 0.42 + debris) * attack
		out[i] = clampf(tanh(v * 1.35) * 0.82, -1.0, 1.0)
	return _make_wav(out)

## 尖叫者发现目标的嘶叫：上冲后回落的高频双失谐锯齿音 + 气声噪声，
## 7.5Hz 颤音模拟破音；纯合成，不依赖外部配音素材，时长约 1.05s。
func _make_screech() -> AudioStreamWAV:
	var dur := 1.05
	var n := int(SAMPLE_RATE * dur)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("screamer_screech")
	var phase_a := 0.0
	var phase_b := 0.0
	var low := 0.0
	for i in n:
		var t := float(i) / SAMPLE_RATE
		var freq := 0.0
		if t < 0.22:
			freq = lerpf(520.0, 1080.0, t / 0.22)
		else:
			freq = lerpf(1080.0, 620.0, clampf((t - 0.22) / (dur - 0.22), 0.0, 1.0))
		freq *= 1.0 + 0.022 * sin(TAU * 18.0 * t) + 0.011 * sin(TAU * 31.0 * t)
		phase_a = fmod(phase_a + TAU * freq / SAMPLE_RATE, TAU)
		phase_b = fmod(phase_b + TAU * freq * 1.015 / SAMPLE_RATE, TAU)
		var white := rng.randf_range(-1.0, 1.0)
		low += 0.18 * (white - low)
		var breath := white - low
		var tone := sin(phase_a) * 0.62 + sin(phase_b) * 0.30 + sin(phase_a * 2.0) * 0.20
		var cry_pulse := 0.72 + 0.28 * sin(TAU * 7.5 * t)
		var attack := minf(t / 0.035, 1.0)
		var release := 1.0 if t < dur - 0.28 else clampf((dur - t) / 0.28, 0.0, 1.0)
		var env := attack * release * (0.78 + 0.22 * cry_pulse)
		var v := (tone * 0.60 + breath * 0.20) * env
		out[i] = clampf(tanh(v * 2.1) * 0.72, -1.0, 1.0)
	return _make_wav(out)

## BLOATER 引信滴答：短高频塑料爆裂 + 低频鼓腹闷击，约 0.1s；
## 音高由 zombie.gd 按引信进度上移，间隔也同步缩短，避免用长音效糊成一片。
func _make_bloater_tick() -> AudioStreamWAV:
	var dur := 0.10
	var n := int(SAMPLE_RATE * dur)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("bloater_tick")
	var phase := 0.0
	var low_noise := 0.0
	for i in n:
		var t := float(i) / SAMPLE_RATE
		var freq := 215.0 * exp(-t * 15.0) + 62.0
		phase = fmod(phase + TAU * freq / SAMPLE_RATE, TAU)
		var white := rng.randf_range(-1.0, 1.0)
		low_noise += 0.12 * (white - low_noise)
		var click := white - low_noise
		var attack := minf(t / 0.0035, 1.0)
		var body_env := exp(-t * 24.0)
		var click_env := exp(-t * 58.0)
		var v := (sin(phase) * 0.58 * body_env + click * 0.34 * click_env) * attack
		out[i] = clampf(tanh(v * 1.7) * 0.68, -1.0, 1.0)
	return _make_wav(out)

## 爆炸轰响：起始碎裂噪声 + 快速下潜的超低频 + 长衰减闷响，约 1.15s。
## 手雷与 BLOATER 自爆共用；比降调枪声更长，避免爆点只像一次普通开火。
func _make_explosion_blast() -> AudioStreamWAV:
	var dur := 1.15
	var n := int(SAMPLE_RATE * dur)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("explosion_blast")
	var phase := 0.0
	var rumble := 0.0
	var crack := 0.0
	for i in n:
		var t := float(i) / SAMPLE_RATE
		var white := rng.randf_range(-1.0, 1.0)
		rumble += 0.045 * (white - rumble)
		crack += 0.34 * (white - crack)
		var attack := minf(t / 0.004, 1.0)
		var sub_freq := 28.0 + 62.0 * exp(-t * 5.2)
		phase = fmod(phase + TAU * sub_freq / SAMPLE_RATE, TAU)
		var sub := sin(phase) * exp(-t * 2.7)
		var body := rumble * 1.25 * exp(-t * 3.4)
		var initial_crack := (white - crack) * 0.72 * exp(-t * 34.0)
		var debris := 0.0
		if t > 0.06 and t < 0.72 and rng.randf() < 0.018:
			debris = rng.randf_range(-0.20, 0.20) * exp(-(t - 0.06) * 4.0)
		var v := (sub * 0.82 + body * 0.62 + initial_crack * 0.55 + debris) * attack
		out[i] = clampf(tanh(v * 1.55) * 0.86, -1.0, 1.0)
	return _make_wav(out)

## 12 秒环境音：低频风床 + 稀疏鸟鸣 + 远处金属吱呀；首尾交叉淡化保证循环无缝
func _make_ambient() -> AudioStreamWAV:
	var seconds := 12.0
	var total := int(SAMPLE_RATE * seconds)
	var fade := int(SAMPLE_RATE * 0.6)
	var buf := PackedFloat32Array()
	buf.resize(total + fade)
	var rng := RandomNumberGenerator.new()
	rng.seed = 90210
	var low := 0.0
	var low2 := 0.0
	for i in total + fade:
		var t := float(i) / SAMPLE_RATE
		var white := rng.randf_range(-1.0, 1.0)
		low += 0.008 * (white - low)
		low2 += 0.045 * (white - low2)
		var gust := 0.62 + 0.24 * sin(TAU * t / 7.0) + 0.14 * sin(TAU * t / 2.7 + 1.3)
		buf[i] = (low * 2.2 + low2 * 0.22) * gust * 0.55
	_ambient_chirps(buf, 2.0, rng, 3)
	_ambient_chirps(buf, 6.2, rng, 2)
	_ambient_chirps(buf, 9.8, rng, 1)
	_ambient_creak(buf, 4.4, rng)
	_ambient_creak(buf, 10.6, rng)
	# 首尾交叉淡化：buf[total] 接续 total-1 的波形，循环处无咔哒
	for i in fade:
		var f := float(i) / float(fade)
		buf[i] = buf[i] * f + buf[total + i] * (1.0 - f)
	buf.resize(total)
	return _make_wav(buf, true)

## 远处鸟鸣：2~3 声短促上滑啁啾
func _ambient_chirps(buf: PackedFloat32Array, at: float, rng: RandomNumberGenerator, count: int) -> void:
	var start := int(at * SAMPLE_RATE)
	for c in count:
		var s0 := start + int(float(c) * 0.17 * SAMPLE_RATE)
		var dur := 0.08 + rng.randf() * 0.045
		var n := int(dur * SAMPLE_RATE)
		var f0 := rng.randf_range(1900.0, 2500.0)
		var f1 := f0 + rng.randf_range(500.0, 900.0)
		for i in n:
			var idx := s0 + i
			if idx >= buf.size():
				break
			var u := float(i) / float(n)
			var env := sin(PI * u)
			var phase := TAU * lerpf(f0, f1, u) * float(i) / SAMPLE_RATE
			buf[idx] += sin(phase) * env * 0.055

## 远处金属吱呀：慢速弯折的粗糙方波 + 高频摩擦泛音
func _ambient_creak(buf: PackedFloat32Array, at: float, rng: RandomNumberGenerator) -> void:
	var s0 := int(at * SAMPLE_RATE)
	var n := int(0.9 * SAMPLE_RATE)
	var base := rng.randf_range(180.0, 260.0)
	var bend := rng.randf_range(-90.0, 120.0)
	var phase := 0.0
	for i in n:
		var idx := s0 + i
		if idx >= buf.size():
			break
		var u := float(i) / float(n)
		var freq := base + bend * sin(PI * u) + sin(u * 20.0) * 12.0
		phase += TAU * freq / SAMPLE_RATE
		var env := sin(PI * u) * (0.7 + 0.3 * sin(u * 40.0))
		var sq := 1.0 if sin(phase) >= 0.0 else -1.0
		buf[idx] += (sq * 0.5 + sin(phase * 4.3) * 0.28 + sin(phase * 7.1) * 0.12) * env * 0.032

func _start_ambient() -> void:
	_ambient = AudioStreamPlayer.new()
	_ambient.bus = "SFX"
	_ambient.stream = _streams["ambient"]
	_ambient.volume_db = -16.0
	add_child(_ambient)
	_ambient.play()

func _exit_tree() -> void:
	for p in _pool2d:
		p.stop()
		p.stream = null
	for p in _pool3d:
		p.stop()
		p.stream = null
	_engine.stop()
	_engine.stream = null
	if _ambient != null:
		_ambient.stop()
		_ambient.stream = null
	_streams.clear()
