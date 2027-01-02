# miniworld-engine — 迷你世界 (MiniWorld) 游戏引擎的 Rust 重写（资源 0.53.15，兼容 0.30.0）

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
    │                       xml / csv / sound / thread / math / script_vm
    │                       render/  world(体素 / 光照 / 天空) actor(角色) model(.omod / .oanim) light(光照传播) particles texture；mod.rs 为 Canvas 光栅器
    │                       net/  (HTTP/1.1、RFC 6455 WebSocket、UDP、protobuf 线格式的传输层)
    ├── game/               游戏层  def / world / actor / player / item / event / game / manager
    │                       camera / ui / net / account / permits / record / snapshot
    ├── lua_bindings/       tolua++ 绑定  catalog / mod / values / game_impls / system_impls / ui_impls / more_impls
    ├── platform/           宿主    headless / desktop
    └── util/               text(GBK) / md5 / base64 / xxtea / rng
```

## 原版模块 → Rust 模块对照

| 原版（C++ / 第三方）                          | 本工程                                             |
|----------------------------------------------|-----------------------------------------------------|
| `Ogre::Root`、`Ogre::Timer`、`Ogre::Log`      | `ogre::root`、`ogre::timer`、`ogre::log`            |
| `Ogre::FileSystem`（APK 资源 + 存档目录）     | `ogre::filesystem`（含 zip 读取）                   |
| `Ogre::ResourceManager`、lodepng、TiXml       | `ogre::resource`（png / jpeg 解码）、`ogre::xml`    |
| Ogre 渲染（GLES2）、`Ogre::FontManager`        | `ogre::render`（wgpu GPU 渲染：`render::display` 显示列表 + `render::gpu` 回放；无 GPU 时回退 tiny-skia 软件光栅）、ab_glyph |
| FMOD Designer（`Ogre::SoundSystem`）           | `ogre::sound`（软件混音器，可插拔后端/解码器）      |
| PhysX 3.4（`Ogre::PhysXManager`）             | 体素碰撞 `game::world::physics`（`MoveCollide` 语义）|
| RakNet / protobuf（`GameNetManager` …）            | `game::net`（会话状态机）+ `ogre::net`（HTTP / WebSocket / UDP 传输、protobuf 线格式；**RakNet 帧格式未移植**） |
| tolua++ `ClientToLuaM` / `UITolua`            | `lua_bindings::catalog` + `*_impls`                 |
| Lua 5.1 + rvm（LuaJIT）                       | mlua 0.10 + 内置编译的 LuaJIT（`ogre::script_vm`）  |
| `Java_*` JNI 宿主（AppPlayBaseActivity）      | `platform` + `ogre::app`                             |
| xxtea、MD5、Base64、GBK 文本                    | `util::xxtea`、`util::md5`、`util::base64`、`util::text` |
| 地形生成（`TerrainIDGenerator`/`TGenUnit*`、`NoiseGeneratorOctaves`、`ChunkGenNormal`、`ChunkRandGen`） | `game::world::terrgen`、`noise`、`chunkgen`、`util::drand48`（逐位一致，见"地形生成按原版重写"） |

## 构建与运行

需要较新的稳定版 Rust（本包在 rustc 1.101 上构建并测试）和 C 编译器（用于内置编译 LuaJIT）。

* **Windows**：使用 MSVC 工具链（`stable-x86_64-pc-windows-msvc`），并安装 Visual Studio Build Tools 的
  “使用 C++ 的桌面开发”工作负载（提供 `cl.exe` 和 MSVC 链接器）。桌面窗口直接使用 winit 的 Win32 后端，
  不依赖 X11、Wayland、Xvfb 或 `libxkbcommon`。
* **Linux**：桌面窗口在运行时需要 X11 或 Wayland 的客户端库与 `libxkbcommon`（X11 下还要 `libxkbcommon-x11`：
  Debian/Ubuntu 的 `libxkbcommon-x11-0`）；没有显示服务器时自动退化为 headless。

### Windows（PowerShell）

在已安装 Rust MSVC 工具链和 Visual Studio Build Tools 的 PowerShell 中运行：

```powershell
cargo build --release --locked

# 桌面窗口（Win32，原生窗口）
.\target\release\miniworld.exe

# 无窗口自动验证：启动、点击“进入游戏”进大厅，保存最后一帧
.\target\release\miniworld.exe --headless --frames 120 --click 50:667,540 --screenshot .\out\lobby.png

# 有窗口自动验证：跑 180 帧后退出并保存截图（脚本点击同样走窗口事件路径）
.\target\release\miniworld.exe --frames 180 --click 50:667,540 --screenshot .\out\lobby.png
```

第一次构建会编译内置 LuaJIT，可执行文件生成在 `target\release\miniworld.exe`。默认资源目录按
“当前目录 → 可执行文件所在目录及其上层目录”查找 `assets`，因此既可以在工程根目录用 `cargo run`，
也可以直接双击或在资源管理器中启动 exe；对应的可写目录是工程根的 `data`（日志在 `log`）。
也可用 `--assets` / `--data` 或 `MINIWORLD_ASSETS` / `MINIWORLD_DATA` 覆盖。

Windows 默认把混音结果写入 `data\miniworld-audio.wav`，`MINIWORLD_AUDIO=null` 可静音；ALSA 与 PulseAudio
后端只在 Linux 上编译，在 Windows 上若指定 `MINIWORLD_AUDIO=alsa` / `pulse`，程序会提示原因并回退到 WAV。

### Linux（X11 / Wayland）

```sh
cd miniworld-engine
cargo build --release --locked

# 无窗口启动：执行完整脚本栈、跑 200 帧、点击“进入游戏”进大厅，截图
./target/release/miniworld --headless --frames 200 --click 50:667,540 --screenshot /tmp/lobby.png

# 桌面窗口（需要 X11 或 Wayland 的显示服务器）
./target/release/miniworld

# 在虚拟显示上做同样的自动化测试（Xvfb），跑 200 帧后自行退出
Xvfb :99 -screen 0 1280x720x24 & DISPLAY=:99 ./target/release/miniworld --frames 200 --screenshot /tmp/login.png
```

选项：

| 选项 | 说明 |
|---|---|
| `--headless` | 无窗口运行：脚本启动、tick、渲染 |
| `--frames N` | 跑 N 帧（窗口模式按模拟步计，渲染帧数会更多）后退出（headless 默认 30；窗口模式不给则一直运行） |
| `--screenshot FILE` | 把最后一帧写成 PNG（两种模式都可以） |
| `--shot-every N` | 每 N 帧存一张到 `<data>/frames/` |
| `--click X,Y` | （可重复）在第 20 帧点击窗口像素坐标（两种模式都可以） |
| `--click F:X,Y` | （可重复）在第 F 帧点击（多步流程用） |
| `--keys KEY:FROM-TO` | （可重复）在帧区间内按住某键（`w` `space` `up`…，移动测试用） |
| 鼠标 / `~` | 进入世界后鼠标被锁定（隐藏、离不开窗口），视角跟随鼠标；按 `~` 切换锁定与视角跟随（不锁定时可用鼠标点界面）；窗口失去焦点时暂时释放 |
| `--lua CODE` | （可重复）启动后执行一段 Lua，返回值打印为 `lua> …`，用于调试 |
| `--lua-after CODE` | （可重复）帧循环结束后执行一段 Lua（检查运行后的状态） |
| `--lua-at F:CODE` | （可重复）第 F 帧开始时执行一段 Lua（结果打印为 `lua[F]> …`，测试联网回调等异步流程用） |
| `--assets DIR` / `--data DIR` | 资源根目录 / 可写数据目录（默认 `./assets` / `./data`，或环境变量 `MINIWORLD_ASSETS` / `MINIWORLD_DATA`）|
| `--size WxH` / `--max-fps N` | 渲染尺寸（默认 1280x720，即 `iworld.cfg` 的窗口）/ 窗口帧率上限，`0` = 不限帧（窗口默认 0；`--headless` 默认按 30 帧/秒模拟）。模拟始终每秒步进 30 次，与帧率无关 |
| `--render auto\|gpu\|cpu` | 渲染方式（窗口模式，默认 `auto`）：有可用的 GPU（Vulkan / DX12 / Metal / OpenGL）就用 wgpu 在 GPU 上光栅化；`gpu` 强制 GPU（找不到适配器时回退软件渲染并打印原因）；`cpu` 用软件光栅。无头模式始终软件渲染 |
| `--vsync` / `--no-vsync` | GPU 渲染时是否与显示器垂直同步（默认关：`--max-fps 0` 不限帧时帧率不受显示器刷新率约束） |
| `--quiet` / `--quit-on-esc` | 只输出警告 / Esc 关闭窗口 |

运行时环境变量：

| 变量 | 作用 |
|---|---|
| `MW_TRACE` | 启动进度（toc、`__init__`、绑定安装…）|
| `MW_PROFILE` | 每帧各阶段耗时（tick / `__tick__` / drain / ui_update / render，以及 UI 布局 `ui-layout` / `draw:layout`、世界 pass 的 `w-*`）|
| `MW_DUMP_UI` | 结束时打印可见 UI 树（frame / region 的矩形、文本、字体）|
| `MW_PCALL_DEBUG` | 打印每一次失败的 `pcall` 及出错位置的调用栈 |
| `MW_RECENT=N` | 结束时列出的"最近 Lua 错误"条数（默认 25；排查长尾错误时调大） |
| `MW_ERRTRACE=1` | 打印 `__index` / 原生调用出错时 Rust 一侧的原因 |
| `MW_GPU_NO_MIPS=1` | GPU 渲染不为贴图生成 mipmap（远处贴图取原图，与软件渲染一致；默认生成，远处不再闪烁） |
| `MW_GPU_DEBUG=1` | GPU 渲染每帧打印纹理 / 地形段的上传与释放计数 |
| `MINIWORLD_CLIENT_MODE=api` | 以“api 模式”（`ClientMgr:mode()` 为 0，脚本服务走嵌入式路径）启动；默认是普通客户端模式（1） |
| `MINIWORLD_LUA_JIT=1` | 打开 LuaJIT 编译器（默认关闭：计数钩子不会在 JIT 轨迹里触发，关闭后指令预算看门狗才生效）|
| `MINIWORLD_NETWORK=1` | 向脚本报告"网络可用"（`ClientMgr:getNetworkState()` 返回 1）。默认不设置：没有服务器应答时，脚本的请求会等待永不到来的回调，而不是走离线分支 |

headless 与带 `--frames` 的窗口运行结束时输出：统计行（帧数、阶段、Lua 调用/错误数、已加载包、内存、UI 帧数、存根调用）、
`boot:`、最近的 Lua 错误、启动错误，以及 **`stubs:`** ——被调用但没有实现的目录成员及次数。

LuaJIT 按原版带有 FFI 库（自带脚本的 `debugger.lua` 启动时 `require("ffi")`，没有它普通模式起不来）；
`package.loadlib` 与 C 模块搜索路径保持禁用。

### 启动画面（桌面窗口）

桌面窗口一打开就显示启动画面：黑底、居中的标题，加载条在屏幕下方（白色描边、内部白色填充的细长条，贴近底部）。
标题做简单的循环动画：居中的 “Mini World for Rust” 淡出后换成 “Mini World”，再换回来，不断重复、平滑连贯；
加载条上方有一行小字显示百分比和当前阶段（如 “72%  Loading lobby interface”）。
引擎在另一个线程里创建、执行 `App::boot`（脚本 → `__init__` → 界面 → 大厅界面 → 布局），每处理一个 toc 条目就通过
`ogre::app::BootProgress` 汇报进度；窗口线程在此期间照常绘制、响应缩放和关闭，加载完成后切到游戏画面
（`--frames`、`--screenshot` 等自动化选项和 headless 一样在引擎线程上执行，截图内容仍是游戏画面）。
启动失败时错误显示在启动画面上，关窗退出（退出码 1）；带 `--frames` 的脚本化运行则立即退出。
字体是嵌入可执行文件的 DejaVu Sans Bold 子集（`src/platform/splash_font.ttf`，Bitstream Vera 许可），不依赖游戏资源。

![启动画面](docs/screenshot_startup.png)

## 当前验证结果（自带资源）

![登录界面](docs/screenshot_login.png)

桌面窗口在 Xvfb 虚拟显示上的截图（PC 布局，热更新检查完成后、未点击）。

### 可以完整跑通的用户流程（0.53.15 资源）

启动 → 登录 → 大厅 → 存档页 → 创建世界 → 进入世界 → 背包 / 创造物品列表 → 自动存档，
全程 **0 个启动错误、0 个 Lua 错误、0 个未实现的原生调用**（1280x720；2026-12-30 起，见"Lua API 补全"）：

```
miniworld --frames 420 \
  --click 50:667,540     # 登录页“进入游戏”（离线登录，直接进大厅）
  --click 90:258,400     # 大厅“开始游戏”面板 → 存档页（ListViewFrame 列表）
  --click 130:811,657    # “创建新地图” → “选择游戏模式”
  --click 170:910,330    # 选择“创造模式”
  --click 210:700,622    # “开始游戏” → 生成世界、进入 SurviveGame（快捷栏、指南针、功能按钮）
  --lua-at 300:'PlayMainFrameBackpackBtn_OnClick()'   # 打开角色/背包窗口（页签、装备槽、背包格子）
  --keys  w:320-350      # WASD 移动
  --screenshot out.png
