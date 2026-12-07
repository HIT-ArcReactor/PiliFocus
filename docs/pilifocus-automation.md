# PiliFocus 维护与构建

专注版发布源是本仓库的 [Releases](https://github.com/HIT-ArcReactor/PiliFocus/releases)。Android 应用内检查更新使用同一来源。

- `apk-pipeline` 是默认分支，存放专注版 Actions 和检查脚本。
- `codex/android-focus-search` 的分支顶端是一个完整的专注提交。每次构建会把该提交应用到 `sodaa-l/PiliPlus` 的 `btr-android-build`，该分支承载原 APK 流程选中的 Android 源码。
- `codex/focus-tested-5550` 保存手机测试包 5550 对应的原始专注源码和交接文档。移植规则在 [专注模式交接与迁移](https://github.com/HIT-ArcReactor/PiliFocus/blob/codex/android-focus-search/docs/android-focus-porting.md)。

## 日常更新

每天新加坡时间 23:23 检查一次。也可以在 [Actions](https://github.com/HIT-ArcReactor/PiliFocus/actions/workflows/pilifocus-android.yml) 手动运行，勾选 `build_only` 可做云端编译验证。若上游提交和专注提交的组合已经发布，则跳过。

候选源码先在只读权限的构建任务里运行时段、入口和更新协议检查，再编译 `arm64-v8a` APK。发布任务使用仓库加密 Secret `PILIFOCUS_ANDROID_KEYSTORE` 对候选包签名，核对显示名称 `PiliFocus`、包名 `com.example.piliplus.dev`、构建号、ABI 和上一版的证书指纹。签名步骤才读取密钥，密钥留在受保护的 Secret 中。草稿仅在 APK 和 `build-info.json` 都上传成功后才发布。

## 构建失败时

Actions 日志会指出冲突或失败步骤。上一次成功的 Release 继续可用。遇到冲突时，在最新上游源码上重做专注提交，保留原有功能与交接文档，再更新 `codex/android-focus-search` 供工作流使用。实际需要跟进的上游提交与专注提交可从日志和 `build-info.json` 查询。

工作流以该分支的顶端提交为补丁。维护时应将全部专注改动放在同一个提交里。保持同一签名密钥和 `dev` 包名，才能在手机上覆盖安装。
