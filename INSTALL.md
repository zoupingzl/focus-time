# 专注时间 — 生成可安装的苹果软件（IPA）说明

## 先说清限制
iOS 安装包（IPA）只能在 **macOS + Xcode** 上编译，并且必须用 Apple ID / 开发者证书**签名**后才能装到 iPhone。我运行在 Linux 上，没有 Xcode 和你的签名证书，所以无法直接在这里产出能点开就装的 IPA。

我已经把工程做成「拿去就能编译」的完整状态：源码 + App 图标 + 小组件 Target + XcodeGen 工程配置 + GitHub 云端编译流水线。剩下的是选一条路把它编译出来：

---

## 路线 A：你有 Mac（最简单，免费）
1. 安装 Xcode（App Store 免费）和 XcodeGen：`brew install xcodegen`
2. 解压本包，在目录里运行 `xcodegen generate`，生成 `FocusRing.xcodeproj`
3. 用 Xcode 打开工程，Signing & Capabilities 里选你的 Apple ID（Personal Team），Bundle Identifier 改成你自己的唯一值（如 `com.你的名字.focusring`，小组件改成 `com.你的名字.focusring.widget`）
4. iPhone 连数据线，顶部选你的 iPhone，点 ▶ Run，就装到手机上了
5. 免费 Apple ID 签名有效期 7 天，过期重新 Run 一次即可；付费开发者账号一年有效

## 路线 B：你没有 Mac，用 GitHub 云端编译（免费）
1. 把本包内容上传到你自己的 GitHub 仓库（保持 `.github/workflows/build-ios.yml` 路径）
2. 仓库页面 → Actions → 「Build iOS IPA (unsigned)」→ Run workflow
3. 编译完成后在该次运行的 Artifacts 里下载 `FocusRing-unsigned.ipa`
4. 未签名 IPA 不能直接安装，用电脑上的 **AltStore** 或 **Sideloadly**，登录你自己的 Apple ID 把它签名装到 iPhone（免费账号同样 7 天有效，AltStore 可自动续签）

## 路线 C：正式分发 TestFlight / App Store（付费）
1. 注册 Apple Developer Program（99 美元/年）
2. 在 App Store Connect 建 App 记录，Bundle ID 与工程一致
3. Xcode 里 Product → Archive → Distribute App → TestFlight
4. 应用屏蔽功能（FamilyControls）需额外向 Apple 申请 entitlement 审核，通过前该功能在真机上不会生效，其余功能不受影响

---

## 本包内容
- `project.yml` — XcodeGen 工程配置（主 App + 小组件两个 Target）
- `FocusRing/` — 主 App 源码与图标资源
- `FocusRingWidget/` — 主屏幕小组件
- `.github/workflows/build-ios.yml` — GitHub macOS 云端编译出未签名 IPA
- `scripts/build-ipa.sh` — Mac 本地一键打包未签名 IPA
- `DESIGN.md` — 产品与代码结构设计文档

## 注意
- Bundle ID 里的 `com.example` 只是占位，签名安装前必须改成你自己的。
- 代码未经 Xcode 编译验证，首次编译如有个别报错，把报错发我，我来改。
- 不要把 Apple ID 密码或证书私钥发给我或任何人；签名都在你自己的电脑/账号里完成。
