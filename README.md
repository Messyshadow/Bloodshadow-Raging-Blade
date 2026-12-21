# 血影狂刀 · 烬雨关

**Bloodshadow: Raging Blade**　｜　Windows x64 单场景战斗试玩版 0.3.6

月夜雨急，影刹戴斗笠、执双刃，沿栈桥潜入烬雨关。可从井下暗渠绕过石阶，攀上悬台再走过听瀑台，最后在天门关迎战督主赤魇。

![第一场战斗](docs/opening.png)

## 开始试玩

本机发布版在 `E:\Godot\release\血影狂刀\血影狂刀-0.3.6\Bloodshadow.exe`。工程内的构建目录为 `dist`。分享试玩版时请使用完整 ZIP，解压后保留同目录的 PCK、DLL 和许可文件。首次启动可能需要等待着色器编译。

用源码运行时，在 Godot 项目管理器中导入根目录 `project.godot` 并按 F5。开发环境使用本地 Godot 4.9.dev f2547cfee、Forward+、Vulkan、Blender 4.2.9 和 PhysX 5.6.1。仅验证过 Windows x64，中文字体使用系统楷体及微软雅黑。运行时无需安装 Blender 或 PhysX SDK。

| 动作 | 键鼠 | Xbox 布局 |
| --- | --- | --- |
| 移动 | A / D 或左右键 | 左摇杆 |
| 跳跃 | 空格 | A |
| 轻击、连续追击 | 鼠标左键或 J | X |
| 重击 | F | Y |
| 格挡、弹反 | 右键或 K | LB |
| 闪避、鬼步 | Shift | RB |
| 换武 | 1 / 2 或滚轮 | 十字键左右 |
| 潜行、起身 | C | 按下 LS |
| 暗杀、偷袭、处决 | E | B |
| 上下木梯 | W / S 或上下键 | 左摇杆上下或十字键上下 |
| 入井、出井 | 井盖处 S 下、井口 W 上 | 左摇杆或十字键下、上 |
| 回春丹、归元丹 | R、T（兼容 3、4） | 行囊使用、R3 |
| 守势瞬步 | 右键或 K + 方向 + E | LB + 方向 + B |
| 武技 | 左 Ctrl（兼容 U） | RT |
| 普通绝技、终极绝技 | Q、Ctrl + Q（兼容 Z、X） | LT、LT + RT |
| 系统设置、地图 | Esc、M（兼容 Tab） | Menu、View |
| 主页面、子页面 | Q / E、A / D | LB / RB、LT / RT |
| 选择、确认、返回 | W / S、Enter、Esc | 左摇杆或十字键上下、A、B |
| 旋转装备、切换单独看刀 | 鼠标拖动或 J / L、V | 右摇杆、R3 |
| 装备页强化所选兵器 | F | Y |
| 从头再战 | F12 | 系统的暂停页选择重新开始 |
| 切换全屏 | F11 | — |

按 D 开始。首名巡炉卫依次使出蓝光、红光和普通攻击。先等他出手，有助于熟悉判定。清空第二组守卫后，走到右侧木梯下按住上方向。走楼梯时只需横向移动。第一战后可在右侧石灯前的井盖处进入密道，走近蓝光石灯补充两种药。回春丹回复 42 点生命，归元丹补满内力，满值时不消耗。小地图显示走过的区域，井下路线进入后显现。

## 绝技、精英与潜行

![武器绝技、精英战和交互提示实机](docs/showdown.png)

按下 C 或 LS 切换潜行。第二场开始可在部分关隘遇到背对玩家的哨兵。轻步接近，注意警觉条，在 1.66 米内按头顶提示互动。疾跑、挥刀、进入正面视野都会提高警觉。普通敌人被暗杀时直接倒下，精英损失 25% 最大生命并减去 20 点架势，至少保留 1 点生命。首领不可暗杀。

