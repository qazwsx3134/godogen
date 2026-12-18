# godot-vfx 開發進度

## 2026-12-18｜master｜2D／3D 分軌模組化（收錄 18 招 2D 技能特效與 `--2d`/`--3d` 同步）及 VFX 準則（未提交）

- 已完成：
  - **2D／3D 明確分軌**：
    - 2D 模組新增 `addons/godot_vfx/2d/skill_vfx/`（4 支 Sprite Fusion × 00GameDevs 著色器、獨立 RNG 彈跳粒子 `vfx_particle_burst.gd`、18 招三職編排庫 `skill_vfx_library.gd` 含地形射線貼地與 `skill_vfx_player.tscn`）。
    - `sync.sh` 新增 `--2d`、`--3d`、`--2d-all`、`--3d-all` 四種分維同步旗標（保留 `--core` 與 `--all` 向後相容），讓 2D 與 3D 原型不再互混另一維度資源。
    - 拆分文件為 `docs/VFX_2D.md`、`docs/VFX_3D.md` 與 `docs/VFX_CRAFT_LESSONS.md`，同步更新 `README.md`。
  - 下載研究 Sprite Fusion MIT 開放原始碼特效（`slash.ts`、`lightning.ts`、`holy-light.ts`、`explosion.ts`、`black-hole.ts`、`ice.ts`）與文章準則，於 `docs/VFX_CRAFT_LESSONS.md` 與 `prototypes/LESSONS.md` 記下強制流程、六條視覺鐵律與 Godot 4.7 GL Compatibility 踩坑。
- 驗證（L2，WSL Godot 4.7.stable）：
  - `godot --headless --path prototypes/godot-vfx --editor --import --quit`：**PASS**（0 error）。
  - `tests/test_vfx_2d_skills.gd`：**PASS**（2D 4 支 shader、18 招 6／6／6、空中貼地射線全過）。
  - `tests/test_vfez_and_layers.gd`：**PASS**（3D 20 checks）。
  - `bash prototypes/godot-vfx/sync.sh --check --3d one-more-rock`：**PASS**（exit 0）。

## 2026-12-01｜master｜建立統一特效庫、整併 godot-kit VFX 並新增 VFEZ／vfx.lab 分層模組（未提交）

- 已完成：
  - 建立獨立 Godot 4.7 專案 `prototypes/godot-vfx/` 與選擇性同步腳本 `sync.sh`（預設 `--core` 只同步輕量 `vfez/` 與 `layers/`，`--all` 同步完整目錄）。
  - 將 `prototypes/godot-kit/` 原有的 `addons/proto_kit/vfx/`、`docs/vfx/`、`tools/vfx/`、`showcase/`、`tests/test_vfx*`、`tests/test_three_ports*` 與 `tests/fixtures/three_reference.json` 完整整併至 `prototypes/godot-vfx/`，更新內部路徑與 `preview/start.py` 指向，並於 `addons/godot_vfx/pixel/` 保留自包含的像素特效副本。
  - 參考 `alexnikop/VFEZ-godot` 實作無外部貼圖的 GL Compatibility 著色器庫（`vfez_common.gdshaderinc`、`vfez_aura_3d.gdshader`、`vfez_halo_billboard_3d.gdshader`、`vfez_beam_3d.gdshader`、`vfez_laser_ray_3d.gdshader`、`vfez_crystal_glow_3d.gdshader`、`vfez_material_3d.gd`）。
  - 參考 `spellbound-labs/vfx.lab` 分層時間軸實作可編輯 3D 場景：`gem_aura_3d.tscn`（Tier 1～4 依稀有度四射 4／8／12／16 道 3D 雷射光束與七彩模式）、`sky_beam_3d.tscn`（三層同心粗雷射光柱直射天際＋衝擊波＋上升星塵）、`impact_burst_3d.tscn`（撞擊爆閃）與 `scenes/vfx_lab_demo.tscn`，並以 `--core` 同步至 `one-more-rock` 實際採用。
- 驗證（L2，Godot 4.7.stable.official）：
  - `Godot_v4.7-stable_win64_console.exe --headless --path prototypes/godot-vfx --editor --import`：exit 0，無 shader／script／資源錯誤。
  - `test_vfez_and_layers.gd`：20 checks PASSED（最新重跑）。
  - `test_vfx.gd`（45 checks）、`test_vfx_library.gd`（3,864 checks）、`test_three_ports.gd`（17,760 checks）：沿用同日整併後全數 PASSED 證據（本次僅改 `vfez/` 與 `layers/`）。
- 未驗證範圍：GPU 實機畫面與 Web 展示包重建待人工開啟 `scenes/vfx_lab_demo.tscn` 與瀏覽器檢視。
- 重要檔案：`README.md`、`sync.sh`、`addons/godot_vfx/vfez/`、`addons/godot_vfx/layers/`、`scenes/vfx_lab_demo.tscn`、`tools/build_vfez_scenes.gd`、`tests/test_vfez_and_layers.gd`。
- 下一步：依 `one-more-rock` 實機試玩外觀回饋微調光暈／光束參數，並於需要時擴充 2D VFEZ 材質與其他原型同步。