```

![大厅](docs/screenshot_lobby.png)

0.53.15 的大厅：开始游戏 / 联机大厅 / 迷你工坊 / 我的家园 四个面板、顶部信息栏、底部商店/好友栏。
ETC1 图集按原样解码渲染；“无法连接网络。”是脚本在没有服务器时的正常提示。

![游戏内](docs/screenshot_game.png)

夜晚（世界时间 0 点）：星空、火把与岩浆的暖光、火方块的火苗（创造模式挖方块时还会飞出贴图碎屑）：

![夜晚](docs/screenshot_night.png)

个人中心的 3D 角色预览（`<ModelView>`，同一套骨骼模型，`playActorAnim(100100)` 待机动作）与
Xvfb 真窗口模式（`docs/screenshot_window.png`）使用同一个渲染器：

![角色预览](docs/screenshot_modelview.png)

进入世界后的布局：快捷栏、指南针、设置/截图/录像/聊天/飞行按钮，以及出生点前方作为可交互物的合成台和箱子。
角色/背包窗口（“角色 / 合成 / 附魔”页签、装备槽、背包格子）和创造模式的物品列表
（`ListViewFrame` 网格，按作物/工具/杂物/方块与子类筛选）均可打开；物品图标来自 `blocks/`、`items/`
和 `ui/itemexticons/` 的原版贴图，`iconNNNN` 一类的图标属于热更新图集，基础包里没有，显示为空格子。
UI 图集精灵按"主题目录 → 公共皮肤 `texture0`"回退解析（见下文"UI 图标与动态贴图修复"），存档页按钮、
顶栏货币图标、装备槽图标、公告按钮、模式选择页的选中框与文字颜色均已正常。
方块使用原版贴图，有平滑的方块光照、环境光遮蔽、昼夜与雾，水是半透明的水纹动画，天空有渐变、云层、太阳、
月亮与星空；玩家与怪物是原版 `.omod` 骨骼模型（带骨骼动画），挖方块有碎屑，火把有火苗，可下雨 / 下雪
（见"渲染补全"）。

在 Xvfb 虚拟显示上的真窗口模式（winit + wgpu，无 GPU 时回退 softbuffer；脚本点击与按键与真实输入走同一条
`InputManager` 路径）实测通过；Windows 上由 winit 的 Win32 后端起真实窗口。X11 下需要
`libxkbcommon-x11` 与 `libxcb-xkb`（Debian 的 `libxkbcommon-x11-0`、`libxcb-xkb1` 两个包）。

### 网络传输层（`ogre::net`）

* **模型**：套接字都是阻塞的，所以没有一只套接字活在帧线程上——每个 HTTP 请求 / WebSocket / UDP 链路各占一个工作线程，
  引擎只和它们交换消息（`NetCommand` 进、`NetEvent` 出），`Engine::poll_network` 每帧排空一次事件。连不上的主机只会让一个
  工作线程等满它的连接超时（5 s），不会卡住一帧。
* **HTTP/1.1**（`net::http`）：`http://` 的 GET / POST，正文按 `Content-Length`、`Transfer-Encoding: chunked` 或读到连接关闭；
  每 32 KB 或 120 ms 报一次进度。`https://` 明确报错（本构建没有 TLS）。
* **WebSocket**（`net::websocket`）：RFC 6455 客户端——握手（含 `Sec-WebSocket-Accept` 校验，内置 SHA-1）、客户端帧掩码、
  ping/pong、close 帧；`wss://` 同样报错。
* **UDP**（`net::udp`）：绑定 / 收发的数据报链路，是 RakNet 之下的传输原语；**RakNet 的帧格式（离线握手、确认、可靠层、加密）未实现**，
  所以游戏的控制服会话（`onLogin`、房间、`requestEnterGame`）仍然没有可对话的服务器。
* **protobuf**（`net::protobuf`）：线格式编解码（varint / zigzag / fixed / 嵌套 / packed / 未知字段保留）和手工声明的消息结构
  （`MessageDesc` / `FieldDesc`，含文本格式）。资源里的 `proto_*.meta` 是加密的（密钥在原版二进制里），无法从中恢复描述符。
* **接到脚本层**：
  * `HttpDownloader:downloadHttpFile / downloadHttpFileHttps / httpPost` 真的发请求；进度以 `GE_HTTP_DOWNLOAD_PROGRESS`
    （`httpprogress.progress / task_id`）投递，完成后 `getHttpContentSize / getHttpContentStr` 能取到正文，带文件名的下载写进数据目录。
    失败的任务进度为 -1，**不会**投递 100（脚本只把 100 当完成）。
  * `CSMgr:openLuaWebSocket(url)` 返回 `LuaWebSocket` 对象，`open / send / close / getState` 走真实连接；
    `setLuaCallback(name)` / `setLuaStateCallback(name)` 登记的全局函数在数据到达（`name(socket, data, isbin)`）和状态变化
    （`name(socket, state)`）时被调用。
  * 网络状态默认"无网络"，脚本据此走离线分支；`MINIWORLD_NETWORK=1` 打开（见上表）。
* **验证**：单元测试用回环服务器跑 HTTP 三种正文、POST、进度、连接失败、WebSocket 握手 / 回显 / 关闭 / 拒绝、UDP 回显、
  protobuf 往返（`cargo test --lib net`）；引擎级测试 `http_download_through_the_transport` 验证事件与失败路径。
  真机流程：先起本地 HTTP + WebSocket mock 服务（`python3 -I scripts/mock_servers.py`，在 z.ai 项目工作区），再运行

  ```
  MINIWORLD_NETWORK=1 miniworld --frames 150 --click 20:640,485 \
    --lua-at "60:DL_ID = HttpDownloader:downloadHttpFile('http://127.0.0.1:8765/raw', nil, nil, nil, 0)" \
    --lua-at "80:return HttpDownloader:getHttpContentStr(DL_ID)"            -- lua[80]> hello \
    --lua-at "60:ns_http.func.rpc('http://127.0.0.1:8765/table', function(ret) Log('rpc ok='..ret.ok) end, 0, 0)" \
    --lua-at "60:S = CSMgr:openLuaWebSocket('ws://127.0.0.1:8766/echo'); S:setLuaCallback('MY_CB'); S:open()" \
    --lua-at "80:S:send('hello game')"                                     -- 回调收到 HELLO GAME
  ```

### 地形加载

* **进世界的加载阶段**：`Engine::enter_world` 先读出生点周围的存档区域，然后把出生点所在区块周围 `TERRAIN_LOAD_RADIUS`（3）圈
  的区块排进 `TerrainLoader` 的队列（由近到远），每帧最多准备 `TERRAIN_CHUNKS_PER_TICK`（6）个；期间向脚本投递
  `GE_LOAD_PROGRESS`（0..100 的真实进度），队列清空时投递 -2 隐藏加载界面（原来是一进世界就直接投 -2）。
* **随玩家流动**：游戏中每 10 tick 以玩家所在区块为中心补齐缺失的区块；离玩家超过 `radius + 3` 个区块且没有未保存修改的区块会从
  内存中卸载（需要时重新生成或从存档读回），所以探索不会让内存无限增长。
* **渲染器不再按需生成区块**：`render::world::draw` 只画已经准备好的区块，生成永远发生在加载器的帧预算内。
* 测试：`terrain_loader_reports_progress_then_hides`（进度单调、-2 收尾、整圈就位）、
  `terrain_streaming_follows_the_player_and_frees_far_chunks`（跟随、卸载、脏区块保留）。

### 渲染（方块贴图 / 光照 / 天空 / 角色 / 粒子）

* **方块贴图**：按 `blockdef.csv` 的 `Texture1`/`Texture2` 加载 `assets/blocks/<名>.png`；存在 `<名>_top.png` /
  `<名>_side.png` 时分别用于顶面和侧面（草块、果木），`Texture2` 是侧面与底面（耕地的侧面是泥土），草块底面用泥土。
  贴图组 `2` 为镂空（树叶，alpha < 128 的像素不写深度）；贴图组 `2` 且不可碰撞的方块（草丛、花、作物）画成两个对角面片而不是立方体。
  UV 顺序照 `blockgeom.xml` 的 `cube` 模型，贴图不会镜像。
* **面剔除**：相邻方块只在它"遮挡旁边块"时才隐藏被贴住的面——按 `blockdef.csv` 的 `CoverNeighbor` 列
  （1 遮挡、2 按厚度：整块实体才遮挡、3 / 4 只遮挡同种方块）。草丛、火把、树叶、玻璃、半砖都不遮挡，
  所以植物脚下的地面仍然画出来（此前植物和火把会把脚下的地面整块吃掉，透出天空色）。
* **动画贴图条**：宽高成整数比的竖条贴图按帧采样（`water_still.png` 是 64×2560 = 40 帧，`water_flow.png` 16 帧），
  以 7 帧/秒随游戏时钟推进。
* **水**：半透明（不透明度 0.72），水面在方块的 14/16 高度，由远到近绘制在所有实体面之后混合。
* **方块光照**（`render::light`）：每个区块一张 18×18×256 的光照图，天空光从上向下、火把光从光源做 BFS 传播，
  衰减取 `blockdef.csv` 的 `LightAtten`（≥ 15 不透光），光源取 `LightSrc`（火把 14、岩浆 15、火 15）。
  每个面的四个角各取相交的 4 个格子平均（实体格算遮挡，最多压暗 16%），所以墙角、树下、洞口都有柔和的明暗，
  火把周围是暖色光。脚本 API `getBlockLightValue` / `getFullBlockLightValue` / `getBlockSunIllum` /
  `getBlockTorchIllum` 直接读同一张图。
* **昼夜**：世界时间 0..24000 tick 对应 0..24 小时；7..18 时是白天，20..5 时是黑夜，黎明 / 黄昏各 2 小时过渡。
  方块光随白昼系数变化（夜晚只剩 22% 的环境光加火把光），天空、雾、云、星、月都随同一系数过渡；
  黄昏 / 黎明地平线带暖色。雾朝地平线颜色渐隐，远处面片最终融入天空。
* **天空**：渐变 + 方块状云层（确定性值噪声，64×64 单元瓦片、每单元 8 格、随时间漂移、地平线附近淡出）+ 太阳
  （`sky/sun.png`，6 时东升、18 时西落，带光晕）+ 月亮（`sky/moon_phases0.png`）+ 星空（`sky/starfield.png`，
  只在夜里淡入），先于地形绘制。
* **角色模型**（`render::model`、`render::actor`）：解析原版 `.omod` / `.oanim`（Ogre 反射序列化：网格、材质、
  顶点格式、骨骼、蒙皮补丁、动画轨道），CPU 蒙皮后按三角形绘制，带背面剔除、朝向光漫反射和雾。
  玩家 = `entity/player/player12/body.omod` + `2/3/4.omod`（头发、上衣、面部贴图 `N.png_`），
  动画取 `entity/player/body*.oanim` 里与骨架比例最合的一套；怪物 / 动物 = `entity/<def_id>/body.omod`。
  覆盖模型各自带一份同名的骨架副本，按骨骼名跟随身体的姿态（头发、上衣不会在身体动起来时留在原地）；
  蒙皮矩阵按行向量语义先乘逆绑定矩阵再乘当前骨骼矩阵（见下文"角色模型修复"）。
  待机 / 行走 / 奔跑 / 跳跃四个动作（`100100..100103`）按角色状态切换（其它 `SEQ_*` 暂时归到这四种）；
  没有模型的实体画带明暗的方框。界面里的 `<ModelView>`（角色预览）用同一套模型按脚本设的相机画进控件矩形。
* **粒子**（`render::particles`）：挖方块 / 敲方块时按方块贴图飞出的碎屑与尘土、火把的火苗与烟、岩浆的气泡、
  火方块的火焰、雨 / 雪（游戏规则 `GMRULE_WEATHER` = 2 时下雨，寒冷群系下雪；粒子在镜头周围生成，带深度测试）、
  脚本特效 `playEffect` / `addBackgroundEffect` / `playBlockBreakParticles` / `playBlockHitParticles`
  （按名字选颜色和运动：火、烟、爆炸、雪、水花、心、毒、彩带…；原版的 `.ent` 粒子定义尚未解码，这里是用代码生成的替身）
  以及屏幕空间的 `ScreenFx`（彩带、礼花）。上限 4000 个粒子，按由远到近绘制。
* **光栅器**：`Canvas::textured_poly_g` / `textured_tri_g` 做逐顶点着色（四角不同的明暗、加色雾）的透视校正贴图四边形
  （`1/z`、`u/z`、`v/z` 随屏幕坐标线性插值），每个三角形按自身的屏幕/贴图尺寸比选择 mip 级
  （`render::texture::Tex` 的 mip 链，最近邻采样）；面片由远到近绘制，被遮挡的像素在深度测试时即被剔除、不采样贴图。
