# 血影狂刀 · 烬雨关

**Bloodshadow: Raging Blade**　｜　Windows x64 单场景战斗试玩版 0.3.1

月夜雨急，影刹戴斗笠、执双刃，沿栈桥潜入烬雨关。可从井下暗渠绕过石阶，最后攀上悬台迎战镇关使赤魇。

![第一场战斗](docs/opening.png)

## 开始试玩

本机发布版在 `E:\Godot\release\血影狂刀\血影狂刀-0.3.1\Bloodshadow.exe`。工程内的构建目录为 `dist`。分享试玩版时请使用完整 ZIP，解压后保留同目录的 PCK、DLL 和许可文件。首次启动可能需要等待着色器编译。

用源码运行时，在 Godot 项目管理器中导入根目录 `project.godot` 并按 F5。开发环境使用本地 Godot 4.9.dev f2547cfee、Forward+、Vulkan、Blender 4.2.9 和 PhysX 5.6.1。仅验证过 Windows x64，中文字体使用系统楷体及微软雅黑。运行时无需安装 Blender 或 PhysX SDK。

| 动作 | 键鼠 | Xbox 布局 |
| --- | --- | --- |
| 移动 | A / D 或左右键 | 左摇杆 |
| 跳跃 | 空格 | A |
| 轻击、连续追击 | 鼠标左键或 J | X |
| 重击 | F | Y |
| 格挡、弹反 | 右键或 K | LB |
| 闪避、鬼步 | Shift | RB |
| 换武 | 滚轮、1 / 2 或 Q | 十字键左右 |
| 处决 | F 或 E | B |
| 上下木梯 | W / S 或上下键 | 左摇杆上下或十字键上下 |
| 入井、出井 | 井盖处 S 下、井口 W 上 | 左摇杆或十字键下、上 |
| 回春丹、归元丹 | 3、4 | LT、RT |
| 暂停与继续 | Esc | Start |
| 从头再战 | R | Back / View |
| 切换全屏 | F11 | — |

按 D 开始。首名巡炉卫依次使出蓝光、红光和普通攻击。先等他出手，有助于熟悉判定。击败第二名守卫后，走到右侧木梯下按住上方向。走楼梯时只需横向移动。第一战后可在右侧石灯前的井盖处进入密道，走近蓝光石灯补充两种药。回春丹回复 42 点生命，归元丹补满内力，满值时不消耗。小地图显示走过的区域，井下路线进入后显现。

## 低姿滑步

![滑步换位的六格实机分镜](docs/slide.png)

- 对手抡起偃月刀横扫时，朝他推动摇杆或按住对应方向，再点闪避。接近对手时也可松开方向直接按闪避。影刹会后仰压低斗笠，贴地滑过，在对手另一侧单膝制动，转身恢复架势。
- 60 Hz 下全程 30 帧（0.5 秒），平地滑行 3.55 米，受场地边界限制。第 4 至 18 帧免伤，第 23 帧起可用轻击或重击取消收势。完美闪避和顿帧会拉长实际播放时间。
- 近身时按远离敌人的方向闪避可后撤。仅按下方向和闪避可侧身让刀，跳起再按闪避可空中换位。
- `scripts/slide.gd` 定义移动、无敌和取消窗口以及手腕、躯干、腿部与横扫的关键帧。左右换位均在运行时求解。

## 版本与回退

新版 Git 标签为 `v0.3.1`，改动前为 `v0.3.0`。可直接运行同级旧版目录的 Bloodshadow.exe。需要同时查看旧源码时，在仓库根目录运行 `git worktree add --detach ../Bloodshadow-v030-rollback v0.3.0`，当前工作目录不会改变。

## 试刀要点

- 蓝色「反」字外圈收近时点按格挡。命中前 205 毫秒内可弹反并破势。开局装备断魂双刃。站在地面弹反蓝光时，如果对手还没进入处决血线，自动触发挑飞兵器、沉身蓄力、突进横斩、双刀上挑、落地收势，分两次造成 16 和 23 点伤害，最低保留敌人 1 点生命。
- 提前长按格挡消耗 25 点内力，蓝光消耗 30，耗尽后破防。正常格挡在 60 Hz 下停顿 5 帧、震屏约 0.12 秒，硬直 15 帧，普通与蓝光攻击分别后滑 0.73 和 0.97 米，碰到场地边界时距离缩短。
- 红色「闪」字亮起后准备闪避。当红圈接近内圈时按 Shift 或 RB，近身攻击在闪避的第 4～18 帧命中时触发鬼步、短暂慢动作和残影。红光可打穿格挡。
- 轻击可提前输入下一刀，三段连击末段增伤。敌人举刃招架时，前两段轻击会被挡回，接重击或第三段轻击可以破招。按下格挡或闪避可打断自己的攻击。重击伤害和削势更高。切换武器会取消当前挥刀动作。
- 每把武器都有三段独立轻击和一招重击。双刃交叉出刀时，同一个目标只受一次伤害。数值和出招时机见 `scripts/moves.gd`。
- 敌人首次降到约四分之一血时短暂失衡。靠近至 2.29 米以内，按 B 或 F 触发 3D 运镜处决，回复 16 点生命，随后自动回到横版。继续普通进攻也能直接击杀。
- 可击碎木箱。碎块只与场景地面及其他碎块发生物理碰撞，不会挡住人物。

