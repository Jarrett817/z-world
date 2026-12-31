extends SceneTree
## 一次性烘焙：把房车车壳贴图（gs_001.glb 里 Object_16 的 albedo，原本是橙黄 "wilkinson coach" 大巴涂装）
## 重绘成参考图那种「灰白装甲 + 金条」：
##   A 类（橙色车漆 / 锈迹 / 泥点）：按亮度重映射成暖灰白装甲，保留原有的板缝、划痕、脏污层次
##   B 类（车侧那条米色腰线）：改成金色条带
##   其余（车窗玻璃、黑胶条、镀铬、车灯、车牌）原样不动
## 用法：& $g --headless --path D:\Projects\z-world\godot --script res://tools/bake_grey_hull.gd

const SRC_TEX := "res://assets/rv/gs_001.glb"
const OUT_PNG := "res://assets/rv/gs001_hull_grey.png"
const OUT_PREVIEW := "D:/Projects/z-world/.backup/rvtex/hull_grey_preview.jpg"
const TARGET := 2048

func _initialize() -> void:
	var ps: PackedScene = load(SRC_TEX)
	var inst: Node = ps.instantiate()
	var mi := inst.find_child("Object_16", true, false) as MeshInstance3D
	if mi == null:
		print("BAKEFAIL no Object_16")
		quit()
		return
	var m := mi.mesh.surface_get_material(0) as StandardMaterial3D
	var img: Image = m.albedo_texture.get_image()
	print("BAKE src=", img.get_size(), " fmt=", img.get_format())
	# glb 里的贴图带着 VRAM 压缩格式，必须先解压，否则 get_pixel 会逐像素刷 "Can't get_pixel() on compressed image"
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	img.resize(TARGET, TARGET, Image.INTERPOLATE_LANCZOS)
	var armor := 0
	var gold := 0
	var total := TARGET * TARGET
	for y in TARGET:
		for x in TARGET:
			var c := img.get_pixel(x, y)
			var h := c.h
			var s := c.s
			var v := c.v
			if v > 0.80 and s > 0.10 and s < 0.50 and h > 0.06 and h < 0.18:
				# 米色腰线 → 金条（保留原条带的明暗，暗处不发黑；别推太亮，否则读成纯黄）
				var k := clampf(0.85 + 0.35 * (v - 0.80), 0.78, 1.08)
				img.set_pixel(x, y, Color(0.80 * k, 0.61 * k, 0.26 * k, c.a))
				gold += 1
			elif s >= 0.26 and h > 0.0 and h < 0.17 and v >= 0.15:
				# 橙色车漆 / 锈色脏污 / 车头橙色箭头 → 暖灰白装甲板（压到 0.62 封顶，白得太干净会读成新校车）
				var l := clampf(0.12 + 0.58 * v, 0.12, 0.62)
				img.set_pixel(x, y, Color(l * 1.005, l * 0.995, l * 0.955, c.a))
				armor += 1
	img.save_png(OUT_PNG)
	var prev: Image = img.duplicate()
	prev.resize(1024, 1024, Image.INTERPOLATE_LANCZOS)
	prev.save_jpg(OUT_PREVIEW, 0.86)
	print("BAKED armor=", armor, " gold=", gold, " rest=", total - armor - gold, " -> ", OUT_PNG)
	print("BAKEDONE")
	quit()
