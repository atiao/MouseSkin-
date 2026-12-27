# 喵喵指针 · MeowCursor

用一只原创手绘小猫替换 macOS 系统鼠标指针（受 catcursor.space 的交互概念启发，美术与代码全部原创）。**全程静音**：没有任何合成音、没有音频素材、没有"喵"声；只有当外部素材包自带声音且启动时显式加 `--sound` 才会出声。

已按「**通用鼠标指针素材引擎**」的方向拆好架构：内置矢量猫只是其中一套主题，换上一份 `manifest.json + 帧图片（+ 可选声音）` 的素材包，同一套跟随 / 走路 / 坐下 / 打盹 / 挥手 / 变换的逻辑就能驱动任意图片素材。

## 当前功能（内置矢量猫）

- 系统箭头被隐藏，小猫追着指针跑：走得快就小跑带尘土，停下约 1 秒坐下，再久一点（约 9 秒）趴下打盹冒 `Zzz`
- **单击**：抬爪 → 下拍 + 星火粒子的纯视觉反馈（不发声）；**双击**：原地打滚 + 爱心粒子
- 4 种毛色（墨黑 / 橘猫 / 奶牛 / 奶油）、3 档体型（小 / 中 / 大）
- 细节：眨眼、抖耳朵、胡须轻颤、呼吸起伏、项圈铃铛、尾巴摇摆、转身镜像
- 菜单栏 🐱：暂停（恢复系统指针）、毛色、体型、退出
- 全部矢量 CoreGraphics 实时绘制，零素材文件
- 不需要任何系统权限（无辅助功能 / 输入监控 / 屏幕录制），窗口点击穿透、不抢焦点

> 当前状态：代码已构建通过，**没有启动任何实例**，不会改动你现在的鼠标。

## 使用

```bash
cd MeowCursor
open build/MeowCursor.app                              # 内置矢量猫（静音）
open build/MeowCursor.app --args --theme packs/cat-example   # 用图片素材包驱动（相对路径按仓库根目录解析）
```

- 启动后菜单栏出现 🐱；点它可暂停、换毛色/体型、退出
- 暂停：立即恢复系统指针并隐藏小猫（菜单栏变 💤）；退出 / 暂停 / `pkill -TERM` 都会自动恢复系统指针
- 开机自启：系统设置 → 通用 → 登录项 → 添加 `MeowCursor.app`

## 可视化素材工作台（上传图片 + 声音 → 生成素材包）

零依赖本地网页工具（Node 18+，只用内置模块），启动后自动打开浏览器：

```bash
node tools/workbench/server.mjs                        # 默认 http://127.0.0.1:8787/ ，自动打开浏览器
node tools/workbench/server.mjs --port 8788 --no-open  # 指定端口 / 不自动开浏览器
```

