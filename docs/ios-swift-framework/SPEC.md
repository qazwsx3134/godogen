# Swift × Godot 4.7 iOS 遊戲宿主框架規格書（Spec）

> **文件狀態**：Draft（Phase 1 規格定案 + 可行性驗證完成）
> **適用範圍**：`godogen` 單一原型遊戲包裝為獨立 iOS App 並公開上架 App Store

---

## 1. 產品與架構定案邊界

| 決策項目 | 定案內容 | 對架構的影響 |
|---|---|---|
| **產品形態** | **單一遊戲獨立 App**（1 App = 1 `godogen` 遊戲） | 不需多遊戲 `.pck` 熱切換，大幅降低 `LibGodot` 實例重置風險 |
| **分發目標** | **App Store 公開上架** | 所有 `.pck` 隨 `.ipa` 打包進 Bundle，完全符合 Guideline 2.5.2（無遠端下載可執行碼） |
| **會員與後端** | **Phase 1 本機優先 + Apple 原生服務**；**Phase 2 接自建後端** | Swift 側抽象 `AuthProvider` 與 `SaveSyncProvider`，Phase 2 抽換實作時 Godot 遊戲端零改動 |

---

## 2. 最佳技術路線：`LibGodot` + `SwiftGodotKit`

在 Swift 主導的 iOS 框架中，採用 **`LibGodot`（Godot 4.6/4.7 內嵌函式庫架構）+ `SwiftGodotKit`** 為最佳方案：
- **SwiftUI / UIKit 擁有 App 主導權**：登入頁、會員訂閱 Paywall、設定頁、商店條款皆以原生 SwiftUI 實作，Godot 僅作為 `GodotView` 嵌入畫面中。
- **雙向型別安全橋接**：透過 `SwiftGodot` 的 `@Godot` 與 `@Signal` 巨集直接溝通，無須維護繁瑣的 Objective-C++ Godot iOS Plugin 樣板。
- **與 `WKWebView`（Web 匯出）相比**：避開單執行緒 WASM 效能天花板、WebGL2 記憶體上限與 Web Audio 功能閹割，可完整使用原生觸控、Haptics、Keychain 與 Metal/GLES 渲染。

---

## 3. 可行性驗證結果（針對 `godogen` 現況與本機環境）

### 3.1 已驗證通過的條件
1. **純 GDScript 專案，無 .NET/AOT 阻礙**：掃描 `prototypes/` 全體目錄，`.cs` / `.csproj` 數量為 **0**，皆為純 GDScript，可直接匯出為 `.pck` 載入，不需處理 iOS .NET/Mono AOT 編譯問題。
2. **無阻斷上架的原生擴充**：全 `prototypes/` 僅 `prototypes/godot-kit/third_party/debug-draw-3d/debug_draw_3d.gdextension` 一個 `.gdextension`（開發除錯用），正式匯出排除即可。
3. **渲染器相容性高**：`godogen` 原型主要使用 `GL Compatibility`（17 個）與 `Mobile`（3 個），皆對應 `SwiftGodotKit` iOS 實機（Metal / MoltenVK / GLES 相容層）與模擬器（`GL Compatibility`）支援範圍。
4. **現有共用模組可直接對接**：
   - 存檔：`prototypes/godot-kit/addons/proto_kit/save_slots.gd`（版本化 JSON + `.bak` 原子寫入）可直接作為 Local-First 本機存檔核心。
   - 裝置能力：`proto_kit/haptics.gd` 與 `proto_kit/orientation_guard.gd` 可直接對接 Swift 原生震動與方向鎖定。
5. **本機開發工具鏈就位**：已確認本機存在 `/Applications/Godot.app` 與 `/Applications/Xcode.app`（註：受限於終端機沙箱權限，`xcodebuild` 與 `/var/db/xcode_select_link` 需於本機一般終端機或 Xcode IDE 內執行實際建置驗證）。

### 3.2 關鍵技術風險與緩解策略

| 風險項目 | 說明 | 緩解策略 |
|---|---|---|
| **`.pck` 與 `libgodot` 版號必須完全一致** | `godogen` 全數鎖定 **Godot 4.7**；若 `SwiftGodotKit` 預編譯 `libgodot.xcframework` 版號不符，會觸發 `Pack version unsupported` | 鎖定同一組 Godot 4.7 源碼／範本編譯 `libgodot.xcframework` 與匯出 `.pck`，納入 CI / 本地腳本檢查 |
| **`LibGodot` 單實例生命週期限制** | 同一行程內摧毀 `GodotInstance` 後重新建立易發生記憶體／單例碰撞 Crash | App 啟動時建立單一 `GodotInstance` 常駐；切換畫面只隱藏／暫停 `GodotView` 或軟重置 `SceneTree` |
| **圖集在手機端貼圖消失** | 參考 `prototypes/LESSONS.md`：桌面端 VRAM 壓縮會導致行動端貼圖失效 | iOS `.pck` 匯出強制設定行動端支援格式（ASTC / ETC2）或 `Lossless` |
| **Swift 工具鏈版本** | `SwiftGodotKit` 要求 **Swift 6.3+** | 建置前於本機確認 `Xcode.app` 內建 Swift 版本達標 |