* 离屏自检：`cargo test --release --lib offscreen_scene -- --ignored` 在沙地水塘边渲染角色的背面（行走）与正面（待机）
  和一组行走分解动作，输出到系统临时目录下的 `render/world_scene_{back,front,walk_strip}.png`（Linux 通常是
  `/tmp/render/`，Windows 在 `%TEMP%\render\`）。

### 音频系统

* **解码**：`OggVorbisDecoder`（lewton，纯 Rust）——资源里 1159 个音效/音乐全部是 `.ogg`，没有它整个游戏无声。
* **挂接**：登录/大厅/世界 BGM（`ClientMgr:playMusic`）、UI 按钮点击音（原版由原生 UI 框架触发，这里在按钮命中时播放
  `sounds/ui/button/button_click.ogg`）、创造模式挖掘音（按方块材质族 `sounds/blocks/<grass|stone|wood|sand|snow|gravel|cloth>N.ogg`）。
* **输出**：`AudioBackend` trait 可插拔。Linux 上的真实设备后端已接入：`MINIWORLD_AUDIO=alsa[:设备]` 走
  `libasound.so.2`（运行时 dlopen，不链接），`MINIWORLD_AUDIO=pulse[:sink]` 走 `libpulse-simple.so.0`；两者都由独立写线程
  持有设备，混音线程只往环形缓冲投递，声卡卡住不会拖慢游戏。设备打不开时回退到把混音结果写入
  `data/miniworld-audio.wav`（无 `MINIWORLD_AUDIO` 时的默认行为，便于无音频设备的环境验证），`MINIWORLD_AUDIO=null`
  静音。ALSA 后端对 `type null` 设备实测可播放（见 `sound::alsa::device_tests`）。
  ALSA/PulseAudio 模块仅在 Linux 上编译；Windows 默认输出到 `data\miniworld-audio.wav`，尚未接入 WASAPI 等系统音频设备。
* 混音器按帧泵送（`SoundSystem::pump`），音乐/SFX 双总线、3D 距离衰减、声道重采样齐备。

### 性能（相对上一提交的基准）

| 阶段 | 之前 | 现在 | 提升 |
|---|---|---|---|
| 启动加载（Engine+Lua+全部 UI） | 3840 ms | **~1230 ms** | **3.1×** |
| 大厅帧时间 | ~65 ms | **~21 ms** | **3.0×** |
| 游戏内帧时间 | ~97 ms | **~30 ms** | **3.2×** |
| 脚本访问原生成员（`obj:method()`） | 3.1 µs | **0.38 µs** | **8×** |

上表是纯色渲染时的数字。改为贴图渲染后，游戏内 `render` 阶段在 Xvfb 沙箱里约 **68 ms/帧**（中位数，纯色时约 20 ms）：
主要开销是每像素一次贴图采样与透视校正插值；大厅不受影响（约 19 ms）。

优化点：布局两轮收敛 + 借出表免克隆（启动 93% 的时间在布局的全表克隆上）、`create_region` 不再扫全表
（每个 RichText O(全部 region)）、增量布局（大厅每帧只重算脏帧子树，原来每帧全量 2 遍 34751 帧）、
`draw_image_tinted` 逐像素着色（去掉每次调用整图 clone）、三角形光栅化行内增量（去掉逐像素边函数重算）、
世界采集按整行跳过空气。

### 存档（与原版字节级互通）

区域文件、记录、FlatBuffers 表与 LZMA 流都按原版二进制（`ChunkRegionFile` / `Chunk::saveDBBuffer` /
`Chunk::loadFromBuffer` / `Ogre::CompressTool`）逆向后重写（`game::world::savefmt`、`fb`、`lzma`）：

* **布局**：`<可写根>/w<owid>/m<map>/x{rx}z{rz}.r`，一张区域文件装 32×32 个区块（`rx = floor(cx / 32)`）。文件头是两张
  4096 字节的表（条目、时间戳，下标 `x + z·32`），条目 = `扇区数<<24 | 0x800000 | (扇区 ^ key[i % 16]) & 0x7FFFFF`，
  `key` 是 `ChunkIOMgr::getEncryptMd5(createtime)`（世界创建时间 → drand48 → MD5）；创建时间为 0/1 的世界不加扰。
* **记录**：`[u32 压缩长度][u32 类型<<28 | 原长][5 字节 LZMA 属性 + 流]`，补齐到 4096 字节扇区；载荷是 FlatBuffers 1.6.0 的
  `FBSave::ChunkSave`（16×16 生物群系、16 个 `SectionSave`：u16 方块 id / u8 数据各 4096）。
* **验证**（仿真环境运行原版 `libAppPlayJNI.so`）：对 4 组区块，原版 `Chunk::saveDBBuffer` 的输出与端口 `build_flatbuffer`
  逐字节相同；`tools/re/verify_record.py` 用原版解压器读端口写出的记录，`tools/re/verify_region.py` 用原版
  `ChunkRegionFile::openFileWithPath` + `loadChunk` 打开端口写出的区域文件、按密钥解出条目、读回记录并解压，结果与端口
  的载荷一致，缺失的区块正确报告为空。
* **创建时间**：区域密钥的种子。原版世界从 `data/w<owid>/wdesc.fb`（`FBSave::WorldDesc` 第 13 个字段）读取；端口自己建的
  世界在首次进入时把当前时间写入 `w<owid>/port.desc`，之后保持不变。
* 进入世界时加载出生点周围已保存的区块（优先原版区域文件，兼容本移植早期的 `worlds/w<owid>/m0/x{cx}z{cz}.r` 单区块
  MWR1 文件），游戏中每 600 tick 与退出时把脏区块写回其区域文件（同文件的其他区块保留）。
* 未做：`wglobal.fb`（背包、时间、规则等世界全局数据）与 `wdesc.fb` 的写入、区块里的容器 / 定时器 / 生物向量
  （`SectionActor`、`ChunkContainer`、`BlockSchedule`）——这些子系统在端口里另有存储，尚未映射到原版表。

### 自检修复（2026-12-28，复查整套流程后）

复查"登录 → 大厅 → 创建世界 → 游戏内 → 点击交互物"的完整流程时发现并修复：

* **游戏内没有 HUD**：原版引擎切换阶段时会从 C++ 调用 Lua 的 `MainMenuStage_Enter()` / `SurviveGame_Enter()` /
  `SurviveGame_Quit()`（`replaytheater.lua` 注释"都是在c++中调用"），移植版从未调用，快捷栏、指南针、功能按钮
  整个 HUD 都不出现。现在 `gotoGame` / 进入世界会按原版顺序排队调用 `<阶段>_Enter` / `<阶段>_Quit`，
  `ClientCurGame` 的类也随阶段切换（`SurviveGame:getNumPlayerBriefInfo` 这类成员才能解析）。
* **`GetClientID()` 没有读 XML 的 `id`**：`GameTipsFrameTips1..3`、`ArchiveBtn1..N` 都靠它区分，返回 0 导致
  提示条每帧报错、永不消失，存档列表里点哪个存档都是 0 号。现在 `id` 属性就是 client id。
* **尺寸属性写在标签上时被忽略**：`<Texture abs_x="560" abs_y="466">` 这种写法原版布局里有 2300 多处
  （创建世界对话框的大图、模式按钮底图……），之前全部是 0×0。
* **没有锚点也没有尺寸的框架**现在填满父框架（`PlayMainFrame` 这类全屏容器依赖这一点，否则整个 HUD
  排到屏幕左上角外面）。
* **九宫格贴图**：`DrawType="ninesquare"`（134 处）和 `DrawType="height"`（18 处）之前被当成整图拉伸，
  对话框圆角变成阶梯；另外切片被解析了两遍。
* **事件分发串台**：一次投递多个事件时 `GameEventQue:getCurEvent()` 返回的是最后一个，`GIE_ENTER_WORLD` 的
  处理函数读到的是别的事件体。现在逐个事件分发，并按事件 id 切换"当前事件"。
* **`MainPlayerAttrib`、`getGridItem`、`getRidingHorse`、`getLineWidth`、`Setfilterstring`、`SetValueStep`、
  `setSlidingX`、`getCurOffsetX`、`HomeChestMgr:getChestInfosNum`、`WorldDesc` 的所有者字段、`os.execute`
  与 `io` 文件的 `close`（之前写文件从不落盘）、PC/Android 存储路径映射到数据目录、`gFunc_readTxtFile`
  缺失文件返回 `""`、CSV 空数值列读作 0** 等绑定补齐或改正（详见提交记录）。
* **每次 `obj:method()` 都重新解析成员并新建闭包**：`FindEnderBoxNearby` 每帧要调 8000 多次 `getBlockID`，
  光成员访问就吃掉 30 ms/帧。现在方法闭包按（类, 成员）缓存，Rust 侧先判断有没有脚本覆盖，成员访问快 8 倍。
* 进入世界时投递 `GE_BACKPACK_CHANGE`（快捷栏随之刷新）、打开容器时发布 `OpenContainer` 全局；
  渲染器预先算好相机基向量和"是否液体"表（世界渲染 30 ms → 20 ms）。
* Lua 离线补丁：`checkS2tAuth` 不再弹"登录未成功"、补上热更新脚本里的 `SetRoomTag` / `RefreshAchievements`。
* 启动加载：`game_main.toc` 里原版自带的 `furnaceOxy.xm`（截断的 `.xml`）不再算启动错误。
* 报告工具：`MW_PROFILE` 现在还输出"按成员统计的原生调用次数"和"按耗时排序的 UI 处理函数"；
  运行结束打印全部不同的 Lua 错误及次数（之前只看得到最后 25 条）。

### UI 图标与动态贴图修复（2026-12-29，复查整套流程的截图后）

复查"登录 → 大厅 → 存档页 → 选择游戏模式 → 游戏内 → 背包"每一屏的截图，对照脚本与资源，修掉下面这些
让图标不显示、动态图标不动的问题（统计口径：`ui/mobile/**/*.xml` + `*.lua` 里全部 4920 处图集精灵引用）：

* **整个 UI 发蓝：ETC1 颜色通道红蓝互换**。解码器是对照 `texture2ddecoder` 的输出反推的，但那个库返回的是 BGR，
  于是写成了 `bytes 0..2 = B, G, R`：所有 KTX 图集里黄变青、红变蓝（"大黄色"确定按钮成了青色、微博图标成了蓝色、
  QQ 图标成了橙色），只剩 PNG 的方块贴图和 JPEG 的登录背景是对的。用 0.30.0 包里仍是 PNG 的同名精灵逐个比对，
  15 张图集全部是 R, G, B 顺序更接近（总色差小 1～2 个数量级）。改正后新增品牌图标颜色测试
  （微博红、QQ 蓝、微信绿、QQ空间橙），并更新三张图集的哈希。

* **主题图集缺少的精灵没有回退到公共皮肤**：`UI皮肤文件夹说明.txt` 写明 `texture2/3/4` 只放当前主题的
  同名覆盖文件，找不到的到公共皮肤 `texture0` 找。引擎此前只对"整个文件不存在"回退，精灵级别不回退：
  `texture2/common_icon.xml` 只有 16 个精灵而 `texture0` 有 291 个，于是 **2753 处引用（56%）** 解析失败
  ——存档页底部两个按钮变成没有贴图的深色块、顶栏货币图标、背包装备槽图标、"公告"按钮等都不显示。
  现在 `FrameManager::atlas_sprite` 在命名目录的图集里找不到精灵时依次查其它目录（`texture0` 优先），
  贴图随之改用那一目录的图集；Lua 的 `SetTexUV(精灵名)` 走同一条路径。运行结束的 `missing textures`
  列表从 6 个图集降到 0，真正缺的只剩热更新才有的 60 处（`img_role_kaka_3`、`icon_pc` 这类）。
* **`uvname=""` 的图集贴图画出了整张 1024² 图集**：大厅左下角那条"乱码"就是 `MiniLobbyFrameBottomShrink`
  的按钮底图把 `common.png` 整张压进 75×58。现在没有精灵名也没有 `x y w h` 的图集贴图什么都不画。
* **动态图标（UV 动画）**：`<UVAnimation texrows="4" texcols="4"/>`（110 处）此前被忽略，`SetUVAnimation(毫秒, 循环)`
  是空桩——按钮光晕、新手引导手指、金币/经验特效全都停在第一帧。现在按行优先的帧网格取当前帧，
  `SetUVAnimation` / `StopUVAnim` 启停；`MW_DUMP_UI` 会标出 `anim 4x4 running interval 100 loop true`。
* **`UVType` / `setUvType`**：`UVType="mirroeu|mirroev|turn90|turn180|turn270"`（217 处）和脚本里的
  `setUvType(0..5)`（0 原样、1/2/3 顺时针 90/180/270°、4 左右镜像、5 上下镜像）此前都不生效，
  翻转箭头、`tab` 的右侧版本等只能画成原样。新增 `Canvas::draw_image_xf`（镜像、旋转、着色一次采样，
  不再复制整张图集），`MirrorHorizontally/Vertically` 也走它。
* **`alphamode="add"`**（94 处）：特效贴图改为加色混合（`Canvas::set_additive`）。
* **九宫格**：`<NineSquare ox="0" oy="0" tilew="10" tileh="10"/>` 这种只写属性的写法（`uitemplate.xml` 里 190 处）
  此前没有切片，整图拉伸；`DrawType="ninesquare_center"`（169 处）也不走九宫格。现在属性形式与带
  `Topleft` 子切片的形式都按"四角保持大小、边和中间拉伸"绘制（`draw_nine_square`）。另外三段式按钮
  （`Left 45 / Center 91 / Right 46`）的中间段此前从 x=91 起宽 1 像素——"开始游戏"按钮只剩两端，
  现在中间段放在两侧边之间。
* **`SetTextColor(r, g, b)` 等 0–255 颜色参数**：`colour_arg` 把 255 当成 255.0 再截到 1.0，所有非白色文字
  都成了白色（616/617 处调用都是 0–255 写法）：选择游戏模式页的"冒险模式 / 创造模式"看不见。现在大于 1
  的分量按 0–255 换算，0..1 的浮点仍按原样。

### Lua API 补全（2026-12-30，按目录逐成员核对）

用新增的覆盖探针（`cargo test --release --lib probe -- --ignored --nocapture`，对目录里的每个成员在一次性引擎上
调用一次，列出落到 `Engine::stub` 的成员）核对整个 tolua++ 目录，再与 1,322 个脚本的调用交叉比对
（`tools/lua_api_coverage.py`），把脚本会调用的成员补齐：

* **覆盖面**：目录共 5,041 个成员（不含构造函数）。补全前 1,465 个没有实现，其中 **928 个被脚本调用**；
  补全后分别是 532 个和 89 个——剩余的几乎全是探针的假象（没有接收者的 `SetTextColor` 等根函数、在怪物句柄上
  探测的 `ClientPlayer` 成员、以及在没有数据时本来就该返回 nil 的 getter：空的 `ListViewFrame`、没有节点的
  `RecordPkgManager`、未打开的容器、未连接的 `LuaWebSocket`）。README 流程（登录 → 大厅 → 创建世界 → 进世界 → 背包）
  结束时的 `stubs:` 从 **35 个成员 / 107 次调用**降到 **0**；大厅 47 个面板按钮与游戏内 20 个按钮的处理函数
  （`tools/ui_stress_run.py`）全部 **0 个 Lua 错误、0 个桩**。
* **新增 `src/lua_bindings/more_impls.rs`**（第四组分发，在前三组之后、桩之前）：
  * `<ModelView>` 预览控件的方法（`setActorPosition`、`setCameraLookAt`、`setCameraWidthFov`、`setRotateAngle`、
    `attachUIModelView`、`playActorAnim`、`addBackgroundEffect`…）：参数保存在 frame 上（`UiFrame::model`），
    预览由 `Engine::draw_model_views` 用角色模型渲染（见"渲染补全"）。
  * `ClientMob` 的 100 多个 `addAiTask*` / `addAI*`：登记在 `ai::AiState::tasks` 上（可读回），由引擎的任务执行器按优先级运行（见"生物 / AI / 战斗"）；
    驯服、年龄、颜色、项圈、奶量、氧气、着火时间、免火、可骑乘等状态在 `ai::MobState`；`ActorHorse` / `ActorGiant` /
    `ActorHalfGiant` / `ActorBall` / `ActorBoat` / `ActorRocket` / `ActorTrainCar` / `ActorRiverLantern` 的成员。
  * `ModEditorManager` 的 `getXxxDefById` / `getXxxKey` 直接查已加载的 `csvdef` 表；编辑器的 `add*` / `copy*` /
    `request*` 在离线下一律拒绝（返回 false / nil / 0）。`ModManager`、`CustomModelMgr` 同理。
  * `ClientManager` 的统计（`statistics*`、`sendStatistics`…记录在 `Engine::misc.statistics`，不发送）、SDK 调用
    （无 SDK，记日志的空操作）、`playSound2D` / `playStoreSound2D`（真正播放）、`gameExit`、`clickCopy`、
    `WriteMemFile` / `ReadMemFile`、`GetPCDesktopDir` 等。
  * `ClientAccountMgr`：`findWorldDesc` 返回账号自己世界的描述（含 `realowneruin` / `owneruin` / `gameLabel` 等
    字段），房间、粉丝、评论、备份、下载等服务器请求走离线应答；`AccountData:getVipInfo` 返回 `VipInfo` 记录
    （`vipLevel` / `vipType` / `vipExp`）。
  * `ClientPlayer` / `PlayerControl` 的背包操作（`moveItem`、`swapItem`、`discardItem`、`mergeItem`、`revive`、
    `getPointToScreen`、`closeContainer`、`showUI`…）；`BackPack:updateCraftContainer` 按配方填入合成格并返回材料种类数
    （合成界面此前因返回 nil 报错）。
  * `SurviveGame` / `ClientGame` / `MainMenuStage`：`getPlayerByUin`、`getPlayerBriefInfo`、`addmob`、`changePlayerTeam`、
    `getGameStage`、`setInSetting`…；`GameEventQue:postGasTimer` / `postCurPlayerNum` / `postGameResume` 投递对应事件；
    `CutScenesMgr:spawnNoAIMob`、`LuaInterface:dofile` / `io_open` / `io_line` / `io_close`、`RecordPkgManager` 的角色与
    声音节点、`DebugDataMgr:getCameraInfo`、`WorldManager:resetRandSeed` 等。
  * UI：`Slider` / `ScrollFrame:SetValueStep`、`SlidingFrame:resetOffsetPos` 与可移动距离、`Frame:SetBlendAlpha`、
    `Button:SetAngle` / `GetAngle`（整块控件的旋转角保存在 `UiFrame::angle`）、`SetChecked`、`ClearPushState`、
    `LayoutFrame:resizeRect` / `SetHeightEx`、`ScrollDown` 等滚动、`FrameManager:BringFrameAboveFrame`、
    `UpdateLayout`、`SetDispPos` / `GetStartDispPos`、`LineFrame:AddLine` / `clearLine`。
* **目录补漏**（原二进制的跟踪没有记录到）：`ClientGame:getMainPlayer` / `getMainPlayerAttrib`（基类的虚成员，
  脚本在大厅里就对 `ClientCurGame` 调用）、UI 根的 `UpdateLayout` / `UIStartDrag` / `UIEndDrag`。
* **`*Def` 行对象的列回退**：目录只记录了跟踪到的列，脚本却会读其它列（`BookSeriesDef.RewardNum`，图鉴界面此前
  因 nil 报错）。现在目录里找不到的成员，如果该 def 表里有同名列，就按列返回。
* **顺带修正**：`CurMainPlayer:getBody()` 在有模型时返回 `ActorBody` 对象、没有模型时返回 nil（原来一律返回字符串，
  脚本随后对它调方法会出错）；`ClientActor` 的飞行 / 潜行 / 坐下状态对主玩家句柄（`Object::Player`、
  `MainPlayerAttrib`）同样生效；`tagRect_ToLua:new_local()` 现在分配真正的矩形对象（`m_nLeft` 等属性可读写）。
* **验证工具**：`tools/api_exercise.lua`（进世界后用真实参数逐组调用新绑定，`--lua-at 300:"$(cat tools/api_exercise.lua)"`
  返回 `api-exercise: all ok`）、`tools/ui_stress_run.py`（按名字依次调用界面处理函数并统计错误与桩）、
  `tools/lua_api_coverage.py`（探针结果与脚本调用交叉比对）。单元测试 161 个通过（探针测试默认 ignored；渲染补全后为 165 个）。

### 渲染补全（2026-12-30，光照 / 昼夜 / 骨骼模型 / 粒子 / 天空）

对照缺口清单的"渲染能力"一节，把纯色方块人时代的渲染器补成有光照、有模型、有粒子的一套（新增
`src/ogre/render/{model,actor,light,particles}.rs`，`world.rs` 重写面片生成）：

* **`.omod` / `.oanim` 模型格式（逆向）**：两种文件都是 Ogre 反射序列化的容器（魔数 `89 67 45 23`，对象记录 =
  `u16` 版本 + `u8` 长度 + 类名）。`ModelData` = 网格数组 → 骨骼 → 内嵌动画 → 包围盒；子网格 = 索引 + 顶点流
  （顶点格式按 `类型<<12 | 偏移<<4 | 语义<<20` 打包，语义 1 / 4 / 7 = 位置 / 法线 / UV，2 / 3 = 4 个权重与骨骼索引）
  + 材质（参数类型 5 是贴图路径）+ 蒙皮补丁（骨骼索引表 + 逆绑定矩阵）。动画 = 触发器序列 + 每根骨骼的三条轨道
  （位置 / 四元数 / 缩放），每条轨道的控制点带毫秒帧号，最后一个帧号为 0 是结束哨兵。
  行向量矩阵（`v' = v·M`）、`local = S·Rᵀ·T`、`global = local·parent`、蒙皮矩阵 `G(bind)⁻¹·G(t)`（先把顶点退回骨骼的绑定坐标系，再乘当前姿态）：
  用内嵌动画采样第 0 帧能逐骨复原绑定姿态，独立 `.oanim` 的四肢比例与不同体型不一致，所以按骨骼位置误差挑最合的一套
  （`Model::fit_animation`）。