- **两类 Tab 分类**：顶部切换「静态鼠标皮肤 / 动态鼠标皮肤」，默认动态；已有素材包按 `manifest.skinType`（或帧数推断）自动归入静态/动态列表并显示标签
- **静态鼠标皮肤（按状态图鉴上传）**：不再单独上传单帧，直接在「鼠标指针图鉴 · 按状态上传图片」点选任一指针状态并上传专属图片（点击/拖拽/`⌘V` 粘贴/截屏取图，每个状态独立存图）；图片**自动等比缩放到合理指针尺寸**（预设 小 48pt / 标准 64pt / 大 96pt，输出 4x 高清帧图，默认 720×1080 原图 → 172×256px / 43×64pt 画布，不会把原图直接当指针），切换尺寸会同步重缩放全部已上传状态图片；右侧实时预览与「智能抠图（当前状态）」跟随当前选中状态（Vision 在高分辨率原图上运算并保留高清透明预览源，含原图对比/撤销）；热点默认居中并提供「左上尖端 / 中心 / 底部居中」快捷校准；一键生成 `skinType:"static"` 素材包：`idle/00.*` 取首个 `idle` 状态作为固定指针，其余状态写入 `states/<状态id>/` 并在 `manifest.atlasStates` 记录 name / animKey / skinType / frames
- **上传图片帧（动态）**：按动作状态（待机 / 行走 / 奔跑 / 点击拍打 / 双击翻滚 / 打盹 / 拖拽）点击或拖入多张 PNG / JPG / WebP / GIF；缩略图可拖动排序、逐帧删除，每个状态可设 FPS 与是否循环；首张帧图会自动填好画布尺寸与热点（底部居中）
- **上传声音**：点击 / 翻滚两个事件各可传一个音频（wav / mp3 / m4a / aiff / ogg / flac），支持试听与音量调节
- **实时预览**：右侧按状态播放帧动画（含缺帧回退提示），叠加画布虚线框与热点准星，显示帧号 / fps / 循环方式，支持暂停
- **预览内一键抠图（去背景）**：展开「智能抠图」面板，默认调用 **macOS Vision 本地人像语义分割**（`VNGeneratePersonSegmentationRequest`，不联网、不装模型、不依赖前景/背景色差，低对比度和复杂舞台灯光也能准确分离人物与发丝，并只保留最大人物连通域）；可调边缘羽化与作用范围（当前帧 / 当前状态 / 全部帧），支持「原图对比」与「撤销上次」，处理后透明 PNG 直接同步到缩略图与预览，保存即生效。未检测到人物时自动回退颜色键控；也可勾选「强制颜色键控」手动使用容差 + 保护中心主体的泛洪算法处理纯色背景 / 非人像素材
- **预览内截图**：「截屏取图」调用浏览器屏幕捕获选择屏幕/窗口抓取一帧；也可按 `⌘⇧4` 截图后 `⌘V` 直接粘贴为当前状态新帧；「预览截图」导出当前预览画面 PNG（含热点与帧信息），「状态总览图」导出各状态首帧拼版 PNG
- **参数**：名称、slug（自动清洗，`cat-example` 保留给示例包）、画布宽高、热点、体型系数、水平镜像、点击粒子、跟随偏移
- **一键生成**：写入 `packs/<slug>/`（`manifest.json` + 帧图 + `sounds/`）后自动调用 `MeowCursor --pack-check` 校验，并把完整输出、zip 下载链接、「套到鼠标（立即生效）」按钮与启动命令（静音 / `--sound`）显示在页面上
- **套到鼠标 / 退出（免终端命令）**：每个素材包（结果区与素材包列表）都有「套到鼠标」按钮——点击后由服务端直接 `spawn build/MeowCursor --theme <包目录>`（`detached` 独立会话，不经过 `open` / LaunchServices，因此不受 macOS 对 `~/Desktop` 等受保护目录的 TCC 限制；否则素材包读取失败会静默回退成内置矢量猫），并把当前生效的素材包记到 `build/.meow-skin-state.json`；顶栏徽标实时显示「鼠标皮肤：<名称>」，旁边「退出喵喵指针」一键结束进程并恢复系统指针（`SIGTERM` → 引擎配平 `CGDisplayShowCursor`，同时清理状态文件）。只会在你点击按钮时接管指针，不会自动启动
- **鼠标指针图鉴（内嵌静态 / 动态 Tab）**：17 种 Windows 指针状态 + 10 种 macOS 补充 + 8 种动态效果，共 35 项原创内联 SVG，作为「按状态上传」选择器嵌入两个 Tab；支持分组筛选（全部 / Windows 17 态 / macOS 补充 / 动态效果）与卡片徽标（已上传 / N 帧）；每个状态独立存图，动态 Tab 下可为同一状态追加多帧、截屏加帧或移除，静态 Tab 下为单图并可智能抠图；生成时统一落盘 `states/<状态id>/` 与 `manifest.atlasStates`
- 右下角 / 静态 Tab 列出仓库中已有的素材包，可直接「套到鼠标」或下载 zip；页面无任何外部 CDN / npm 依赖
- 本地接口：`GET /api/info`、`GET /api/packs`、`GET /api/skin`（当前鼠标皮肤运行状态：`running / pids / slug / name`）、`POST /api/apply`（`{slug, sound?}` 套到鼠标）、`POST /api/stop`（退出并恢复系统指针）、`POST /api/save`（JSON，图片帧与音频以 base64 dataURL 提交）、`POST /api/matte`（JSON `{images:[dataURL...], feather}`，调用引擎 Vision 人像分割，返回透明 PNG 与 `skippedIndices`）、`GET /api/zip/<slug>`、静态资源 `public/`
- 自动校验需要先构建引擎（`./build.sh`）；未构建时仍会写入素材包，并在结果里标黄提示

