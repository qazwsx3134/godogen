# LeviHost（iOS Swift × Godot 4.7 框架 PoC）進度紀錄

## 2026-12-17 — Phase 1A PoC 建立與本地驗證

- **專案與分支**：`ios/LeviHost`（搭配 `docs/ios-swift-framework`、`prototypes/godot-kit`、`prototypes/levi-strongest`）／`master`

### 已完成
1. **架構研究與規格定案**：完成 [docs/ios-swift-framework/SPEC.md](../../docs/ios-swift-framework/SPEC.md)，定案單一遊戲獨立 App、App Store 公開上架、Phase 1 Local-first + Apple Game Center / StoreKit 2 / Keychain / `GKSavedGame`，Phase 2 預留抽換自建後端 Protocol。
2. **Godot iOS `.pck` 匯出管線**：
   - 新增 [prototypes/godot-kit/tools/ios/build_pck.sh](../../prototypes/godot-kit/tools/ios/build_pck.sh)（驗證 Godot 4.7、轉換絕對輸出路徑、呼叫 `pck_size.py`）。
   - 新增 [prototypes/levi-strongest/export_presets.cfg](../../prototypes/levi-strongest/export_presets.cfg)（`iOS_PCK` preset）。
   - 將 `prototypes/levi-strongest/project.godot` 分流設為 `renderer/rendering_method.mobile="mobile"`、`renderer/rendering_method.web="gl_compatibility"`，並實測產出 `ios/LeviHost/Resources/main.pck`（`pack v4, engine 4.7.0, 560 files, 13.84 MB`，已列入 `.gitignore` 不進版控）。
3. **Godot 原生橋接層**：
   - 新增 [prototypes/godot-kit/addons/proto_kit/native_host.gd](../../prototypes/godot-kit/addons/proto_kit/native_host.gd) 並同步至 `prototypes/levi-strongest/addons/proto_kit/native_host.gd`，掛載為 `NativeHost` Autoload（無原生宿主時自動走 Mock）。
   - 新增單元測試 [prototypes/levi-strongest/tests/test_native_host.gd](../../prototypes/levi-strongest/tests/test_native_host.gd)。
4. **SwiftUI + `SwiftGodotKit` iOS 宿主骨架（`ios/LeviHost/`）**：
   - 入口與橋接：`LeviHostApp.swift`、`Bridge/NativeBridge.swift`。
   - 服務層：`KeychainStore.swift`、`AuthService.swift`（Game Center + Keychain Guest 降級）、`EntitlementService.swift`（StoreKit 2 + Keychain 快取）、`CloudSaveService.swift`（`GKSavedGame`）、`HostCoordinator.swift`。
   - UI 與設定：`ContentView.swift`、`PaywallView.swift`、`Package.swift`、`project.yml`、`Resources/PrivacyInfo.xcprivacy`、`README.md`。
5. **踩坑紀錄**：更新 [prototypes/LESSONS.md](../../prototypes/LESSONS.md)（4 條 iOS `.pck`／沙箱／Swift 6／`mobile` 渲染器紀錄）。

### 部分完成 / 未完成
- **Xcode 完整建置與實機上機驗證（Phase 1A 結案條件）**：尚未於本機連網開啟 Xcode 拉取 `SwiftGodotKit` 並驗證 `libgodot.xcframework`（4.7）與 `levi-strongest` `main.pck` 在實機／模擬器的 Metal 渲染與觸控。
- **遊戲內實際消費 `NativeHost`（Phase 1B）**：`levi-strongest` 尚未在 `hub.gd`／`profile.gd` 中串接 `NativeHost` 觸發 Paywall、讀取 VIP 權益與 `sync_cloud_save`。
- **StoreKit Sandbox 商品設定檔**：尚未建立 `.storekit` Configuration 測試檔與 App Store Connect 商品 ID。
- **Phase 2 自建後端對接**：`Sign in with Apple` + 自建 Auth／Cloud Save API（依使用者決策延後至 Phase 2）。