* **方块光照与昼夜**（见"渲染"一节）：此前 `getBlockLightValue` 等 API 返回常量、画面没有明暗。现在每个区块有
  天空光 / 火把光两张图，面片四角做平滑光照和环境光遮蔽，夜晚变暗、火把发暖光，远处的面融入地平线色的雾里。
* **角色**：玩家不再是方块人——`player12` 的身体 + 头发 / 上衣 / 面部三层覆盖模型，待机、行走、奔跑、跳跃四套动作；
  怪物与动物按 `def_id` 加载各自的模型（无模型的实体画方框）。界面里的角色预览（`<ModelView>`）用同一套模型绘制。
* **粒子与特效绑定**：`playEffect` / `addBackgroundEffect` / `addGlobalEffect` / `playBlockBreakParticles` /
  `playBlockHitParticles` / `removeEffect` 等不再落到桩，挖掉方块（创造模式点击、`World:destroyBlock`）会飞出碎屑；
  游戏规则 `GMRULE_WEATHER` 设为下雨时镜头周围下雨，寒冷群系下雪。
* **天空**：补上太阳 / 月亮 / 星空的升落与淡入淡出，黎明黄昏的地平线暖色，天空亮度先于地面亮度变化。
* **顺带修正**：
  * 植物与火把脚下"透出天空"的色块——面剔除只看相邻格是否非空，现在按 `CoverNeighbor` 判断（见"渲染"）。
  * 火把光下的草叶出现荧光绿 / 深蓝的条纹：平面着色光栅器把 `贴图 × 明暗` 直接转成 u8，明暗超过 1 时
    超出 255 的通道回绕（255 → 0），现在先钳制；mip 链的颜色改为按 alpha 加权平均，透明像素底下的
    颜色不再渗进草叶边缘。
  * 出生点前的演示工作台 / 箱子每次进世界都往上多叠一组（`surface_y` 返回的是地表上方第一个空气格，
    判断"已放置"时却拿它与再上一格比较），现在只放一次、贴着地面。
  * 界面预览：写在 `<Layers>` 里的 `<ModelView>`（个人中心的 3D 人物）此前被当成区域跳过，现在按子框架
    实例化；`attachUIModelView` / `detachUIModelView` 对任何角色类都登记到预览控件；预览把投影映射进控件矩形，
    没有调用 `setActorScale` 时按原尺寸显示；`playActorAnim(id)` 指定的动作会被采用。
  * `BlockDef` 新增 `cover_neighbor` 列。
* **验证**：无头流程（登录 → 大厅 → 创建世界 → 进世界 → 行走）全程 0 个 Lua 错误、0 个桩；截图见下；
  Xvfb 真窗口模式同样跑通。单元测试 165 个通过（新增 `.omod` 解析与骨骼绑定、怪物模型、`.oanim` 解析、mip 颜色等测试）。
* **仍未实现**（如实说明）：着色器管线（`shadercache_ogl.dat` 密钥未知）、视频播放（0.53.15 基础包里没有
  `video/` 资源，也没有解码器）、PVR / DDS / WEBP 贴图（基础包里只有一张 `theme.webp`，遇到时仍是品红占位）、
  原版 `.ent` 粒子定义的解码（现在是按名字生成的程序化粒子）、实时阴影贴图（只有面片朝向明暗与环境光遮蔽）、
  动作混合与四套以外的 `SEQ_*` 动作（攻击、坐下、睡觉等暂归到待机 / 行走）。

### UI 按钮遍历与修复（2026-12-30，全量 OnClick 处理器核对 + 构建 0 警告）

* **遍历工具**：`tools/ui_stress_all.py` — 从 `assets/ui/mobile/**/*.lua` 提取全部 **1,803 个 `*_OnClick`**
  处理函数，在登录 → 大厅（`lobby`）或进世界（`world`）状态下每 6 帧 `pcall` 调一个（复用 `ui_stress_run.py`），
  统计失败处理器与流程错误；`--lua-at` 单独验证某个处理器。
* **结果**：1,803 个处理器 **0 个失败**。首轮遍历（修复前）的流程级 Lua 错误共 **215 个**（21 个批次里
  8 个批次有 1-2 个，最多的一个是好友列表每帧刷新报 168 次），桩 100+ 次；按下述修复后复扫，
  剩余的几处（好友消息拉取 `friend_check_newchat`、语音管理器 `GYouMeVoiceMgr`、世界描述记录缺
  `TempType` / `gwid` / `pwid` 字段）随后也已修复并单独验证；唯一剩下的是带参数处理函数
  （`ZoneEditGenderSelect_OnClick(num_)`）被遍历以无参调用——真实点击由界面传参，不是缺陷。
* **修复**：
  * **debug 构建进世界 panic**（`attempt to add with overflow`）：区块邻块查找写成了
    `x_local + n.x as usize`——负方向偏移转 usize 后必然溢出（release 恰好回绕出正确下标，所以之前没发现），
    现在用已判过界的 i32 邻坐标再转 usize（`world.rs` 的面片循环）。
  * **绑定补漏**：`getAbsRect` 现在返回 `tagRect` 对象（原版返回矩形对象，`friend.lua` 调 `boxRect:getHeight()`）；
    `ClientGame` 补 `getRuleOptionVal` / `getNumPlayerBriefInfo`（观战 HUD、好友列表在大厅对 `ClientCurGame`
    每帧调用，此前每帧报错 168 次）；`ClientAccountMgr.getCurWorldDesc`（录像 / 收藏页读当前世界描述）、
    `setNearbySwitch`；`CustomModelMgr.getCustomAvatarModelData` 无数据时返回 nil（此前返回 0，
    皮肤编辑器的 `data == nil` 判断失效后去索引数字而崩溃）；根级 `SetValue1` / `SetValue2`；
    `GE_ENTER_GAME_NEW` 事件体带上 `result`（登录流程读它，缺了会"nil 与数字比较"）。
  * **Frame 通用成员**：`clearLine` / `AddLine` / `AddStringToHistory` / `setDealMsg` / `getDealMsg` /
    `resetOffsetPos` 对所有 Frame 类（含 EmptyFrame 兜底）可调用（`AchievementLine:clearLine()`、
    作品列表的 `setDealMsg` 此前是 nil 方法）。
  * **语义修正**：`Frame:Clear()` 现在真的清空文本（此前被先出现的滚动分支挡住，恒为空操作）；
    `getMountType` 返回 `setMountType` 设置的坐骑（此前恒 0）；方块 813（梯子）的挖掘音效从 wood 族改为 ladder 族。
  * **离线补丁**：补上原生的 `Snapshot`（存档缩略图管理器，脚本 60+ 处调用）、`ArchiveWorldDesc`
    （被查看地图的语言信息）、`BuddyManager:getOfflineChat`（离线钩子缺的方法）；活动控制器
    `ActivityMainCtrl:Active` 在没有活动配置（`self.def`）时不再激活；6 个依赖服务器数据的面板函数
    （举报选项布局、群成员列表、活动宝库、个人中心评论、订阅回调、录像回放 OnShow）包一层 pcall——
    错误照常打印，但不再让面板打不开。
  * **构建 0 警告**（上次提交还有 13 个：多余 `mut`、未用变量、重复的 match 分支、死代码）。
* 单元测试 165 个通过（`cargo test --release --lib`）。

### UI 布局修复（2027-01-02，对照原版逐屏复查后）

对照原版截图逐屏复查（登录 → 大厅 → 存档页 → 选模式 → 商店/好友/邮件/工坊/个人中心 → 游戏内 → 背包 →
齿轮菜单），修掉一批"内容消失 / 塌缩 / 品红块 / 标签没字"的布局缺陷：

* **Layer 区域只解析第一个 `<Anchor>`**：`<Layer>` 里的 Texture / FontString 带多个锚点时（好友左侧
  标签的 `left`+`right`、商店推荐面板 `ShopCommendBg` 的对角锚），第二个锚被丢弃，宽度/高度算成 0，
  整块内容消失。现在按 `collect_platform_children` 全量解析；按钮的 NormalTexture 等角色贴图同样处理。
* **布局收敛**：`layout()` 原来只跑两遍，而 `ShopCommendArea1` 锚到**后创建的** `ShopCommendArea3` 的左
  边——第二遍时 Area3 还没算对，推荐面板仍然塌缩。改为有界不动点迭代（≤6 遍、无变化提前退出），
  全量与增量路径一致。
* **无 `<Size>` 贴图的两种语义**：九宫格 / 切片底板无论锚点在哪都撑满父容器（商店内容板是 `topright`
  锚的 `board_white`）；普通精灵按图集精灵的原始尺寸绘制、按锚点边定位（设置页行内的图标、分隔线）。
  FontString 没有 `<Size>` 时高度取字体行高、宽度按锚定（左右锚成对时）否则取父宽——好友标签文字、
  工坊左侧标签因此恢复。