| 精英 | 初遇 | 架势 | 技能与冷却秒数 |
| --- | --- | --- | --- |
| 赤甲刀卫 | 第四场 | 95 | 断门劈 2.9 |
| 白狐枪使 | 第六场 | 120 | 穿云刺 2.65、扫落叶 4.1 |
| 玄铁狮将 | 第九场 | 120 | 碎城锤 5.3、铁门横江 4.6、狮王挑山 3.2 |

玄铁狮将挥锤时有霸体，此时可扣血削势，普通攻击无法打断。精英架势清空时可趁跪地处决。角色采用 14 骨骼 Skeleton3D 和原有分件模型，手臂与腿部运行时求解。新装具挂在对应头、肩、兵器节点上。

原速录像由 `qa/deflect.gd`、`qa/forge.gd`、`qa/showdown.gd` 驱动实机输入。为便于逐项对比，各段重设站位和资源，演武目标有额外生命。破防段从狮将剩 29 架势开始，展示轻击未打断、接重击破势、B 处决及恢复横版镜头。精纯内力段从 70 开始，三次轻击后接武技、重击，蓄满一格再施放断月。

## 装备与武学

![装备页实机](docs/equipment.png)

菜单打开时关卡暂停。主页面按系统、地图、装备、武学、行囊的顺序循环，记住本次游戏中各页的焦点。震动、弱闪、静音和全屏写入 `user://bloodshadow.cfg`。装备页切到饰品可选择内力恢复、精准闪避回内力或格挡减退。武学页可切换三种心法。重开会重置战斗进度。

在「装备 → 兵器」按 Y 或 F，选中的兵器每次升一级，试玩版暂不收取材料。强化进度分武器写入 `user://bloodshadow_forge.cfg`，重开关卡仍保留。第一绝技在 +0 就能用，消耗一格。终极绝技要当前兵器达到 +20，消耗两格。LT + RT 或 Ctrl + Q 支持两种按键顺序，两个按键相隔 90 毫秒以内判为组合输入。LB 独立格挡。未解锁或精纯内力不足时，组合键不会降级成第一绝技。

轻重攻击均不耗内力。普通格挡默认扣 25 普通内力，精英招式分别结算，断门劈扣 55，碎城锤扣 75。武技扣 25。精纯内力独立，每格 100，上限 300，闯关从零开始，训练时充满。

| 获取条件 | 精纯内力 |
| --- | ---: |
| 地面轻击、重击命中 | 3、6 |
| 空中轻击、下坠重击命中 | 4、8 |
| 换武后 1.2 秒内首次普通命中 | 10 |
| 武技命中 | 15 |
| 弹反追刺或精准闪避追斩命中 | 12 |
| 受到伤害 | 5 |

每次挥刀即使同时命中多人也只结算一次。格挡、单独弹反、闪避、挥空、施放绝技本身均不回气。

| 武器 | 武技 | 绝学一 | 绝学二 |
| --- | --- | --- | --- |
| 寒鸦刀 | 掠影 | 寒鸦渡 | 一线断江 |
| 断魂双刀 | 错锋 | 断月 | 血影回旋 |
| 斩马刀 | 震山 | 摧岳 | 沧浪翻天 |

守势瞬步左右最多 1.92 米，推上或下时侧移至场景纵深或镜头前，随后返回战斗平面。0.24 秒内保持朝向和持刀姿势，前 0.19 秒避伤。按住 LB，方向配合 B 优先瞬步。其余时候 B / E 仅用于暗杀、偷袭或处决，无目标时不出招。普通闪避使用 RB / Shift，移动中持续按住可加速。键盘 Alt 可切换走跑。守卫上劈、平扫、低扫、斜劈分别对应不同的接刀高度、腕角和躯干卸力。红光仍不可格挡。

## 山关围战

![悬灯廊三人围战](docs/patrol.png)

