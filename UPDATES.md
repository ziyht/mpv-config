# 更新记录 UPDATES

> 配置变更时间线。**新条目加在最上面**,格式:日期 → 摘要 | 提交号。
> 完整细节看 `git log`;本文件只留一行摘要。

## 2026-12-26
- 新增 `install.sh`：把本项目链接为 mpv 配置目录（默认 `~/.config/mpv`，支持 `--target` / `--force` / `--backup` / `--uninstall`；默认不改动已有的软链接或真实目录）。同日 GitHub 仓库改名为 `ziyht/mpv-glass` | c871074
- 整理项目：界面脚本 `uosc` 改名为 `ui_glass`（`scripts/uosc/` → `scripts/ui_glass/`，`script-opts/uosc.conf` → `ui_glass.conf`，`uosc-*` 参数名、`script-binding uosc/…`、`script-message-to uosc` 等引用同步；保留 `UPDATES.md` 历史记录、上游链接和字体文件名）。移除备份文件（`scripts.bak/`、`mpv.bak.conf`、`uosc_lang.conf.bak`）和未加载的示例配置（`input_easy.conf`、`input_list.conf`、`input_scripts.conf`、`input_uosc.conf`） | 5c9adcf

## 2026-12-25
- 快进快退提示：`osd-on-seek` 改为 `no` 关掉 mpv 内置的粗进度条，`input.conf` 给左右方向键（含 Shift 精确跳转）加上 `flash-timeline`，跳转时亮出界面自己的时间轴约 1 秒。窗口三按钮改用与菜单相同的底板，透明度向菜单 / 播放列表看齐 | a2c30bf

## 2026-12-23
- 修复全屏有黑边时玻璃底板与文字错位：着色器拿到的纹理只有视频画面区域（不含黑边），原先坐标按整个窗口换算，玻璃被挤向画面一侧；现按 `osd-dimensions` 的黑边把底板、菜单包围盒、标题栏横带换算进画面区域。菜单字号分档 4K / 5K 档 14.5 → 20，与 1080 档一致 | 44bfaa1

## 2026-12-22
- 液态玻璃菜单：弹出菜单和播放列表改成与标题栏同材质的玻璃，共用模块 `lib/glass.lua`（从 TopBar 抽出底板画法与着色器登记，整帧统一提交）。着色器槽位 8 → 16，除顶部横带外增加菜单窗口区域，面板不做上下渐变。菜单记住被点击的按钮，对着按钮弹出（控制栏上方 / 标题栏下方）且不出屏，键盘打开仍居中；`opacity` 的 `curtain` 0.4 → 0。文字改为白字加黑色光晕；修复光标移开后菜单闪烁；多级菜单各行上沿对齐，光标移到下一级即进入、移回上一级即返回，面板不再重弹 | 312894b

## 2026-12-21
- 窗口三按钮与标题底板改用同一种深色玻璃，图标改为白图标带黑色光晕，删除旧的图标画法；亮画面上底板压暗 46% → 38%，更加通透 | e36b836

## 2026-12-13
- 液态玻璃标题栏：新增 `shaders/liquid-glass.glsl`，在输出画面上做真实的模糊 / 折射，标题、播放位置、窗口按钮改用玻璃底板（白字加柔和黑色光晕，方形底板圆角 = 高度 × `GLASS_CORNER`，窗口按钮保持正圆）；关闭按钮悬停恢复为红底白叉。界面改为分档大小：每个界面元素一张档位表（`*_tiers`），逻辑在 `lua-modules/tiered.lua`，另加 `scripts/tiered_osd.lua` 负责字幕和 OSD 提示文字分档。FHDR 冲 / 贴 / 通三档的界面白点统一为 2000 nit | 3fba172

## 2026-12-01
- FHDR 字幕链修复：`blend-subtitles` 由 `video` 改为 `no`（blend 模式下字幕在 tone-map 后叠加，锚在 203 nit 的字幕贴在 2000 nit 画面上必然偏暗）；`sdrboost` 各方案的字幕峰值跟随自身锚点（冲 = 203 / 贴 = 530 / 通 = 2000），全局 `sub-hdr-peak=530` 只用于非 FHDR 场景。修复 `[HDR-PQ]` 段吞掉配置的问题；文本字幕字体改为霞鹜文楷 Light，与 ASS 字幕统一 | d206909

## 2026-11-21
- mpv 0.42 → 0.41 回退：brew 自动升级到 0.42 后在 macOS 上出现 EDR 回归（窗口在 XDR 屏上创建时 EDR 协商失败，FHDR 参数正常但屏幕不上 EDR；`video-reload` 和 SVP 滤镜重配会把 EDR 打回 203 nit；并出现双层 UI），固定回自编译的 0.41 | 61ce845

