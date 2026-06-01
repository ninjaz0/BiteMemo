# 食光记 / BiteMemo

食光记是我做给自己的一个吃饭记录工具。它的英文名和代码名叫 **BiteMemo**。

我想解决的是一个很日常、但每天都会出现的小问题：今天吃什么？吃完之后，又能不能顺手把这一餐、这张照片、这笔花费和当时的心情留下来。它不是健身饮食 App，也不是严肃记账软件，更像一个带转盘的饮食日记。

转一下，决定一餐。吃完了，记一笔。时间久了，就能看到自己的口味、预算和生活节奏。

## 我想做成什么样

- **转盘决定吃什么**：默认有大吃、正常、eco 三个转盘，也可以自己新建转盘、加食物、设图片、调权重和避重天数。
- **记录每一餐**：确认“就这个了！”之后会写入历史，可以补金额、币种、餐照、备注、评分和标签。
- **看见自己的饮食节奏**：统计页支持日、周、月、年、自定义和全部周期，能看总金额、次数、均价、最常吃、eco 次数、币种分布、预算进度和待补金额。
- **多货币友好**：记录可以保留原始币种和金额，并用 Frankfurter 汇率自动换算到统计币种；也支持手动汇率覆盖。
- **历史可以带走**：支持完整 JSON 备份导入导出，也支持一键导出历史 ZIP 包，里面包含 PDF、CSV、JSON 和图片。
- **更像系统原生 App**：iOS 端保留白底、系统蓝、分组表单和原生 Tab 的感觉；Android 端用 Material 3，而不是照搬 iOS。

## 已经有的版本

这个仓库目前包含两套原生客户端：

- `BiteMemo/`：iOS App，SwiftUI + SwiftData，中文显示名为“食光记”。
- `android/`：Android App，Kotlin + Jetpack Compose + Material 3 + Room，中文显示名同样为“食光记”。
- `Shared/`：iOS App 与 Widget 共用的数据快照代码。
- `scripts/`：Xcode 工程生成脚本。

代码、Bundle ID、包名和深链统一使用 `BiteMemo` / `bitememo`：

- iOS Bundle ID：`com.yuxuanwu.bitememo`
- Android package：`com.yuxuanwu.bitememo`
- Deep Link：`bitememo://wheel`、`bitememo://stats`、`bitememo://history`、`bitememo://spin`

## 核心功能

### 转盘

- 大吃、正常、eco 三个默认转盘
- 自定义转盘和自定义食物选项
- 食物图片、权重、标签、启用状态、避重天数
- Canvas 转盘动画
- “就这个了！”保存记录
- “再看看呢”重新随机，不写入历史
- 摇一摇开转
- Widget 和快捷入口开转

### 历史

- 时间线记录
- 搜索食物、备注、转盘和标签
- 日期、转盘、标签、货币、金额状态筛选
- 详情页编辑餐照、金额、币种、备注、评分和标签
- 历史 ZIP 导出

### 统计

- 日、周、月、年、自定义、全部周期
- 总金额、记录数、均价、最常吃、eco 次数
- 上期对比
- 趋势图、分布图、预算进度
- 待补金额清单和批量补录
- 年度食光报告

### 货币与预算

- 默认记账货币和统计展示货币
- Frankfurter 汇率自动缓存
- 手动汇率覆盖
- 每条记录保存当时汇率快照
- 周预算、月预算、季度预算
- 分类预算和预算提醒

### 隐私与数据

- 本地优先
- 不做账号系统
- iOS Release 可配置 iCloud CloudKit 私有库同步
- Android 当前不做 Google Drive / Firebase 自动同步
- 图片保存在应用私有目录
- 导入导出都由用户主动触发

## 构建

### iOS

```sh
xcodebuild -project BiteMemo.xcodeproj -target BiteMemo -configuration Debug -sdk iphonesimulator CODE_SIGNING_ALLOWED=NO SYMROOT=/tmp/bitememo-app-build build
xcodebuild -project BiteMemo.xcodeproj -target BiteMemoTests -configuration Debug -sdk iphonesimulator CODE_SIGNING_ALLOWED=NO SYMROOT=/tmp/bitememo-tests-build build
```

如果重新生成 Xcode 工程：

```sh
GEM_HOME=/opt/homebrew/Cellar/cocoapods/1.16.2_2/libexec ruby scripts/generate_project.rb
```

### Android

```sh
cd android
./gradlew :app:lintDebug :app:assembleDebug :app:testDebugUnitTest :app:assembleRelease :app:bundleRelease --no-daemon
```

常用产物：

- Debug APK：`android/app/build/outputs/apk/debug/app-debug.apk`
- Release APK：`android/app/build/outputs/apk/release/app-release.apk`
- Release AAB：`android/app/build/outputs/bundle/release/app-release.aab`

## 当前验证状态

已经在本机完成过这些检查：

- iOS App target 编译通过
- iOS Tests target 编译通过
- iOS plist / entitlements 校验通过
- Android `lintDebug` 通过，当前为 `0 errors`
- Android Debug APK 构建通过
- Android Release APK 构建通过
- Android Release AAB 构建通过
- Android 单元测试通过

## 之后还想继续做

- 在真机上继续补完 Widget、Biometric、通知、摇一摇和系统分享的最终体验验收
- 给年度报告增加更多分享图模板
- 做更细的预算预测和趋势洞察
- 发布前补一轮正式图标、截图和商店文案

## 一句话

食光记不是为了把吃饭变复杂，而是想让“今天吃什么”和“这段时间怎么吃的”都变得轻一点、清楚一点。
