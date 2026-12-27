# miniworld-engine — 迷你世界 (MiniWorld) 0.30.0 游戏引擎的 Rust 重写

原版客户端是一个原生 C++ 引擎（`libAppPlayJNI.so`，核心命名空间 `Ogre`，游戏类在全局命名空间），
由约 26 万行 Lua 游戏逻辑驱动。本工程用 Rust 重新实现了同一套引擎架构：

* **核心层 `Ogre::*`**（Root / Timer / Log / Input / FileSystem / Resource / XML / CSV / Sound / Thread / Math / Render），
* **游戏层**（`World`、`Chunk`、`ClientActor`、`PlayerControl`、`BackPack`、`DefManager`、`ClientManager`、`GameUI`…），
* **脚本层**：LuaJIT 虚拟机 + `tolua++` 绑定（`ClientToLuaM` 游戏层绑定、`UITolua` UI 绑定），
* **宿主层**（原 `Java_*` JNI 宿主）：无窗口的 headless 宿主与 winit/softbuffer 桌面窗口。

游戏自带的 Lua 脚本**不改一行**即可运行：虚拟机是 LuaJIT（Lua 5.1 语义，与原版 “Lua 5.1 + rvm” 一致），
原版绑定里的每个原生 Lua 名字都从原二进制中恢复的目录注册（见 `docs/lua_api_catalog.txt` 与 `src/lua_bindings/catalog.rs`）。

```
miniworld-engine/
├── Cargo.toml / Cargo.lock
├── assets/                 原版游戏资源（脚本、UI、贴图、数据表…），位于 crate 根目录
├── docs/lua_api_catalog.txt  从 libAppPlayJNI.so 重建的原生 Lua API 目录（人可读）
├── tools/                  逆向/分析脚本（目录重建、GBK 表生成、KTX → PNG 转换…）
└── src/
    ├── lib.rs              库入口（Engine / ScriptVm / App）
    ├── main.rs             可执行文件 miniworld（命令行）
    ├── ogre/               核心层  app / engine / root / timer / input / log / filesystem / resource
    │                       xml / csv / sound / thread / math / render / script_vm
    ├── game/               游戏层  def / world / actor / player / item / event / game / manager
    │                       camera / ui / net / account / permits / record / snapshot
    ├── lua_bindings/       tolua++ 绑定  catalog / mod / values / game_impls / system_impls / ui_impls
    ├── platform/           宿主    headless / desktop
    └── util/               text(GBK) / md5 / base64 / xxtea / rng
```

## 原版模块 → Rust 模块对照

| 原版（C++ / 第三方）                          | 本工程                                             |
|----------------------------------------------|-----------------------------------------------------|
| `Ogre::Root`、`Ogre::Timer`、`Ogre::Log`      | `ogre::root`、`ogre::timer`、`ogre::log`            |
| `Ogre::FileSystem`（APK 资源 + 存档目录）     | `ogre::filesystem`（含 zip 读取）                   |
| `Ogre::ResourceManager`、lodepng、TiXml       | `ogre::resource`（png / jpeg 解码）、`ogre::xml`    |
| Ogre 渲染（GLES2）、`Ogre::FontManager`        | `ogre::render`（tiny-skia 软件光栅）、ab_glyph       |
| FMOD Designer（`Ogre::SoundSystem`）           | `ogre::sound`（软件混音器，可插拔后端/解码器）      |
| PhysX 3.4（`Ogre::PhysXManager`）             | 体素碰撞 `game::world::physics`（`MoveCollide` 语义）|
| RakNet / protobuf（`GameNetManager` …）       | `game::net`（数据结构与会话状态，**无传输层**）     |
| tolua++ `ClientToLuaM` / `UITolua`            | `lua_bindings::catalog` + `*_impls`                 |
| Lua 5.1 + rvm（LuaJIT）                       | mlua 0.10 + 内置编译的 LuaJIT（`ogre::script_vm`）  |
| `Java_*` JNI 宿主（AppPlayBaseActivity）      | `platform` + `ogre::app`                             |
| xxtea、MD5、Base64、GBK 文本                    | `util::xxtea`、`util::md5`、`util::base64`、`util::text` |