### 使用者延期事項
- 自建會員後端（Phase 1 優先採用 Apple Game Center 與手機本機儲存）。
- `levi-strongest` 遊戲內畫面與數值接上會員權益（待 Phase 1A 上機 PoC 驗證後進行）。

### 驗證命令與結果（L2）
- `HOME=/tmp/godot_sandbox_home /Applications/Godot.app/Contents/MacOS/Godot --headless --path prototypes/levi-strongest --script res://tests/test_native_host.gd` → **ALL PASS**（14/14）
- `HOME=/tmp/godot_sandbox_home /Applications/Godot.app/Contents/MacOS/Godot --headless --path prototypes/levi-strongest --script res://tests/test_rules.gd` → **RULES PASSED**
- `HOME=/tmp/godot_sandbox_home prototypes/godot-kit/tools/ios/build_pck.sh prototypes/levi-strongest --out ios/LeviHost/Resources/main.pck` → **OK**（`13.84 MB`，`pack v4, engine 4.7.0`）
- `/Applications/Xcode.app/Contents/Developer/Toolchains/XcodeDefault.xctoolchain/usr/bin/swiftc -typecheck -swift-version 6 -module-cache-path /tmp/swift_mod_cache -target arm64-apple-ios16.0 -sdk /Applications/Xcode.app/Contents/Developer/Platforms/iPhoneOS.platform/Developer/SDKs/iPhoneOS.sdk ios/LeviHost/Sources/LeviHostApp/Services/*.swift ios/LeviHost/Sources/LeviHostApp/Views/PaywallView.swift` → **PASS（0 error, 0 warning）**
- **未驗證範圍**：
  - 依賴遠端 SwiftPM `SwiftGodotKit` 的 `LeviHostApp.swift`、`ContentView.swift`、`NativeBridge.swift`（沙箱無網路）。
  - iOS 實機／模擬器上的 `mobile`（Metal）渲染、4 支自訂 shader 色空間表現、觸控、Game Center 與 StoreKit 2 實測。
  - `prototypes/levi-strongest/tests/test_play.gd` 在無顯示沙箱環境下逾時未結束，已中止未納入本次證據。

### 重要檔案
- [docs/ios-swift-framework/SPEC.md](../../docs/ios-swift-framework/SPEC.md)
- [prototypes/godot-kit/tools/ios/build_pck.sh](../../prototypes/godot-kit/tools/ios/build_pck.sh)
- [prototypes/godot-kit/addons/proto_kit/native_host.gd](../../prototypes/godot-kit/addons/proto_kit/native_host.gd)
- [ios/LeviHost/README.md](README.md)
- [ios/LeviHost/Sources/LeviHostApp/LeviHostApp.swift](Sources/LeviHostApp/LeviHostApp.swift)
- [ios/LeviHost/Sources/LeviHostApp/Bridge/NativeBridge.swift](Sources/LeviHostApp/Bridge/NativeBridge.swift)

### 已知限制與阻礙
- 若 `SwiftGodotKit` `main` 分支預編譯的 `libgodot.xcframework` 與 Godot `4.7.stable` minor version 不一致，載入 `main.pck` 會報 `Pack version unsupported`，屆時需以 Godot 4.7 源碼自編 `libgodot.xcframework`。
- `LibGodot` 同行程內不可摧毀後重建 `GodotInstance`，需維持單例常駐。

### 下一步與工作區未提交狀態
- **下一步**：在本機連網終端機執行 `cd ios/LeviHost && xcodegen generate && open LeviHost.xcodeproj`（或手動建置 Xcode 專案）驗證 `SwiftGodotKit` 連結與實機跑 `levi-strongest`。
- **工作區未提交狀態**：工作區尚有其他 session 的未提交修改（`.agents/skills/`、`prototypes/parallax-camp/`、`prototypes/levi-strongest/scripts/` 與 `art_src/`、以及 `project.godot` 與 `LESSONS.md` 中屬於其他 session 的段落），本次提交嚴格排除、完整保留不覆蓋。