---

## 4. 系統架構圖

```text
+-------------------------------------------------------------------+
| Swift Host App (SwiftUI + SwiftGodotKit)                          |
|                                                                   |
|  +---------------------------+   +-----------------------------+  |
|  | Native UI Shell (SwiftUI) |   | Platform Services (Swift)   |  |
|  | - Paywall / 訂閱頁         |   | - AuthFacade (Protocol)     |  |
|  | - 帳號 / 設定 / 恢復購買   |   |   L Phase 1: Game Center    |  |
|  | - GodotView 容器           |   |   L Phase 2: Custom Backend |  |
|  +-------------+-------------+   | - StoreKit 2 (JWS 本地驗票) |  |
|                |                 | - Keychain (憑證 / VIP 狀態) |  |
|                |                 | - GKSavedGame (iCloud 備份) |  |
|                |                 +--------------+--------------+  |
|                |                                |                 |
|  +-------------v--------------------------------v--------------+  |
|  | NativeBridge (@Godot Singleton + @Signal / SwiftGodot)      |  |
|  +-----------------------------+-------------------------------+  |
|                                | C-API / GDExtension              |
|  +-----------------------------v-------------------------------+  |
|  | Godot 4.7 Runtime (libgodot.xcframework, Single Instance)   |  |
|  |                                                             |  |
|  |  - main.pck (由 godogen 原型匯出，排除 tests 與 dev_panel)  |  |
|  |  - NativeHost.gd (Autoload，桌面編輯器自動切換為 Mock)       |  |
|  |  - proto_kit/save_slots.gd (user:// 本機主存檔)              |  |
|  +-------------------------------------------------------------+  |
+-------------------------------------------------------------------+
```

---

## 5. 模組詳細規格

### 5.1 宿主生命週期模組（SwiftUI / `GodotContainer`）
- **單例控制**：`GodotRuntimeManager` 管理唯一的 `GodotInstance`，於首次進入遊戲畫面時掛載 `main.pck`。
- **前背景切換**：監聽 `scenePhase`：
  - 進入 `.inactive` / `.background`：發送 `app_lifecycle("pause")` 給 Godot，觸發存檔後暫停渲染迴圈與 `AudioServer`。
  - 回到 `.active`：恢復渲染迴圈並發送 `app_lifecycle("resume")`。
- **禁止遊戲內自殺**：Godot 端嚴禁呼叫 `get_tree().quit()`（會直接終止整個 iOS App 行程）；「回主選單／登出」統一透過 `NativeBridge` 切換 SwiftUI 狀態或重置 SceneTree。

### 5.2 登入與會員模組（Phase 1：Apple 原生 + 本機優先）
- **身分驗證（`AuthProvider` Protocol）**：
  - **預設實作（Phase 1）**：使用 **Apple Game Center (`GKLocalPlayer.local`)**，在 App 啟動時靜默驗證，取得跨裝置穩定的 `teamPlayerID` / `gamePlayerID`。
  - **降級策略**：若玩家未登入 Game Center 或拒絕授權，自動於 **iOS Keychain** 生成並保存本機訪客 UUID，確保單機遊玩無阻。
  - **Phase 2 預留**：`AuthProvider` 介面預留 `Sign in with Apple`（`ASAuthorizationController` 取得 `identityToken` JWT）與自建後端 API 交換欄位，Phase 2 接入時不需變動 Godot 側呼叫。
- **會員與內購（`EntitlementProvider` Protocol）**：
  - 採用 **StoreKit 2** 管理訂閱（VIP 會員）與非消耗型／消耗型商品。
  - 透過 `Transaction.currentEntitlements` 讀取 Apple 簽章之 JWS 本地驗證權益，並同步將結果快取至 **iOS Keychain**（避免離線開啟時失去會員資格）。
  - Paywall 畫面必須包含「**恢復購買（Restore Purchases）**」按鈕，呼叫 `AppStore.sync()`。

### 5.3 存檔與雲端同步模組（Local-First）
- **本機主存檔**：沿用 `prototypes/godot-kit/addons/proto_kit/save_slots.gd`，以原子寫入保存於 `user://`（iOS Sandbox `Application Support`）。
- **敏感狀態保護**：會員權益、內購解鎖旗標與高敏感數值不直接明文依賴 `user://`，由 Swift 透過 `save_secure_kv` / `load_secure_kv` 寫入 **Keychain**。
- **跨裝置雲端備份（Phase 1 無後端）**：
  - 透過 Game Center `GKSavedGame`（底層使用玩家 iCloud Drive）備份 `SaveSlots` JSON bytes。
  - 衝突解決：比對 `version` 與 `updated_at`（或進度權重），若雲端與本機分歧，由 SwiftUI 彈出選擇視窗讓玩家決定保留本機或雲端存檔。