* **XML 标签大小写**：资产里混用 `<size>` / `<texture>` / `<Fontstring>` / `TOPLEFT` 锚点名
  （`miniworks.xml` 左侧标签底板是 `<size>`，共 100+ 处）；`XmlNode::first_child` / `children_named`
  改为大小写不敏感（原 TiXml 引擎同样接受），区域种类匹配按小写比较。
* **按钮的直接 `<FontString>` 子元素**：`TemplateBtn13` 一族的标签写在 `<Button>` 下、不在 `<Layers>`
  里（全部资产 917 处）——此前根本不解析，`SetText` 落到 frame.text 上且从不绘制（邮件"一键领取"空
  按钮、设置菜单按钮全没字）。现在与 Layer 子元素同路解析。
* **`GetTextExtentWidth(str)` 带参测量**：原版在 `SetText` 之前用传入字符串量宽（`tips.lua` 的气泡在
  SetSize 时文本还是空的）；此前测的是区域当前文本恒 0，导致"网络连接不稳定"提示缩成一个字。
* **缺贴图不再画品红**：`data/http/…`（下载服务器内容，离线必缺——商城轮播图）与空文件名贴图（存档
  封面，由脚本 `SetTexture` 后填）直接不画，不再出现拉成大块的品红占位。
* **`getVersionParamInt(name, default)` 的缺省值**：参数表没有该名字时应返回 default——`FeedBack` 开关
  控制"建议反馈"两个按钮的显隐，此前恒 0，两个按钮同时显示叠在一起（商城齿轮菜单）。
* **全局单例 `Snapshot`**：脚本用裸全局 `Snapshot:loadMyWorldThumb(...)`（类是 SnapshotMgr）；缺了它
  `SetMenuFrame_OnShow` 在 `GameSnapshot()` 处中断，菜单后续显隐逻辑（举报地图、返回主菜单、反馈按钮）
  全都不执行。补上单例别名。
* **绑定补漏**：`ClientAccountMgr:avatar_skin_count()`（个人中心 init 依赖，离线返回 0——修复前
  个人中心打不开）、`ModelView:getActorbody` / 根级 `getActorbody`（皮肤/大厅预览-body 句柄）、
  `ClientMgr:loadDeveloperGame()`（邮件页跳转）、`HomeChestMgr:requestChestTreeReq()`（"我的家园"入口，
  离线空请求）、LayoutFrame 家族的 `GetParentFrame()`（个人中心作品列表行，此前 14 次落到桩）。
* **按后缀解析 UI 名字**：脚本大量用整链名字（`BackpackFrameRoleFrameEquipGrid1`）而 xml 只注册了
  叶子名（`RoleFrameEquipGrid1`）——`GetUIFrame`/`FindLayoutFrame` 与锚点 `relativeTo` 现在在精确匹配
  失败后按"最长的、被请求名结尾的注册名"解析（与原版 `IsMatchPathKey` 的 `string.find` 语义一致）。
  修复前这些查找全部落到 `EmptyFrame` 占位：角色页 6 个装备格、背包格、快捷栏格全叠在父容器左上角。
* **`parseLuaFileInXml` 队列按 FIFO 排空**：登录页的 `InitXmlPathList` 把全部 UI 脚本入队，此前用
  `pop()` 逆序执行——`backpack.lua` 晚于 `roleattr.lua` 覆盖了同一个 `RoleFrame_OnLoad`（两个文件都
  定义了它），装备格因此被摆成一行而不是围绕角色的两排三列，且 `PlayerBaseAttrSetter:Init()` 没跑
  （属性面板报 `GroupList` nil）。改为 `VecDeque` + `pop_front`，与原版的入队顺序一致。
* 单元测试 223 个通过；角色页（背包）在无窗口与 Xvfb 真窗口下均为 0 Lua 错误、0 桩。
* 单元测试 223 个通过（`cargo test --release --lib`）；商店 / 好友 / 邮件 / 工坊 / 个人中心 / 设置菜单
  / 游戏内齿轮菜单逐屏截图核对，全部页面 0 Lua 错误、0 桩调用。

### 窗口模式不限帧 + 模拟固定每秒 30 步（2027-01-02）

* **窗口默认不限帧**：`--max-fps` 的默认值由 30 改为 **0（不限帧）**，负数同样视为不限；`--max-fps N` 仍可限帧。
  `FramePacer` 只在有上限时才等待，并如实返回上一帧的真实耗时（原来无论实际耗时多少都返回名义间隔，
  `0` 还会被当成 1 fps）。`--frames 0` 同样表示不限制帧数。
* **模拟按真实时间固定步进**：引擎的逻辑是按"步"计数的——生物每步走固定距离、技能冷却与自动存档
  计数器每步减一 / 加一、脚本的 `getCurTick` 每步加一——它们都假定每秒 30 步。如果只是去掉帧率上限，
  世界会随帧率成倍快进（300 fps 时怪物移动快 10 倍、自动存档变成每 2 秒一次）。因此窗口循环改用
  `App::on_frame_timed`：把一帧的真实耗时累积起来，按 `SIM_STEP`（1/30 秒）步进模拟，每帧只渲染一次。
  帧率低于 30 时每帧补跑多步（最多补 0.25 秒，超出丢弃），游戏不再随帧率变慢；帧率高于 30 时多余的帧
  渲染的是同一模拟状态。
* **脚本化输入按步触发**：`--click F:…`、`--lua-at F:…`、`--shot-every` 以模拟步号为准，每个步号只触发
  一次；`--frames N` 在窗口模式下同样按模拟步计数，渲染帧数会更多。运行报告新增一行
  `frames rendered: … (… fps over the frame loop; simulation steps: …)`。
* **窗口线程轮询间隔 4 ms → 1 ms**：窗口线程只负责把最新一帧送去显示，轮询不再是显示帧率的人为上限。
* **无头模式不变**：`--frames` 默认 30，每帧模拟 1/30 秒；`--max-fps` 在无头模式下指定模拟帧率，0 视为 30。
* **验证**（Xvfb 虚拟显示、2 核沙箱、1280x720、纯 CPU 软件渲染）：大厅各跑 300 个模拟步——
  `--max-fps 30`：292 渲染帧 / 28 fps；默认不限帧：583–642 渲染帧 / **55–61 fps**。两者帧循环耗时相同
  （≈10.7 s，模拟仍为每秒 30 步）、截图一致、0 Lua 错误、0 桩调用。登录 → 大厅 → 创建世界 → 进入世界 →
  背包 → 行走的完整流程在两种模式下结束状态相同（玩家坐标、`getCurTick`、生物数一致）。游戏内渲染本身
  约 68–140 ms/帧（沙箱里约 7 fps），帧率上限不是瓶颈，不限帧前后相同。单元测试 224 个通过
  （`cargo test --release --lib`）。
* **说明**：GPU 占用为 0 是因为当时本引擎是 CPU 软件渲染（softbuffer），与帧率上限无关（2027-01-02 起窗口模式
  默认改为 wgpu GPU 渲染，见下一节）；帧率上限只决定渲染
  循环跑多快，实际帧率取决于 CPU 渲染一帧的时间。解除上限后窗口模式会占满一个核心（需要时用
  `--max-fps N` 恢复限帧）。画面里世界的运动仍由每秒 30 步的模拟决定；要让运动本身更平滑，需要把按步
  计数的逻辑改为按时间推进，本次未做。

### GPU 渲染（wgpu）+ 地形网格缓存 + UI 布局提速（2027-01-02）

窗口模式下帧率只有 40~50 fps、GPU 占用为 0，原因是整个画面（地形、角色、UI）都由 CPU 软件光栅化：每一帧都要
重新枚举并计算约 5 万个面的光照（沙箱里约 300 ms），再逐个面画到帧缓冲（约 400 ms）。这次把渲染改成
"引擎线程录制显示列表，窗口线程用 wgpu 在 GPU 上回放"：

* **GPU 渲染管线（`ogre::render::display`、`ogre::render::gpu`）**：`Canvas` 在录制模式下不再画像素，而是把每个绘制
  调用记成带顶点 / 纹理 / 混合 / 裁剪状态的顶点段，`finish()` 得到一份 `DisplayList`；窗口线程的 `Presenter`
  （wgpu 24，Vulkan / DX12 / Metal / OpenGL 之一）回放它：先画到离屏 RGBA8 + 深度缓冲，再拷到交换链。
  深度约定与软件路径一致（裁剪空间 `w` = 视深，深度缓冲存 `1/z`），所以两种渲染器可以逐像素对比（见下）。
  纹理由 `TextureRegistry` 统一编号并只上传一次（整局游戏内编号稳定），每帧只更新相机 / 时间 / 雾 / 环境光常量。
* **地形按 16×16×16 段缓存成 GPU 网格（`SectionMesh`）**：每段只在所属区块（及其 3×3 邻域，用于光照）的方块
  变化时重建（`Chunk::version` 递增触发），顶点里带每个角的天空光 / 火把光，投影、昼夜环境光、雾和动画贴图
  （水、岩浆）的条带偏移全部在顶点着色器里按帧计算；视锥外的段不画，缓存上限 600 段（LRU）。活动的活塞臂、
  角色、玩家、掉落物、粒子等每帧变化的内容仍按帧录制。
* **UI 增量布局提速**：进入世界后每帧有 242 个 UI 帧需要重新布局，原实现里每个解析不到的锚点名都要扫描全部
  5 万个名字（每次布局重来一遍），并且每一轮都遍历全部 20 万个区域。现在后缀名解析结果在名字表变化前一直
  复用，区域只沿"脏帧 → 它的区域"遍历。
* **软件渲染保留为回退**：`--render cpu`、无头模式和找不到 GPU 适配器时仍用 tiny-skia 软件光栅（同一份录制接口，
  地形缓存同样生效）；`--render gpu` 强制 GPU。GPU 渲染默认不与垂直同步（`--vsync` 打开），`--screenshot`
  在 GPU 模式下通过读回离屏缓冲实现，脚本化测试不受影响。`MW_GPU_NO_MIPS=1` 让 GPU 路径不生成 mipmap
  （远处贴图取原图，与软件渲染逐像素一致；默认生成 mipmap，远处不再闪烁）。
* **实测**（2 核沙箱、1280x720，`MW_PROFILE=1`；GPU 路径用 Mesa lavapipe——用 CPU 模拟的 Vulkan，帧率数字
  **不代表真实显卡**）：

  | 阶段（引擎线程，游戏内每帧） | 之前（main，软件渲染） | 现在（GPU 路径） |
  |---|---|---|
  | 世界 pass（地形 / 角色 / 天空的录制） | 704–714 ms | **0.57–0.64 ms**（其中地形 34–57 µs：36 段、约 7.5 万个缓存面无需重新枚举和光照） |
  | UI 增量布局 | 95–119 ms | **1.9 ms**（大厅：14–17 ms → 0.7 ms） |
  | UI 绘制 | 12 ms | **1.5–1.8 ms** |
  | render 阶段合计 | ≈ 810 ms | **6.8–13 ms** |

  也就是说，引擎线程每帧的工作量降到原来的约 1/60–1/120，光栅化全部移到了 GPU。真实显卡上的帧率和 GPU 占用
  无法在沙箱里测量（沙箱没有 GPU；lavapipe 下 3–5 fps 是 CPU 模拟的结果）。
* **验证**：`cargo build --release` 0 警告；`cargo test --release --lib` 226 个通过、0 失败；两个 GPU 对比测试
  （`--ignored`，lavapipe 下运行）通过：录制帧与软件画布逐像素一致（平均通道差 0.000），世界帧平均通道差 3.53
  （来自 mipmap，`MW_GPU_NO_MIPS=1` 时与软件一致）；Xvfb 虚拟显示上的真窗口流程（登录 → 大厅 → 创建世界 →
  进入世界 → 行走）在 `--render gpu` 下 0 个 wgpu 校验错误、0 个 Lua 错误、0 个桩调用，大厅与游戏内截图正确；
  运行中修改方块（`World:setBlockAll` / `World:destroyBlock`）后地形段正常重建。

### 鼠标视角、水面与水草、玩家碰撞与动画修复（2027-01-02）

* **鼠标视角**：进入世界后窗口把鼠标锁定（隐藏光标；Windows / Wayland / macOS 用 winit 的 locked 抓取，
  X11 没有这种抓取，改为把光标限制在窗口内并在每次移动后拉回中心），鼠标的相对移动转动镜头
  （0.15° / 像素），方向键转视角仍然可用；按 `~`（反引号键，带不带 Shift 都算）在"锁定 + 视角跟随"与
  "自由光标"之间切换，窗口失去焦点时释放光标、回到窗口时恢复。回到大厅或退出世界时光标总是释放。
* **水面与水草**：地形生成把水草、海带这类水生植物直接写进水面那一格（替换掉水），原来的面构建把它们
  当普通十字植物画，于是每一株水草都在湖面上留下一个洞，远看水面碎成一块块蓝色补丁。现在水生植物
  所在的格子同时画出周围水的水面（按相邻水方块取贴图），植物立在水里、水面连续。
* **角色位置约定统一为"脚底"**：出生点、地形生成的生物、脚本坐标、镜头目标点（+70）和头顶方块
  （+2×半高）都把角色的位置当作脚底，但碰撞扫描和模型摆放把它当作碰撞箱的中心。结果是玩家一出生
  碰撞箱就有一半埋在地面里：按 W 走不动（28 步只挪了 0.3 个单位），模型也只有胸口以上露在地面外；
  自然生成的生物同样卡住。现在 `sweep_aabb` 以位置为箱底、模型从位置处向上摆放、瞄准射线也用
  `[pos, pos + 2×half]` 的箱子。碰撞时的停靠改为贴到被撞的那一面（原来是在当前位置上退一丝，
  站在地面的角色每步上浮 0.01 个单位）。
* **动画编号按 `roleActions.csv` 修正**：原来自由行走用的"跑"动画是 100102（躺下），所以一走动角色就
  趴在地上；跳跃用的是 100103（坐下）。默认动作只有 100100 站立、100101 跑（走和跑共用）、
  100104 游泳、100105 攻击、100106 死亡、100107 受击，没有跳跃动作（跳跃保持站姿）；
  `sitdown` → 100103，`idleaction` / `idleaction2` → 100130 / 100163。动画时钟按模拟的 30 步/秒计算
  （原来按 20，动作快 1.5 倍）。