## 2026-11-13
- auto_maximize 重写为 `scripts/auto_maximize.lua` 一次性判定（海涛实测反馈"时好时坏/四周黑边"定位收尾）：原 `[auto_maximize]` 条件 profile 的 cond 引用 `display-width/height`——**该属性实为当前窗口实时尺寸而非注释以为的屏幕物理分辨率**，4K 源最大化动画途中 display-height 瞬时超过视频高 → 条件翻假 → profile-restore 还原 → 窗口缩回 → 条件又真 → 死循环振荡（表现：窗口弹跳、uosc 边框在窗口态反复出现=黑边闪烁、时间线反复 obstructed=细条时有时无）。脚本改为 file-loaded 后 0.15s 与当时窗口一次性比较，超屏即 window-maximized=yes，之后不再干预——实测一次触发零振荡。mpv.conf 原 profile 注释保留存档。另 `window_border_size` 2→0 移除 uosc 窗口黑边框（海涛要求） | e2983d1
- 细进度条根治（`progress=windowed`→`always`）：真正根因是 4K 视频→auto_maximize 自动最大化→windowed 语义下最大化/全屏**完全不显示**细条，且调小窗口会被 profile 再次最大化，故"小窗也看不到"。always 后最大化/全屏均显示。实测(4K 视频自动最大化态,dump 无扰动抓取)：细条渲染 ✓ 贴底距底=0 ✓ 收起保底 alpha 3F/8C=0.75/0.45 ✓。同场三修齐活：贴底补丁(窗口态消除 border 带)+收起可见性(暗画面)。另：此前"15px 空隙"测量系解析错误(顶边当底边)，窗口态实际仅 ~4-7px | a0e8a0c
- 细进度条双修复（海涛反馈"分辨率高就看不到/下面空一截"，定位两因叠加）：①**贴底**——Timeline `by` 原被 uosc window_border 顶起（border 带 ×scale，4K 最大化窗 ~15px 空隙最明显），改 `by=display.height` 恒贴底，实测距底 0；②**暗画面可见**——收起态轨道透明度随收起渐进 0.4→0.75、发丝线 0.28→0.45（黑背景靠发丝线、亮背景靠深轨道保底），展开悬停仍玻璃态。排查弯路记录:高分辨率→auto_maximize→窗口最大化→放大 v6 scale 使 border 带同比例放大是"大窗才明显"的根源 | 21b6046
- 进度条颜色随 HDR 状态（与 FHDR 按钮色彩语言一致，海涛需求）：HDR 源(pq/hlg)→青、FHDR 开→橙、常态→白，播放头细条与悬停态同步变色；状态切换由 Fhdr 按钮已有的 observer 触发全局重绘驱动。**连带修掉 ASS BGR 序 bug**：ass.lua 的 color 是原样写入 &H..&（BGR 序），此前(含 10 月 Fhdr.lua)传 RGB 字面量导致色相反转——橙描边实际渲染成蓝、青描边成桃色；本次 Timeline(橙 3fb1ff/青 ffe37f)与 Fhdr 两处描边(rgb_to_bgr 包裹)均修正。实测 dump：SDR+FHDR开=1c&H3fb1ff ✓、HDR 源(DV 真 4K 片)=1c&Hffe37f ✓、关闭态=ffffff ✓ | 99fc155
- 顶栏标题字体再加大：`top_bar_size` 32→40——标题字号恒为 size×scale/2，故 1080+osd 窗=40px(20pt)、小窗随 v6 等比(960×540 窗=30px,15pt)、全屏≈105px 物理。实测小窗 dump fs30 与公式精确吻合 | 8b9b67b
- 播放/暂停按钮放大 1.3×（主操作按钮，海涛需求）：Controls.lua cycle 分支特判 `prop==pause` 给 scale 1.3（配置语法不支持每按钮缩放故走源码）；底边对齐向上生长(同 fhdr-speed 滑块 scale 1.3 先例)，其余按钮不受影响。实测 dump：play/pause 图标 fs27 vs 其他 fs21=1.29×(取整) ✓ | f922878
- 播放按钮图标改"动作约定"(YouTube/iOS 惯例)：播放中显示 ⏸(按下=暂停)、暂停显示 ▶(按下=播放)；原配置为"状态约定"(播放中显 ▶)看着反。实测暂停态 dump=play_circle、播放态=pause_circle ✓ | 6b2d3cd
- UI 缩放 v6（下限 1080→810，海涛选档）：`window_factor = max(0.75, osd高/1080)`——常用窗口区间(810-1080 osd，即 405-540 逻辑高)原全压在 v5 下限区观感"字号不动"，现纳入线性等比；小窗(≤810 osd)最小 factor 0.75≈菜单 13pt 标准字号；全屏 2.61 与上部斜率不变。实测四档 dump-state：540→0.750(下限)/810→0.750(边界)/1216→1.126/1440→1.333，运行时 resize 实时跟随。main.lua 补丁(续 v5)，升级覆盖需重打 | 6ee01d1
- 字体二次加大：菜单/播放列表项 29→35px(`menu_item_height` 30→36,菜单标题随行);顶栏文件名标题 20→32px(`top_bar_size` 20→32——原公式 floor((size×scale−size×scale/2)) 使其成为全 UI 最小字,现与菜单字号成比例)。实测 dump:菜单项 \fs35×6、顶栏标题 \fs32(「无文件」亦随中文化) | e906064
- 菜单/播放列表可读性双修：①字体 `menu_item_height` 20→30(菜单项字号 19→29px 物理,+52%;所有 uosc 菜单含字幕/音轨/播放列表共用此旋钮,一处生效);②播放列表排序改 Finder 同序——autoload.lua 新增 findersort:经 /usr/bin/osascript JXA 调 `localizedStandardCompare:`(Finder 同款 API:数字感知+中文拼音),文件名走临时文件免转义,失败/数量不符回退 alphanumsort。踩坑:mp.command_native subprocess 必须 name= 命名形式;JXA console.log 输出走 stderr 需 capture_stderr。实测 6 文件(3 中文+file1/2/10):播放列表序与 Finder 基准逐位一致(花泽香菜→万人齐唱→周杰伦→file1→file2→file10),零回退 | d134fd8
- UI 全局玻璃化(时间线之外的黑色背景全数处理)：滑块轨道(speed/fhdr-speed/volume)0.9·0.6→0.35(拖动时仍暂态全实心)；☰菜单面板 1.0→0.7 + Menu.lua 补丁加 ~1px 白色玻璃描边；菜单幕布 0.8→0.4(开菜单不再黑屏压暗)；tooltip 1.0→0.7；顶栏标题底 1.0→0.55；子菜单 0.4/控件栏 0(透明)本来就对。全部经 opacity= conf 行(升级安全),仅菜单描边是源码补丁(升级覆盖需重打)。实测 ASS alpha:菜单 &H4C&=0.70/幕布 &HDE&=补间×0.4/轨道 &HA5&=0.35,补间值反推与设计值唯一吻合 | aa59daa
- 时间线玻璃效果(macOS vibrancy 风格)：`opacity.timeline` 0.9→0.4 半透明底(视频透出 60%) + Timeline.lua 补丁加顶部白色发丝线(0.28×~2物理px)与底部压暗带(0.18×底部35%高,避开进度列不遮挡进度条)——解决悬停展开时全黑。实测(合成 mouse 事件悬停+dump-ui ASS 解码):展开/收起两态三层齐全,alpha &H99&/&HB7&/&HD1& 与设计值 0.40/0.28/0.18 精确一致;进度线/时间戳/缩略图不受影响。Timeline.lua 补丁升级会被覆盖(同 199add6) | 6ce46a7
- uosc 全中文化：`languages=slang,en`→`zh-hans`(官方简体翻译文件 intl/zh-hans.json,97 条;此前 slang=chs 无对应文件静默回退英文)——按钮悬停提示/☰菜单/OSD 消息全覆盖,零源码补丁不怕升级；统计按钮补 `?统计信息` tooltip,FHDR 按钮补悬停提示(左键推进/右键方案)。实测:菜单项全中文(字幕/音频轨道/流媒体品质/播放列表/章节/导航/工具/退出),idle 屏"拖放文件或 URLs 到此处进行播放",零报错 | 70dc0ee
- uosc 布局微调：速度滑块左停靠——紧随左簇(字幕/音轨/条件项)之后只隔固定 gap,速度与 FHDR 块之间的单一 space 吸收全部剩余宽度。至此布局定稿:左簇+速度贴左,中间弹性空区,FHDR块+右簇贴右。实测:1x@474 紧跟音轨@341,FHDR贴@1455→全屏@1964 右侧一体 | 84317b0
- uosc 布局微调：FHDR 按钮+峰值滑块改为右停靠——滑块与 shuffle 之间的弹性 space 换成固定 gap,FHDR 块与右侧按钮组(随机/循环/统计/全屏)连成一体贴右缘；速度滑块两侧的弹性 space 吸收全部剩余宽度。960 窗实测:FHDR贴@524 → 2000nit滑块 → shuffle@746 紧邻无缝,1x 速度滑块居中@397 | e4831b6
- uosc 控件栏布局重排(方案一·传输聚类)：prev/play/next/items 四件套成组移到左侧紧邻菜单,字幕/音轨/条件项随其后；速度滑块、FHDR贴+FHDR峰值滑块保持中段；shuffle/双循环/统计移到右尾,全屏保持最右锚点——修复"播放键最左、上下集最右"的动线割裂。真实播放态 dump-ui 实测:坐标顺序全部符合,播放/时间线/音量/FHDR发光渲染正常 | 59dedde
- FHDR 快捷键逻辑：F1/F2/F3 新语义"直选并开启；开着且按的正是当前方案 → 直接关闭"(新命令 sdrboost-scheme-toggle,与按钮四态链同构)；右键菜单仍走 sdrboost-scheme 纯直选,点当前项不关——键盘/UI 语义分离。7 场景实测:重复按当前方案=关、关态按键=开对应方案、菜单点当前项不关 | 68fa1c0
- sdrboost 状态持久化与配置分离：运行态(enabled/peak/scheme)改写 script-opts/sdrboost.state(git 忽略)，sdrboost.conf 降级为首次启动默认值、运行中不再写回——UI 操作不再弄脏 git 工作区，conf 注释也不会被整文件重写抹掉；加载顺序 conf 默认值 ← state 覆盖；当前方案2(贴/530nit)已迁入 state | 694d452
- 立约定：此后脚本运行态(UI 状态等)持久化一律用 script-opts/<name>.state，.gitignore 已换 *.state 通配自动覆盖；conf 永远只做首次启动默认值 | 8965453

