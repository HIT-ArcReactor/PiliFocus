# PiliFocus

[下载 Android arm64-v8a](https://github.com/HIT-ArcReactor/PiliFocus/releases) · [构建记录](https://github.com/HIT-ArcReactor/PiliFocus/actions/workflows/focus.yml)

基于 [sodaa-l/PiliPlus](https://github.com/sodaa-l/PiliPlus) 的个人专注版，保留上游许可与署名。应用 ID 为 `com.hitarcreactor.pilifocus`。

- 手机本地时间 09:00（含）至 21:00（不含）只显示「我的」，隐藏视频相关推荐。设置 → 外观设置 → 专注时段允许视频搜索，仅在本次运行中生效。
- 其他时间显示首页（仅热门）、动态和我的，恢复搜索和相关推荐。导入配置不会覆盖这些规则。
- 在设置 → 关于 → 当前版本检查本仓库的正式版及预发布版。

## 发布流程

默认分支包含首版上游源码和定制。Actions 每天 UTC 12:37 调度，仅在 UTC 纪元偶数日查询最新公开 Release，包括预发布。已发布的来源会跳过。手动运行可重新构建。源码基线为 `ecf97eec9082ed24f2ca2c8edb49716a9d588f97`，流水线将本分支相对基线的 android 和 lib 变更三方应用到最新发布标签，冲突即停止。后续上游源码提交见各版发布说明，默认分支不会被自动覆盖。

仅在独立发布任务读取签名 Secret。构建号为工作流运行编号加 10000。仅分发 arm64-v8a APK。使用个人调试证书，覆盖安装须保留同一密钥。
