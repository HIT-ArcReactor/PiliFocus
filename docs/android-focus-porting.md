# PiliPlus Android 专注模式交接与迁移

本文记录当前定稿的 Android 专注模式。上游更新后，以新版源码的页面、路由和生命周期为准，把这里的规则与检查点移植到对应位置。

## 基线与最终版本

- 对照基线是此 fork 的 `b82fa250bfa014a5f741553ab34220e31eff22e6`（`feat(android-release): 加 workflow_run 兜底触发`）。本文中的“原始代码”指这个提交中的代码。基线已有的 BTR 功能、分发工作流和 Flutter 补丁属于项目原有构建链。
- 首个本地验收包是 `2.1.6-focus.2`（`versionCode 5550`），包名 `com.example.piliplus.dev`，应用名「PiliPlus dev」，ABI 为 `arm64-v8a`。新版桌面和「关于」显示「PiliFocus」，沿用同一应用 ID、签名和备份数据格式。
- 该包的文件名为 `PiliPlus-Focus-arm64-v8a-5550.apk`，SHA-256 为 `bc73d7179811b95be6733ad526e03848ff8caa649d90cf07cbb39e13027a87a8`。
- 本地定稿的源码与本文已一起保存为提交 `342f6970599af18ea672d03fb6b162c0b65db21b`。首次迁移到 `sodaa-l/PiliPlus` Android 构建分支 `5132b4ab984e82da5d59b1283dc8b31eeedfea9d` 时，保留了上游静态主题预览和新版番剧详情布局，并在对应位置接回原有专注检查。

## 行为约定

每天以手机本地时间为准，起点生效，终点解除。唯一的时段表在 [`FocusSchedule`](../lib/utils/focus_schedule.dart)。

| 时段 | 首页、Navbar 编辑、相关视频及相关连播 | 底栏动态、站内视频搜索 |
| --- | --- | --- |
| 00:00–00:30 | 开放 | 开放 |
| 00:30–08:00 | 受限 | 开放 |
| 08:00–11:00 | 受限 | 受限 |
| 11:00–13:00 | 受限 | 开放 |
| 13:00–21:30 | 受限 | 受限 |
| 21:30–次日 00:00 | 开放 | 开放 |

- `hidesVideoSearch` 与 `hidesDynamics` 共用时段，`isActive` 用于 Navbar 编辑和相关视频。`FocusSchedule.current` 在 Android 上计算当前状态，其他平台读取 `inactive`。
- 每天有五个状态切换点，分别为 `00:30`、`08:00`、`11:00`、`13:00`、`21:30`。`11:00` 恢复动态和搜索，其他限制持续到 `21:30`。晚间全部限制在 `21:30` 一次解除。
- 前台跨过边界会完整重启应用，清掉旧页面，优先进入「我的」。若「我的」未勾选，则选第一个可用导航项。过滤后没有可用导航项时，以「我的」兜底。手动冷启动按当时规则和原有默认启动页计算。
- 回到前台时补查状态。后台跨过多个边界后，按回前台时的状态一次处理。时段外按用户保存的 Navbar 勾选、顺序和相关视频开关显示，所以原本取消勾选的首页仍会保持隐藏。
- 个人动态、动态详情、设置搜索、收藏和历史记录内的局部搜索，以及分 P、合集、番剧的正常续播继续使用。站内全局搜索共用一套页面，受限时这套页面的其他搜索分类也随入口一起关闭。普通视频直链和明确的视频 ID 仍可用于打开指定视频。

## 源码改动地图

Android 桌面名称由 [`android/app/build.gradle.kts`](../android/app/build.gradle.kts) 中 `dev` 变体的 `app_name` 资源提供。Flutter 界面标题使用 `Constants.displayName`。`Constants.appName` 继续参与旧设置备份和 WebDAV 路径的识别。

### 时段、生命周期与真正的进程重启