## 命令行（已为"通用素材工具"备好的后端接口）

| 命令 | 作用 |
| --- | --- |
| `MeowCursor --theme <包目录> [--sound]` | 用素材包启动（`--sound` 才播放包内声音，默认静音） |
| `MeowCursor --pack-check <包目录>` | 校验素材包：manifest、每帧图片、声音文件；输出动画/帧数/尺寸 |
| `MeowCursor --preview-pack <包目录> <out.png>` | 渲染素材包状态预览图（各状态实际选帧 + 镜像效果） |
| `MeowCursor --export-cat-pack <目录>` | 把内置矢量猫烘焙成一套 PNG 帧 + manifest，作为格式参考实现 |
| `MeowCursor --snapshot <目录>` | 渲染矢量猫姿势对照表与 1024 图标 |
| `MeowCursor --matte <输入> <输出> [--feather N]` | 本地 Vision 人像分割去背景，输出透明 PNG；未检测到人物则保留原图并输出 JSON `skipped:1` |
| `MeowCursor --matte-dir <目录> [--feather N]` | 批量处理目录内所有图片（工作台 `/api/matte` 底层调用），输出 `count` / `skipped` / `skippedFiles` |
| `MeowCursor --selftest` | 无界面自检（跟随/坐下/趴睡/转身/挥爪/打滚/静音/素材包闭环） |
| `./build.sh` | 一键：编译 → 预览图 → 导出示例素材包并校验 → 图标 → 打包签名 |
| `MEOW_DEBUG=1` | 调试日志写入 `/tmp/meow_debug.log` |

后续做**上传图片 + 声音 → 生成指针**的通用工具时，前端/工具层只需：收集素材 → 按下面的结构生成目录或 zip → 解包后调用 `--pack-check` 校验、`--preview-pack` 出预览、`--theme` 直接生效。引擎侧不需要再改。

## 已接入的 Q 版静态素材包（`packs/xiao-zhan-q`）

- 肖战 · Q版表情指针：17 种 Windows 指针形态透明贴纸（256×256 PNG，`states/<状态id>/00.png`），`skinType: "static"`，64pt 画布、热点居中；`idle/00.png` 为 01 普通选择固定指针；缺图的 02 链接选择暂用 01 贴纸。
- 为让鼠标真正「有表情」，`manifest.animations` 额外把 7 个引擎动作键映射到对应形态（引擎只有这些键）：

| 动作键 | 触发时机 | 接入形态 |
| --- | --- | --- |
| `idle` | 静止 / 默认 | 01 普通选择 |
| `walk` | 缓慢移动（gait > 0.10） | 06 移动 |
| `run` | 快速移动（gait > 0.62） | 09 对角缩放 1 |
| `click` | 单击 | 12 精确选择 |
| `roll` | 双击打滚 | 11 禁止 |
| `nap` | 久停打盹 | 04 等待 |
| `drag` | 按住拖动 | 14 手写 / 钢笔 |

- 其余 10 个形态保留在 `states/` 与 `manifest.atlasStates` 中作图鉴备用，可随时改 `animations` 换用；预览图（`preview/xiao-zhan-q_pack_preview.png`）里金色动作键即已接入引擎的 7 项。

