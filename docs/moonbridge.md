# 月桥双刀 · 0.3.2 实测

环境为 Windows x64，Godot 4.9.dev f2547cfee，Forward+，Vulkan，RTX 5070 Laptop，60 Hz 物理。沿用本项目模型、井下支路和三把武器。对照 MoonBridge_v3 的 00 至 12 分镜修订双刀、长兵、格挡与处决，补上空中连段、下坠、训练入口和第二段高桥。参考图为美术方向，游戏的实机截图见 README。

## 验证

- qa/play.gd 用模拟输入走完 6 场战斗，6 次处决，触发弹反、精准闪避、石阶、爬梯、三武器切换与 PhysX 碎块。实机录像共 3651 帧，60.85 秒。
- qa/v3.gd 在 --fixed-fps 30、60、120 下通过。100 HP 木桩双向三轻剩 60、双重 38、混合 28、空三轻 68、空轻轻重 51、单次下坠直击 68。背后只受落地冲击剩 80。另测挥空、双目标独立扣血、格挡第 6/7 帧、闪避第 3/4/8/9/18/19 帧、无输入不自动蓝反、手动追击、架势归零、完整处决、跳过和隐藏目标、定格与单步。
- qa/reel.gd 在同一机位演示三轻、双重、轻重交替、空三轻和轻轻下坠。qa/polish.gd 顺序为蓝光挥空、蓝光弹反、红光穿身、禁用顿帧的蓝光。新版加入手动反击。按同一脚本分别录制旧版和新版，版本间招式长度不同。对比视频上旧下新，先原速后半速，声音取新版。
- [旧记录](motion-031.csv) 与 [新记录](motion-032.csv) 的 tick 从 0 计，state 是敌人姿态，phase 是动作相位，sim_time 是累计动作时间，speed 是慢放倍率，tip 是刀尖世界坐标，entry 是入姿混合，freeze 是剩余顿帧秒数。新版蓝光在接触后时钟连续停 4 帧，手动追刺命中再停 4 帧，红光追斩停 3 帧，挥空及禁用顿帧的对照段停 0 帧。旧版蓝光测试整段停 5 帧。新版挥空第 28 帧刀尖距地约 2 厘米。用连续曲线贯穿蓄力和挥击，双手共用一根固定长度的刀杆，转回弹时保留接触姿势。
- render_ms 只记录 CPU 渲染准备时间。Movie Maker 按固定步长离线录制，不能据此统计实时显示掉帧或保证不同电脑的帧率。未实测实体手柄振动、耳机和外放听感。关卡使用高度函数和固定边界，不含移动平台、可坠落深坑和复杂天花板碰撞。

## 声音来源

全部音轨来自本工程的数学合成脚本，无外部录音、系统提示音或素材库。运行顺序为 source/sounds.py、source/duel_audio.py。后者使用 NumPy 随机种子 14217，生成 48 kHz 立体声 PCM WAV，覆盖基础合成中的 blue、red、end。共 39 条音轨，开局预载。整段通关录音峰值 −1.1 dBFS，专项录音 −2.3 dBFS。

| 生成脚本 | 文件名（省略 .wav） | 用途 |
| --- | --- | --- |
| duel_audio.py | blue、downcut、parry | 上扬金属泛音、下劈、双瞬态弹反 |
| duel_audio.py | red、crosswind、pass | 间隔 110 毫秒的双鼓、横扫风、擦身 |
| duel_audio.py | unsheathe、bind_steel、finisher_wind、end、sheath | 拔刀、架刀、交叉风声、甲击、收刀 |
| duel_audio.py | air1、air2、air3、dive、pound、spray | 三段风声、俯冲、落地低频和溅水 |
| sounds.py | hall、rain、step、step_b、step_c、step_d、land、skid | 环境、脚步与摩擦 |
| sounds.py | clang、shift、guard、heavy、evade、hit、hit_b、slam、wood、slice、draw、flick、iron_drop、disarm | 基础战斗、换武与破坏 |