- 按住鼠标右键、K 或 LB，同时用 A / D 或左摇杆移动。影刹在格挡中保持架刀，前进后撤都按实际位移交替踏步。站定或抵住边界后停止踏步。三把武器共用下肢动作。
- 第一场保留单人教学，第二场开始同场出现两至三名敌人。第 4、8、10、11 场有三人。大血条和名字指示当前威胁，小血条标出其余守卫。注意背后迂回的护卫。敌人轮流发动攻击，红蓝预警、弹反和闪避有效帧沿用上一版。
- 守卫会主动靠近和换位。挥刀可同时命中多名敌人，各自独立扣血。处决时同伴退开，结束后由存活者继续交战。清空整组才可进入下一场。
- 新地图经过渡鸦坞、悬灯廊、断魂渡、听风台和天门关。新段增加三组石阶，地面从 7.4 米升到 13.4 米，木箱的 PhysX 碎块落在对应高度。

![新桥段实机](docs/north-pass.png)

## 月桥双刀

[空战实测和素材说明](docs/flight.md)

斩马刀跳起后按重击，低跳短蓄力，高跳先将刀举过头顶再下劈，落地后压膝收势。刃口直击 54，近身落地冲击 24，每个敌人只受一次伤害。重击无需强化，不消耗内力。

双刀起跳后在上升前半段按三次轻击，挑起、换手横切、转身压斩。若在顶点才出轻击，可能越过地面目标。此时用重击俯冲更合适。双刃可在任一段轻击的衔接窗口内按重击转下坠。

![空战实机](docs/sky.png)

横向可行走范围从 79.5 米扩大到 159 米（X 为 −6.55 至 152.45）。共 11 场、25 名敌人，首领在第十一场。人物沿用斗笠、面纱、红巾、双刀和铜面长兵的同一套实时网格。

![东桥](docs/east.png)

开局装备断魂双刀。每段按一次，提前最多 8 个动作帧输入下一击。下表的“轻”和“重”沿用现有键位 J / F，键盘 K 是格挡。切换到寒鸦刀、斩马刀后使用各自原有三轻一重。

| 输入 | 招式 | 训练木桩剩余生命 |
| --- | --- | --- |
| 轻轻轻 | L1 → L2 → L3 | 90 → 78 → 60 |
| 重重 | H1 → H2 | 74 → 38 |
| 轻重轻重 | L1 → M2 → M3 → M4 | 90 → 70 → 60 → 28 |
| 跳起轻轻轻 | A1 → A2 → A3 | 92 → 83 → 68 |
| 跳起轻轻重 | A1 → A2 → Dive | 92 → 83 → 51 |
| 空中重击 | 直接击中或只在 1.6 米落地范围内 | 68 或 80，同一目标只结算一次 |

![实机连招](docs/combo.png)

### 蓝光与红光

- 蓝色圆环伴随一声短促的抽刃声，接着是逐渐加重的破风声。守卫负重提膝，踏步重劈。全程 52 帧，第 19 帧锁定，第 25 至 28 帧判定。蓝光亮起后重新按下格挡，接触时正面格挡处于第 1 至 6 帧才会弹反。提前按住须先松开再按，持续按住只能普通格挡。成功时双方停 3 帧，少量金属火花从交锋点飞出。敌人削势 35，退约 0.30 米（霸体 0.15 米，墙边受限），失衡 32 帧，期间无法攻击或招架。解冻后第 9 至 21 帧重新按轻击，追刺扣 22 血。不输入就回防。长按不会刷新弹反。
- 普通格挡扣 25 内力，停 4 帧，压臂后滑约 0.7 米，硬直 15 帧。内力耗尽破防。红光无法格挡。
- 红三角伴随低鼓双拍。横扫共 60 帧，第 24 帧锁定，第 31 至 36 帧判定。近身朝敌人或不推方向点闪避，贴地滑行 3 米，全程 30 帧，墙边缩短。第 4 至 18 帧免伤，其中第 4 至 8 帧擦身触发鬼步，短暂慢动作并留残影，第 19 至 26 帧新按轻击追斩扣 20 血。普通闪避第 23 帧起可接攻击。反方向后撤，下方向侧闪，空中可腾挪。
- 关卡可破势或低血处决，首次降至约四分之一血会给出机会。2.29 米内按 B / E。暗杀与处决的实时镜头分别按两条轨迹推近、侧移和拉回。处决约 2.5 秒另加命中停顿，回复 16 血，开始 0.3 秒后再按 B / E 可跳过。训练守卫用破势条件，架势 60，轻击削 6、重击削 30、蓝光弹反削 35，破势 120 帧内靠近至 1.5 米按 E / B。