原始代码在主界面创建时读取导航配置，Navbar 编辑提示下次启动生效。当前增加一个 Android 进程级重启入口，使主界面、导航控制器和播放器随新进程重新初始化。

1. 新增 [`lib/utils/focus_schedule.dart`](../lib/utils/focus_schedule.dart)。`at()` 根据本地钟表计算状态，`nextTransition()` 返回严格晚于当前时刻的下一个边界。跨午夜时直接算到次日 `00:30`。时段写在代码常量里。备份和持久化设置只能改变平时的偏好。
2. 新增 [`lib/services/focus_restart.dart`](../lib/services/focus_restart.dart)。这是 App 级 `WidgetsBindingObserver`，能覆盖主界面、设置页和播放器。只在 `AppLifecycleState.resumed` 时挂一个单次 `Timer`，退到后台取消。每次回前台、定时器触发或收到 `clockChanged` 时重新计算。只有当前状态与本进程启动时的状态不同才请求重启，重复回调共用正在进行的重启。
3. [`lib/main.dart`](../lib/main.dart) 在 `GStorage` 初始化后启动 Android 监听。重启准备期间，根组件用 `ModalBarrier` 和 `ExcludeFocus` 遮住旧页面并挡住操作。准备或通道调用报错时会显示重试按钮。完整重启会中断当时的前台播放。
4. [`lib/utils/storage.dart`](../lib/utils/storage.dart) 跟踪 `importAllJsonSettings()` 的未完成操作，涵盖本地导入和调用同一方法的 WebDAV 恢复。`flushForRestart()` 等待已登记的导入结束，并刷新 Hive 盒子的待写数据。重启请求前还会复查是否仍在前台、时段状态是否仍有变化。常规时段检查只读内存中的规则与当前时间，磁盘刷新发生在准备重启时。
5. [`MainActivity.kt`](../android/app/src/main/kotlin/com/example/piliplus/MainActivity.kt) 保留 `AudioServiceActivity` 的初始化与清理，新增 `piliplus/focus_restart` 方法通道。`restart` 启动私有重启 Activity，传入当前进程 PID 和 Binder。`consumeFocusRestart` 读取并移除一次性启动标记。Activity 在 `onStart` 注册系统改时间和改时区广播，在 `onStop` 注销，收到后通过 `clockChanged` 通知 Dart。Android 13 及以上的动态接收器以 `RECEIVER_NOT_EXPORTED` 注册。
6. 新增 [`FocusRestartActivity.kt`](../android/app/src/main/kotlin/com/example/piliplus/FocusRestartActivity.kt)，在 [`AndroidManifest.xml`](../android/app/src/main/AndroidManifest.xml) 声明为 `exported=false`，运行在独立的 `:focus_restart` 进程。它监听旧进程的 Binder 死亡，结束旧进程后用 `Intent.makeRestartActivityTask` 从干净的任务栈启动 `MainActivity`，并传回一次性标记。若重启页已退到后台，会等待它恢复前台再拉起主界面。

迁移时，把监听器放在 App 级入口。原有 `MainApp` 页面观察器可能在跳去设置或详情页时注销。Android 新版本若调整 Flutter 引擎来源、启动 Activity 或音频服务集成，重新核对方法通道注册和私有重启 Activity 的整个启动过程。

### 首页、动态与 Navbar 编辑

