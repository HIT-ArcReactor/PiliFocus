# PiliFocus

PiliFocus 是 PiliPlus BTR 的 Android 专注版。它按手机本地时间收起容易分心的入口，适合在专注时通过收藏、历史记录或视频直链打开已选好的内容。

[下载最新 ARM64 APK](https://github.com/HIT-ArcReactor/PiliFocus/releases/latest) · [查看构建状态](https://github.com/HIT-ArcReactor/PiliFocus/actions/workflows/pilifocus-android.yml)

## 安装与更新

在 Release 中选择 `PiliFocus-<构建号>-arm64-v8a.apk`。安装后，桌面和「关于」显示 **PiliFocus**。应用 ID 为 `com.example.piliplus.dev`，在同一签名的旧专注版上可直接覆盖安装，保留原有数据。

在 **设置 → 关于 → 当前版本** 可以手动检查更新。开启自动检查后，启动应用时也会比较本仓库发布的构建号。

## 默认专注时段

| 每天按手机本地时间 | 限制 |
| --- | --- |
| 00:30–21:30 | 隐藏「首页」，锁住 Navbar 编辑，关闭相关视频及其自动连播 |
| 08:00–11:00、13:00–21:30 | 隐藏底栏「动态」和应用内视频搜索 |

前台跨过时段切换点时，应用会自动重启，当前播放也会中断。个人动态、设置搜索和已有播放列表的正常续播可继续使用。Android 桌面搜索快捷方式可能仍会显示，受限时段点击后会拦截。

## 自动构建与维护

GitHub Actions 每天新加坡时间 **23:23** 检查 [sodaa-l/PiliPlus 的 Android 构建分支](https://github.com/sodaa-l/PiliPlus/tree/btr-android-build)，套用独立的专注提交，检查时段与入口，再编译、签名和验证 ARM64 APK。相同源码组合会跳过。出现冲突或构建失败时，上一份 Release 继续可用，原因可在 Actions 日志中查看。

[自动构建维护说明](docs/pilifocus-automation.md) · [专注模式移植说明](https://github.com/HIT-ArcReactor/PiliFocus/blob/codex/android-focus-v2/docs/android-focus-porting.md)

## 来源与许可

本项目基于 [sodaa-l/PiliPlus](https://github.com/sodaa-l/PiliPlus)、[PiliPlus](https://github.com/bggRGjQaUbCoE/PiliPlus) 和 BTR 的贡献。原有 [NOTICE](NOTICE)、[GPL-3.0 许可证](LICENSE)、[上游说明](README-upstream.md) 和 [BTR 说明](README-BTR.md) 随仓库保留。
