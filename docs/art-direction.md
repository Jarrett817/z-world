# 美术基准（核心开发思路图）

原图：`docs/art/core-ref-2026-12-31.png`（1254×1254 五格拼版，商业级末日房车手游 key art）
拆格：`docs/art/panel1_rv_horde.png` … `panel5_roof.png`
立绘素材：`godot/assets/portraits/erin.png`、`godot/assets/ui/recruit/erin_portrait.png`（从第 4 格裁出，250×404）

这张图是本项目的**唯一风格基准**：所有新场景、新 HUD、新角色先跟它对齐，再谈好看。

---

## 一、图的五格分别在说什么

| 格 | 内容 | 它规定的项目能力 | 当前实现状态 |
|---|---|---|---|
| 1 顶格 | 装甲大巴正面 3/4 视角 + 车顶双射手开火 + 太阳能板 + 黑旗 + 人海尸潮 + 黄昏逆光 | 「移动堡垒」主视觉：车顶是火力平台，车身是装甲，背景是末日城市与高架 | 房车、车顶瞭望台/沙袋/指挥塔/太阳能板已有；**车顶射手会自动开火**（`duty=roof` + `_update_auto_gunners`，满编两人）；**车尾黑旗 + 车头车顶货架已 1:1 落地**（`RoofFlag` + `--shotflag` 验收） |
| 2 左中 | 顶视无人机视角 + 尸潮来袭红条 + 左摇杆 + 右下弹孔圆形按钮 | 战斗 HUD 语言：顶部红色事件条、圆形弹药按钮、摇杆 | 红条 + 骷髅图标已做（`_horde_panel`）；弹药圆形盘已做（`AmmoDisc`，金弧=余弹比）；**高空顶视机位已落地**（V 键第 4 档 `view_mode=3`，`--shotop` 验收，见第四节第 8 条） |
| 3 右中 | 车内生活区：做饭的队友、工作台、电脑桌、底部一排队友头像 + 左侧竖排四圆钮（建造/升级/仓库/任务） | 「这辆车是一个家」的日常画面 + 队伍管理入口 | **左侧四圆钮已落地**（`FacGlyph` 代码画图标 + 建造/升级跳卡、仓库开物资明细、任务开簿）；做饭的队友、电脑桌视角已有 |
| 4 左下 | 艾琳招募卡：立绘 + 好感度 78% + 擅长/特长 + 引言 + 加入队伍 | 幸存者招募的表现层：先看人，再决定收不收 | **已 1:1 落地**（`hud.show_recruit_card`，`--shotrecruit` 验收） |
| 5 右下 | 车顶堡垒 Lv.3→Lv.4：攻击力 +35% / 射速 +20% / 防御 +15% + 升级按钮，背景是车顶射手在打尸潮 | 升级必须看得见：数值 + 车顶实体变化同屏 | **已落地**（`hud.open_roof_card`，Lv.N→N+1 + 攻击/射速/减伤三行真实系数 + 升级钮，`--shotroofcard` 验收） |

---

## 二、风格令牌（照这张图定，别再各写各的）

- 天光：黄昏逆光，太阳低角度压在正前方，天空靠地平线是橙金（约 `#E8A45C`），往上过渡到灰蓝
- 霾：中景大量暖灰烟尘，远处建筑被吃掉细节（现有 `fog_light_color` + 三层空气透视已能出这个味道，`--hour=17` 最接近）
- 地面：沥青是被夕阳打亮的**中灰**，不是黑；白车道线高对比。`terrain.gd` → `ROAD_DRY = (0.185, 0.20, 0.21)`、主路沥青贴图 tint `(0.86, 0.86, 0.88)`
- 植被：**没有绿色**。枯草 / 灰褐灌丛 / 土黄，且稀。草地实例色已降到 `forest (0.060,0.070,0.036)` 一档（线性空间，别再往上提，提了就变玉米地）
- 尸群：低饱和灰褐皮肉，只有首领是静脉血红 `(0.74,0.26,0.22)`；普通丧尸四档色调已压到 `(0.80,0.78,0.76) ~ (0.70,0.67,0.63)`。2027-01-01（十三）起 shader 按"低饱和+中高亮"掩码把旧衣区域单独染成 5 套暗工装色（蓝灰/褐/橄榄/炭黑/卡其），体型再按胖瘦/高矮两轴随机，避免尸群一个模子
- UI：暗底半透明面板 + 金棕描边 `(0.86,0.68,0.32)`，操作按钮金填充 `(0.94,0.75,0.28)`，正文米白，危险红 `(0.52,0.055,0.045)`
- 字体层级：卡名 40 / 主数值 30 / 正文 16 / 注释 14 / 角标 12