- [`lib/pages/main/controller.dart`](../lib/pages/main/controller.dart) 的 `setNavBarConfig()` 仍从 `SettingBoxKey.navBarSort` 取原始勾选和排序，再临时过滤 `NavigationBarType.home` 和 `.dynamics`。这个列表同时用于创建页面控制器和绘制底栏、侧栏。`setIndex()` 在实际切页时也检查时段。自动重启标记只影响这次启动的默认选项。
- [`lib/router/app_pages.dart`](../lib/router/app_pages.dart) 给 `/home`、`/hot`、`/dynamics` 的独立路由加状态检查。限制在创建对应页面之前生效。主题设置中的 [`ColorSelectPage`](../lib/pages/setting/pages/color_select.dart) 单独嵌了 `HomePage`，也要在首页受限时换成提示。
- [`lib/pages/setting/models/style_settings.dart`](../lib/pages/setting/models/style_settings.dart) 在专注时段移除「Navbar编辑」条目，并在点击回调中再次检查。设置搜索读取同一个 `styleSettings`，所以无需改写 [`SettingsSearchPage`](../lib/pages/settings_search/view.dart) 的搜索逻辑。
- [`lib/pages/setting/pages/bar_set.dart`](../lib/pages/setting/pages/bar_set.dart) 在编辑页显示和 `saveEdit()`、`onReset()` 执行前检查 `key == SettingBoxKey.navBarSort && FocusSchedule.current.isActive`。这个编辑器还服务于「首页标签页」，后者使用 `tabBarSort`，沿用原编辑行为。
- 本地备份导入、WebDAV 恢复或重置设置都可以更新原始偏好。有效导航仍从过滤后的列表生成。用启动页选项选中首页或动态时，受限时段同样按过滤后的列表选页。

### 相关视频与自动连播

- 原版开关 `SettingBoxKey.showRelatedVideo` 仍由 [`extra_settings.dart`](../lib/pages/setting/models/extra_settings.dart) 定义。通过 [`SetSwitchItem`](../lib/pages/setting/widgets/switch_item.dart) 针对这一键显示关闭、禁用开关和整行点击，同时在 `switchChange()` 中保护实际写入。外观之外的设置搜索使用相同的设置组件。
- [`PlPlayerController`](../lib/plugin/pl_player/controller.dart) 保留原来缓存用户偏好的方式，把 `showRelatedVideo` 改为动态读取有效状态。它等价于 `!FocusSchedule.current.isActive && _showRelatedVideo`。竖屏简介下的推荐列表和横屏的「相关视频」标签继续走原有的 [`VideoDetailController`](../lib/pages/video/controller.dart) 与 [`VideoDetailPageV`](../lib/pages/video/view.dart) 条件。
- [`RelatedController.customGetData()`](../lib/pages/video/related/controller.dart) 在网络请求之前和异步返回之后各检查一次。受限时返回空结果，已经发出的请求即使跨过边界返回，也无法重新填充推荐列表。
- [`UgcIntroController.playRelated()`](../lib/pages/video/introduction/ugc/controller.dart) 在真正跳到相关视频前检查控制器是否已经关闭，以及有效的 `showRelatedVideo`。这里会从 `.whenComplete(playRelated)` 再次进入，因此要在回调执行时读当前时段。保留 `nextPlay()` 中原有的分 P、合集和选定列表逻辑，限制的是用推荐结果给队列接下一条。

### 应用内视频搜索

搜索入口与动态共用同一条时段规则。迁移时覆盖可见入口和实际打开搜索的路径，两者共享 `hidesVideoSearch`。