## 构建与运行

需要较新的稳定版 Rust（本包在 rustc 1.101 上构建并测试）和 C 编译器（用于内置编译 LuaJIT）。
桌面窗口在运行时需要 X11 或 Wayland 的客户端库与 `libxkbcommon`（X11 下还要 `libxkbcommon-x11`：Debian/Ubuntu 的 `libxkbcommon-x11-0`）；
没有显示服务器时自动退化为 headless。

```sh
cd miniworld-engine
cargo build --release

# 无窗口启动：执行完整脚本栈、跑 400 帧、点击“进入游戏”并截图
./target/release/miniworld --headless --frames 400 --click 640,485 --screenshot /tmp/login.png

# 桌面窗口（需要 X11 或 Wayland 的显示服务器）
./target/release/miniworld

# 在虚拟显示上做同样的自动化测试（Xvfb），跑 200 帧后自行退出
Xvfb :99 -screen 0 1280x720x24 & DISPLAY=:99 ./target/release/miniworld --frames 200 --screenshot /tmp/login.png
```

选项：

| 选项 | 说明 |
|---|---|
| `--headless` | 无窗口运行：脚本启动、tick、渲染 |
| `--frames N` | 跑 N 帧后退出（headless 默认 30；窗口模式不给则一直运行） |
| `--screenshot FILE` | 把最后一帧写成 PNG（两种模式都可以） |
| `--shot-every N` | 每 N 帧存一张到 `<data>/frames/` |
| `--click X,Y` | （可重复）在第 20 帧点击窗口像素坐标（两种模式都可以） |
| `--lua CODE` | （可重复）启动后执行一段 Lua，返回值打印为 `lua> …`，用于调试 |
| `--assets DIR` / `--data DIR` | 资源根目录 / 可写数据目录（默认 `./assets` / `./data`，或环境变量 `MINIWORLD_ASSETS` / `MINIWORLD_DATA`）|
| `--size WxH` / `--max-fps N` | 渲染尺寸（默认 1280x720，即 `iworld.cfg` 的窗口）/ 帧率上限（默认 30）|
| `--quiet` / `--quit-on-esc` | 只输出警告 / Esc 关闭窗口 |

运行时环境变量：

| 变量 | 作用 |
|---|---|
| `MW_TRACE` | 启动进度（toc、`__init__`、绑定安装…）|
| `MW_PROFILE` | 每帧各阶段耗时（tick / `__tick__` / drain / ui_update / render）|
| `MW_DUMP_UI` | 结束时打印可见 UI 树（frame / region 的矩形、文本、字体）|
| `MW_PCALL_DEBUG` | 打印每一次失败的 `pcall` 及出错位置的调用栈 |
| `MINIWORLD_CLIENT_MODE=api` | 以“api 模式”（`ClientMgr:mode()` 为 0，脚本服务走嵌入式路径）启动；默认是普通客户端模式（1） |
| `MINIWORLD_LUA_JIT=1` | 打开 LuaJIT 编译器（默认关闭：计数钩子不会在 JIT 轨迹里触发，关闭后指令预算看门狗才生效）|

headless 与带 `--frames` 的窗口运行结束时输出：统计行（帧数、阶段、Lua 调用/错误数、已加载包、内存、UI 帧数、存根调用）、
`boot:`、最近的 Lua 错误、启动错误，以及 **`stubs:`** ——被调用但没有实现的目录成员及次数。

LuaJIT 按原版带有 FFI 库（自带脚本的 `debugger.lua` 启动时 `require("ffi")`，没有它普通模式起不来）；
`package.loadlib` 与 C 模块搜索路径保持禁用。