---

## 三、人物能不能复刻

分三层，能做的和做不到的必须说清：

**① 立绘 / 招募卡（已经复刻）**
第 4 格那套「招募卡」是 2D 资产，直接按格裁切就能 1:1 用。已落：艾琳立绘 `assets/portraits/erin.png`，招募卡 UI 与原图同构（招募 → 名字 → ♥好感度 → 擅长/特长 → 引言 → 加入队伍 / 稍后再说）。后续每个幸存者按同一模板出一张立绘，就是同一套卡。

**② 车内头像 / HUD 小图（能复刻）**
同一张立绘裁脸即可（`assets/ui/recruit/erin_face.png` 已裁），队伍卡 56×72 用裁切+`STRETCH_KEEP_ASPECT_COVERED` 就够。

**③ 游戏内 3D 角色（做不到 1:1，只能剪影级）**
本项目角色是纯代码装配的低模（`CharUtil.instantiate`），没有雕刻/法线/次表面散射管线。能做到的近似：
- 身形比例、剪影（1.7m 左右的比例、长外套 + 背心 + 工装裤的层次）
- 配色与材质分区（黑背心 / 军绿工装 / 米色做旧外套 / 战术腰带）
- 发型轮廓（长卷发用几片 alpha 面片 + 发带）
做不到：面部五官、皮肤质感、布料褶皱、发丝。
**结论**：想让人物在游戏里"像那张图"，靠的不是把 3D 拉到写实，而是把镜头、光、构图做成那张图，立绘承担全部脸部信息 —— 玩家在招募卡上看到的脸，就是他心里的那个人。这也是原图自己的做法（顶格和底格的车顶射手全是剪影，脸只给在卡上）。

---

## 四、下一次对齐的优先级（按"看得见"排序）

1. ~~车顶黑旗 + 车顶货箱~~：已落地（车尾 `RoofFlag` 黑旗 + 车头车顶货架三箱），见 `--shotflag`
2. ~~左侧竖排四圆钮~~：已落地（`FacGlyph` + 派遣卡 + 升级跳卡 + 仓库物资明细 + 任务簿），见 `--shotfac --shotdispatch`
   顶部那排读数（队伍 N/上限 · 心情 · 车辆耐久）也进了设施面板副标题；上限用 `main.crew_cap()`（编制 30），不再写死参考图里的 12
3. ~~车内经营：派遣~~：已落地（`data/dispatch.json` 三条路 + `main.dispatch_start/_update_dispatch/_dispatch_resolve` 真实读条，回来才进物资；夜里风险 ×1.8，翻车只带 45% 且士气 −8、车况 −4），见 `--shotdispatch` / `--dispatchtest`
3. ~~车顶堡垒升级大卡~~：已落地（`open_roof_card`，Lv.N→N+1 + 攻击/射速/减伤三行 + 升级钮），见 `--shotroofcard`
4. ~~车壳涂装~~：已落地（`tools/bake_grey_hull.gd` 离线把 glb 内嵌的橙黄大巴漆重绘成暖灰白装甲 + 金腰线，`main._apply_hull_skin()` 只做材质替换），见 `--shotbus`
5. ~~尸潮密度~~：已落地（`world.json threat.horde_surge` + `main._spawn_surge_cluster/horde_surge_cap/horde_surge_lod`，只在停车迎战、车速 ≤6km/h 时把同屏上限抬到 72（手机 44），开起来就停刷）
   - 落点是绕车的环形（半径 6–20m，62% 落在车前 132° 扇形），落地即狂暴，所以人是从三面往车上挤的
   - 人海档 LOD 三项倍数可调：`shadow_mult 0`（近百只投影的阴影层最贵）、`anim_mult 0.38`、`rvo_mult 0.5`；`zombie.gd` 里读 `main.horde_surge_lod()`
   - 实测（RTX 4060 Laptop / 1600×900）：73 只稳态 49–55fps（刷怪瞬间掉到 36），87 只时 41fps；这就是把上限压在 72 的理由——原图是两百只，但帧率先行