![蓝光实机六格](docs/blue-sequence.png)
![红光实机六格](docs/red-sequence.png)
![终战](docs/boss_cut.png)

### 训练和调节

F1 木桩、G 切换双木桩、F2 普通、F3 蓝光、F4 红光、F5 重置当前训练、F6 冻结与恢复、F7 单步、F8 在训练中切换旧版自动挑刀反击、F9 开关判定显示。F10 关闭或恢复震屏，V 弱化闪光，N 静音，F12 退出训练重开。帧数按 60 Hz 动作时间计算。

- `assets/combat.tres` 引用 `scripts/techniques.gd` 的可编辑动作表，字段依次为总帧、命中起止、衔接起止、闪避取消、伤害、顿帧、位移、击退、硬直、轻重分支。`scripts/polearm.gd` 定义长柄动作曲线。手腕、肩胯、腿和武器由 Godot 实时求解。
- `source/MoonBridge.blend` 与 `source/MoonBridge.glb` 由游戏姿势烘焙，双人共 32 个独立动作。打开 Blender 后在 NLA 中切换轨道，默认两条 Execute 同步显示。普通动作原地播放，由控制器处理移动。运行时直接使用程序骨架和 Foundry 分件，编辑这些导出副本不会自动回写游戏，披风与围巾的实时网格不在动作烘焙中。重建先运行 `godot --headless --script qa/bake.gd`，再运行 `blender -b --python-exit-code 1 -P source/bake.py`。
- [测试记录、音频来源和对比方法](docs/moonbridge.md) · [蓝光构思](docs/blue-concept.png) · [红光构思](docs/red-concept.png)

## 回退

本版标签 `v0.3.6`，原版本 `v0.3.5`。直接运行同级旧版目录的 Bloodshadow.exe。需要并排查看源码时可运行 `git worktree add --detach ../Bloodshadow-v035-rollback v0.3.5`。

## 工程入口

- `scripts/game.gd` 负责 60 Hz 攻防判定、输入、关卡流程和处决运镜。人物在固定战斗平面上按关卡地形移动。
- `scripts/counter.gd` 存放格挡、后滑及弹反双人配合的手腕、刀向和躯干关键帧，剧情外的战斗在 Godot 中实时求解。
- `scripts/actor.gd` 和 `scripts/sword_pose.gd` 使用 Blender 分件、双段肢体逆运动学、重心变化和步态周期驱动人物。`scripts/moves.gd` 按刀根和刀尖的运动进行分段扫掠，使用受击胶囊与本招命中集合。动作分层和目标去重借鉴本地 OpenGame 的平台动作模板，代码为 Godot 实现。
- `scripts/foundry.gd` 组装场景、雨、蒸汽、台阶和破坏物。`impact.gd` 与 `overlay.gd` 负责斩击、受击闪光、预警和战况提示。
- `source/Foundry.blend` 是可编辑分件源文件，`assets/foundry.glb` 为运行时网格库。修改生成器后可在根目录执行 `blender -b --python-exit-code 1 -P source/model.py`，会重建这两个文件。手工改模前请保留独立副本。`source/warriors.py` 与 `source/pass_art.py` 由生成器读取。使用带 NumPy 的 Python 执行 `python source/sounds.py`，再执行 `python source/duel_audio.py`，最终得到 51 条程序合成音轨。其中 8 条用于绝技、枪击、霸体、破势、暗杀和精纯内力满格提示，可单独用 `python source/duel_audio.py --new-only` 生成。脚本无需读取音频素材。脚步在支撑脚切换时触发。仅重建满格提示音可执行 `python source/duel_audio.py --qi-only`。
- 玄铁狮将的重锤独立存放在 `source/LionMaul.blend` 和 `assets/lion_maul.glb`。可执行 `blender -b --python-exit-code 1 -P source/lion_maul.py` 重建。
- `source/shards.cpp` 通过 Godot GDExtension 调用 PhysX CPU 刚体，模拟预分块木箱。当前无任意网格实时切割或大型结构坍塌。仓库内有可直接使用的 x64 DLL。重建时在 Visual Studio x64 命令行运行 `source\build.cmd`，可设置 PHYSX 和 GODOT_SRC 覆盖本地 SDK 和引擎路径。引擎源码需先生成 gdextension_interface.gen.h。PhysX 和 Godot 许可见 bin 目录。

