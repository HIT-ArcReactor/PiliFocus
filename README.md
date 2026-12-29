# PiliFocus

[下载 Android arm64-v8a](https://github.com/HIT-ArcReactor/PiliFocus/releases) · [构建记录](https://github.com/HIT-ArcReactor/PiliFocus/actions/workflows/focus.yml)

基于 [sodaa-l/PiliPlus](https://github.com/sodaa-l/PiliPlus) 的个人专注版，保留上游许可与署名。应用 ID 为 `com.hitarcreactor.pilifocus`。

- 手机本地时间 09:00（含）至 21:00（不含）只显示「我的」，隐藏视频相关推荐。设置 → 外观设置 → 专注时段允许视频搜索，仅在本次运行中生效。
- 其他时间显示首页（仅热门）、动态和我的，恢复搜索和相关推荐。导入配置不会覆盖这些规则。
- 在设置 → 关于 → 当前版本检查本仓库的正式版及预发布版。

## 发布流程

GitHub Actions 每天 UTC 12:37 调度，仅在 UTC 纪元偶数日检查上游，跨月保持两天一次。按发布时间选择最新公开 Release，包含预发布版。上游未发版的提交不参与同步。已合入且已发布相同来源的版本会跳过编译。手动运行时可勾选 `rebuild` 强制重建。

1. 从默认分支 `apk-pipeline` 合并上游发布标签指向的提交。保留本仓库的 `.github/` 和 `README.md`，用 `.github/focus-base` 记录上次合入的上游提交。其他文件遇到合并冲突、上游历史回退或关键专注规则检查失败时停止。
2. 在 GitHub 托管环境复现候选提交，仅编译 Android arm64-v8a。独立发布任务再次核对提交、包名、版本号和架构，用仓库 Secret 签名并验证 APK。
3. 验证成功且远端分支没有其他新提交时，快进默认分支，再以同一提交创建 Release。发布状态跟随上游。构建号为工作流运行编号加 10000，覆盖安装需保留同一签名。
4. 如果分支已推进但 APK 发布失败，下次检查会重试缺失的发布。上游大幅改动时可能需要人工解决冲突或调整功能检查。