## 素材包格式

```
my-pack/
├── manifest.json
├── idle/00.png 01.png ...      # 帧路径相对包目录
├── walk/00.png ...
├── click/...
├── roll/...
├── nap/...
├── run/...   drag/...          # 可选
└── sounds/click.wav ...        # 可选
```

`manifest.json`：

```json
{
  "name": "墨黑小猫 · 内置矢量烘焙示例",
  "version": 1,
  "canvas": { "width": 240, "height": 200 },
  "hotspot": { "x": 120, "y": 172 },
  "scale": 1.0,
  "mirror": true,
  "particles": false,
  "follow": { "x": 12, "y": 1 },
  "animations": {
    "idle":  { "frames": ["idle/00.png", "idle/01.png"], "fps": 4,  "loop": true },
    "walk":  { "frames": ["walk/00.png", "...8 帧..."],  "fps": 12, "loop": true },
    "click": { "frames": ["click/00.png", "...5 帧..."], "fps": 11, "loop": false },
    "roll":  { "frames": ["roll/00.png", "...5 帧..."],  "fps": 9,  "loop": false },
    "nap":   { "frames": ["nap/00.png", "nap/01.png"],  "fps": 2,  "loop": true },
    "run":   { "frames": ["..."], "fps": 16, "loop": true },
    "drag":  { "frames": ["..."], "fps": 10, "loop": true }
  },
  "sounds": {
    "click": { "file": "sounds/click.wav", "volume": 0.8 },
    "roll":  { "file": "sounds/roll.wav",  "volume": 0.9 }
  }
}
```

| 字段 | 说明 |
| --- | --- |
| `canvas` | 逻辑画布尺寸（点）。帧图片分辨率可高于它（如 2x = 480×400），按画布矩形矢量缩放绘制 |
| `hotspot` | 画布坐标系内的热点（左上为原点、y 向下），实时落在"锚点"上；同导出倍率无关 |
| `follow` | 锚点相对指针的偏移（本地单位，随朝向镜像）；`(0,0)` 表示热点即指针本身；内置猫用 `(12,1)` 让前爪对准指针 |
| `scale` | 素材包默认缩放系数（仍可被菜单栏"体型"再放大/缩小） |
| `mirror` | 朝左时是否水平镜像；`false` 则永远使用原始朝向 |
| `particles` | 是否叠加引擎内置的星火 / 爱心 / 尘土粒子（素材包默认 `false`） |
| `animations` | 见下表，全部可选但至少要有 `idle` 或任意一组 |
| `sounds` | 可选；事件只有 `click`（单击）与 `roll`（双击打滚）；**不加 `--sound` 永远静音** |

动画状态映射（`SpriteRenderer.pickFrame`）：

| 状态 | 触发条件 | 播放方式 |
| --- | --- | --- |
| `roll` | 双击打滚中 | 按进度 0→1 顺序取帧（一次性） |
| `click` | 单击挥爪中 | 按进度 0→1 顺序取帧（一次性） |
| `drag` | 按住拖动 | 按 `fps` 循环（缺失则落回 walk/run） |
| `run` | 步态 > 0.62 | 帧序与步态相位绑定，走得快播得快（缺失回退 `walk`） |
| `walk` | 步态 > 0.10 | 同上，帧序对应 1 个步态周期 |
| `nap` | 静止约 9 秒后 | 按 `fps` 循环 |
| `idle` | 其他 | 按 `fps` 循环 |
| 回退 | 命名动画缺失 | `run→walk`、`drag→idle`、`nap→idle`；最终兜底取按字母序第一个动画 |

## 目录结构