## 2026-11-09
- 超屏源自动最大化窗口 `[auto_maximize]`(非全屏):profile-cond 比对 video-params 与 display-width/height 实时物理像素(阈值随屏幕自适应,14"/5K/外接屏自动切换),任一维度超出即 `window-maximized=yes`;`profile-restore=copy` 切片重触发。实测 4K→3456×1946@0.09s、720p 不触发、与 `auto-window-resize=no` 不冲突;macOS 该项单向(设 no 不还原,取消需手动) | 5ec4e75
- 排查发现:profiles.conf / script-opts.conf 自 10-12 注释 include 后**未被 mpv 加载**(mpv 只自动读 mpv.conf),其中 profile 全部为死配置,生效的是 script-opts/ 目录;为避免 H2S-DTM(HDR转SDR)与 HDR-PQ 直通冲突,新 profile 按最小侵入写入 mpv.conf 内联 | (随 5ec4e75 附注)

## 2026-11-08
- FHDR 方案引擎定稿 | ba4e39e

## 2026-10-17
- FHDR v3:参数链修复 + Speed 样式滑块 | 75e0623
- uosc UI 缩放 v5·终版:factor=max(1, osd物理高/1080) 纯线性等比,五档实测连续(1080→1.0 … 2820→2.61) | f3eb2f3
- uosc UI 缩放曲线 v3:指数 2.98,5K 全屏精确 3.0;新增 dump-ui 维护通道 | ea75b0c
- uosc UI 缩放曲线 v2:物理高幂曲线,5K 全屏精确 2.0 | c691251
- uosc UI 双修复:全屏 UI 消失(conf 旧值迁移残留)+ UI 按窗口缩放注入;dump-state 维护通道 | f1522c9
- uosc 5.1.1→5.13.0 升级:官方全量覆盖 + FHDR/Controls 定制重移植,conf 迁移 68 项 | 8309f39

## 2026-10-15
- sdrboost 运行态峰值设置持久化 | 4975dfd
- HDR 彩虹波浪模式 v5(色相小相位差 + 亮度错峰跑马灯) | 336bf5d
- HDR 彩虹按钮联动修正 v4(发光三层 blob 重写) | ba1190b
- FHDR 按钮 HDR 源自适应 v3(PQ/HLG 源变 HDR 青色发光) | 43a7dee
- FHDR UI 第二版:字母按钮 + 悬停滑块浮层(100–2000nit) | fefdf74
- SDR 亮度增强 UI 化(sdrboost.lua,状态持久化) | 0035f11
- SDR/HDR 分流定稿:五参数移入 [HDR-PQ] 条件 profile,修 SDR 偏暗过艳 | ab29d67
- uosc 缩略图边框 2 物理 px(Timeline.lua 补丁,升级会被覆盖) | 199add6
- thumbfast 缩略图修复:brew ffmpeg 无 zimg,zscale→mpv 原生 tonemap;黑框修复 | f7757a0

## 2026-10-14
- HDR 画质五参数定稿(refWhite=35+饱和8+clip+contrast 0.3) | 0dd1361
- HDR 提亮定稿(盲测 B 胜:refWhite=50+gamma=10) | d65b0ea

## 2026-10-13
- HDR 最终方案:tone-mapping=st2094-10 + bt.2020/PQ/2000nit 直通 | 206c3c7

## 2026-10-12
- 恢复被 SVP 安装脚本覆盖的完整配置;gpu-next + target-colorspace-hint 启用 HDR 直通;hwdec=auto-copy 适配 SVP 插帧 | 24bd0a6

## 2026-04-03
- 初始提交 | 8d9ca5c
