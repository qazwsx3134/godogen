# LeviHost — SwiftGodotKit iOS PoC (`levi-strongest`)

依 [docs/ios-swift-framework/SPEC.md](../../docs/ios-swift-framework/SPEC.md) 建立的 Phase 1A PoC，以原生 SwiftUI + `SwiftGodotKit` 承載 `prototypes/levi-strongest` 的 Godot 4.7 `main.pck`，並包含 Game Center、Keychain、StoreKit 2 與 `GKSavedGame` 基礎骨架。

## 1. 重新匯出 `levi-strongest` 的 `main.pck`

```bash
prototypes/godot-kit/tools/ios/build_pck.sh prototypes/levi-strongest --out ios/LeviHost/Resources/main.pck
```

> 必須使用與 `libgodot.xcframework` 相同 minor version 的 **Godot 4.7** 匯出。

## 2. 在 Xcode 開啟與建置

### 方式 A：使用 XcodeGen（推薦）
```bash
cd ios/LeviHost
xcodegen generate
open LeviHost.xcodeproj
```

### 方式 B：手動建立 Xcode iOS App 專案
1. 建立 iOS App 專案（Interface: SwiftUI, Bundle ID: `com.godogen.levistrongest`, iOS 16.0+, Portrait only）。
2. 加入 Swift Package：`https://github.com/migueldeicaza/SwiftGodotKit`（branch `main`）。
3. 將 `Sources/LeviHostApp/` 與 `Resources/main.pck`、`Resources/PrivacyInfo.xcprivacy` 加入 App Target。
4. **Build Settings** → `Other Linker Flags` 加上 `-lc++`。
5. **Signing & Capabilities** → 啟用 `Game Center`（若需測試 `GKSavedGame` 雲端存檔，另啟用 `iCloud` → `iCloud Documents`）。
6. 選擇實機或 iOS Simulator 建置執行。

## 3. 驗證項目（Phase 1A PoC）
- [ ] `levi-strongest` 主畫面（`scenes/hub.tscn`）於 `GodotAppView()` 內正常以 540×960 直式比例渲染並回應觸控拖曳。
- [ ] 頂部原生狀態條顯示 Game Center 名稱或 `Scout Guest`（Keychain UUID）。
- [ ] 點擊 `Upgrade` 開啟原生 `PaywallView` 與 `Restore Purchases`。
- [ ] 退回背景／切回前景時，Godot 端 `NativeHost.app_lifecycle` 收到 `"pause"` / `"resume"`。
