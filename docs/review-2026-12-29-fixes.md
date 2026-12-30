# 2026-12-29 画面 / 穿模 / 手感 修复记录

改动前的完整工作区快照：`.backup/2026-12-29-review/`（`worktree.patch` + 8 个源文件副本），需要回滚直接覆盖或 `git apply -R`。

## 一、穿模（根因已定位）

| # | 现象 | 根因 | 修法 | 位置 |
| --- | --- | --- | --- | --- |
| 1 | 追尾视角车尾一块纯黑椭圆，像车身破了个洞 | 车尾扬尘发射器用的是透明 billboard 材质，开了 `vertex_color_use_as_albedo`，粒子顶点色（color_ramp）被当作纯黑乘到反照率上；粒子在车尾正后方 4.95m 处、又参与阴影投射，白天就是一坨黑 | 去掉 `vertex_color_use_as_albedo`，颜色只由 `albedo_color` + 贴图 alpha 控制；扬尘降到贴地 5cm、体积与亮度同步收紧（alpha 0.42→0.22、quad 0.9→0.85）；所有粒子发射器统一 `cast_shadow = OFF` | `main.gd` `_build_dust()` / `make_emitter` |
| 2 | 尾门窗口一片纯黑贴图，读成"车尾开洞" | GLB 尾门窗面是黑色贴图，无体积感 | 一圈深色金属窗框（4 根条）+ 一层低反射玻璃（albedo 0.05/0.07/0.09、roughness 0.10、metallic 0.35） | `main.gd` `_build_rv()` |
| 3 | 第一人称 M4 枪身横穿下半屏、枪托被近裁剪面剖开露出内筒 | `fps_pos.z = 0.42`，枪托落在相机后 0 附近；`cam.near = 0.12` 直接剖开枪体 | 挂点后移（步枪 0.42→0.58，手枪 0.34→0.46），`cam.near` 0.12→0.05 | `data/guns.json`、`scripts/player.gd` |
| 3b | 第一人称 ADS 整屏被枪托内壁/枪口罩死（只能看到一圈黑） | `ads_basis = cam_b * Basis(UP, PI)` 把枪绕 Y 翻 180°，等于把枪口怼到镜头前；同时挂点只前移 0.34m，枪托后脸正好压在近裁剪面 | 取消 PI 翻转，ADS 挂点前移到 0.80m、下沉 0.19m | `player.gd:755` `_apply_gun()` |
| 4 | 车顶舱盖悬空斜插，和车顶没有任何接触件 | 盖板 `rotation.x = 72°`、位置 `+0.37/+0.41`，无铰链 | 改为铰接闭合：盖板压在框内、加两只铰链 + 把手 | `main.gd` `_build_roof_rig()` |
| 5 | 车内抢修的 1.8m 长消音器（半径 0.26 的圆柱）贴着枪口 | 长度按米写死，与模型缩放无关 | 未改（仅车内模式生效，跟随枪口，暂不动以免影响车内描边） | `player.gd:265` |

## 二、画面

| 项 | 改前 | 改后 |
| --- | --- | --- |
| 渲染分辨率 | 1280×720（无抗锯齿，护栏/电线全锯齿） | 窗口低于 1600×900 自动抬到 1600×900；`project.godot` 视口同步改 1600×900 |
| 抗锯齿 | 无 | MSAA 4x（`anti_aliasing/quality/msaa_3d=2`）+ debanding |
| 空气透视 | 密度 0.00065、雾色近白、sky_affect 0.12 → 远景被洗成一片白 | 密度 0.00034、雾色 (0.60,0.70,0.79)、sky_affect 0.34，城市天际线/山脊能透出来 |
| 雨/暴雨/雪 | 0.006 / 0.0095 / 0.009 直接把画面糊掉 | 0.0028 / 0.0042 / 0.0040 |
| 夜间行车 | 只有发光车道线能看见，前方路面读不到 | 远光 22→30、角度 55→62、下压 9°→6.5°；新增 78° 近场宽角补光（射程 34m、能量 15×系数）；近场点光射程 16→24、衰减 1.4→1.0；夜间环境光 1.6 → 0.65、色 (0.22,0.27,0.38)→(0.09,0.12,0.18)，避免夜里草地亮得像白天 |
| 调色 | 只有颗粒/脏污/暗角 | 后处理加分级：暗部偏青、亮部偏暖、轻微去饱和 + 轻 S 曲线，写实贴图与卡通色块拉到同一色阶 |
| HUD | 桌面端常驻整列触屏虚拟键（起身/视角/驻车/天窗/下车/开火/换弹/换枪/下蹲…） | 仅移动端导出时显示（`OS.has_feature("mobile")`） |