```
MeowCursor/
├── Sources/
│   ├── CatCore.swift    姿势模型（CatPose）、毛色表、体型档位、骨架求解、路径工具
│   ├── CatArt.swift     内置矢量猫渲染（VectorCatRenderer 的底层实现）
│   ├── Theme.swift      ★ 通用素材层：PetRenderer 协议、manifest 模型、AssetPack 加载器、SpriteRenderer、PackSoundPlayer
│   ├── CatBrain.swift   通用"大脑"：弹簧跟随、状态机（走/坐/睡/挥爪/打滚/拖动）、粒子、click/roll 事件与限流
│   ├── Snapshot.swift   离屏渲染：姿势表、图标、素材包导出/校验/预览
│   ├── VisionMatte.swift 本地 Vision 人像语义分割（最大人物连通域 + 羽化 + --matte/--matte-dir CLI）
│   ├── SelfTest.swift   --selftest 无界面自检
│   └── main.swift       应用入口：覆盖层窗口、120Hz 轮询、光标隐藏/恢复、状态栏菜单、CLI 分发
├── tools/workbench/
│   ├── server.mjs        可视化工作台本地服务（零依赖 Node 18+：静态/动态分类 + 上传保存 + zip + Vision 抠图 + 自动 pack-check）
│   └── public/
│       ├── index.html    工作台界面（静态皮肤 / 动态皮肤 Tab，内嵌按状态图鉴）
│       ├── atlas.js      鼠标指针状态图鉴数据与渲染（35 项原创 SVG）
│       └── atlas.css     图鉴样式
├── packs/
│   ├── cat-example/      由矢量猫烘焙的示例素材包（24 帧 PNG@2x + manifest.json，静音）
│   └── <slug>/           工作台生成的素材包（manifest.json + 各动作帧目录 + sounds/）
├── preview/              cat_sheet.png / icon_1024.png / pack_preview.png
├── build.sh              一键构建脚本
└── build/MeowCursor.app  可直接运行的产物（Apple Silicon，macOS 13+，由 build.sh 生成，已 .gitignore）
```

## 工作原理

| 模块 | 做法 |
| --- | --- |
| 覆盖层 | 每个显示器一块透明置顶 `OverlayPanel`：`level = .screenSaver`、`ignoresMouseEvents = true`、`canJoinAllSpaces + stationary + fullScreenAuxiliary`；`OverlayView.draw` 调 `PetRenderer.draw`，只在猫所在屏幕重绘 |
| 感知指针 | 120Hz `Timer`（`.common` 模式）轮询 `NSEvent.mouseLocation` 与 `NSEvent.pressedMouseButtons`，无需权限、无需全局监听 |
| 隐藏指针 | 对每个活动显示器调用 `CGDisplayHideCursor` 并计数，每 0.75s 重申一次；恢复时按次数配平 `CGDisplayShowCursor` |
| 跟随手感 | 目标锚点 = 指针 − follow 偏移；临界阻尼弹簧 `k=240, c=22` + 速度上限，快速甩鼠标时宠物先落后再追上 |
| 渲染解耦 | `CatBrain` 只产出 `CatPose` + 粒子 + 事件；`VectorCatRenderer`（矢量猫）与 `SpriteRenderer`（素材包选帧）实现同一个 `PetRenderer` 协议，可互换 |
| 素材包选帧 | `pose` 的 `swat / roll / dragging / gait / nap / walkPhase / facing` 直接映射到动画与帧号；`mirror` 在绘制时围绕热点水平翻转 |

## 已知限制

- 仅 macOS（Apple Silicon，macOS 13+）；未做 Windows / Linux 版
- 内置矢量猫是 2D 原创萌猫（参考站为 3D 渲染）
- 素材包声音用 `NSSound` 播放常见格式（wav/aiff/mp3 等），仅支持 `click`、`roll` 两个事件
- Vision 抠图只识别「人」；非人像素材会自动回退颜色键控，人物与旁边路人身体相连时可能一并保留
- 全屏独占应用或 DRM 受保护内容上，系统可能不允许覆盖层显示
- 若菜单栏图标被刘海挤掉，可 `pkill -TERM MeowCursor` 退出（会先恢复系统指针）