## 当前验证结果（自带资源）

![登录界面](docs/screenshot_login.png)

桌面窗口在 Xvfb 虚拟显示上的截图（PC 布局，热更新检查完成后、未点击）。

headless 与窗口模式的结果一致（`--frames 400 --click 640,485 --screenshot …`，普通客户端模式）：

```
boot: 42 toc entries, 9 ui files, 0 boot errors
frames=400 stage=MainMenuStage lua: calls=685 errors=1 pkgs=41 mem≈6MB ui_frames=153 ui_visible=15 boot_errors=0
recent lua errors (1):
  OnLoad: [string "ui#149:OnLoad"]:1: attempt to call global 'ImageCarouselFrame_OnLoad' (a nil value)
stubs: 4 calls over 2 native members without an implementation
       3 (root).SetUVAnimation
       1 (root).addBackgroundEffect
```

窗口模式在虚拟显示（Xvfb 1280x720 + xdotool 真实输入）上验证过：窗口正常呈现、一次鼠标点击只触发一次
`LoginFrame_OnClick`、Esc（`--quit-on-esc`）关闭窗口、拖动改变窗口尺寸（960x540、1600x900）不崩溃，400 帧用时约 13.5 s（30 fps 上限）。
测试中修掉的问题：

* headless 之前跑在“api 模式”，而桌面是普通客户端模式：普通模式下 `init.lua` 因 `require("ffi")` 失败而整段中止 → 启用 LuaJIT FFI，两种宿主统一为普通模式。
* 点击反馈环：`App::click` 一边派发点击一边又向输入队列注入按下事件，导致每帧重复触发 `OnClick` → 点击只派发，输入事件只由宿主注入。
* 绘制顺序只对根 frame 排序：`frameStrata` / `framelevel` 对同一父节点下的兄弟 frame 不起作用，弹窗被登录界面盖住 → 兄弟 frame 按（strata, level, 创建顺序）排序。
* 单边锚点：`point="top"/"bottom"/"left"/"right"` 的另一轴应居中；`relativeTo="$parentName"` 现在能解析到同级 region。
* 图集雪碧名：脚本写 `uvname="dljm_btn01.png"`，图集里是 `dljm_btn01` → 带不带扩展名、大小写都能匹配（之前大量按钮/面板贴图不显示）。
* `RichText` 标签没有任何渲染 → 作为带隐式 FontString 的 frame 实现，并支持标记：`#n` 换行、`#cRRGGBB` / `#r` / `#R#G#B#Y` 颜色、`#L` `#b` 可点击片段（`OnClick` 收到片段文字）、`#A###` 内嵌图标占位。
* Lua `print` 改走引擎日志：原来写到被重定向的 C stdout 时按块缓冲，进程被杀就丢。
* 缺少 `libxkbcommon-x11` 时 winit 在库内 panic → 捕获为带安装提示的普通错误。

* 启动顺序与原版一致：`luascript/script.toc` → `__init__(sec, msec)` → `ui/mobile/game_start.toc`（各 XML 的 `OnLoad`）→ `ClientMgr:gotoGame("MainMenuStage")`。
* 登录界面渲染：JPEG 背景、图集与 PNG 图标、GBK/UTF-8 中文文本（“版本号”、“点击进入游戏”、“公告”…）、平台/语言版本过滤、PC 与手机两种布局（`ClientMgr:isPC()`）。
* 宿主投递 `GE_LOAD_PROGRESS(-1)`（原版由原生加载阶段投递）后，登录脚本的热更新检查协程在 Lua 线程池里跑完，`isLoadFinish = true`，提示条按原版逻辑隐藏。
* 点击“进入游戏”触发 `LoginFrame_OnClick → EnterGame → AccountManager:requestEnterGame()`；没有账号服务器的传输层，请求被拒绝，脚本弹出它自己的提示框。
* 130 个单元测试通过（`cargo test`）：CSV/定义表、事件队列、世界生成、区块解码、物理、UI 布局/事件、脚本 VM、文件系统、渲染、字体、xxtea/md5 等。