* **验证**（Xvfb 虚拟显示，`--render gpu`，lavapipe）：按住 W 28 步，玩家从 z = 850 走到 z = 1251
  （原来只到 850.3），y 保持 7700 不变；行走截图中角色完整站在地面上，双腿交替迈步（原来趴在地上）；
  用 xdotool 移动鼠标 5×40 像素，镜头偏航角 +60°，按 `~` 后同样的移动不再改变视角，再按 `~` 恢复后
  俯仰角 +60°；水草水池截图里水面连续；大厅与进入世界流程 0 个 wgpu 校验错误、0 个 Lua 错误、
  0 个桩调用。单元测试 227 个通过（新增：行走各阶段脚底贴地、站在地面上不再上浮），GPU 对比测试通过。

### 启动欢迎弹窗与角色模型修复（2026-12-31）

* **启动时的改版作者弹窗**：`ui/mobile/login.lua` 在登录页加载完成后被插入了一段
  `MessageBox(19, "欢迎来到迷你世界舒鹅儿（芙蓉）雨林改版2.0 …")`（"前往"按钮打开作者的 QQ 群链接），
  每次启动都要先点"取消"才能进登录页。这段不是原版脚本，已整段删除（连同它重复的 `isLoadFinish` /
  进度条隐藏两句），登录页加载完成后直接出现"进入游戏"；`offline_patch.lua` 头部的"只改动了什么"说明同步更新。
  README 流程里原来的 `--click 20:800,467`（关闭欢迎页）随之去掉。
* **玩家模型肢体错位**（行走、待机的前几帧尤其明显：手臂拖到地面、四肢拧成一团）：
  `Model::skin_matrices` 把蒙皮矩阵写成 `global(t) · bind_inverse`，这是列向量约定下的写法；本工程的矩阵
  全部是行向量（`v' = v · M`，`mat_mul(a, b)` 表示先作用 `a` 再作用 `b`），正确的顺序是
  `bind_inverse · global(t)`。绑定姿态下两种顺序都恰好等于单位矩阵，所以原有的"绑定姿态蒙皮不变"测试
  发现不了；骨骼一动，顶点就被乘上错误的骨骼变换。现在改为先退回骨骼的绑定坐标系再乘当前姿态。
* **覆盖模型不跟随身体**：头发 / 上衣 / 面部三个 `.omod` 各自带一份骨架副本和一段只复现绑定姿态的内嵌动画，
  原来各自按自己的内嵌动画摆姿势，身体一动头发和上衣就留在原地（皮肤从头发里穿出来）。现在加载时按骨骼名
  建立覆盖骨架 → 身体骨架的映射（`DrawModel::body_bone`），绘制时覆盖模型直接取身体的姿态
  （`overlay_pose`），身体没有的骨骼才留在自己的绑定姿态。
* **测试**：新增 `skinning_keeps_rigid_bones_rigid`（行走动作的两个时刻里，只绑定到一根骨骼的顶点到该骨骼
  的距离必须与绑定姿态一致——把乘法顺序换回去它会报"顶点从 32.9 漂到 42.6"）和
  `overlays_follow_the_body_pose`（覆盖模型的蒙皮骨骼全部取到身体的姿态矩阵）。单元测试 167 个通过。
* Xvfb 真窗口流程（登录 → 大厅 → 创建世界 → 进世界 → 行走）实测：登录页不再弹窗，0 个启动错误、0 个桩，
  Lua 错误只有 3 条界面 `OnShow` / `OnHide` 里的 nil 索引（`uicommon.lua` / `minilobby.lua`，修复前同样存在，与本次改动无关）。

  ![玩家模型修复前后](docs/screenshot_player_skinning.png)

  左：修复前，行走后肢体错位；右：修复后同一位置。

  ![玩家模型多视角](docs/screenshot_player_views.png)

  修复后的背面待机（0 / 300 / 900 ms）、侧面行走（0 / 300 ms）与正面待机。

### 地形生成按原版重写（2026-12-31，逆向 `libAppPlayJNI.so` + 逐位比对）

此前非平坦地图的地形是工程自己的近似模型（气候噪声选生物群系、两个 Perlin 噪声叠高度）。这次把原版
`ChunkGenNormal` 的整条流水线从引擎库逆向出来并用 Rust 重写，每一段都和原版函数的输出**逐位比对**：

* **逆向方法**：用 unicorn 直接执行 `libAppPlayJNI.so`（aarch64）里的原函数作为"参照答案"（`tools/re/emu.py`，
  把 libc 导入桩在 Python 里），分别调用各单元导出参考数据；反汇编用 `tools/re/mwdis.py`（capstone）。
* **`TerrainIDGenerator`（`game::world::terrgen`）**：原版的生物群系图生成器（Minecraft 1.7 式的
  `Island → FuzzyZoom → Zoom → AddIsland → … → River → RiverMix → VoronoiZoom` 缩放链，`ChunkRandGen`
  种子数学）。逐个单元对照反汇编修正了之前的实现（FuzzyZoom 右下角用 `randInt(4)`、AddIsland 只在对角为海洋时
  消耗 `randInt(5)`、Zoom 的众数用原始左上值、Hills 只在四邻相同时取变体、River 输出 -1 占位、Smooth 末分支
  取中心、VoronoiZoom 的抖动常量是 3.6 而不是 3.7、拷贝起点 `((x-2)&3,(y-2)&3)` 等）。
  `tools/ref/terrain_ids.txt`（1,380 组参考）全部通过。
* **噪声（`game::world::noise`、`util::drand48`）**：`NoiseGeneratorPerlin::populateNoiseArray` /
  `NoiseGeneratorOctaves::generateNoiseOctaves`，保留原版的两处怪癖（`ny == 1` 时完全忽略 y 坐标；同一列里
  只有整数 y 格变化时才重算 8 个角点梯度）。`tools/ref/noise.txt` 的 27 组参考逐位一致。
* **高度场（`game::world::chunkgen::ChunkGenNormal::initialize_noise_field`）**：5 个倍频噪声器
  （16/16/8/4/16 个倍频，同一个 `ChunkRandGen((seed1<<16)^seed2)` 依次构造）；2-D 噪声尺度 200，
  慢变混合噪声 8.55515/4.277575（即 684.412/80、/160），主噪声 684.412；5×5 抛物线权重 `10/√(d²+0.2)`
  对 `biomedef.csv` 的 `MinHeight`/`MaxHeight` 做**单精度**模糊（累加顺序与原版相同，否则末位会差）；
  最后按 Minecraft 1.7 的公式合成 5×17×5 的密度场，三线性插值成石头 / 海平面 62 以下的水。
* **表面层（`replace_ecosys_blocks`）**：原版 `replaceEcosysBlocks` 的逐列逻辑——`FillDepth + noise/3 + rand·0.25`
  层填充，y≥62 处放 `TopBlock`、水下放 `FillBlock`，填充为沙时下方再铺 0..3 层砂石，底部按 `rand%5 ≥ y`
  变基岩；没有 `TopBlock` 的群系在 y≤62 处放水 / 冰（Heat < 0.15）。随机数接在 5 个噪声器之后
  （原版每个区块新建一个生成器对象，所以每个区块的随机序列都一样）。
  `tools/ref/chunknoise.txt` / `chunksurface.txt`：5 个种子 × 区块的全部噪声数组、密度场、方块哈希、高度图逐位一致。
* **原版的一处怪癖也照搬了**：表面层用的 16×16 群系图是 `getGenEcosystems(16cx, 16cz, 16, 16)`——取的是
  RiverMix 分辨率（4 格一格）的地图、坐标却按区块坐标给，所以它对应的是 64·cx 处的粗粒度地图而不是本区块；
  高度场的 9×9 模糊网格 `getGenEcosystems(4cx-2, 4cz-2, 9, 9)` 则正好覆盖本区块。两者都走
  `TerrainIdGenerator::gen_ids_coarse`（`getGenIDs`），与二进制一致。
* **地形码 → 种子**：原版客户端只把地形码字符串原样放进 `PB_WorldCreateData.seedstr` 发给服务器，
  由服务器换算成 `randseed1/randseed2` 再下发（`ClientAccountMgr::requestCreateWorld` 里 randseed 保持 0；
  客户端库里没有换算函数），所以**同一个地形码在原版服务器上对应的地图目前无法在本工程里复现**。
  本工程采用自己的确定性映射 `terrgen::terrain_code_seeds`：纯数字地形码就是 64 位世界种子本身
  （`seed1 = v>>16, seed2 = v&0xffff`），字母数字代码按 36 进制（原版随机码的字母表）折成同样的 64 位。
  一旦拿到服务器端的换算方式，只需改这一个函数。`WorldDesc` 新增 `seed2`。
* **其他随之调整**：`ChunkGenerator` 非平坦地图改走原版流水线（洞穴 / 矿物 / 植被仍是本工程的近似，叠加在
  原版地形之上）；`biome_id_at` / `climate` / `tree_at` 改为查原版群系图；出生点改为在出生区块附近螺旋
  搜索陆地（`find_land_column`，原版很多种子原点就是海洋）；空地形码的演示世界默认种子改为
  `(12345, 6789)`（原点为森林，与之前的演示流程一致）。旧存档里已生成的区块保持不变，新区块按新地形生成。
* 单元测试 172 个通过（`cargo test --release --lib`，含 4 个逐位比对参考文件的测试）。headless 与 Xvfb
  真窗口各跑了一遍进世界流程（创建 → 生存/创造 → 游戏内截图）。
* **复现参考数据**：`python3 tools/re/dump_terrain_ref.py`（群系图）、`dump_noise_ref.py`（噪声）、
  `oracle_chunknoise.py`（高度场）、`oracle_surface.py`（表面层）；需要 unicorn、capstone、pyelftools
  （可用环境变量 `MW_PY` 指向它们的目录）。

### 生物 / AI / 战斗（2027-01-01）

此前 `spawn_monster` / `MonsterDef` 只有数据和入口，世界是空场，`ACTORFLAG_AI_*` 没有驱动方。这次补上引擎侧的玩法：

* **自然生成**：按 `monsterbiomedef.csv`（行 = 生物 id，列 = 群系，值 = 权重）在玩家周围 2–3 个区块里选点，
  再按表列条件过滤（`SpawnMaxLight` / `SpawnSunLight` / `SpawnMinHeight` / `MaxHeight`：怕光的生物白天要地下，
  喜光的要白天），按 `PackNum` 成群生成；上限 36 只，离玩家 96 格以外的消失。真窗口里实测到
  `spawned 2 x 3507 (福球)`、`spawned 4 x 3407 (狼)`。
* **AI**：`mobs.lua` 的 `F<def>_SetAi` 登记 `actor:addAiTask<Name>(priority, …)`，引擎把任务按优先级排队，
  每刻选能运行的一个执行：闲逛 / 随机看 / 注视最近者 / 恐惧逃跑 / 跟随主人 / 跟随父母 / 讨食 / 游泳 / 躲太阳 /
  配偶 / 下蛋 / 吃草 / 近战攻击（按 `AttackAnimTicks` 与 `AttackDistance`）/ 远程攻击 / 自爆 / 坐下。
  `TargetNearest` 一类选目标任务是即时的，不占用运行中的任务。
* **战斗与掉落**：伤害经 `ArmorPunch` / `ArmorRange` 减免，带击退与仇恨（`hurt_by`）；死亡按 `DropGroup1/2` 的概率和
  `DropItem1–3` 的数量掉落，`DropExp` 给经验；动物受伤会恐慌。
* **驯服 / 繁殖 / 骑乘**：`mobTamed` 记录主人（`getTamedOwner`），`isBreedItem` / `onFeed` / `setInLove` 之后
  `getNearbyMate` 配对、`LayEggs` / 产崽走 `BabyID` 与 `GrowTime`；可骑乘的生物用 E 键骑上、R 键下来，玩家位置跟随坐骑。
* **弹射物**：弓 / 枪 / 炸弹按 `gundef.BulletID → projectiledef`（初速、重力、衰减、触发条件、破裂）飞行，命中生物或方块后
  结算伤害或爆炸（`combat::explode`，会炸坏方块并伤害范围内的生物）。
* **渲染**：生物按表列宽高与模型渲染，动作 id 100100（待机）/ 100101（走）/ 100102（跑）/ 100103（跳）/ 100105（攻击）/
  100107（受伤）/ 106（死亡）/ 111（坐下）随状态切换。
* **验证**：`cargo test --lib actor`（4 个行为测试：闲逛移动、追击攻击、掉落、繁殖）；完整套件 214 项全部通过；真窗口流程
  里生物自然生成并执行 AI，`F3101_SetAi` 一类脚本错误为 0。

### 电路方块（2027-01-01，逆向 `BlockMaterial` 的电能接口）

原版的电路全部走 `BlockMaterial` 的虚接口：`canProvidePower`、`outputWeakEnergy(world, pos, dir)`（方块给某个方向的电能）、
`outputStrongEnergy`、`onNotify`（邻居变了）、`blockTick`（计划刻到期，`BlockTickMgr`）、`onTrigger`（玩家点击）；世界层用
`World::getIndirectPowerLevelTo`（**普通立方体不导电**——"普通"= 不透明且自身不是电源，所以电能块虽然是立方体也能供电）、
`isBlockIndirectlyGettingPowered`、`getStrongestIndirectPower`（六个邻居给入的最大值，封顶 15）查询。方向顺序是原版的
`g_DirectionCoord`（-x, +x, -z, +z, -y, +y），方块 data 的位布局与原版一致（每块 4 位）。

* **`src/game/world/circuit.rs`**：`set_block_all` / `set_block_data` 把改动位置和邻居写进脏位置缓冲，每刻分轮刷新
  （一轮里每个方块只处理一次，一轮内的改动起下一轮；每刻预算 4096 次，其余留到下一刻）；计划刻队列按 (位置, 类型) 去重。
  电路引擎修改方块时借用了世界，所以钩子不直接进电路状态，而是经缓冲转交。
