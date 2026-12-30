# Wishgrove iOS

M1 工程骨架。规则以 `../Wishgrove-需求总纲-v9.md` v9.15 和 `../Wishgrove-M1-iOS开发拆解.md` 为准。

## 当前已实现

- 04:00 逻辑日界、记录年和 1 月 1 日 04:00 跨年；
- 同一逻辑日唯一主愿望，编辑不重复计数；
- 当前记录年计数与 `t1/t1b/t2/t3/t4` 阶段派生；
- 树种按终身记录日解锁，年度阶段重置不影响解锁；
- 最近 7 个逻辑日补记：计生长日、标记 `isBackfilled`、不发果；
- 显式软删除及时间轴事件联动删除；
- 时间轴事件不额外生成记录日；
- 跨年仪式幂等标记；
- 原子 JSON 本地存储；
- 最小 SwiftUI 主页骨架和 Oak 阶段图资源。

## 本机检查

当前机器只有 Command Line Tools、没有完整 Xcode，因此 `swift test` 无法解析 iOS/macOS 测试平台。可运行：

```bash
./Tools/check.sh
```

该脚本会：

1. 用 `swiftc -typecheck` 检查 Core；
2. 用 macOS SDK 类型检查 SwiftUI 外壳；
3. 编译并运行 M1 状态机冒烟脚本。

完整 XCTest 位于 `Core/Tests/WishgroveCoreTests/`，需在安装完整 Xcode 后运行 `swift test` 或在 Xcode 中测试。

## 生成 Xcode 工程

方式一（推荐 XcodeGen）：

```bash
brew install xcodegen
xcodegen generate
open Wishgrove.xcodeproj
```

方式二（Ruby `xcodeproj`）：

```bash
gem install xcodeproj
ruby Tools/generate_project.rb
open Wishgrove.xcodeproj
```

## 下一步

1. 在完整 Xcode 中编译 iOS Simulator；
2. 接入今日叶飞入、写愿望浮层、心情选择和草稿恢复；
3. 接入时间轴、补记 UI、删除确认；
4. 复制其余三树种七件套并统一资源名；
5. 接入 StoreKit 2、JSON 导入导出和 iCloud 冲突两版。