| 入口 | 实现位置 |
| --- | --- |
| 「我的」顶部搜索、侧栏搜索 | [`mine/view.dart`](../lib/pages/mine/view.dart) 和 [`main/view.dart`](../lib/pages/main/view.dart) 条件隐藏搜索按钮，保留消息和头像。首页里的搜索框随首页一起隐藏。 |
| 搜索页、搜索结果、热搜榜 | [`app_pages.dart`](../lib/router/app_pages.dart) 在创建 `/search`、`/searchResult`、`/searchTrending` 的页面之前检查。 |
| 搜索链接、系统搜索快捷方式 | [`app_scheme.dart`](../lib/utils/app_scheme.dart) 拦截 `bilibili://search`、`bilibili://stardust-search` 及应用识别的 `search.bilibili.com` 链接，也检查传给其 WebView 跳转方法的搜索 URL。受限时把链接标为已处理，以免按原逻辑回退到浏览器。 |
| 长按选中文字 | [`selectable_region_ext.dart`](../lib/utils/extension/selectable_region_ext.dart) 隐藏「站内搜索」，保留链接的「打开」。直播付费留言用独立菜单 [`live_menu_helper.dart`](../lib/common/widgets/context_menu/live_menu_helper.dart)，共享导入位于 [`superchat_card.dart`](../lib/pages/live_room/superchat/superchat_card.dart)。 |
| 动态话题、评论关键词 | [`rich_node_panel.dart`](../lib/pages/dynamics/widgets/rich_node_panel.dart) 和 [`reply_item_grpc.dart`](../lib/pages/video/reply/widgets/reply_item_grpc.dart) 把会打开搜索结果的链接渲染成普通文本。个人动态和评论本身仍可读。 |
| 视频、番剧简介标签 | [`ugc/view.dart`](../lib/pages/video/introduction/ugc/view.dart) 和 [`pgc/widgets/intro_detail.dart`](../lib/pages/video/introduction/pgc/widgets/intro_detail.dart) 移除会触发搜索的点击回调，保留标签文本、长按复制，以及音乐和话题详情的直接跳转。共用 [`SearchText`](../lib/pages/search/widgets/search_text.dart) 在无点击回调时不注册点击手势。 |

Android 桌面搜索项来自原有 [`shortcuts.xml`](../android/app/src/main/res/xml-v25/shortcuts.xml)。系统仍可能显示这个静态项，点按后会由上述链接处理挡住。专注限制的范围是本 APK 的原生页面和已接入的链接。用户有权改手机时间或时区、换装其他客户端或在外部浏览器搜索时，仍可能绕过。

### PiliFocus 下载与更新

Android 的 Source Code 链接使用 `HIT-ArcReactor/PiliFocus`。应用内手动和自动检查更新读取该仓库的正式 Release，按 APK 文件名携带的构建号比较，筛选 `pilifocus-<上游SHA前12位>-<专注提交前12位>` 标签和同一 Release 的 ARM64 下载地址。调度流程在发布前核对包名、签名和构建号。这样版本比较与 GitHub Release 的创建时间无关。

## 上游更新后怎么迁移

1. 记录旧的定稿源码和新上游 SHA。从新版本定位时段状态、导航列表生成、设置编辑器、播放器推荐请求和连播的实际入口，再逐项移植。直接套用旧补丁之后也要检查上述入口是否已换位置。
2. 验证仍只有一个时段表，Navbar 与播放器的保存偏好仍由原来的设置键管理。检查 `00:30` 开始、`21:30` 结束、`11:00` 到 `13:00` 搜索开放，以及午夜到下一个边界的计算。
3. 搜索新版源码中新增的 `HomePage`、`DynamicsPage`、`navBarSort`、`showRelatedVideo`、`playRelated`、`relatedVideoList`、`/search`、`/searchResult` 和 `search.bilibili.com` 引用。新路由、主题预览、独立菜单、分享链接和异步回调都可能成为新的入口。
4. 如果新版更改了首页控制器、播放器布局或缓存模型，确认过滤后的导航列表、选中页索引和页面数量一致，相关视频的竖屏、横屏、请求和推荐续播都读取当前有效状态。迁移后保留个人动态、局部搜索和正常续播的入口。
5. 用下面的构建和验收项出一份同包名的 ARM64 测试包。记录新基线、构建号、APK 路径、签名是否一致，以及实际完成的真机检查。

## 构建和验收

### 构建