## 三、玩法手感

- 丧尸追击从匀速直线改为 **扑击 0.85s → 踉跄 0.45s** 的循环（速度 1.30x / 0.32x，贴脸后恢复全速），动画速率同步，读得出"扑上来—缓一下"的节奏，不再像扫地机器人滑行。位置：`zombie.gd` `_chase()`。

## 四、验收（同一套 `--shot` 通道，1600×900）

| 场景 | 改前 | 改后（最终一版实测） |
| --- | --- | --- |
| 驾驶 | 60fps / 2417 draw / 2.46M prim / 947MB | 60fps / 2568 draw / 2.60M prim / 1116MB |
| 第一人称 | 60fps / ~2000 draw | 60fps / 2108 draw / 2.35M prim |
| 第一人称 ADS | 整屏被枪body挡死 | 60fps，瞄具落在准星处，前方路面可见 |
| 车内 | 60fps / 3858 draw | 60fps / 3869 draw / 2.87M prim |
| 夜间 22:04 | 只能看见车道线 | 60fps / 2466 draw，车头光斑照亮路面与护栏 |
| 雨天城区 520km | 39fps / process 397ms 尖峰 | 60fps / 1998 draw / 18~21ms |

对比帧：`.screenshots/review/` 下 `drive_perf.png → z_drive.png`、`fps_ads.png → t_ads.png`、`night.png → z_night.png`、`town_rain.png → z_rain.png`。

## 五、第二轮追加（12-30）

| 项 | 做法 | 位置 |
| --- | --- | --- |
| 土路支路是一块硬边棕板 | 条带从每行 2 点改成 4 点：中间两条是路面、最外两条是羽化边（压低 1cm 埋进草地），并把土路材质打开 `vertex_color_use_as_albedo`，羽化边顶点色按 草/土 反射率比 (0.62,1.0,0.66) 偏绿；基色从 (0.29,0.235,0.155) 压到 (0.20,0.165,0.12)，雨天不再像一块浅色板子 | `terrain.gd` `_branch_road()` / `_ensure_materials()` |
| ADS 整屏黑 | 见第一节 3b | `player.gd:755` |

试过但回退：给 `floor` / `ceiling` 克隆材质补偿 UV（按 x1.18 / z1.55 缩放比），出帧对比没有任何变化——说明地板的花纹是贴图本身的设计，不是非等比缩放拉出来的，方案已撤掉，不做无用改动。

## 六、已知未做（需要单独立项）

1. **内饰观感仍偏"素材拼装"**：地板木纹本身是这种波浪花纹、天花板有灯下径向亮带，都不是 UV 拉伸造成的（已用 UV 补偿实测排除），要提升得换贴图重做内饰材质。
2. **美术风格统一**：卡通绿丧尸 / 低多边形树 / Poly Haven 写实废车同屏，需要统一色调与描边策略（换贴图或加风格化 shader），工作量远大于本轮。
3. **玩法断点**：搜刮没有噪音/限时压力、岔路口缺少空间选择、资源消耗不够刚性——属于关卡与数值设计；要动就得先定方向（例如"搜刮出声引怪 + 3 秒读条"还是"负重上限"），否则改出来的只是另一种平衡。

## 七、素材替换（12-30）

| 项 | 做法 | 位置 |
| --- | --- | --- |
| 内饰木纹是"波浪平涂" | 从 Poly Haven（CC0）下载 `old_wooden_floor_02` 与 `plywood` 的 1k Diffuse/Normal/Roughness 共 6 张，落到 `godot/assets/textures/interior/`，`--headless --import` 生成 `.import` 后由 `_retile_interior()` 覆盖 `floor`（tile 0.45 米、rough 0.78、色调 0.85/0.82/0.78）与 `ceiling`（tile 0.42、rough 0.92、色调 0.76/0.73/0.68） | `main.gd` `_retile_interior()` 与 `_build_interior()` 调用处 |
| 贴图被非等比缩放拉花 | 材质开 `uv1_world_triplanar = true` + `uv1_scale = ONE*tile` + `uv1_triplanar_sharpness = 6`，让贴图按世界尺寸铺，不吃节点缩放 | 同上 |
| `kitchen_top` / `dash_top` 覆盖后渲染层刷 `Parameter "material" is null` ×4 | 逐面覆盖也复现，判断这两个节点没有可覆盖表面，已回退，不 hardcode 空材质 | 已回退，代码无残留 |
| 未导入的 jpg 用 `load()` 静默返回 null | 新贴图必须先 `--headless --import`，否则材质为空、画面零变化 | 流程约束 |

