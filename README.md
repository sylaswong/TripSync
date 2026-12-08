# 结伴游 TripSync (iOS SwiftUI)

一款专为熟人结伴出游设计的协作型 iOS App（支持 iOS 17+，零第三方依赖）。

## 目录结构
- `TripSync/`：全部 8 个 SwiftUI 源码文件
  - `TripSyncApp.swift`：应用入口
  - `ContentView.swift`：底部 4 Tab 导航架构
  - `Models.swift`：数据模型（灵感池、行程单、多币种账单、清算路径、清单）
  - `TripStore.swift`：核心状态管理、本地持久化、一句话速记解析、最少转账次数贪心清算算法
  - `InspirationView.swift`：灵感池与投票排序
  - `ItineraryView.swift`：MapKit 交互地图 + 路线连线 + 可拖拽时间轴 + 共享凭证
  - `ExpenseView.swift`：AA 记账、多币种折算与最优清算方案
  - `TeamView.swift`：小队视角切换、共享行前清单与 Markdown 导出
- `TripSync/Assets.xcassets`：应用图标 AppIcon（XcodeGen 编入 App）
- `project.yml`：XcodeGen 工程配置文件（用于自动生成 `.xcodeproj`）
- `.github/workflows/build-ipa.yml`：GitHub Actions 云端自动编译未签名 `.ipa` 工作流

## 方式一：上传 GitHub 云端自动编译 IPA（无需 Mac）
1. 将本压缩包解压，把里面的 **所有文件和文件夹**（包含隐藏文件夹 `.github`）上传到你的 GitHub 仓库根目录。
2. 上传完成后，点击仓库顶部的 **Actions** 标签页。
3. 等待 `Build Unsigned iOS IPA` 运行完成（约 2~3 分钟），点击进入该次运行记录，在底部的 **Artifacts** 区域即可下载 `TripSync-unsigned-ipa` 安装包。
4. 使用 **Sideloadly** 或 **AltStore** 将 `.ipa` 侧载安装到你的 iPhone 上即可体验。

## 方式二：在 Mac 上用 Xcode 运行
- 安装 XcodeGen（`brew install xcodegen`）后，在项目根目录运行 `xcodegen generate`，双击生成的 `TripSync.xcodeproj` 即可在 Xcode 中编译运行。
- 或者直接在 Xcode 新建 iOS App 项目，将 `TripSync/` 下的 8 个 `.swift` 文件拖入项目即可。
