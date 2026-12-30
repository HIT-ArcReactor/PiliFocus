# PiliFocus

[下载 Android arm64-v8a](https://github.com/HIT-ArcReactor/PiliFocus/releases) · [构建记录](https://github.com/HIT-ArcReactor/PiliFocus/actions/workflows/focus.yml)

基于 [sodaa-l/PiliPlus](https://github.com/sodaa-l/PiliPlus) 的个人专注版，保留上游许可与署名。应用 ID 为 `com.hitarcreactor.pilifocus`。

## 1. 每日专注模式

按手机本地时间切换。00:30 开始专注，21:30 结束。普通时段跨越午夜，直到次日 00:30。

| 页面或功能 | 专注时段 | 普通时段 |
| --- | --- | --- |
| 主界面 | 仅「我的」，隐藏底栏与侧栏 | 首页、动态、我的 |
| 首页 | 隐藏 | 仅热门视频列表 |
| 视频搜索 | 默认隐藏，可临时开启 | 显示 |
| 视频详情 | 隐藏相关推荐，停止相关视频连播 | 显示相关推荐 |

### 1.1 跨时段检测与重启

前台运行时进入专注时段会自动重启并回到「我的」，当前播放和未保存的操作会中断。应用在后台时不会主动弹到前台。若返回时仍处于新一轮专注时段，会补执行一次重启。专注时段内冷启动不会反复重启。21:30 直接恢复普通界面。

- 时间计算
  - [focus_schedule.dart](lib/utils/focus_schedule.dart) 新增 `FocusSchedule.at`、`_sessionAt`、`takeRestart` 和 `nextTick`，判断时段、区分日期并防止重复重启。
  - [focus_policy.dart](lib/utils/focus_policy.dart) 新增 `FocusPolicy.start`、`at`、`_refresh` 和 `_restart`，在整分钟和恢复前台时检查。
  - [main.dart](lib/main.dart) 在 `main` 中统一启动检测，兼容错误日志开启和关闭两条路径。
- Android 重启
  - [storage.dart](lib/utils/storage.dart) 新增 `flushForRestart`，重启前尝试写出本地数据。
  - [MainActivity.kt](android/app/src/main/kotlin/com/example/piliplus/MainActivity.kt) 在 `onCreate` 注册重启请求，新增 `onResume`、`onPause`、`onDestroy` 管理前台状态和通道。
  - [FocusRestartActivity.kt](android/app/src/main/kotlin/com/example/piliplus/FocusRestartActivity.kt) 新增 `onCreate`，通过 [AndroidManifest.xml](android/app/src/main/AndroidManifest.xml) 注册的私有进程重新启动主界面。

### 1.2 页面、搜索和播放

- 主界面
  - [主页面](lib/pages/main/view.dart) 新增 `_normalLayout`，由 `build` 在普通布局和「我的」之间切换。
  - [主导航](lib/pages/main/controller.dart) 的 `setNavBarConfig` 和 [首页](lib/pages/home/controller.dart) 的 `setTabConfig` 固定可用页面和标签。
- 搜索
  - 「设置 → 外观设置 → 专注时段允许视频搜索」仅本次运行有效。切到后台再回来保留，重新启动后关闭。
  - [外观设置](lib/pages/setting/models/style_settings.dart) 增加临时开关，移除「首页标签页」和「Navbar编辑」。[我的](lib/pages/mine/view.dart) 控制搜索按钮，[路由](lib/router/app_pages.dart) 新增 `_guard` 限制直达链接。
- 播放
  - [播放器](lib/plugin/pl_player/controller.dart) 的 `showRelatedVideo` 按时段判断，[视频详情](lib/pages/video/view.dart) 同步更新横竖屏布局，[连播控制](lib/pages/video/introduction/ugc/controller.dart) 的 `playRelated` 阻止专注时段内的相关推荐连播。

## 2. 热门列表与预设导入

- [其他设置](lib/pages/setting/models/extra_settings.dart) 移除「显示热门推荐」。[热门页面](lib/pages/hot/view.dart) 删除 `_buildEntranceItem`，去掉排行榜、每周必看、入站必刷三个入口，保留热门视频。
- [播放设置](lib/pages/setting/models/play_settings.dart) 移除相关视频开关。[偏好读取](lib/utils/storage_pref.dart) 删除 `showHotRcmd` 和 `showRelatedVideo` 两个读取器，旧配置不再生效。
- [配置包](lib/utils/config_archive.dart) 和 [WebDAV](lib/pages/webdav/webdav.dart) 共用 [storage.dart](lib/utils/storage.dart) 的 `importAllJsonSettings`，过滤热门推荐、视频推荐、主导航排序和首页标签排序。其余设置按原流程导入。

## 3. 关于与更新

- 「设置 → 关于 → 当前版本」通过 [update.dart](lib/utils/update.dart) 的 `checkUpdate` 检查本仓库正式版和预发布版，按构建号判断更新。
- [constants.dart](lib/common/constants.dart) 和 [api.dart](lib/http/api.dart) 指向本仓库。[Android 构建配置](android/app/build.gradle.kts) 和 [应用名称](android/app/src/main/res/values/string.xml) 定义独立安装标识与名称。

## 4. 上游同步与发布

- [.github/focus-sync.sh](.github/focus-sync.sh) 的 `require` 检查合并后的专注规则和导入限制。
- [focus.yml](.github/workflows/focus.yml) 在云端运行 [时段测试](test/focus_schedule_check.dart) 的 `main`，覆盖全天 1,440 个分钟点、跨日、后台恢复、冷启动和重复事件。

GitHub Actions 每天 UTC 12:37 调度，仅在 UTC 纪元偶数日检查上游，跨月保持两天一次。按发布时间选择最新公开 Release，包含预发布版。上游未发版的提交不参与同步。已合入且已发布相同来源的版本会跳过编译。手动运行时可勾选 `rebuild` 强制重建。

1. 从默认分支 `apk-pipeline` 合并上游发布标签指向的提交。保留本仓库的 `.github/` 和 `README.md`，用 `.github/focus-base` 记录上次合入的上游提交。其他文件遇到合并冲突、上游历史回退或关键专注规则检查失败时停止。
2. 在 GitHub 托管环境复现候选提交，仅编译 Android arm64-v8a。独立发布任务再次核对提交、包名、版本号和架构，用仓库 Secret 签名并验证 APK。
3. 验证成功且远端分支没有其他新提交时，快进默认分支，再以同一提交创建 Release。发布状态跟随上游。构建号为工作流运行编号加 10000，覆盖安装需保留同一签名。
4. 如果分支已推进但 APK 发布失败，下次检查会重试缺失的发布。上游大幅改动时可能需要人工解决冲突或调整功能检查。