## 已实现 / 未实现（如实说明）

**已实现**：`Ogre` 核心层的全部基础服务；游戏层的数据表（`csvdef`，含 GBK 表）、事件队列（`GE_*` 全部事件 id 与 body 结构）、世界/区块（生成、序列化格式、地形/矿物/生物群系）、体素物理、玩家与背包、录像/快照、账号/权限/伙伴管理器、完整的 UI 框架（Frame/Button/EditBox/Slider/ScrollFrame/FontString/Texture，锚点布局、事件、`$parent` 命名、模板、OnLoad/OnShow/OnEvent 处理器）、LuaJIT 宿主（包加载器、`.toc`、UI 处理器、线程池钩子、指令预算看门狗、`io`/`os` 经引擎文件系统）以及绑定目录里 **311 个模块 + 2 个根**（约 2,900 个方法、1,500 个变量、820 个常量）的全部名字解析。

**未实现或替代实现**（调用时按成员记入 `stubs:`，返回 nil，不中断脚本）：

* **网络传输**：RakNet / protobuf / HTTP 均未移植，所有 `request*`/登录/热更新/房间请求或被拒绝或只更新本地状态。因此没有账号服务器时流程止于登录（单人大厅/存档世界未打通）。
* **原生加载阶段**：由宿主投递 `GE_LOAD_PROGRESS(-1)` 代替；实际的资源后台加载没有重建。
* **视觉效果**：粒子/背景特效（`addBackgroundEffect`、`playEffect`）、UV 动画（`SetUVAnimation`）、3D 模型/动画（`Ogre::ModelView`、`attachUIModelView`）、着色器（`shadercache_ogl.dat` 的密钥未知）。
* **音频解码**：仅 PCM WAV；游戏的 `.ogg` 需要 Vorbis 解码器，可通过 `SoundDecoder` / `AudioBackend` trait 插入，无后端时静音但状态一致。
* **贴图格式**：PNG、JPEG 原生解码；WEBP、KTX/PVR/DDS（Android 版的 GPU 压缩纹理）显示为品红占位图。自带资源里已经没有这类文件（KTX 已全部解码为同名 PNG，见下面的“资源清理”）。
* **目录的完整性**：目录由原二进制 `tolua_*_open` 注册函数的符号化跟踪重建，少数成员跟踪不到（已手工补上脚本会调用的 `LayoutFrame.GetScale/SetScale`、`ClientGame.setOperateUI`、`ClientAccountMgr.requestEnterGame(ByOpenstring)` 等）；若脚本调用仍缺的成员，会得到 `attempt to call method 'X' (a nil value)` 并记入 `recent lua errors`。
* **平台 SDK**：广告、支付、统计、分享、语音等 SDK 调用均为空操作。

**原版脚本自带的问题**（不是移植缺陷）：`login.xml` 的 `OnLoad` 调用了资源里任何地方都没有定义的 `ImageCarouselFrame_OnLoad`，原版同样会报这个错。

## 资源清理

`assets/` 是从安卓 APK 里解出来的，夹带了一些运行时用不到的文件。清理的标准是：Lua / XML / CSV（含 GBK 编码的引用）和引擎代码都不引用它，
并且它不是游戏内容。共删除 193 个文件（约 32.6 MB）：