- 优先读取新版 [`.fvmrc`](../.fvmrc)、[`pubspec.yaml`](../pubspec.yaml)、[Gradle Wrapper](../android/gradle/wrapper/gradle-wrapper.properties) 和 [Android 构建设置](../android/app/build.gradle.kts)。本次工具链为 Flutter `3.47.7`、Dart `3.13.5`、JDK `17`、Gradle `9.5.0`、AGP `9.1.0`、Kotlin `2.4.0`。App 的 `compileSdk` 和 `targetSdk` 均为 `37`，Google 的 SDK 包名为 `platforms;android-37.0`。部分 Flutter 插件用 API 36，另需 Build Tools `36.0.0`、Flutter 指定的 NDK `28.2.13676358`、命令行工具、Platform Tools，以及构建时解析到的 CMake `3.22.1`。
- 按仓库的 [Android 补丁脚本](../lib/scripts/patch.ps1) 对相应版本的 Flutter SDK 和锁定的 `material_ui` 应用补丁，再编译。老脚本默认操作用户目录的 Pub 缓存，并配置 Git 全局身份。自定义 `PUB_CACHE` 时，按脚本的 Android 补丁清单把补丁应用到指定缓存，避免操作全局配置。Flutter 依赖使用 `flutter pub get --enforce-lockfile` 解析。
- 本机构建可将编译工具、Pub 和 Gradle 缓存及构建副本集中放在自选的 SDK 目录。复用上次构建的 Android 签名配置和测试密钥，保持 `dev` 包名，版本号使用大于上一测试 APK 的整数。上次使用 Gradle `-bin` 发行包只改变了本机的构建副本。项目的 Android 构建使用命令行组件即可完成。
- 在构建前从原始仓库获取源码 SHA 和构建时间。准备好 `BUILD_NAME`、`BUILD_NUMBER`、`COMMIT_HASH`、`BUILD_TIME`（Unix 秒），切到已应用补丁且包含最新专注源码的构建目录后运行下列命令。

```sh
flutter build apk --release --target-platform android-arm64 --split-per-abi \
  --android-project-arg dev=1 --no-pub \
  --build-name="$BUILD_NAME" --build-number="$BUILD_NUMBER" \
  --dart-define="pili.name=$BUILD_NAME" --dart-define="pili.code=$BUILD_NUMBER" \
  --dart-define="pili.hash=$COMMIT_HASH" --dart-define="pili.time=$BUILD_TIME"
```

生成文件为 `build/app/outputs/flutter-apk/app-arm64-v8a-release.apk`。用 `apksigner verify --print-certs` 检查签名并与上版证书指纹比较，用 `aapt dump badging` 核对包名、递增的 `versionCode` 和唯一的 `arm64-v8a` ABI。

### 验收清单

- [ ] **时间边界**。用 `FocusSchedule.at()` 和 `nextTransition()` 核对全天 1,440 分钟、五个切换点及跨午夜。冷启动、前台等待到点、切到后台跨时段再回来都要检查。
- [ ] **重启**。到点时分别停留在动态、视频搜索结果、播放器和设置页。每次应只启动一次，回到「我的」或可用兜底页，返回键无法带回旧页面。重点核实 `21:30` 一次恢复所有入口。
- [ ] **导航和偏好**。在竖屏和横屏分别看底栏、侧栏及主题预览。尝试用设置搜索、提前打开的 Navbar 编辑页和备份导入恢复受限项。确认已保存的顺序、勾选和相关视频偏好在结束后重新生效。「首页标签页」仍可单独编辑。
- [ ] **视频搜索**。受限时检查「我的」、侧栏、搜索结果、热搜、动态或评论关键词、视频标签、长按选文字、桌面搜索快捷方式和搜索链接。`11:00–13:00` 应恢复全局搜索。个人动态、设置搜索、历史和收藏的局部搜索可用。
- [ ] **播放器**。分别用竖屏和横屏打开普通视频，验证相关列表和标签。在开启自动连播的偏好下让视频播完，确认不会跳到相关视频。另试已有分 P、合集或番剧的下一集，验证正常续播路径。
- [ ] **升级安装**。用新版覆盖上一测试包，确认旧设置和登录状态可读取。记录手机型号、系统版本、测试时段和结果。

交接时已完成最终源码的全天时段检查、Android release 编译、APK 签名验证和 ABI 检查。用户在加视频搜索限制前反馈旧版功能基本正常。最终 APK 中新加的视频搜索限制留给真机复测。