验收：`mat_cabin.png` 60fps / 3869 draw / 2.87M prim / 1133MB VRAM / 0 报错；`mat_drive.png` 60fps / 2590 draw / 0 报错。地板已读成有木纹的旧板，天花板为暖色胶合板，比原来的奶油色波浪面明显更像实车。

素材来源：Poly Haven，全站 CC0，可商用、无需署名；直链规律 `https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/<id>/<id>_diff_1k.jpg`，清单走 `https://api.polyhaven.com/assets?t=textures&c=wood`。## 八、第二轮素材替换（12-30 续）

| 项 | 做法 | 位置 |
| --- | --- | --- |
| 树是"绿球插棍" | 程序化松/阔叶树全部换贴图：树干 `pine_bark` / `bark_brown_02`（世界三平面 + 卡通明暗），叶冠 `forest_leaves_04`（世界三平面 + 风摆），共 9 张 1k PBR 落到 `assets/textures/nature/` | `main.gd` `_make_pine()`/`_make_broadleaf()`、新增 `_wind_tri_mat()`/`_tri_std_mat()`/`_load_tex()` |
| 球体/圆柱 UV 会让贴图在极区拉成线 | 叶冠不用 UV，改在着色器里按世界坐标做三面投影取样（`v_wpos` + `abs(v_wnrm)` 权重混合），树被随机缩放也不变形 | `_wind_tri_mat()` 内嵌 shader |
| 长椅是纯色皮面 | `box()` 工厂加第 5 参 `tex_base`：走 Diffuse+Normal+Rough 三平面（`uv1_scale 0.75`），左 3 连/右 3 连的坐垫、靠背、靠背分块共 8 处换成 `brown_leather` | `main.gd` `_build_interior()` |
| 皮革第一版像"碎皮拼贴" | 1.6 铺得太密 + 色调偏白，改成 0.75 更大颗粒、色调压到 (0.80,0.66,0.56)/(0.56,0.47,0.41) | 同上 |
| 开局就"撞上硬障碍" | 排查：撞击对象是 `obstacle_hard` 的占道车/路障，是**故意留单侧车道的设计**；`--drive` 无人驾驶直行不打方向才会撞，真人手操可绕。曾试把景物清出主路(`|x-road_x|` + ROAD_HALF)，会误删支路手工点位，已回退 | `_place_scenery()` 保持原判定 |

验收（1600×900 + 4x MSAA，RTX 4060 Laptop）：`f_cabin.png` 60fps/3858 draw/2.87M prim/1154MB/0 报错；`f_drive.png` 59~60fps/2589 draw/0 报错；`f_zombie.png` 60fps/2479 draw/0 报错。显存 1133→1154MB（+21MB）。

素材来源全部 Poly Haven（CC0，可商用免署名）：`pine_bark`、`bark_brown_02`、`forest_leaves_04`、`brown_leather`。## 九、地表材质（12-30 第三轮）

| 项 | 做法 | 位置 |
| --- | --- | --- |
| 主路是一块纯色黑沥青 | `asphalt_05`（1k Diffuse/Normal/Rough）走世界三平面 `tile 0.30`、色调 (0.62,0.62,0.64)、rough 0.92，外加减频脏污 detail 遮罩压重复；落在 `_mats[18]` | `terrain.gd` 新增 `_texture_mat()` |
| 草甸是 10 米级平涂 | 草地不上 albedo 贴图（会压死分区染色），改用着色器把 `forest_ground_04` 当**亮度乘子**：`ALBEDO = tint * (0.55 + lum * 1.35)`，`tile 0.45`、三平面取样 | `terrain.gd` 新增 `_grass_tex_mat()`，`_mats[0]` |
| 第一版草地整片变白 | 该层顶点不带 COLOR，`COLOR.rgb` 是白，乘出纯白草甸；改回由 tint 给基色（(0.095,0.19,0.075)），出帧恢复绿色且有颗粒 | 同上（已修） |

验收（1600×900 + 4x MSAA）：`t_grass2.png` 60fps/2590 draw/2.60M prim/1168MB/0 报错；回归 `f_night.png`(22:00) 60fps/局内正常、`f_rain.png` 60fps/1201MB、`f_cabin2.png` 61fps、`f_fps.png` 60fps，全部 0 报错。

