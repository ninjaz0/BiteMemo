# 食光记 Android / BiteMemo

原生 Android 版食光记，英文/代码名 BiteMemo，包名 `com.yuxuanwu.bitememo`。技术栈为 Kotlin、Jetpack Compose、Material 3、Room、WorkManager、Biometric、Glance Widget 和 kotlinx.serialization。

## 功能范围

- 三 Tab：转盘、统计、历史，设置入口在右上角。
- 默认转盘：大吃、正常、eco；支持自定义转盘、选项、启停、图片、权重与避重逻辑。
- 转盘 Canvas 动画，结果 BottomSheet，确认后写入历史；“再看看呢”不会保存。
- 历史搜索与筛选，详情页可编辑金额、币种、餐照、备注、评分、标签。
- 统计支持日/周/月/年/自定义/全部、总金额、次数、均价、最常吃、eco 次数、币种分布、上期对比、趋势图、周/月/季度预算、待补金额和批量补录。
- Frankfurter 汇率自动缓存，支持手动汇率覆盖；记录保留原币金额、统计币种、汇率快照。
- JSON 备份导入/导出与 iOS `BackupPayload schemaVersion = 1` 对齐；历史 ZIP 包包含 PDF、CSV、JSON 和图片目录。
- Android 能力：Biometric 隐私锁、Glance 今日转盘 Widget、动态快捷方式、摇一摇开转、`bitememo://wheel|stats|history|spin` 深链。

## 构建

```sh
cd android
./gradlew :app:assembleDebug
./gradlew :app:testDebugUnitTest
./gradlew :app:assembleDebugAndroidTest
./gradlew :app:connectedDebugAndroidTest
./gradlew :app:assembleRelease
./gradlew :app:bundleRelease
```

本机已验证以上命令可通过，并在 API 36 AVD `bitememo_api36` 上跑通 connected instrumentation tests。若新机器没有 SDK，请安装 Android SDK 36、Build Tools 36.0.0、Platform Tools、Android Emulator 和 API 36 system image，或用 Android Studio 打开本目录后同步。

一次性完整验收命令：

```sh
./gradlew :app:lintDebug :app:assembleDebug :app:testDebugUnitTest :app:assembleDebugAndroidTest :app:connectedDebugAndroidTest :app:bundleRelease --no-daemon
```

## 签名

本地未提供正式 keystore 时，Release 会使用 debug 签名以便验证 R8、资源压缩和 AAB 打包。正式上架前设置以下环境变量：

```sh
export BITEMEMO_KEYSTORE=/absolute/path/release.keystore
export BITEMEMO_KEYSTORE_PASSWORD=...
export BITEMEMO_KEY_ALIAS=bitememo
export BITEMEMO_KEY_PASSWORD=...
./gradlew :app:bundleRelease
```

## 数据与隐私

- Room 数据库保存结构化数据，图片保存到 app-private `files/images/`。
- 不做账号系统，不接 Google Drive/Firebase 自动同步。
- 网络只用于 Frankfurter 汇率请求，请求内容为币种代码。
- 图片选择使用系统 Photo Picker，不申请广泛外部存储权限。
- 导入导出通过 Storage Access Framework 或系统 ShareSheet，由用户主动选择文件位置。

## 上架检查

- 更新 `versionCode` 和 `versionName`。
- 用正式 keystore 生成 `app-release.aab`。
- 真机验证 Android 8、Android 12、Android 16 核心流程；当前已完成 Android 16/API 36 模拟器验证。
- 检查通知权限授权/拒绝、Biometric 成功/取消/失败、Widget 点击、快捷方式、摇一摇、无网络汇率降级。
- 在 Play Console 填写本地存储、汇率网络请求、通知和备份导出说明。