6. ~~TapTap 上架硬缺口（Android 车道）~~：已落地
   - `export_presets.cfg` 加了 `preset.1 / Android`（`all_resources`，排除 `build/*`、`tools/*`、`assets/roles/*.vrm` 这些源文件；`package/unique_name=com.jarrett.zworld`，arm64-v8a only，`screen/immersive_mode=true`）
   - `project.godot`：`renderer/rendering_method.mobile="mobile"`（forward_plus 在 Android 上直接报配置错误）、`textures/vram_compression/import_etc2_astc=true`（安卓导出硬性要求）、`window/handheld/orientation=4`（sensor_landscape）
   - 工具链落盘：JDK17 `D:\SoftWare\jdk17\jdk-17.0.21.1+2`、Android SDK `D:\SoftWare\android-sdk`（platform-tools + build-tools;34.0.0），编辑器设置已指向；密钥库在 `D:\Projects\z-world\.keys\zworld-release.jks`（口令同目录 `password.txt`，两者都被 `.gitignore` 的 `.*` 挡住，不进仓库）
   - 出包统一走 `godot\tools\build_android.ps1`：Godot 导出（预设里故意不填发布密钥库，签名那一步会失败但 APK 已写出）→ `zipalign -p 4` → `apksigner`（v1+v2+v3）→ `verify --print-certs`
   - 手机版 HUD：`_touch_ui`（真机 `OS.has_feature("mobile")`，桌面用 `--touchui` 模拟）把虚拟键整组放大 `TOUCH_SCALE=1.35`；`_apply_safe_area()` 把整块 `hud_root` 按 `DisplayServer.get_display_safe_area()` 内缩（桌面用 `--notch=NN` 模拟），并接 `size_changed`
   - 顶部菜单行（任务/队伍/设施/署名/菜单）在手机上竖排进右边缘 `y 140..452` 的空档：上面是资源条+队伍卡+天气，下面是驾驶键与弹药盘；战斗与车内行走时自动收起
   - `菜单` 键补上手机没有 Esc 的洞：`main.open_pause_menu()` → 开始菜单当暂停页用；`--shotmenu` 可验收
   - 贴图预算（2026-12-31 已过一轮）：全工程 328 个 `*.import` 的 `process/size_limit` 从 0（不限）统一压到 **2048**（源图小于 2048 的不受影响，只砍 2K/4K），`--editor --quit` 重导后 APK **501MB → 454MB**；桌面回归 `--shotbus` 出 `cap_desktop.png`，灰白装甲、金腰线、沥青路面与 `bus2.png` 观感一致
   - 现状与待办：签好的 APK 454MB，剩余大头是 arm64 模板 68MB + 三个角色 glb 导入后 62MB（`scripts/char_util.gd` 真在实例化 `hero/role1/role2`，不能当死资产排除）+ 若干 2K 法线/ARM 贴图；再往下压只能动角色模型（换低模或砍到 2 个）。真机（`OS.has_feature("mobile")` 分支、人海 44 上限、safe area 实测）尚未验证