素材：`asphalt_05`、`forest_ground_04`，均 Poly Haven CC0。
## 十、玩法层：搜刮读条 / 负重上限 / 岔路抉择（2026-12-30）

### 10.1 搜刮从「点一下到手」改成「按住 E 读条 3 秒」
- 落点：`main.gd::_update_loot_interaction(delta)`（原签名无 delta，调用点在 `_process` 的 `combat_active` 分支）。
- 读条期间每 `LOOT_NOISE_STEP = 0.6s` 朝附近丧尸发一次噪音脉冲（`search.noise × 0.55`），所以「站着翻箱子」本身就是风险；松手按 2× 速回退，被逼退就得从头按。
- 满 `LOOT_HOLD = 3.0s` 才 `open_loot()`；面板结算沿用原逻辑（耗油 2、耗时 0.5h、噪音 55、`risk_mult` 抬到 ≥1.25 持续 20s）。
- 提示只用一条 `interact_label`：`E 搜刮 废弃车辆 [######----] 60%`（纯 ASCII 进度条，避免字体缺字形）。
- 打断规则：读条中若有丧尸进到 1.8m 内，读条清零并弹「搜刮被打断：丧尸贴到身上了」——「出声引怪 → 贴身打断」形成闭环，站着翻箱子不再是无风险操作。

### 10.2 负重上限
- 单位重量 `WEIGHT_PER`：食物/水 1、建材 3、零件 2、备弹 0.05；上限 `weight_cap() = 160 + 队伍 × 15`。
- 超重（`carry_weight() > cap`）：`move_mult` 从 1.0 线性降到最低 0.65（`player.gd` 里 `spd *= main.get("move_mult")`，走/冲刺都吃）；搜刮读条不启动，提示直接写明解法：`E 搜刮 X · 负重已满 211/160（回营地卸货）`。
- HUD `res_label` 增加 `负重 xx/xx`，超限追加「超重」。

### 10.3 岔路抉择（数字键 1 / 2）
- `_update_junction_choice(delta)`：只对 `kind=0` 的土路岔口（十字路口不参与），车头 48m 内弹提示 `岔路口 25m：1 绕进支路找补给（危险↑） 2 直行通过（稳）`。
- 1 = 绕进支路：在该岔口对应的支路尽头 `_branch_end(n)` 生成一个废车搜刮点（绕路才有额外物资），`risk_mult = 1.5` 持续 60s。
- 2 = 直行：`risk_mult = 0.85` 持续 45s。
- `risk_mult` 的落点：丧尸密度（`_update_zombies` 的 density 乘子）与掠夺者刷新间隔（`_update_raiders` 的 `raider_timer` 除以 `max(0.25, risk_mult)`）。
- 已抉择的岔口写入 `_junction_done`（z 取整作 key），同一岔口不重复弹。
- 刻意不做「抄近路直接加里程」：白送进度会毁掉 680km 的节奏，而且车没动与画面矛盾；代价/收益改成「多绕一段土路换一个补给点」。

### 10.4 新增无人值守验收开关
`--lootbar=0.6`（把读条固定在某档出提示，不弹面板）、`--overweight`（堆建材到超限）、`--loottest`（自动按住 E 跑完读条→面板全链路并打印结果）、`--junctiondbg`（打印岔口探测）、`--junctionpick=1|2`（自动做一次抉择）。
注意 `--shotloot` 必须同时给 `--shotcombat --nostory`：否则入场剧情会让 `start_combat()` 直接 return，截到的是驾驶帧。

### 验收（1600×900 + 4x MSAA，RTX 4060 Laptop）
| 帧 | 结论 | 数据 |
| --- | --- | --- |
| `g_lootbar.png` | 读条 60% 提示条正常，负重栏已在 HUD | — |
| `g_over.png` | 超重拦截文案 `负重已满 211/160（回营地卸货）` + HUD「超重」 | 建材 60 时 211/160（上限 160） |
| `g_lootopen.png` | 读条满 → 面板打开，2 件战利品（油箱残油 +16、补胎工具 +12） | 耗油 60→58.5；5 只丧尸 4 只进 hunting（噪音引怪生效） |
| `g_junc.png` | 岔口 5m 提示正常 | rvz -165 / cand -170 |
| `g_junc1.png` | 选 1：支路尽头生成搜刮点 | loots 2→3，end=(-67.6,-215.8)，risk 1.50 |
| `g_junc2.png` | 选 2：风险回落 | risk 0.85 |
| `g_drive.png` | 驾驶回归 | 61fps / 2578 draw / 2.60M prim |
| `g_cabin.png` | 车内回归 | 60fps / 3858 draw |
| `g_rain120.png` | 120km 暴雨回归 | 60fps / 1668 draw / 1236MB |