### 5.4 Swift ↔ Godot 雙向橋接契約（`NativeBridge` / `NativeHost.gd`）

Godot 端建立 Autoload `NativeHost.gd` 封裝以下介面；當偵測到非 iOS 宿主環境（如在 macOS/Windows Godot 編輯器執行測試）時，自動切換為本機 Mock 實作：

| 方向 | 方法 / Signal | 參數與回傳格式 | 用途 |
|---|---|---|---|
| Godot → Swift | `get_player_profile()` | `-> Dictionary {player_id, display_name, is_authenticated, source}` | 取得當前玩家身分（`game_center` / `guest`） |
| Godot → Swift | `get_entitlements()` | `-> Dictionary {is_vip, expires_at, unlocked_skus}` | 查詢目前會員與已購項目 |
| Godot → Swift | `open_paywall(source)` | `-> void` | 開啟原生 SwiftUI 訂閱／商城畫面 |
| Godot → Swift | `purchase(sku)` | `-> void` | 直接拉起 StoreKit 2 購買視窗 |
| Godot → Swift | `restore_purchases()` | `-> void` | 執行 `AppStore.sync()` |
| Godot → Swift | `save_secure_kv(key, val)` | `-> bool` | 將敏感狀態寫入 iOS Keychain |
| Godot → Swift | `load_secure_kv(key)` | `-> String` | 從 Keychain 讀取敏感狀態 |
| Godot → Swift | `sync_cloud_save(slot, json)` | `-> void` | 請求將 `SaveSlots` JSON 備份至 `GKSavedGame` |
| Godot → Swift | `trigger_haptic(style)` | `-> void` | 呼叫 `UIImpactFeedbackGenerator` |
| Godot → Swift | `get_safe_area()` | `-> Rect2` | 取得 iOS 瀏海／動態島安全區邊界 |
| Swift → Godot | `profile_updated` | `(profile_json: String)` | 登入完成或狀態變更通知 |
| Swift → Godot | `entitlements_updated` | `(entitlements_json: String)` | 購買成功、續訂或恢復購買完成通知 |
| Swift → Godot | `cloud_save_resolved` | `(slot: String, json: String)` | 雲端存檔取回後通知 Godot 寫回 `SaveSlots` |
| Swift → Godot | `app_lifecycle` | `(state: String)` | `"pause"` / `"resume"` / `"low_memory"` |

### 5.5 `godogen` 匯出管線與 App Store 合規清單
- **新增匯出工具**：在 `prototypes/godot-kit/tools/ios/` 建立 `build_pck.sh`（對標 `tools/web/build_web.sh`）：
  1. 檢查 Godot 版本是否符合鎖定的 `4.7`。
  2. 使用專用 `iOS_PCK` preset 匯出 `main.pck`。
  3. 強制排除 `tests/*`、`tools/*`、`addons/godot_dev_panel/*`、`*.gdextension`（除錯用）。
  4. 檢查資源壓縮設定，避免僅支援桌面的 VRAM 格式混入 `.pck`。
- **App Store 上架必備項目**：
  - **`PrivacyInfo.xcprivacy`**：申報 `UserDefaults`、File Timestamp 等 Required Reason API。
  - **Capabilities**：開啟 `Game Center`（若啟用 `GKSavedGame` 須同步開啟 `iCloud`）。
  - **In-App Purchase 規範**：Paywall 須明確揭露訂閱價格、週期、自動續訂條款、隱私權政策連結與「恢復購買」按鈕。

---

## 6. 建議實作階段（待確認後啟動）

1. **Phase 1A（最小可行性驗證 PoC）**：
   - 在本機 Xcode 建立最小 SwiftUI App，透過 SwiftPM 引入 `SwiftGodotKit`，載入任一 `godogen` 原型（如 `one-more-rock`）匯出的 `main.pck`，驗證實機／模擬器 60 FPS 渲染、觸控與 `NativeBridge` 雙向訊號。
2. **Phase 1B（會員與存檔閉環）**：
   - 接入 Game Center、Keychain、StoreKit 2（含 Sandbox 測試）與 `GKSavedGame` 備份，並將 `NativeHost.gd` 整合進 `prototypes/godot-kit`。
3. **Phase 2（自建後端對接）**：
   - 新增 `Sign in with Apple` 取得 `identityToken`，實作 `CustomBackendAuthProvider` 與 `CustomCloudSaveProvider` 替換 Phase 1 實作，完成跨裝置／跨平台帳號體系。