7. ~~顶格同构机位（把参考图第 1 格拍成一张能验收的照片）~~：已落地 `--shotkeyart`
   - 机位：`rv.to_global(Vector3(6.2, 1.6, -10.5))` 看 `(0.2, 2.2, 1.0)`，fov 46 —— 低位 3/4 车头，仰角把车顶射手与货架带进画面上半；摆场同时驻车 + 拉满人海（`horde_surge_cap()`）+ 在镜头与车之间压三只冻结的"前景尸"补前后层次
   - `_keyart_hold`：摆场期把车顶射手的 `fire_cd` 每帧清零，静帧里必定带枪口焰（不然 1.3s 一发的占空比，静帧多半拍到枪口冷着）
   - 尸群换皮（同一刀，因为这张照片直接暴露了旧问题）：Quaternius 模型自带鲜绿尸皮，`albedo_color * tint` 只会把绿压成橄榄绿。改成 `zombie.gd` 的 `SKIN_SHADER`（贴图饱和度压到 0.9、亮度保留、再乘灰褐 tint），落地第二节"低饱和灰褐皮肉"；首领的静脉血红仍按 tint 走
   - 黄昏天空（同一刀）：旧的黄昏分支 `sky_top (0.12,0.27,0.57) + sky_curve 0.35` 会在天上拉出一条紫粉带，`volumetric_fog_density 0.0032` 进一步把整片天糊成洋红。改成 `sky_top (0.36,0.42,0.52)`、`sky_curve 0.85`（过渡收到地平线附近）、`volumetric_fog_density 0.0022` + `albedo (1.0,0.78,0.60)`，得到参考图那种"地平线橙金、往上是灰蓝"的天
   - 验收：`--shotkeyart --crew=5 --hour=17` 出 `keyart4.png`；17:04 的常规追车帧（`--shotbus`）没走黄昏分支，天空与改动前一致（`dusk_regress.png`）
   - 世界层（同一刀后续，把"图里有、我们零实现"的东西补齐）：
     - 右侧高架桥 `_build_viaduct/_update_viaduct`：一跨 32m × 10 跨（整条 320m），2027-01-01（十七）体量加粗并从路侧 56m 收到 `VIADUCT_OFFSET=44`：桥面 11.6×1.7 厚箱梁 + 10.9×0.08 沥青面 + 两侧 0.24×1.34 封板与 0.42×1.25 护墙 + 三道 0.8×0.7 下腹纵梁 + 跨间深色伸缩缝；每跨两根 1.25→1.55 锥度圆柱桥墩（12 边、height 24 深埋）+ 10.6×1.15×3.0 盖梁；锚点按跨长量化（`floorf((rv.z - total*0.5)/32)*32`）保证接缝永远对齐，`x = road_x(az) + VIADUCT_OFFSET`、`rotation.y = atan2(road_x(az+64)-ax, 64)` 顺路切线走，deck 高 14m
     - 两只天空直升机 `_build_helis/_update_helis`：胶囊机身横置 + 玻璃座舱 + 尾梁 + 垂直尾翼 + 两根滑橇 + 桅杆 + 2 叶旋翼；绕车身兜圈（半径 128/176、高 44/62），机头朝切线、旋翼按角速度符号反转
     - 太阳能棚"围裙"：`_build_roof_props` 里给棚子补 x±1.12 两侧裙板（2027-01-01（十八）起降为 0.03×0.46×4.92 @ y2.36）与前后封板，解决低角度仰拍时"板子悬在细杆上"的观感
     - 贴地尘环 `_dust_ring`（`_build_dust` 第三层粒子）：停车迎战（`zombies >= 12 && speed < 8`）时开，把"尸群围着车"的地面压出沙尘层
     - 前景尸再加到 1.28 倍体型
   - 钢结构"细杆感"已在 2027-01-01（十二）加粗一轮（立柱/横杆/顶梁/瞭望台栏杆全部改方钢尺寸，太阳能板留缝、围裙拆深灰钢材质）；2027-01-01（十八）先压一轮高度：新增 `ROOF_CANOPY_DROP=0.26`，太阳能梁 2.77→2.51、板 2.86→2.60、支座 2.83→2.57，`roof_works_rig` 整体下移 0.26（不改三段内部坐标），护栏/货架立柱改为从车顶起的短柱，车头货架与三箱再降 0.22；**仍欠约 0.1–0.2m 精修**：若继续降棚，必须同步复核 z≈0.55 两个趴姿哨位（`RV_RAISED_ROOF_Y`）与板面低边净空，车顶队员站位常量暂未动；前景尸停在 1.28 倍（再大会糊车头）
8. ~~顶视无人机机位（参考图第 2 格的取景）~~：已落地 V 键第 4 档高空视角（`view_mode=3`）。`_ext_view()/_inside_view()` 统一车壳/内饰/队友/扬尘/舱内浮尘显隐；相机 `rv` 本地 `(0,11,13.5)` 看 `(0,0.4,-8)`、fov 62 + 速度 8°，与追尾档共用 `cam_pos` 平滑切换。验收 `--shotop`（自动驻车刷满尸群并切高空档）出 `opview4.png`

### 涂装这一刀的具体做法（可复用）

- glb 里的贴图在导入时是 VRAM 压缩格式，`Image.get_pixel()` 会直接报错，**必须先 `img.decompress()`**
- 原厂贴图是一张 4096² 的 atlas（车身四面 + 车顶 + 内饰件拼在一起），所以按 HSV 分类改色，而不是整张染色：
  - 橙色车漆 / 锈迹 / 泥点（`s>=0.26, h∈(0,0.17)`）→ 暖灰白 `l = 0.12+0.58*v`（封顶 0.62，白得干净会读成新校车）
  - 米色腰线（`v>0.80, s∈(0.10,0.50), h∈(0.06,0.18)`）→ 金色 `(0.80,0.61,0.26)*k`
  - 车窗、黑胶条、镀铬、车灯、车牌：原样保留（它们是"车"的识别点）