| 武器 | 三段轻击 | 重击 | 基础伤害（轻一 / 轻二 / 轻三 / 重） |
| --- | --- | --- | --- |
| 寒鸦刀 | 拔斩、上挑、弓步直刺 | 双手破甲 | 16 / 18 / 24 / 35 |
| 断魂双刃 | 横切、反手撩、交剪 | 回旋双斩 | 11 / 12 / 19 / 29 |
| 斩炉重刃 | 斜劈、拖刃挑斩、回身斩 | 沉身下劈 | 26 / 28 / 35 / 52 |

![普通格挡六帧](docs/guard.png)
![双刀弹反六帧](docs/counter.png)
![暗渠](docs/tunnel.png)
![敌人招架](docs/deflect.png)
![蓝光反制](docs/blue.png)
![处决特写](docs/finisher.png)
![处决](docs/execute.png)

## 工程入口

- `scripts/game.gd` 负责 60 Hz 攻防判定、输入、关卡流程和处决运镜。人物在固定战斗平面上按关卡地形移动。
- `scripts/counter.gd` 存放格挡、后滑及弹反双人配合的手腕、刀向和躯干关键帧，剧情外的战斗在 Godot 中实时求解。
- `scripts/actor.gd` 和 `scripts/sword_pose.gd` 使用 Blender 分件、双段肢体逆运动学、重心变化和步态周期驱动人物。`scripts/moves.gd` 按刀根和刀尖的运动进行分段扫掠，使用受击胶囊与本招命中集合。动作分层和目标去重借鉴本地 OpenGame 的平台动作模板，代码为 Godot 实现。
- `scripts/foundry.gd` 组装场景、雨、蒸汽、台阶和破坏物。`impact.gd` 与 `overlay.gd` 负责斩击、受击闪光、预警和战况提示。
- `source/Foundry.blend` 是可编辑分件源文件，`assets/foundry.glb` 为运行时网格库。修改生成器后可在根目录执行 `blender -b --python-exit-code 1 -P source/model.py`，会重建这两个文件。手工改模前请保留独立副本。`source/warriors.py` 与 `source/pass_art.py` 由生成器读取。使用带 NumPy 的 Python 执行 `python source/sounds.py`，可从波形、滤波噪声和共鸣叠加重新合成 25 条音轨。脚本无需读取音频素材。脚步在支撑脚切换时触发。
- `source/shards.cpp` 通过 Godot GDExtension 调用 PhysX CPU 刚体，模拟预分块木箱。当前无任意网格实时切割或大型结构坍塌。仓库内有可直接使用的 x64 DLL。重建时在 Visual Studio x64 命令行运行 `source\build.cmd`，可设置 PHYSX 和 GODOT_SRC 覆盖本地 SDK 和引擎路径。引擎源码需先生成 gdextension_interface.gen.h。PhysX 和 Godot 许可见 bin 目录。

## 测试和导出

将下列 godot 替换为本地编辑器命令。Windows 导出预设指向本机的 4.9 模板，在其他机器上须选择与编辑器匹配的模板。

```powershell
godot --headless --import
godot --headless --fixed-fps 60 --script qa/edges.gd
godot --headless --fixed-fps 60 --script qa/strikes.gd
godot --headless --fixed-fps 60 --script qa/storyboard.gd
godot --headless --fixed-fps 60 --script qa/slide.gd
godot --headless --fixed-fps 60 --script qa/play.gd
New-Item -ItemType Directory -Force dist
godot --headless --export-release "Windows Desktop" dist/Bloodshadow.exe
```

`slide.gd` 验证双向滑步、辅助身法、逐帧伤害判定、取消窗口及边界，图形模式下保存实机分镜。`storyboard.gd` 核对格挡数值、双刃反击、密道和快捷道具，在图形模式下保存两套六格动作截图。`edges.gd` 验证输入、格挡失败、闪避、重开和碎片等边界条件。`strikes.gd` 检验 12 招的左右方向、近身、有效距离及挥空，还覆盖连招输入、招架和重击反制。`drill.gd` 用图形模式单独检查出招和命中帧。`play.gd` 使用模拟手柄事件与动作输入走完关卡。图形模式运行时会把关键帧截图保存到 qa 目录。构建产物、录像和临时日志不纳入版本控制。