全程 0 ERROR / 0 SCRIPT ERROR。

### 踩坑记录
- `--shotloot` 站位原为 `g + (-2.8, 0, 3.2)`：水平 4.25m 加 Y 差使实测 `dmin = 5.53 > radius 4.5`，提示不出现，误以为读条没生效。改成 `g + (-1.9, 0, 2.1)`（dmin 2.40）后正常。这是验收工具问题，不是交互半径。
- `--loottest` 一开始截不到面板：`--shotcombat` 分支把 `_shot_at` 重置成 2.2s，3s 读条没跑完就落帧。现在 `_loot_autohold` 时 `_shot_at = 6.0`。

## 十一、实景素材化：把工程里闲置的 Poly Haven 1k 模型全部接上（2026-12-30）

一直躺在 `godot\assets\sample_road\` 的整套 CC0 模型（灌木/倒木/岩石/轮胎/垃圾袋/木箱/桶/盖布废车/水泥隔离墩/路灯/花箱，均含 `.import`）此前从未被 `load`，所以「植被=球+锥、道具=方块」。本轮直接接线，不新增下载。

- `main.gd` 顶部新增九条 `preload`：`SHRUB_SCENES`(shrub_03 主力 / 02 / 04)、`ROCK_SCENES`(rock_07 / boulder_01)、`DEADTRUNK_SCENE`、`CRATE_SCENE`、`BARREL_SCENE`、`TYRE_SCENE`、`TRASHBAG_SCENE`、`COVERED_CAR_SCENE`、`BARRIER_SCENE`。
- `_place_scenery()` 增加第 5 参 `by_width`：归一依据由「按高度」改成「按水平最大边」，否则倒木、横躺车残骸这类扁平物体会被缩放成巨块。内部即 `var basis_len := maxf(size.x, size.z) if by_width else size.y`。
- `_spawn_shrub()` 由程序化球体整段替换为实景模型 + 风摆变体缓存（`_veg_cache` / `_veg_variant()`：首次 `_apply_glb_tree_wind` 后 `PackedScene.pack` 复用，避免每株重算 18k 顶点）。新增 `_spawn_dead_trunk()`、`_spawn_rock_real()`。
- 区域接线：forest 段灌木 55% + 倒木 22%；mountain 段岩石 60% 换实景（宽度 2.2~5.0m）、倒木 14%。
- 配色统一：新增 `_scene_tint()` + `_tint_model()`（用 `surface_override_material` + `material.duplicate()`，绝不改共享材质）。岩石 (0.58,0.60,0.58)、灌木 (0.60,0.80,0.54)、倒木 (0.58,0.50,0.42)。第一版岩石/倒木被 toon 提亮成「砂岩烤鸡」，加 tint 后转灰褐。
- 阔叶树冠 `shade × 3.2 → 2.5`，压掉「荧光绿棒棒糖」。
- 支路尽头营地 `_branch_camp(e)`：BARREL/CRATE/TYRE/BARRIER/TRASHBAG/CRATE 六件按固定角度布在 5.6~8.2m 外圈（避开 4.5m 搜刮半径，防房车与道具互穿）+ 火堆（自发光球 + 暖色 OmniLight3D + 循环呼吸 tween）。
- 验收开关：`--vegprobe`（12 件素材两排并排 + 固定机位）、`--campprobe`（生成下一个岔口营地并近景取景）。

| 帧 | 结论 | 数据 |
| --- | --- | --- |
| `v_drive.png` | 起步段换实景灌木 | 2525 draw / 2.68M prim / 60fps |
| `v_j105b.png` | 105km 段调色后回归（灌木绿、树冠降饱和） | 2757 draw / 62fps |
| `v_probe2.png` | 素材并排：岩石灰褐、灌木偏绿、倒木深褐（对比 `v_probe.png` 的橙色） | — |
| `v_camp2.png` | 营地陈设落地、火堆独立（对比 `v_camp.png` 火苗叠在车上） | — |

0 ERROR / 0 SCRIPT ERROR。

## 十二、HUD 按商业级参考图重构（2026-12-30）

参考图（1254×1254 五格拼版）的信息层级：圆形小地图 + 目标卡 → 右上资源条 → 左下速度表 + 燃料/电量 → 队伍读数 → 尸潮横幅。本轮只复刻**信息结构**，不复制手绘立绘（那部分无资产可依）。

### 12.1 新增控件
- 内嵌类 `Minimap extends Control`：北向上 132×132 圆盘，主路竖线、房车白三角按 `heading`、丧尸红点（`RANGE = 130m` 外裁掉）、目标琥珀菱形；目标超出量程时钉在圆边指方向。
- 内嵌类 `Speedo extends Control`：`START = 0.75π`、`SWEEP = 1.5π` 的 270° 刻度弧 + 进度弧 + 指针，数字用叠加 `Label`（带 6px 描边，避免压在弧上读不清）。
- `_bar_pair(parent, pos, w, col)`：燃料/电量细胶囊条，返回 fill 节点直接改 `size.x`。
- `show_horde(text)`：横幅闪入（`TRANS_BACK` 缩放）→ 停 2.2s → 淡出。

### 12.2 布局取舍
- 旧左上生存卡 `panel.visible = false`，改当数据源（`info_line` 接管「里程 / 第 1 天 时间」，资源与四栏读数拆到 chip 与细条），避免左上堆两套数字。
- `quest_track` 由 `(12,200)` 下移到 `(12,250)`，给目标卡（16~254 × 156~214）与 `info_line`（y 222）让位；`weather_label` 下移到 `top 106`，不再压队伍卡；`drive_hint` 从「贴左边」改成 `left 448`，避开燃料面板。

### 12.3 接线
- `update_stats()` 末尾统一同步：chip 五项（食物/水/建材/零件/弹药）、燃料/电量 fill 与 `x/y` 文本、队伍 `x/12` + 士气% + 车厢%、`_mini.rv_pos/heading/zombies`、`_mini.obj_pos = Vector3(main.road_x(oz), 0, oz)`（`oz = rv.z - dist*250`，与 `KMH_FACTOR` 一致）、`_speedo.kmh = rv.speed_kmh`。
- `main.gd::_update_zombies` 的成群聚合处：本次被 `alert_horde()` 拉进狂暴的丧尸数 `pulled >= 3`、且猎手已在房车 60m 内、12s 内没弹过（`_horde_banner_t`），才 `hud.show_horde("尸潮来袭！×N")` 并叠加 `trauma += 0.35` 震屏；避免一只丧尸惊动、或远处刷新就刷横幅。
- 表盘可见性跟视角走：车厢视角（`view_mode == 2`）隐藏，驾驶/车外视角显示。

### 验收
| 帧 | 结论 | 数据 |
| --- | --- | --- |
| `h_hud.png` | 第一版：小地图/目标卡/资源条/队伍卡/表盘/燃料条全部出现，但目标卡被任务追踪条压住、天气压在队伍卡上 | 3038 draw / 2.83M prim / 1260MB |
| `h_hud2.png` | 重排后：左列 小地图→目标卡→里程行→任务追踪 四段不重叠；表盘数字带描边；底部提示条移到燃料条右侧 | 3089 draw / 34fps（截帧瞬间含首帧编译） |
| `h_combat.png` | 尸潮横幅 `尸潮来袭！×9` 正常弹出，小地图红点成簇 | 2530 draw / 58fps |
| `h_far2.png` | 远景废墟楼底色由 `(0.45,0.56,0.67)` 冷蓝改 `(0.50,0.50,0.47)` 灰褐混凝土，不再像玻璃塔；横幅不再在空旷路段误报 | 2371 draw / 2.78M prim |
| `h_cabin3.png` | 车厢视角下表盘自动隐藏，内饰视野不再被遮 | 3950 draw / 62fps |

0 ERROR / 0 SCRIPT ERROR。

### 踩坑记录
- `func show_horde(text := "...")` 用 `:=` 写参数默认值 → `Parse Error: Unexpected "Indent" in class body`（错位报到 2208 行）。Godot 4 参数默认值只能用 `=`。
- 一次 Edit 把 `_add_bar` 的签名与函数体首行并到同一行（`func _add_bar(...):\tvar bg := ...`），同样报 Indent 错误；`--check-only --script res://scripts/hud.gd` 是定位这类问题最快的办法（`--headless --quit` 只报「Could not preload」）。