* **已实现的方块**（按 `blockdef.csv` 的 `Type`）：
  * 电源：电能块 415 / 1104（恒 15）、开关 724（点击翻转，data 第 3 位）、按钮 715 / 716（按下 20 / 30 刻后弹起，
    触摸按钮有生物压住时不弹起）、压力板 711–713（有生物站上时通电，每 4 / 20 刻轮询）、电能产生器 701（朝附着方向以外供电）。
  * 电线 706 / 1009：`data` 就是电平 0–15，从电源取 15、每格 -1，支持上下斜坡连接；按原版的"方向表"只给连接方向供电
    （直线只供电给两端、孤立的电线给四个水平方向……）——这张表是把原版 `BlockHardwire::outputWeakEnergy` 里的辅助函数
    放进模拟器执行、对 64 种连接 × 6 个方向逐个导出的（`tools/re/circuit_oracle.py` → `tools/re/wire_dir_connected.txt`），
    测试逐项比对。
  * 电能增幅器 702 / 703（输入侧通电后延迟 (档位 + 1) × 2 刻切换到 703，向前输出 15；点击换档；侧面有通电增幅器朝向它时
    被锁定、落回 702，即原版 `RepeaterMaterial::isPowerStateLocked`）、电能比较器 704 / 705（输入侧的电平 ≥ 两侧输入时把输入
    电平从前方输出；两侧输入按原版 `getOneSideBlockPower` 取：旁边的电线给它的电平、其它电源朝向比较器的强输出；点击切到
    随机模式：在三路输入里随机取一）。
  * 电阻 1034（`eresist`：沿一个轴导电，data 第 3 位选 z 轴，输出 = 两侧输入较大值的一半，存在 data 低 3 位）、
    运算器 1033（`arithmatic`：背面的电平 + 两侧输入，点击切到相减，结果从前方输出，封顶 15；输入侧同样能读电线 / 发射装置
    的"数量电平"）。
  * 电能信号灯 707 / 708（通电变成 708，断电 4 刻后变回 707）、门 812 / 814、活板门、窗（通电开、断电关，门的两半同步）。
  * 炸药包 834 / 835 与炸弹方块 1014–1017：通电或放下即点燃（消失并响起引信声），80 刻后 `combat::explode`（半径 4）。
  * 推拉机械臂 718 / 机械臂 719 / 范围机械臂 1023 / 1024：通电时把前方最多 13 格可推动的方块推一格，臂头以"移动的机械臂"
    841 滑出（4 刻，`Circuit::arm_offset` 给渲染层每刻的位移，到位后变成臂头 840；带容器的方块、臂头、已伸出的机械臂推不动；
    范围机械臂按电平决定伸出的格数），断电时臂头滑回，718 会把前方的方块拉回来。
  * 弹簧 842 / 844（通电时把站在上面的生物弹起）、发射装置 717 / 投掷器 720（容器 10 格，通电时把第一件物品沿朝向射出，
    箭类走弹射物；比较器 / 运算器读它的填充率：Σ(数量 / 堆叠上限) / 格数 × 14，有物品再 +1）、感应块 1032（3 格内有生物时
    朝向输出端供电 10 刻）。
  * 红外感应方块 1168（沿朝向发出最长 32 格的红外线，生物格子在线上时通电，每 10 刻轮询）、光照 / 高度 / 速度感应器
    1169–1171（每 10 刻读一次光照 / 自身高度 / 载具速度，≥ 容器里的阈值时通电；阈值与"反向"开关存在方块容器的
    `sensor` / `sensor_rever` 属性里；点击打开 `ContainerSensorValue` 面板，手持扳手 11070 点击时切换种类，与原版一致；
    速度感应器只在载具里有意义，平地上不会触发）。
* **接入**：`Engine::tick` 每刻把生物所在的格子与待测感应器的光照交给电路（压力板 / 感应块 / 弹簧 / 感应器），处理电路事件
  （`misc.click` / `misc.fuse` / `misc.explode` 音效、发射、爆炸、弹簧）；点击先按原版的"鼠标点击碰撞"列（`ClickCollide`）取方块
  ——电线、感应器这类玩家能穿过的方块也点得到——再对开关、按钮、门、比较器、增幅器、运算器走 `World::trigger_block`，
  发射装置（`GE_OPEN_CONTAINER`，baseindex 20000）与感应器（1168：22000，距离滑条；1169–1171：36000，阈值面板）打开容器界面，
  其余在创造模式挖掉。Lua 新增 `World:getBlockPowerStatus(pos)`；`ClientWorldContainer` 补上 `getSensorValue` / `setSensorValue` /
  `getIsSensorRever` / `setIsSensorRever` / `setSensorValueAndIsRever`；`ClientBackpack` 的格子接口按容器基址（储物箱 3000、
  熔炉 9000、发射装置 20000……格数 = 基址 + i）读写打开的容器，`CurMainPlayer:storeItem` / `lootItem` / `moveItem` /
  `discardItem` 与 `ClientBackpack:placeItem` 在背包与容器之间搬物品并广播 `GE_BACKPACK_CHANGE`（发射装置界面因此能放进物品、
  比较器随即读到填充率）。常量表补上二进制里注册、目录里缺的 `SENSOR_VALUE_START_INDEX`（36000）、`COLLIDER_START_INDEX` 等 14 个。
* **验证**：18 个单元测试（电源 → 电线 → 信号灯、开关 / 按钮翻转、压力板跟随生物、粘性机械臂推拉、炸药包引信、增幅器与比较器、
  门、方向表与模拟器导出的 64 × 6 真值表逐项一致、没有电路方块的世界零改动、电阻减半、运算器加减与侧面输入、增幅器锁定、
  光照 / 高度感应器、红外感应、发射装置填充率、机械臂滑动（伸出时前方先是 841 并带位移，5 刻后变 840，缩回后空气 / 拉回的方块））
  加上发射装置容器的物品搬运测试；Xvfb 真窗口流程用 `tools/circuit_exercise.lua` 在玩家旁搭好电路，`circuit_check.lua` 读回：
  电线电平 15 / 14、信号灯 708、电阻 7、光照感应器与红外感应器通电、发射装置为空时比较器无输出；`circuit_toggle.lua` 翻转开关后
  逐帧截图可见臂头从机械臂里滑出（841 带位移），到位后前方出现臂头 840；点击发射装置打开"发射器"界面，`CurMainPlayer:storeItem`
  放进 20 块石头后比较器输出 1、信号灯 708；点击光照感应器打开阈值面板，`setSensorValueAndIsRever(5, true)` 后感应器断电。
* **没有的**：引信燃烧期间显示炸弹角色；发射装置 / 储物箱界面里方块类物品的图标仍是占位（原版用 3D 模型图标 `SetModelIcon`）；
  红外线本身没有粒子效果。

### 贴图渲染阶段修掉的问题（2026-12-28）

* **地表装饰密度**：`Decoration` 的注释写明"每区块尝试次数 = 列值 / 100"，但代码直接把列值当尝试次数，
  `biomedef.csv` 里权重 300 的 `ChunkJar737` 在平原每一格都生成——旧截图里出生点周围那片青色"湖"其实是一地罐子。
  现在按注释的语义换算（浮点，保留小于 100 的权重），平原上每区块约 3 个罐子、30 丛草、几朵花。
* **三角形深度插值错位**：边函数 `edge(p,a,b)` 是顶点 c 的重心权重（`ab`/`bc`/`ca` 分别对应 c/a/b），
  `fill_tri_impl` 却把它和顶点 a 的深度配对；贴图光栅器沿用同一错位后贴图沿对角线剪切。现在属性按 (c, a, b) 顺序配对，
  `fill_tri_impl` 的深度也一并改正。

### 这一阶段修掉/补上的问题

* **启动加载 O(n²)**：`create_region` 每创建一个 region 就全量 `layout()` 一次，91 个界面 XML、
  3.4 万个 frame 的 `game_main.toc` 要 86 秒 → 改为标记 `layout_dirty` 延迟到绘制前，降到 4.9 秒（约 17 倍）。
* **着色贴图全黑**：`draw_image_tinted` 把 0..1 浮点颜色当 0..255 整数乘，所有 `stretchedge`/着色贴图画成纯黑 → 用 `to_rgba8` 换算。
* **体素世界渲染器（新增）**：`ogre::render::world` — 摄像机周围区块的表面剔除 + 画家算法 + 每像素深度缓冲
  （`fill_quad_d`，无 overdraw），按方块 id 调色的调色板 + 逐面明暗；世界绘制从 1.7 s/帧降到 ~46 ms/帧
  （`DefManager` 增加 `MoveCollide` 缓存后方块查询不再走 CSV）。
* **进入世界（新增）**：`Engine::enter_world` — 原版由原生代码完成：按描述重建世界（map/seed）、切到
  `SurviveGame`、生成主玩家、投递 `GE_LOAD_PROGRESS(-2)` / `GIE_ENTER_WORLD` / `GE_MAP_LOADED_RESULT` /
  `GE_WORLD_CHANGE` 事件链。
* **游戏内交互（新增）**：UI 没消费的点击落进世界 — 反投影出射线（`physics::raycast_blocks`），
  容器方块（箱子/熔炉/合成台）投递 `GE_OPEN_CONTAINER` 打开对应 GUI，创造模式下挖掉普通方块。
* **键盘移动（新增）**：WASD 相对镜头行走、空格跳、方向键转视角；`--keys KEY:FROM-TO` 用于脚本化测试。
* **离线登录**：`ui/mobile/login.lua` 的 `EnterGame` 跳过联网校验，直接按原版“登录成功”流程进大厅；
  `ui/mobile/offline_patch.lua` 补上原热更服务器下发、资源中缺失的几个全局函数。
  （分工原则：玩法/流程改 Lua，渲染/性能/调度/日志等底层用 Rust。）
* **修复的绑定**：`EditBox:GetText`（目录缺失，手工补）、`getMyWorldList` 返回带方法的 `WorldList` 对象、
  `UIFrameMgr:frameShow/frameHide` 接受句柄、`checkFilterString` 不再恒真、`SetTexUV` 支持精灵名、
  `Get/SetDispPosX`、`SetColor`、`getLineWidth`/`GetTotalHeight` 等 UI 方法。
* **UI 行为**：隐藏帧不再触发 `OnUpdate`（隐藏的 HUD 不再刷错误）；注册事件照原版派发给隐藏帧；
  `OnShow` 的按钮纹理与点击反馈照常。
* 空种子改为固定默认种子 `12345`（演示世界可复现，输入种子仍然有效）。

* 启动顺序与原版一致：`luascript/script.toc` → `__init__(sec, msec)` → `ui/mobile/game_start.toc`
  → `ui/mobile/game_main.toc`（大厅与游戏 HUD 的界面定义）→ `ClientMgr:gotoGame("MainMenuStage")`。
* 登录界面渲染：JPEG 背景、图集与 PNG 图标、GBK/UTF-8 中文文本、PC 与手机两种布局。
* 167 个单元测试通过（`cargo test --release --lib`，另有 2 个默认 ignored 的测试：离屏渲染自检与覆盖探针）：CSV/定义表、事件队列、世界生成、区块解码、物理、UI 布局/事件（含原版布局方言：
  标签上的尺寸属性、`id` 即 client id、无锚点容器、九宫格）、
  脚本 VM、文件系统（资源解密的真实样本向量、贴图目录回退）、渲染、字体、xxtea/md5、
  **Vorbis 解码（按钮音 + 主题曲）**、**ETC1 解码（单块向量、品牌图标颜色、三张完整图集的哈希）** 等。

## 已实现 / 未实现（如实说明）

**已实现**：`Ogre` 核心层的全部基础服务；游戏层的数据表（`csvdef`，含 GBK 表）、事件队列（`GE_*` 全部事件 id 与 body 结构）、世界/区块（生成、序列化格式、地形/矿物/生物群系）、体素物理、玩家与背包、录像/快照、账号/权限/伙伴管理器、完整的 UI 框架（Frame/Button/EditBox/Slider/ScrollFrame/FontString/Texture，锚点布局、事件、`$parent` 命名、模板、OnLoad/OnShow/OnEvent 处理器）、LuaJIT 宿主（包加载器、`.toc`、UI 处理器、线程池钩子、指令预算看门狗、`io`/`os` 经引擎文件系统）以及绑定目录里 **311 个模块 + 2 个根**（约 2,900 个方法、1,500 个变量、820 个常量）的全部名字解析；
其中脚本会调用的成员除 89 个（见"Lua API 补全"，均为无接收者 / 无数据时的探针假象）外都有实现。

**未实现或替代实现**（调用时按成员记入 `stubs:`，返回 nil，不中断脚本）：

* **游戏协议**：HTTP / WebSocket / UDP 的传输层已有（见"网络传输层"），但 RakNet 的帧格式与加密、服务器地址（原版服务器早已下线）、protobuf 消息定义（`proto_*.meta` 加密）都没有，所以登录 / 房间 / 联机 / 热更新这些 `request*` 仍然只更新本地状态或走离线分支；登录与进入世界走离线路径（见上），多人/联机大厅不可用。TLS（`https://` / `wss://`）也未接入。
* **存档字节级兼容**：区块区域文件已与原版逐字节互通（见"存档"）。未做的是 `wglobal.fb`（世界全局数据）与
  `wdesc.fb` 的写入，以及区块内容器 / 定时器 / 生物向量的映射。
* **原生加载阶段**：进世界的地形加载已是真实进度（见"地形加载"）；原版的资源后台加载线程（模型、贴图预载）没有重建，启动阶段仍由宿主投递 `GE_LOAD_PROGRESS(-1)`。
* **热更新内容**：0.53.15 的基础包是热更新之前的版本，一部分界面控件、贴图（如存档列表的部分底图、`iconNNNN` 物品图标图集）、
  常量和全局函数只存在于热更新服务器下发的文件里。`assets/ui/mobile/offline_patch.lua` 为这些缺口提供离线替身
  （缺失控件落到 `EmptyFrame`、热更新专用的全局表用"自动表"顶替、个别函数换成离线安全版本），脚本本身不改。