| 删除 | 数量 | 原因 |
|---|---|---|
| `ui/mobile/改ui前texture/` | 182 | 改版前的旧 UI 贴图目录，没有任何脚本或 XML 引用；现用的是 `ui/mobile/texture/`，旧目录里 `ar/`、`crBG02~04`、`LV` 等贴图在那里都有同名 PNG |
| `ui/mobile/texture/tp*.bat` | 3 | TexturePacker 打包用的 Windows 批处理 |
| `luascript/{genlist,transtable,ziplist}.sh`、`luascript/makefile` | 4 | 开发机上的构建 / 部署脚本 |
| `luascript/world/voxel_loader/loadVmo.lua.bak` | 1 | 旧备份 |
| `overseas_res/english/texture/login_bg.ktx` | 1 | 安卓版 ETC1 贴图；`login.xml` 引用的是同目录的 `login_bg.png`（同一张图，PNG 无损） |
| `ui/mobile/texture/bigtex_comm/theme.webp` | 1 | `theme.png` 的有损 webp 副本；`gFunc_openWebp` 是空实现，引擎不会去加载它 |
| `GCloudVoice/config.json` | 1 | 腾讯语音 SDK 按安卓机型调音量的配置 |

**GPU 压缩纹理**：APK 里共有 75 个 KTX（全部是 KTX1 容器里的 ETC1，带 mipmap），`tools/ktx_to_png.py` 全部解码成功，
转换规则是同名替换：`x.ktx → x.png`，`x_alpha.ktx → x_alpha.png`（ETC1 没有透明通道，安卓版把 alpha 单独存成一张灰度图，
和 PC 版 `foo.png` + `foo_alpha.png` 的约定一致）。其中 74 个在旧目录 `改ui前texture/` 里，已随目录删除；
剩下 1 个 `login_bg.ktx` 已有同名 `login_bg.png`，保留无损的 PNG。现在 `assets/` 里不再有 KTX / WEBP / PVR / DDS。
以后（例如热更新资源里）再遇到 KTX，用 `python3 -I tools/ktx_to_png.py --replace <目录>` 转换。

以下文件看起来可疑，但无法确认无用，所以**没有动**：

* `entity/110010/body.omod.r119085`、`body.omod.r119179`：像是热更新留下的旧版本，引擎里没有处理 `.rNNNNN` 后缀的逻辑；
* `overseas_res/english/fonts/heiti.ttf_1` ~ `_3`：没有被任何文件引用（其中 `heiti.ttf_3` 有 17 MB），但后缀可能是引擎的备用字体约定；
* `shadercache_ogl.dat`、`shadercache.key`、`video/login.mp4`：属于尚未移植的功能（着色器、视频），是游戏内容。

另外两类名字特殊的文件是正式资源，**没有改名**：`*.png_`（如 `productions/1000_10/10.png_`，模型里按 `10.png` 引用、文件按引擎约定带下划线）
和 `entity/100015/100015 (1).png`（`body.omod` 的材质就引用了这个名字）。

## tools/

只读地分析原二进制 / 资源的 Python 脚本（把 `.so` 当作数据，从不执行）；只有 `ktx_to_png.py` 会写文件（输出 PNG，`--replace` 时删除源 KTX）：

| 脚本 | 作用 |
|---|---|
| `elf_tools.py` | ELF32 读取、字符串导出、`luaL_Reg` 表恢复 |
| `tolua_trace.py` | 符号化跟踪 `tolua_XXX_open`，重建注册序列（需 capstone）|
| `gen_catalog.py` | 由跟踪结果生成 `src/lua_bindings/catalog.rs` 与 `docs/lua_api_catalog.txt` |
| `symbol_map.py` | 导出并反修饰 `libAppPlayJNI.so` 的符号，建立类 → 方法映射 |
| `lua_api_survey.py` | 静态统计脚本调用的原生 API 面 |
| `gen_gbk_table.py` | 生成 `src/util/gbk_table.rs`（GBK → Unicode）|
| `ktx_to_png.py` | 把安卓版的 KTX（ETC1）贴图转成同名 PNG（需 Pillow、numpy、texture2ddecoder）|

用 `python3 -I tools/xxx.py …` 运行；`gen_catalog.py` 的输出已提交在工程中，正常构建不需要这些脚本，
它们运行时只读取作为数据的 `.so` / 资源文件，不执行其中任何代码。