## 测试和导出

将下列 godot 替换为本地编辑器命令。Windows 导出预设指向本机的 4.9 模板，在其他机器上须选择与编辑器匹配的模板。

```powershell
godot --headless --import
godot --headless --fixed-fps 60 --script qa/edges.gd
godot --headless --fixed-fps 60 --script qa/strikes.gd
godot --headless --fixed-fps 60 --script qa/storyboard.gd
godot --headless --fixed-fps 60 --script qa/slide.gd
godot --headless --fixed-fps 60 --script qa/v3.gd
godot --headless --fixed-fps 60 --script qa/sky.gd
godot --headless --fixed-fps 60 --script qa/sky_edges.gd
godot --headless --fixed-fps 60 --script qa/guard_party.gd
godot --headless --fixed-fps 60 --script qa/encounters.gd
godot --headless --fixed-fps 60 --script qa/arts.gd
godot --headless --fixed-fps 60 --script qa/showdown.gd
godot --headless --fixed-fps 60 --script qa/field.gd
godot --headless --fixed-fps 60 --script qa/reel.gd
godot --headless --fixed-fps 60 --script qa/controls.gd
godot --headless --fixed-fps 60 --script qa/cleaver.gd
godot --headless --fixed-fps 60 --script qa/deflect.gd
godot --headless --fixed-fps 60 --script qa/forge.gd
godot --headless --fixed-fps 60 --script qa/lens.gd
godot --headless --fixed-fps 60 --script qa/polish.gd
godot --headless --fixed-fps 60 --script qa/drill.gd
godot --headless --fixed-fps 60 --script qa/bake.gd
godot --headless --fixed-fps 60 --script qa/play.gd
New-Item -ItemType Directory -Force dist
godot --headless --export-release "Windows Desktop" dist/Bloodshadow.exe
```

`controls.gd` 将手柄和键盘事件发送给 Godot，检查组合顺序、扳机抖动、B 和 RB 分工、菜单切回和用药。`cleaver.gd` 检查斩马刀下坠速度、双手握点和单次命中。`deflect.gd` 对比蓝光前长按、亮起后重按、追刺、霸体震退与破势。`forge.gd` 检查独立强化、按键冲突、保存与读档。`lens.gd` 对照左右方向、镜头连续性、人物构图与中途跳过。

`field.gd` 检查非主攻精英破势处决、弹反削势、混合输入和场景交互。`showdown.gd` 覆盖四式绝技、积攒、精英六技、霸体破防、潜行暗杀及提示切换。`arts.gd` 验证菜单焦点和设置、组合键、四种格挡和四向瞬步、三种武技与六种绝学。`slide.gd` 验证双向滑步、辅助身法、逐帧伤害判定、取消窗口及边界，图形模式下保存实机分镜。`storyboard.gd` 核对格挡数值、双刃反击、密道和快捷道具，在图形模式下保存两套六格动作截图。`edges.gd` 验证输入、格挡失败、闪避、重开和碎片等边界条件。`strikes.gd` 检验 12 招的左右方向、近身、有效距离及挥空，还覆盖连招输入、招架和重击反制。`drill.gd` 用图形模式单独检查出招和命中帧。`guard_party.gd` 检查三把武器的格挡进退、停步、墙边和三人轮攻，图形模式录制重刃步法和群战片段。`encounters.gd` 检查多目标去重、处决交接、石阶高度和训练重置。`play.gd` 使用模拟手柄事件与动作输入走完 11 场关卡，并跳过部分处决。图形模式运行时会把关键帧截图保存到 qa 目录。构建产物、录像和临时日志不纳入版本控制。