- 改完立刻要连带改的：尾门两块装甲门板（原来跟着橙漆走 `Color(0.86,0.62,0.15)`，会变成车身上一块黄塑料）
- 生成物 `assets/rv/gs001_hull_grey.png` 必须跑一次 `--editor --quit` 导入，否则 `ResourceLoader.exists()` 为 false、车身退回橙黄

---

## 五、验收

```powershell
# 黄昏主视觉（调色基准帧）
& $g --path D:\Projects\z-world\godot -- --drive --jump=20 --nostory --hour=17 --shot="...\dusk.png"
# 尸潮红条 + 圆形弹药盘
& $g --path D:\Projects\z-world\godot -- --shotcombat --shotzombies=10 --banner --nostory --hour=17 --shot="...\banner.png"
# 招募卡
& $g --path D:\Projects\z-world\godot -- --drive --jump=20 --nostory --hour=17 --shotrecruit --shot="...\recruit.png"
# 车尾黑旗 + 车头车顶货架
& $g --path D:\Projects\z-world\godot -- --drive --jump=40 --nostory --hour=17 --shotflag --shot="...\flag.png"
# 车内管理页：四圆钮（派遣/升级/仓库/任务）+ 顶部读数 + 物资明细
& $g --path D:\Projects\z-world\godot -- --drive --jump=20 --nostory --hour=17 --crew=5 --shotfac --shotstorage --shot="...\fac.png"
# 派遣卡：三条路 + 读条走到 55% 的中间态（--crew=5 是必须的，开局没人就派不了）
& $g --path D:\Projects\z-world\godot -- --drive --jump=20 --nostory --hour=17 --crew=5 --shotfac --shotdispatch --shot="...\dispatch.png"
# 派遣结算逻辑：8 倍速跑完整条读条，日志里打 "DISPATCH done ... fail=false/true"，夜间跑更容易撞到翻车分支
& $g --path D:\Projects\z-world\godot -- --nostory --hour=23 --crew=5 --dispatchtest
# 尸潮人海：驻车迎战、绕车环形刷满，车后上方俯拍（黄昏 17 点最像参考图第 2 格）
& $g --path D:\Projects\z-world\godot -- --drive --jump=20 --nostory --hour=17 --shothorde --perf --shot="...\horde.png"
# 人海的真实触发路径（不靠 --shothorde 摆场）：驻车 + 尸潮 → 自动涨到上限，日志打 HORDESURGE spawned=N
& $g --path D:\Projects\z-world\godot -- --hordetest --nostory --hour=17
# 高空顶视机位（参考图第 2 格）：自动驻车刷满尸群并切 view_mode=3；游戏内 V 键可手动切
& $g --path D:\Projects\z-world\godot -- --shotop --nostory --shot="...\opview.png"
# 车顶堡垒升级大卡（Lv.2→Lv.3 的中间态最能看出三行数值）
& $g --path D:\Projects\z-world\godot -- --drive --jump=20 --nostory --hour=17 --roof=2 --shotfac --shotroofcard --shot="...\roofcard.png"
# 整车涂装（3/4 侧前方机位，对应参考图第 1 格）
& $g --path D:\Projects\z-world\godot -- --drive --jump=20 --nostory --hour=16 --shotbus --shot="...\bus.png"
# 手机版 HUD（20:9 画布 + 顶部挖孔 + 触屏键放大）：--screen 会盖掉设置里的分辨率
& $g --path D:\Projects\z-world\godot -- --touchui --screen=1920x864 --notch=42 --drive --jump=20 --nostory --hour=17 --shot="...\mobile.png"
# 手机"菜单"键 → 暂停菜单（手机上没 Esc，这是唯一入口）
& $g --path D:\Projects\z-world\godot -- --touchui --screen=1920x864 --notch=42 --drive --jump=20 --nostory --shotmenu --shot="...\pausemenu.png"
# 出 Android 包（导出 → 对齐 → 签名 → 校验，一条命令；密钥库在 .keys/ 不进仓库）
powershell -ExecutionPolicy Bypass -File D:\Projects\z-world\godot\tools\build_android.ps1
```

新增 PNG 素材后必须跑一次导入，否则 `ResourceLoader.exists()` 为 false、立绘直接不显示：

```powershell
& $g --headless --path D:\Projects\z-world\godot --editor --quit
```