* **视觉效果**：方块贴图、水、方块光照与昼夜、雾、天空（云 / 太阳 / 月亮 / 星空）、骨骼模型与四套基础动作、粒子与
  天气、界面里的 3D 角色预览已实现（见"渲染"一节）。**没有的**：着色器管线（`shadercache_ogl.dat` 的密钥未知）、
  视频播放、实时阴影贴图（只有面片朝向明暗与环境光遮蔽）、动作混合与四套以外的 `SEQ_*` 动作、原版 `.ent` 粒子定义
  （特效按名字用程序化粒子代替）。
* **音频输出设备**：Linux 的 ALSA 与 PulseAudio 后端已接入（见"音频系统"），ALSA 对空设备实测可播放；沙箱里没有
  PulseAudio 服务，PulseAudio 后端只验证了连接失败时的回退路径。Windows 目前默认写入 WAV，尚无实时音频设备后端。
  部分特效（粒子、脚步声等）的音效触发点还不完整。
* **贴图格式**：PNG、JPEG 原生解码；KTX1 容器里的 **ETC1** 在引擎里直接解码（0.53.15 的 4,242 张 UI 图集都是这种格式，
`x_alpha.ktx` 的红色通道作为 alpha 合并；颜色字节顺序为 R, G, B，与 0.30.0 包里同名 PNG 精灵逐个比对验证，
见 `ogre::resource::decode_etc1`——此前按参考实现 `texture2ddecoder` 的 BGR 输出反推成了 B, G, R，整个 UI 红蓝互换）；
XML 里写的 `x.png` 不存在时自动改读同名的 `x.ktx`，`ui/mobile/textureN/` 各画质目录之间也互相回退。
WEBP / PVR / DDS 仍显示为品红占位图。
* **目录的完整性**：目录由原二进制 `tolua_*_open` 注册函数的符号化跟踪重建，少数成员跟踪不到（已手工补上脚本会调用的 `LayoutFrame.GetScale/SetScale`、`ClientGame.setOperateUI`、`ClientGame.getMainPlayer/getMainPlayerAttrib`、UI 根的 `UpdateLayout`、`ClientAccountMgr.requestEnterGame(ByOpenstring)` 等）；若脚本调用仍缺的成员，会得到 `attempt to call method 'X' (a nil value)` 并记入 `recent lua errors`。
* **模拟深度**：生物的 `addAiTask*` 任务由引擎执行（见"生物 / AI / 战斗"），但少数任务（跳到方块上、踢开、变身等）
  只映射到相近的通用行为；电路方块（见"电路方块"）里红外线没有粒子效果、速度感应器只在载具里有意义；
  语音、广告、支付、联机服务器相关的调用是带状态的离线应答（见"Lua API 补全"）。
* **平台 SDK**：广告、支付、统计、分享、语音等 SDK 调用均为空操作。

**原版脚本自带的问题**（不是移植缺陷）：`login.xml` 的 `OnLoad` 调用了资源里任何地方都没有定义的 `ImageCarouselFrame_OnLoad`，原版同样会报这个错。

## 资源版本 0.53.15（2026-12-29 更新）

`assets/` 已整体替换为 0.53.15 正式版的资源（APK：394,805,363 字节，md5 `8534b270b7ab473d11c285e05884bb6c`，
提取时剔除了广告/加固 SDK 的附件：`adx_*`、`uniplayad_*`、`gdt_plugin`、`bdxadsdk.jar`、`libjiagu*`、
`libshellx*`、`libwbsafeedit*`、`39285EFA.dex`、`com.tencent.open.config.json`、混淆名目录 `0OO00l111l1l`）。
新版本 APK 不再包含 `overseas_res/`、`texpacker.xml`、`video/`；新增了 `blueprint/`、`materials/`、
`server_lua/`、`custommodel_equip/` 等目录。0.30.0 的旧资源在 git 历史（`8c979ad`）里。
`terrgen.xml`（岩层/矿物分布）和 `csvdef/random_names.csv` 在新版本里由热更新下发，基础包没有，
仓库里保留的是 0.30.0 的同名文件。

仓库根目录的 **`libAppPlayJNI.so`** 是 0.53.15 的原版引擎（ELF64 aarch64，43 MB）——恢复原生 API 目录、
资源格式和解密逻辑的依据；`tools/elf64_*.py` 是分析它用的 ELF64 反汇编/交叉引用脚本。

### 资源混淆（`Ogre::confuse`）与解密

0.53.15 的 Lua / XML / CSV 文本和 KTX / OGG / OMOD 二进制都经过原版 `Ogre::confuse` 混淆。
静态分析 `Ogre::RawFileUpdatePkg::openFile`（0x164df70）→ `Ogre::UnConfuse`（0x165143c）→ `Ogre::confuse`（0x16505e4）
得到完整格式——`data[i] ^= KEY[i & 15]`，16 字节密钥是 `.rodata` 0x2294800 处的常量
`d6 02 08 00 f4 fe ff 3f 01 00 00 00 d0 ca 01 00`，密钥下标在 8 字节文件头之后重新从 0 开始：

| 文件头 | 载荷 | 用在 |
|---|---|---|
| `ff d9 ff d7` + 大端 4 字节原始长度 | KEY 异或后的 **zlib** 流 | lua / xml / csv / txt |
| `ff d9 ff d8` + 大端 4 字节 `limit` | 前 `limit` 字节异或（`limit` 为 0 或超出长度则整个载荷），其余明文 | ktx（只混淆 64 字节的 KTX 头）/ ogg / omod |
| `ff d9 ff d9` | 整个载荷异或 | 少量文件 |

* `tools/unconfuse.py <assets_dir>`：独立的解密脚本。仓库里的 **1,897 个文本资源已就地解密为明文**
  （1,306 lua、444 xml、144 csv、2 txt、1 bak），可以直接阅读和搜索；二进制资源保持混淆状态。
* 引擎侧 `ogre::filesystem::confuse` 实现了同一套解密（`FileSystem::open` 对数据目录、包和源目录读到的每个文件
  自动执行，没有文件头的明文原样返回），所以二进制资源无需预处理，0.30.0 的明文资源也照常工作。
  同一模块还提供 `confine_text` / `confine_binary` 用于生成测试向量。
* 之前怀疑的 `Ogre::FileManager::checkFileEncrypt`（按子路径的 16 字节异或密钥表，`addEncryptSubPath` 只被
  `ModManager::parseMod` 调用）是 **插件包** 的加密，与主资源无关。

### 本版本随之做的引擎适配

* **启动顺序**：0.53.15 打开了 `EnableDynamicLoadFile`——界面在首次用到时才由 `UIManager:InitXmlPathList` →
  `ClientMgr:parseLuaFileInXml` / `parseUIInXml` 动态加载；`game_enterLobby.toc` 在 `game_main.toc` 之前加载。
  每个 toc 分两遍加载（先全部 Lua 与 `<Script>`，再实例化 XML、跑 `OnLoad`），因为界面之间存在前向引用。
* **新控件**：`ListViewFrame`（表格视图：单元格由 Lua 数据源 `<名>_numberOfCellsInTableView` / `_tableCellSizeForIndex` /
  `_tableCellAtIndex` 创建，`dequeueCell` 回收复用，按列数排成网格，可滚动、裁剪）、`SafeEditBox` / `SafeMultiEditBox`
  （带过滤的输入框，按 EditBox 处理）。模板支持多层 `inherits` 链；节点写明 `abs_x/abs_y` 时覆盖模板的 `rel_x/rel_y`。
* **贴图**：KTX/ETC1 解码与 alpha 合并、`.png → .ktx` 回退、`ui/mobile/texture0..5/` 画质目录之间的文件回退
  （XML 引用 `texture2/`，基础包把文件分散在各个目录里）、`SetTextureMainlandOrOverseas`、`SetTexUV(0,0,0,0)` 表示整张图。
* **脚本层的 Lua 5.1 兼容**：`math.mod`。
* **脚本驱动的按钮点击**：`button:OnMouseUp()`（原版 `press_btn`）会像真实点击一样触发 `OnMouseUp` / `OnClick`。
* **补齐的原生成员**（0.53 脚本新用到，之前目录里没有）：`CurMainPlayer` 的 `getSkinID` / `getMountType` /
  `getDrivingVehicle` / `isShapeShift` / `isVehicleController` / `isGameMakerToolMode`、`WorldMgr:getFromWorldID` /
  `getBaseSettingManager`、`AccountManager` 的头像框与皮肤坑位系列、`ClientMgr:IsDevBuild` / `getMobileType` /
  `getRoomHostType`、`ModEditorMgr:requestCreateTempMapMod`、`ItemDef:getClassificationType(N)`、
  `PlayerAttrib` 的等级/经验/护甲读取、`RecordPkgMgr:isRecordVideo`、`UIActorBodyManager` 的预览模型获取等；
  `WorldDesc` 记录的 `open` 按脚本语义改为数字（0 = 未分享）。
* CSV 定义表：56 张可加载（`random_names` 保留自 0.30.0；`filterstring.csv` 在各版本里都是空文件）。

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

**GPU 压缩纹理**：0.30.0 的资源里只有 75 个 KTX，当时用 `tools/ktx_to_png.py` 全部转成了同名 PNG。
0.53.15 的 UI 图集则是清一色的 TexturePacker XML + ETC1 KTX（4,242 个 `x.ktx` / `x_alpha.ktx`，XML 里仍写 `x.png`），
这些文件**保持原样**：引擎直接解码 ETC1 并合并 alpha（见"贴图格式"），`ktx_to_png.py` 只在需要把某张图集导出成 PNG 时使用。

以下文件看起来可疑，但无法确认无用，所以**没有动**：

* `entity/110010/body.omod.r119085`、`body.omod.r119179`：像是热更新留下的旧版本，引擎里没有处理 `.rNNNNN` 后缀的逻辑；
* `overseas_res/english/fonts/heiti.ttf_1` ~ `_3`：没有被任何文件引用（其中 `heiti.ttf_3` 有 17 MB），但后缀可能是引擎的备用字体约定；
* `shadercache_ogl.dat`、`shadercache.key`、`video/login.mp4`：属于尚未移植的功能（着色器、视频），是游戏内容。

另外两类名字特殊的文件是正式资源，**没有改名**：`*.png_`（如 `productions/1000_10/10.png_`，模型里按 `10.png` 引用、文件按引擎约定带下划线）
和 `entity/100015/100015 (1).png`（`body.omod` 的材质就引用了这个名字）。

## tools/

只读地分析原二进制 / 资源的 Python 脚本（把 `.so` 当作数据，从不执行）；会写文件的只有 `ktx_to_png.py`（输出 PNG，`--replace` 时删除源 KTX）、
`gen_gbk_table.py`（生成 `src/util/gbk_table.rs`）和 `unconfuse.py`（就地解密，`--dry-run` 只列出）：

| 脚本 | 作用 |
|---|---|
| `elf_tools.py` | ELF32 读取、字符串导出、`luaL_Reg` 表恢复 |
| `elf64_disasm.py` / `elf64_callers.py` / `elf64_imm_scan.py` / `elf64_strrefs.py` | 分析 0.53.15 的 ELF64 引擎库（capstone）：反汇编函数、查调用者、扫描立即数、查字符串引用 |
| `unconfuse.py` | 解密 `Ogre::confuse` 混淆的资源文件（见"资源混淆"）|
| `tolua_trace.py` | 符号化跟踪 `tolua_XXX_open`，重建注册序列（需 capstone）|
| `gen_catalog.py` | 由跟踪结果生成 `src/lua_bindings/catalog.rs` 与 `docs/lua_api_catalog.txt` |
| `symbol_map.py` | 导出并反修饰 `libAppPlayJNI.so` 的符号，建立类 → 方法映射 |
| `lua_api_survey.py` | 静态统计脚本调用的原生 API 面 |
| `lua_api_coverage.py` | 把覆盖探针（`cargo test --release --lib probe -- --ignored --nocapture`）列出的未实现成员与脚本调用交叉比对 |
| `ui_stress_run.py` | 在运行中的引擎里依次 `pcall` 一串界面处理函数（`Xxx_OnClick`），统计 Lua 错误与桩 |
| `ui_stress_all.py` | 提取全部 `*_OnClick` 处理函数并分批调用（见上一节“UI 按钮遍历”），报告失败处理器 |
| `api_exercise.lua` | 进世界后用真实参数逐组调用原生绑定的自检脚本（`--lua-at` 执行，返回 `api-exercise: all ok`） |
| `circuit_exercise.lua` / `circuit_check.lua` / `circuit_toggle.lua` | 在玩家旁搭一片电路（电能块 → 电线 → 信号灯、电阻、发射装置 → 比较器、光照 / 红外感应器、开关 → 粘性机械臂）、读回状态、翻转开关（`--lua-at` 执行，见"电路方块"）|
| `re/verify_record.py` / `re/verify_region.py` | 用原版的 `CompressTool::decompress` / `ChunkRegionFile` 读移植写出的区块记录与区域文件（见"存档"）|
| `re/circuit_oracle.py` | 在 unicorn 里执行原版电线的方向判断函数，导出 64 × 6 的真值表 `re/wire_dir_connected.txt` |
| `re/vt.py` | 列出虚函数表的槽位、按地址打印数据与字符串引用（配合 `re/mwdis.py`）|
| `gen_gbk_table.py` | 生成 `src/util/gbk_table.rs`（GBK → Unicode）|
| `ktx_to_png.py` | 把安卓版的 KTX（ETC1）贴图转成同名 PNG（需 Pillow、numpy、texture2ddecoder）|
| `re/emu.py` | 在 unicorn 里执行 `libAppPlayJNI.so` 的原函数（aarch64），作为重写时的参照答案（需 unicorn、pyelftools）|
| `re/mwdis.py` / `re/findref.py` / `re/findcall2.py` | 反汇编函数、查地址引用 / 调用者（capstone）|
| `re/dump_terrain_ref.py` / `re/dump_noise_ref.py` / `re/oracle_chunknoise.py` / `re/oracle_surface.py` | 重新生成 `tools/ref/*.txt` 参考数据（群系图、噪声、高度场、表面层）|

用 `python3 -I tools/xxx.py …` 运行；`gen_catalog.py` 的输出已提交在工程中，正常构建不需要这些脚本，
它们运行时只读取作为数据的 `.so` / 资源文件，不执行其中任何代码。唯一的例外是 `tools/re/`：这些脚本
把 `.so` 的机器码放进 unicorn 模拟器里执行（不是在本机原生运行），用来导出参考数据。
